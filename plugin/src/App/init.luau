--!strict
local App = {}

local UiLibrary = require("./UiLibrary")

-- Menu order.
local TABS = { "Assets", "Replace", "Filter", "Themes", "Settings" }

function App.init(ui: UiLibrary.Ui, plugin: Plugin)
	for _, name in TABS do
		require(script.Tabs[name])(ui, plugin)
	end
end

return App
