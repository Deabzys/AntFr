--!strict
-- The pages that reupload something. They only differ in what they look for.
local ApiDump = require("../ApiDump")
local getFilterOptions = require("../GetFilterOptions")
local PlaceList = require("../PlaceList")
local reuploadIds = require("../ReuploadIds")
local UiLibrary = require("../../UiLibrary")

local Selection = game:GetService("Selection")

local GROUP = "Reupload"
local VALUE_CLASSES = { "StringValue", "NumberValue", "IntValue", "LuaSourceContainer" }
local MESH_CLASSES = { MeshParts = "MeshPart", SpecialMeshes = "SpecialMesh", CharacterMeshes = "CharacterMesh" }

type AssetType = "Animation" | "Sound" | "Mesh" | "GamePass" | "DevProduct"

return function(ui: UiLibrary.Ui, plugin: Plugin)
	-- classesInGame is asked on every click because it can depend on the page's toggles.
	local function addButtons(tab: any, assetType: AssetType, classesInGame: () -> { string }, selectable: { string }, prepare: (() -> boolean)?)
		tab:Buttons({
			{
				text = "Reupload all",
				onClick = function()
					if prepare and not prepare() then
						return
					end
					local filter = getFilterOptions(plugin, game:GetDescendants())
					for _, className in classesInGame() do
						table.insert(filter.WhitelistedInstances, className)
					end
					reuploadIds(plugin, ui, filter, assetType, PlaceList.get())
				end,
			},
			{
				text = "Reupload selection",
				onClick = function()
					local selected = Selection:Get()
					if #selected == 0 then
						ui:Notify("error", "Select something in the Explorer first.")
						return
					end
					if prepare and not prepare() then
						return
					end
					local classes = table.clone(VALUE_CLASSES)
					table.move(selectable, 1, #selectable, #classes + 1, classes)
					reuploadIds(plugin, ui, { WhitelistedInstances = classes, Instances = selected }, assetType, PlaceList.get())
				end,
			},
		})
		tab:Note("Only the selected objects count, not the ones inside them.")
	end

	local function always(...: string): () -> { string }
		local classes = { ... }
		return function()
			return classes
		end
	end

	local animation = ui:CreateTab(GROUP, "Animations", "Uploads the game's animations to the account or group that owns it and replaces the IDs.")
	animation:Heading("Convert the rig")
	local saved = plugin:GetSetting("AnimationConvert")
	animation:Choice({
		{ id = "", text = "Don't convert" },
		{ id = "r15_to_r6", text = "R15 to R6" },
		{ id = "r6_to_r15", text = "R6 to R15" },
	}, if saved == "r15_to_r6" or saved == "r6_to_r15" then saved else "", function(mode)
		plugin:SetSetting("AnimationConvert", mode)
	end)
	animation:Note("The conversion runs here in Studio. Keep it open until it finishes.")
	addButtons(animation, "Animation", always("Animation"), { "Animation" })

	local sound = ui:CreateTab(GROUP, "Sounds", "Uploads the sounds this game has no permission to play and replaces the IDs.")
	addButtons(sound, "Sound", always("Sound"), { "Sound" })

	local mesh = ui:CreateTab(GROUP, "Meshes", "Uploads the game's meshes to the account or group that owns it and replaces the IDs.")
	mesh:Heading("What to look for")
	for _, option in {
		{ setting = "MeshParts", text = "MeshParts" },
		{ setting = "SpecialMeshes", text = "SpecialMeshes" },
		{ setting = "CharacterMeshes", text = "CharacterMeshes" },
	} do
		mesh:Toggle(option.text, plugin:GetSetting(option.setting) == true, function(state)
			plugin:SetSetting(option.setting, state)
		end)
	end
	addButtons(mesh, "Mesh", function()
		local classes = {}
		for setting, className in MESH_CLASSES do
			if plugin:GetSetting(setting) then
				table.insert(classes, className)
			end
		end
		return classes
	end, { "MeshPart", "SpecialMesh", "CharacterMesh" }, function(): boolean
		-- MeshParts are rebuilt with the new mesh, which needs the list of properties to copy.
		if not ApiDump.isCached() then
			ui:Notify("info", "Downloading the Roblox property list.")
		end
		if ApiDump.get() then
			return true
		end
		ui:Notify("error", "Couldn't download the Roblox property list, which is needed to replace meshes. Try again.")
		return false
	end)

	local passText = "Copies the name, description, price and icon to this game. Looks for IDs in the places turned on in Filters."
	addButtons(ui:CreateTab(GROUP, "Game passes", passText), "GamePass", always(), {})
	addButtons(ui:CreateTab(GROUP, "Products", passText), "DevProduct", always(), {})
end
