--!strict
local PlaceList = require("../PlaceList")
local UiLibrary = require("../../UiLibrary")

local MarketplaceService = game:GetService("MarketplaceService")

local PLACE_ASSET_TYPE = 9

return function(ui: UiLibrary.Ui, plugin: Plugin)
	local tab = ui:CreateTab("Tools", "Filters", "Sets where to look for IDs, besides the animation, sound and mesh objects themselves.")

	tab:Heading("Look for IDs in")
	for _, option in {
		{ setting = "Scripts", text = "Scripts" },
		{ setting = "StrVals", text = "StringValues" },
		{ setting = "NumVals", text = "IntValues and NumberValues" },
	} do
		tab:Toggle(option.text, plugin:GetSetting(option.setting) == true, function(state)
			plugin:SetSetting(option.setting, state)
		end)
	end

	tab:Heading("Source places")
	tab:Note("Some assets only download from their original game. The creator's public games are found automatically. If an asset fails, add the ID of its place here.")

	local list: any
	tab:Adder("Place ID", "Add", function(text)
		local id = tonumber((string.gsub(text, "%D", "")))
		if not id then
			ui:Notify("error", "Type the place ID, numbers only.")
			return false
		end
		if PlaceList.has(id) then
			ui:Notify("info", "This place is already on the list.")
			return true
		end

		local found, info = pcall(MarketplaceService.GetProductInfo, MarketplaceService, id)
		if not found then
			ui:Notify("error", "Couldn't look up this ID on Roblox. Check the number and try again.")
			return false
		end
		if (info :: any).AssetTypeId ~= PLACE_ASSET_TYPE then
			ui:Notify("error", "This ID isn't a place.")
			return false
		end

		PlaceList.add(id)
		list:Add(`{(info :: any).Name} ({id})`, function()
			PlaceList.remove(id)
		end)
		return true
	end)
	list = tab:List("No places added.")
end
