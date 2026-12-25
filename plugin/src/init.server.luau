--!strict
local UiLibrary = require("./Plugin/UiLibrary")
local App = require("./Plugin/App")
local Logo = require("./Plugin/UiLibrary/Logo")

local RunService = game:GetService("RunService")

if not RunService:IsEdit() then
	return
end

local DEFAULT_SETTINGS = {
	Port = 38073,
	Host = "localhost",
	Token = "",
	MeshParts = true,
	SpecialMeshes = true,
	CharacterMeshes = true,
}
for name, value in DEFAULT_SETTINGS :: { [string]: any } do
	if plugin:GetSetting(name) == nil then
		plugin:SetSetting(name, value)
	end
end

local toolbar = plugin:CreateToolbar("AntFr")
local widget = plugin:CreateDockWidgetPluginGui(
	"AntFr",
	DockWidgetPluginGuiInfo.new(Enum.InitialDockState.Float, false, false, 640, 460, 440, 280)
)
widget.Title = "AntFr"
widget.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

local openButton = toolbar:CreateButton("AntFr", "Abrir ou fechar o AntFr", Logo.ASSET, "AntFr")
openButton.ClickableWhenViewportHidden = true
openButton.Click:Connect(function()
	widget.Enabled = not widget.Enabled
end)
widget:GetPropertyChangedSignal("Enabled"):Connect(function()
	openButton:SetActive(widget.Enabled)
end)
openButton:SetActive(widget.Enabled)

local ui = UiLibrary.new(widget, plugin)
App.init(ui, plugin)

plugin.Unloading:Once(function()
	ui:Destroy()
end)
