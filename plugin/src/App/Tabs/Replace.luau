--!strict
local ApiDump = require("../ApiDump")
local AssetIdFilter = require("../AssetIdFilter")
local getFilterOptions = require("../GetFilterOptions")
local UiLibrary = require("../../UiLibrary")

local HttpService = game:GetService("HttpService")
local StudioService = game:GetService("StudioService")

-- Returns why the file can't be used, or nil when it is fine.
local function findProblem(pairsToReplace: any): string?
	if type(pairsToReplace) ~= "table" or #pairsToReplace == 0 then
		return "The file has no ID pairs."
	end
	for index, pair in pairsToReplace do
		if type(pair) ~= "table" or type(pair.oldId) ~= "number" or type(pair.newId) ~= "number" then
			return `Item {index} in the file needs a numeric oldId and newId.`
		end
	end
	return nil
end

return function(ui: UiLibrary.Ui, plugin: Plugin)
	local tab = ui:CreateTab("Tools", "Replace IDs", "Applies the IDs of an Output_….json file to this game, without uploading anything.")

	tab:Buttons({
		{
			text = "Choose a JSON file",
			onClick = function()
				local file = StudioService:PromptImportFile({ "json" } :: any) :: File?
				if not file then
					return
				end

				local parsed, pairsToReplace = pcall(HttpService.JSONDecode, HttpService, file:GetBinaryContents())
				if not parsed then
					ui:Notify("error", "This file isn't valid JSON.")
					return
				end
				local problem = findProblem(pairsToReplace)
				if problem then
					ui:Notify("error", problem)
					return
				end

				ui:SetStatus("Replacing IDs")
				local filter = getFilterOptions(plugin, game:GetDescendants())
				local classes = { "Animation", "Sound" }
				local canReplaceMeshes = ApiDump.get() ~= nil
				if canReplaceMeshes then
					table.move({ "MeshPart", "CharacterMesh", "SpecialMesh" }, 1, 3, 3, classes)
				end
				table.move(classes, 1, #classes, #filter.WhitelistedInstances + 1, filter.WhitelistedInstances)

				AssetIdFilter.replaceIds(AssetIdFilter.filterInstances(filter), pairsToReplace :: any)
				ui:SetStatus(nil)
				if canReplaceMeshes then
					ui:Notify("success", "IDs replaced.")
				else
					ui:Notify("error", "IDs replaced, except for meshes: couldn't download the Roblox property list.")
				end
			end,
		},
	})
	tab:Note("To get this file, turn on Save a JSON in Settings before a reupload.")
end
