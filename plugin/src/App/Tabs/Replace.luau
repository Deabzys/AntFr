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
		return "O arquivo não tem nenhum par de IDs."
	end
	for index, pair in pairsToReplace do
		if type(pair) ~= "table" or type(pair.oldId) ~= "number" or type(pair.newId) ~= "number" then
			return `O item {index} do arquivo precisa ter oldId e newId numéricos.`
		end
	end
	return nil
end

return function(ui: UiLibrary.Ui, plugin: Plugin)
	local tab = ui:CreateTab("Ferramentas", "Trocar IDs", "Aplica neste jogo os IDs de um arquivo Output_….json, sem enviar nada.")

	tab:Buttons({
		{
			text = "Escolher arquivo JSON",
			onClick = function()
				local file = StudioService:PromptImportFile({ "json" } :: any) :: File?
				if not file then
					return
				end

				local parsed, pairsToReplace = pcall(HttpService.JSONDecode, HttpService, file:GetBinaryContents())
				if not parsed then
					ui:Notify("error", "Este arquivo não é um JSON válido.")
					return
				end
				local problem = findProblem(pairsToReplace)
				if problem then
					ui:Notify("error", problem)
					return
				end

				ui:SetStatus("Trocando IDs")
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
					ui:Notify("success", "IDs trocados.")
				else
					ui:Notify("error", "IDs trocados, menos os de meshes: não deu para baixar a lista de propriedades do Roblox.")
				end
			end,
		},
	})
	tab:Note("Para gerar esse arquivo, ligue Salvar JSON em Ajustes antes de um reupload.")
end
