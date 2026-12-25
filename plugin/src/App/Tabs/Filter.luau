--!strict
local PlaceList = require("../PlaceList")
local UiLibrary = require("../../UiLibrary")

local MarketplaceService = game:GetService("MarketplaceService")

local PLACE_ASSET_TYPE = 9

return function(ui: UiLibrary.Ui, plugin: Plugin)
	local tab = ui:CreateTab("Ferramentas", "Filtros", "Define onde procurar IDs, além dos próprios objetos de animação, som e mesh.")

	tab:Heading("Procurar IDs em")
	for _, option in {
		{ setting = "Scripts", text = "Scripts" },
		{ setting = "StrVals", text = "StringValues" },
		{ setting = "NumVals", text = "IntValues e NumberValues" },
	} do
		tab:Toggle(option.text, plugin:GetSetting(option.setting) == true, function(state)
			plugin:SetSetting(option.setting, state)
		end)
	end

	tab:Heading("Lugares de origem")
	tab:Note("Alguns assets só baixam a partir do jogo original. Jogos públicos do criador são achados sozinhos. Se um asset falhar, adicione aqui o ID do lugar dele.")

	local list: any
	tab:Adder("ID do lugar", "Adicionar", function(text)
		local id = tonumber((string.gsub(text, "%D", "")))
		if not id then
			ui:Notify("error", "Digite o ID do lugar, só com números.")
			return false
		end
		if PlaceList.has(id) then
			ui:Notify("info", "Esse lugar já está na lista.")
			return true
		end

		local found, info = pcall(MarketplaceService.GetProductInfo, MarketplaceService, id)
		if not found then
			ui:Notify("error", "Não deu para consultar esse ID no Roblox. Confira o número e tente de novo.")
			return false
		end
		if (info :: any).AssetTypeId ~= PLACE_ASSET_TYPE then
			ui:Notify("error", "Esse ID não é de um lugar.")
			return false
		end

		PlaceList.add(id)
		list:Add(`{(info :: any).Name} ({id})`, function()
			PlaceList.remove(id)
		end)
		return true
	end)
	list = tab:List("Nenhum lugar adicionado.")
end
