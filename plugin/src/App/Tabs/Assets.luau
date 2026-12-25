--!strict
-- The pages that reupload something. They only differ in what they look for.
local ApiDump = require("../ApiDump")
local getFilterOptions = require("../GetFilterOptions")
local PlaceList = require("../PlaceList")
local reuploadIds = require("../ReuploadIds")
local UiLibrary = require("../../UiLibrary")

local Selection = game:GetService("Selection")

local GROUP = "Reupar"
local VALUE_CLASSES = { "StringValue", "NumberValue", "IntValue", "LuaSourceContainer" }
local MESH_CLASSES = { MeshParts = "MeshPart", SpecialMeshes = "SpecialMesh", CharacterMeshes = "CharacterMesh" }

type AssetType = "Animation" | "Sound" | "Mesh" | "GamePass" | "DevProduct"

return function(ui: UiLibrary.Ui, plugin: Plugin)
	-- classesInGame is asked on every click because it can depend on the page's toggles.
	local function addButtons(tab: any, assetType: AssetType, classesInGame: () -> { string }, selectable: { string }, prepare: (() -> boolean)?)
		tab:Buttons({
			{
				text = "Reupar tudo",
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
				text = "Reupar seleção",
				onClick = function()
					local selected = Selection:Get()
					if #selected == 0 then
						ui:Notify("error", "Selecione algo no Explorer primeiro.")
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
		tab:Note("A seleção considera só os objetos selecionados, sem os que estão dentro deles.")
	end

	local function always(...: string): () -> { string }
		local classes = { ... }
		return function()
			return classes
		end
	end

	local animation = ui:CreateTab(GROUP, "Animações", "Envia as animações do jogo para a conta ou grupo dono dele e troca os IDs.")
	animation:Heading("Converter o rig")
	local saved = plugin:GetSetting("AnimationConvert")
	animation:Choice({
		{ id = "", text = "Não converter" },
		{ id = "r15_to_r6", text = "R15 para R6" },
		{ id = "r6_to_r15", text = "R6 para R15" },
	}, if saved == "r15_to_r6" or saved == "r6_to_r15" then saved else "", function(mode)
		plugin:SetSetting("AnimationConvert", mode)
	end)
	animation:Note("A conversão roda aqui no Studio. Deixe ele aberto até terminar.")
	addButtons(animation, "Animation", always("Animation"), { "Animation" })

	local sound = ui:CreateTab(GROUP, "Sons", "Envia os sons que este jogo não tem permissão para tocar e troca os IDs.")
	addButtons(sound, "Sound", always("Sound"), { "Sound" })

	local mesh = ui:CreateTab(GROUP, "Meshes", "Envia as meshes do jogo para a conta ou grupo dono dele e troca os IDs.")
	mesh:Heading("O que procurar")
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
			ui:Notify("info", "Baixando a lista de propriedades do Roblox.")
		end
		if ApiDump.get() then
			return true
		end
		ui:Notify("error", "Não deu para baixar a lista de propriedades do Roblox, necessária para trocar meshes. Tente de novo.")
		return false
	end)

	local passText = "Copia nome, descrição, preço e ícone para este jogo. Procura os IDs nos lugares marcados em Filtros."
	addButtons(ui:CreateTab(GROUP, "Gamepasses", passText), "GamePass", always(), {})
	addButtons(ui:CreateTab(GROUP, "Produtos", passText), "DevProduct", always(), {})
end
