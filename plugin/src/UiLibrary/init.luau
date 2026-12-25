--!strict
-- The plugin window: a header with the current state, a menu on the left and the open page
-- on the right. Everything is built from code and uses no uploaded images.
local UiLibrary = {}
UiLibrary.__index = UiLibrary

local Logo = require("./UiLibrary/Logo")
local Tab = require("./UiLibrary/Tab")
local Theme = require("./UiLibrary/Theme")
local make = require("./UiLibrary/Make")

local MENU_WIDTH = 132
local HEADER_HEIGHT = 44
local MAX_TOASTS = 3
local READY = "Ready"

export type ToastKind = "info" | "success" | "error"
type MenuItem = { tab: Tab.Tab, button: TextButton, marker: Frame }

export type Ui = typeof(setmetatable({} :: {
	instance: Frame,
	theme: typeof(Theme),
	_menu: ScrollingFrame,
	_pages: Frame,
	_toasts: Frame,
	_toastCount: number,
	_status: TextLabel,
	_count: TextLabel,
	_bar: Frame,
	_fill: Frame,
	_items: { MenuItem },
	_group: string,
	_order: number,
	_studioThemeChanged: RBXScriptConnection,
}, UiLibrary))

local function select(self: Ui, chosen: MenuItem)
	for _, item in self._items do
		local on = item == chosen
		item.tab.page.Visible = on
		item.marker.Visible = on
		item.button.BackgroundTransparency = if on then 0 else 1
		Theme.bind(item.button, {
			BackgroundColor3 = "SelectedColor",
			TextColor3 = if on then "MenuTextColor" else "MenuDimmedTextColor",
			FontFace = if on then "BoldFont" else "Font",
			TextSize = "TextSize",
		})
	end
end

function UiLibrary.CreateTab(self: Ui, group: string, name: string, description: string): Tab.Tab
	if group ~= self._group then
		self._order += 1
		make("TextLabel", {
			Text = group,
			BackgroundTransparency = 1,
			LayoutOrder = self._order,
			Size = UDim2.new(1, 0, 0, if self._group == "" then 22 else 32),
			TextXAlignment = Enum.TextXAlignment.Left,
			TextYAlignment = Enum.TextYAlignment.Bottom,
			padding = { 0, 0, 4, 12 },
			theme = { TextColor3 = "MenuDimmedTextColor", FontFace = "Font", TextSize = "SmallSize" },
			Parent = self._menu,
		})
		self._group = group
	end

	self._order += 1
	local button = make("TextButton", {
		Text = name,
		LayoutOrder = self._order,
		Size = UDim2.new(1, 0, 0, 26),
		TextXAlignment = Enum.TextXAlignment.Left,
		padding = { 0, 0, 0, 12 },
		Parent = self._menu,
	})
	local marker = make("Frame", {
		Position = UDim2.fromOffset(-12, 0),
		Size = UDim2.new(0, 3, 1, 0),
		theme = { BackgroundColor3 = "MenuMarkerColor" },
		Parent = button,
	})

	local item: MenuItem = { tab = Tab.new(self._pages, name, description), button = button, marker = marker }
	table.insert(self._items, item)
	button.Activated:Connect(function()
		select(self, item)
	end)
	select(self, self._items[1])
	return item.tab
end

-- Shows a message for a few seconds. Clicking it dismisses it.
function UiLibrary.Notify(self: Ui, kind: ToastKind, message: string)
	local toasts = {}
	for _, child in self._toasts:GetChildren() do
		if child:IsA("TextButton") then
			table.insert(toasts, child)
		end
	end
	table.sort(toasts, function(a, b)
		return a.LayoutOrder < b.LayoutOrder
	end)
	for index = 1, #toasts - MAX_TOASTS + 1 do
		toasts[index]:Destroy()
	end

	self._toastCount += 1
	local toast = make("TextButton", {
		Text = message,
		AutomaticSize = Enum.AutomaticSize.Y,
		LayoutOrder = self._toastCount,
		Size = UDim2.fromScale(1, 0),
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		corner = 5,
		stroke = if kind == "error" then "ErrorColor" else "BorderColor",
		padding = { 9, 12, 9, 12 },
		theme = { BackgroundColor3 = "BackgroundColor", TextColor3 = "TextColor", FontFace = "Font", TextSize = "TextSize" },
		Parent = self._toasts,
	})
	toast.Activated:Connect(function()
		toast:Destroy()
	end)
	task.delay(if kind == "error" then 12 else 6, function()
		toast:Destroy()
	end)
end

function UiLibrary.SetStatus(self: Ui, status: string?)
	self._status.Text = status or READY
	if not status then
		self._count.Text = ""
		self._count.Visible = false
		self._bar.Visible = false
	end
end

function UiLibrary.SetProgress(self: Ui, done: number, total: number)
	if total <= 0 then
		return
	end
	local ratio = math.clamp(done / total, 0, 1)
	self._bar.Visible = true
	self._count.Visible = true
	self._fill.Size = UDim2.fromScale(ratio, 1)
	self._count.Text = `{math.min(done, total)} of {total} ({math.floor(ratio * 100)}%)`
end

function UiLibrary.Destroy(self: Ui)
	self._studioThemeChanged:Disconnect()
	self.instance:Destroy()
end

function UiLibrary.new(parent: Instance, plugin: Plugin): Ui
	Theme.init(plugin)

	local root = make("Frame", {
		Name = "AntFr",
		Size = UDim2.fromScale(1, 1),
		theme = { BackgroundColor3 = "ForegroundColor" },
	})
	local header = make("Frame", {
		Size = UDim2.new(1, 0, 0, HEADER_HEIGHT),
		theme = { BackgroundColor3 = "HeaderColor" },
		Parent = root,
	})
	local logo = Logo.paint()
	if logo then
		make("ImageLabel", {
			BackgroundTransparency = 1,
			ImageContent = logo,
			Position = UDim2.fromOffset(8, 4),
			Size = UDim2.fromOffset(36, 36), -- half of the size in LogoPixels
			Parent = header,
		})
	end
	make("TextLabel", {
		Text = "AntFr",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(if logo then 50 else 12, 0),
		Size = UDim2.new(0, MENU_WIDTH - 50, 1, 0),
		TextXAlignment = Enum.TextXAlignment.Left,
		theme = { TextColor3 = "HeaderTextColor", FontFace = "BoldFont", TextSize = "TitleSize" },
		Parent = header,
	})
	local state = make("Frame", {
		BackgroundTransparency = 1,
		ClipsDescendants = true,
		Position = UDim2.fromOffset(MENU_WIDTH, 0),
		Size = UDim2.new(1, -MENU_WIDTH - 18, 1, 0),
		Parent = header,
	})
	make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		HorizontalAlignment = Enum.HorizontalAlignment.Right,
		Padding = UDim.new(0, 12),
		SortOrder = Enum.SortOrder.LayoutOrder,
		Parent = state,
	})
	local function stateLabel(text: string, font: string, order: number): TextLabel
		return make("TextLabel", {
			Text = text,
			AutomaticSize = Enum.AutomaticSize.X,
			BackgroundTransparency = 1,
			LayoutOrder = order,
			Size = UDim2.fromScale(0, 1),
			theme = { TextColor3 = "HeaderTextColor", FontFace = font, TextSize = "SmallSize" },
			Parent = state,
		})
	end
	local status = stateLabel(READY, "Font", 1)
	local count = stateLabel("", "BoldFont", 2)
	count.Visible = false
	local bar = make("Frame", {
		BackgroundTransparency = 0.7,
		Position = UDim2.new(0, 0, 1, -3),
		Size = UDim2.new(1, 0, 0, 3),
		Visible = false,
		theme = { BackgroundColor3 = "HeaderTextColor" },
		Parent = header,
	})
	local fill = make("Frame", {
		Size = UDim2.fromScale(0, 1),
		theme = { BackgroundColor3 = "HeaderTextColor" },
		Parent = bar,
	})

	local menu = make("ScrollingFrame", {
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		CanvasSize = UDim2.new(),
		Position = UDim2.fromOffset(0, HEADER_HEIGHT),
		ScrollBarThickness = 0,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		Size = UDim2.new(0, MENU_WIDTH, 1, -HEADER_HEIGHT),
		padding = { 8, 0, 10, 0 },
		theme = { BackgroundColor3 = "MenuColor" },
		Parent = root,
	})
	make("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Parent = menu })
	local pages = make("Frame", {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(MENU_WIDTH, HEADER_HEIGHT),
		Size = UDim2.new(1, -MENU_WIDTH, 1, -HEADER_HEIGHT),
		Parent = root,
	})

	local toasts = make("Frame", {
		AnchorPoint = Vector2.new(1, 1),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		Position = UDim2.new(1, -12, 1, -12),
		Size = UDim2.fromOffset(280, 0),
		ZIndex = 10,
		Parent = root,
	})
	make("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, Parent = toasts })

	local self = setmetatable({
		instance = root,
		theme = Theme,
		_menu = menu,
		_pages = pages,
		_toasts = toasts,
		_toastCount = 0,
		_status = status,
		_count = count,
		_bar = bar,
		_fill = fill,
		_items = {},
		_group = "",
		_order = 0,
		_studioThemeChanged = settings().Studio.ThemeChanged:Connect(function()
			Theme.refresh()
		end),
	}, UiLibrary)

	root.Parent = parent
	return self
end

return UiLibrary
