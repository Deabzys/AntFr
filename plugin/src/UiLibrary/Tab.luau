--!strict
-- One page of the window and every control that can go in it.
local Tab = {}
Tab.__index = Tab

local Theme = require("./Theme")
local make = require("./Make")

local ROW_HEIGHT = 32

export type Tab = typeof(setmetatable({} :: { page: ScrollingFrame, _order: number }, Tab))
export type Input = { box: TextBox, SetText: (self: Input, text: string) -> () }
export type List = {
	Add: (self: List, text: string, onRemove: () -> ()) -> (),
}

local TEXT = { TextColor3 = "TextColor", FontFace = "Font", TextSize = "TextSize" }
local BOLD = { TextColor3 = "TextColor", FontFace = "BoldFont", TextSize = "TextSize" }
local SMALL = { TextColor3 = "DimmedTextColor", FontFace = "Font", TextSize = "SmallSize" }

local function label(parent: Instance, text: string, theme: { [string]: string }, order: number): TextLabel
	return make("TextLabel", {
		Text = text,
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		LayoutOrder = order,
		Size = UDim2.fromScale(1, 0),
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		theme = theme,
		Parent = parent,
	})
end

local function buttonTheme(primary: boolean): { [string]: string }
	return if primary
		then { BackgroundColor3 = "ToggleBackgroundColor", TextColor3 = "AccentTextColor", FontFace = "BoldFont", TextSize = "TextSize" }
		else { BackgroundColor3 = "UnselectedColor", TextColor3 = "TextColor", FontFace = "Font", TextSize = "TextSize" }
end

local function button(parent: Instance, text: string, primary: boolean, order: number, onClick: () -> ()): TextButton
	local instance = make("TextButton", {
		Text = text,
		LayoutOrder = order,
		Size = UDim2.new(1, 0, 0, ROW_HEIGHT),
		TextTruncate = Enum.TextTruncate.AtEnd,
		corner = 5,
		stroke = if primary then "ToggleBackgroundColor" else "BorderColor",
		theme = buttonTheme(primary),
		Parent = parent,
	})
	instance.MouseEnter:Connect(function()
		instance.BackgroundTransparency = 0.15
	end)
	instance.MouseLeave:Connect(function()
		instance.BackgroundTransparency = 0
	end)
	instance.Activated:Connect(onClick)
	return instance
end

function Tab.new(parent: Instance, title: string, description: string): Tab
	local page = make("ScrollingFrame", {
		Name = title,
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		CanvasSize = UDim2.new(),
		ScrollBarThickness = 6,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		Size = UDim2.fromScale(1, 1),
		Visible = false,
		padding = { 16, 18, 16, 18 },
		theme = { ScrollBarImageColor3 = "DimmedTextColor" },
		Parent = parent,
	})
	make("UIListLayout", { Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder, Parent = page })

	local self = setmetatable({ page = page, _order = 2 }, Tab)
	label(page, title, { TextColor3 = "TextColor", FontFace = "BoldFont", TextSize = "TitleSize" }, 1)
	label(page, description, SMALL, 2)
	return self
end

function Tab._next(self: Tab): number
	self._order += 1
	return self._order
end

function Tab.Heading(self: Tab, text: string)
	local heading = label(self.page, text, BOLD, self:_next())
	make("UIPadding", { PaddingTop = UDim.new(0, 8), Parent = heading })
end

function Tab.Note(self: Tab, text: string)
	label(self.page, text, SMALL, self:_next())
end

-- Buttons side by side. The first one is the main action.
function Tab.Buttons(self: Tab, buttons: { { text: string, onClick: () -> () } }, plain: boolean?)
	local row = make("Frame", {
		BackgroundTransparency = 1,
		LayoutOrder = self:_next(),
		Size = UDim2.new(1, 0, 0, ROW_HEIGHT),
		Parent = self.page,
	})
	make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		HorizontalFlex = Enum.UIFlexAlignment.Fill,
		Padding = UDim.new(0, 10),
		SortOrder = Enum.SortOrder.LayoutOrder,
		Parent = row,
	})
	for index, info in buttons do
		local instance = button(row, info.text, index == 1 and not plain, index, info.onClick)
		instance.Size = UDim2.new(1 / #buttons, -10, 1, 0)
	end
end

function Tab.Toggle(self: Tab, text: string, state: boolean, onChange: (state: boolean) -> ())
	local row = make("TextButton", {
		Text = "",
		BackgroundTransparency = 1,
		LayoutOrder = self:_next(),
		Size = UDim2.new(1, 0, 0, 26),
		Parent = self.page,
	})
	make("TextLabel", {
		Text = text,
		BackgroundTransparency = 1,
		Size = UDim2.new(1, -48, 1, 0),
		TextTruncate = Enum.TextTruncate.AtEnd,
		TextXAlignment = Enum.TextXAlignment.Left,
		theme = TEXT,
		Parent = row,
	})
	local track = make("Frame", {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -1, 0.5, 0),
		Size = UDim2.fromOffset(36, 20),
		corner = 10,
		stroke = "BorderColor",
		Parent = row,
	})
	local knob = make("Frame", {
		AnchorPoint = Vector2.new(0, 0.5),
		Size = UDim2.fromOffset(14, 14),
		corner = 7,
		Parent = track,
	})

	local function draw()
		Theme.bind(track, { BackgroundColor3 = if state then "ToggleBackgroundColor" else "UnselectedColor" })
		Theme.bind(knob, { BackgroundColor3 = if state then "AccentTextColor" else "DimmedTextColor" })
		knob.Position = if state then UDim2.new(1, -17, 0.5, 0) else UDim2.new(0, 3, 0.5, 0)
	end
	draw()

	row.Activated:Connect(function()
		state = not state
		draw()
		onChange(state)
	end)
end

-- One option out of a few, all visible at once.
function Tab.Choice(self: Tab, options: { { id: string, text: string } }, selected: string, onChange: (id: string) -> ())
	local bar = make("Frame", {
		LayoutOrder = self:_next(),
		Size = UDim2.new(1, 0, 0, ROW_HEIGHT),
		corner = 5,
		stroke = "BorderColor",
		padding = { 3, 3, 3, 3 },
		theme = { BackgroundColor3 = "UnselectedColor" },
		Parent = self.page,
	})

	local segments: { [string]: TextButton } = {}
	local function draw()
		for id, segment in segments do
			local on = id == selected
			segment.BackgroundTransparency = if on then 0 else 1
			Theme.bind(segment, {
				BackgroundColor3 = "SelectedColor",
				TextColor3 = if on then "TextColor" else "DimmedTextColor",
				FontFace = if on then "BoldFont" else "Font",
				TextSize = "TextSize",
			})
		end
	end

	for index, option in options do
		local segment = make("TextButton", {
			Text = option.text,
			Position = UDim2.fromScale((index - 1) / #options, 0),
			Size = UDim2.fromScale(1 / #options, 1),
			TextTruncate = Enum.TextTruncate.AtEnd,
			corner = 4,
			Parent = bar,
		})
		segments[option.id] = segment
		segment.Activated:Connect(function()
			if selected == option.id then
				return
			end
			selected = option.id
			draw()
			onChange(selected)
		end)
	end
	draw()
end

local function textBox(parent: Instance, text: string, placeholder: string, size: UDim2): TextBox
	return make("TextBox", {
		Text = text,
		PlaceholderText = placeholder,
		ClearTextOnFocus = false,
		ClipsDescendants = true,
		Size = size,
		TextXAlignment = Enum.TextXAlignment.Left,
		corner = 5,
		stroke = "BorderColor",
		padding = { 0, 10, 0, 10 },
		theme = {
			BackgroundColor3 = "UnselectedColor",
			TextColor3 = "TextColor",
			PlaceholderColor3 = "DimmedTextColor",
			FontFace = "Font",
			TextSize = "TextSize",
		},
		Parent = parent,
	})
end

-- A labelled field that saves when you press Enter or click elsewhere.
function Tab.Input(self: Tab, name: string, text: string, placeholder: string, onCommit: (text: string) -> ()): Input
	local row = make("Frame", {
		BackgroundTransparency = 1,
		LayoutOrder = self:_next(),
		Size = UDim2.new(1, 0, 0, ROW_HEIGHT),
		Parent = self.page,
	})
	make("TextLabel", {
		Text = name,
		BackgroundTransparency = 1,
		Size = UDim2.new(0, 90, 1, 0),
		TextXAlignment = Enum.TextXAlignment.Left,
		theme = TEXT,
		Parent = row,
	})
	local box = textBox(row, text, placeholder, UDim2.new(1, -90, 1, 0))
	box.Position = UDim2.fromOffset(90, 0)

	local input = { box = box }
	local committed = text
	function input.SetText(_, newText: string)
		committed = newText
		box.Text = newText
	end
	box.FocusLost:Connect(function()
		if box.Text ~= committed then
			committed = box.Text
			onCommit(box.Text)
		end
	end)
	return input :: any
end

-- A field plus an "add" button. onAdd returns true when the text was accepted.
function Tab.Adder(self: Tab, placeholder: string, buttonText: string, onAdd: (text: string) -> boolean)
	local row = make("Frame", {
		BackgroundTransparency = 1,
		LayoutOrder = self:_next(),
		Size = UDim2.new(1, 0, 0, ROW_HEIGHT),
		Parent = self.page,
	})
	local box = textBox(row, "", placeholder, UDim2.new(1, -110, 1, 0))

	local working = false
	local function submit()
		if working or box.Text == "" then
			return
		end
		working = true
		local ok, accepted = pcall(onAdd, box.Text)
		working = false
		if ok and accepted then
			box.Text = ""
		elseif not ok then
			warn("AntFr:", accepted)
		end
	end

	local add = button(row, buttonText, false, 0, submit)
	add.Position = UDim2.new(1, -100, 0, 0)
	add.Size = UDim2.new(0, 100, 1, 0)
	box.FocusLost:Connect(function(enterPressed)
		if enterPressed then
			submit()
		end
	end)
end

function Tab.List(self: Tab, emptyText: string): List
	local frame = make("Frame", {
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		LayoutOrder = self:_next(),
		Size = UDim2.fromScale(1, 0),
		Parent = self.page,
	})
	make("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder, Parent = frame })
	local empty = label(frame, emptyText, SMALL, 0)

	local count = 0
	local list = {}
	function list.Add(_, text: string, onRemove: () -> ())
		count += 1
		empty.Visible = false
		local row = make("Frame", {
			LayoutOrder = count,
			Size = UDim2.new(1, 0, 0, 28),
			corner = 5,
			theme = { BackgroundColor3 = "UnselectedColor" },
			Parent = frame,
		})
		make("TextLabel", {
			Text = text,
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(10, 0),
			Size = UDim2.new(1, -90, 1, 0),
			TextTruncate = Enum.TextTruncate.AtEnd,
			TextXAlignment = Enum.TextXAlignment.Left,
			theme = TEXT,
			Parent = row,
		})
		local remove = make("TextButton", {
			Text = "Remove",
			BackgroundTransparency = 1,
			Position = UDim2.new(1, -76, 0, 0),
			Size = UDim2.new(0, 70, 1, 0),
			theme = SMALL,
			Parent = row,
		})
		remove.Activated:Connect(function()
			row:Destroy()
			onRemove()
			empty.Visible = #frame:GetChildren() <= 2 -- layout and the empty text
		end)
	end
	return list :: any
end

-- A theme option: its colors, its name and whether it is the one in use.
function Tab.Swatch(self: Tab, name: string, colors: { Color3 }, onClick: () -> ()): (selected: boolean) -> ()
	local row = make("TextButton", {
		Text = "",
		LayoutOrder = self:_next(),
		Size = UDim2.new(1, 0, 0, ROW_HEIGHT),
		corner = 5,
		theme = { BackgroundColor3 = "UnselectedColor" },
		Parent = self.page,
	})
	local stroke = make("UIStroke", {
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		theme = { Color = "BorderColor" },
		Parent = row,
	})
	for index, color in colors do
		make("Frame", {
			BackgroundColor3 = color,
			Position = UDim2.new(0, 10 + (index - 1) * 16, 0.5, -8),
			Size = UDim2.fromOffset(16, 16),
			Parent = row,
		})
	end
	local offset = if #colors > 0 then 20 + #colors * 16 else 10
	make("TextLabel", {
		Text = name,
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(offset, 0),
		Size = UDim2.new(1, -offset - 70, 1, 0),
		TextTruncate = Enum.TextTruncate.AtEnd,
		TextXAlignment = Enum.TextXAlignment.Left,
		theme = TEXT,
		Parent = row,
	})
	local using = make("TextLabel", {
		Text = "In use",
		BackgroundTransparency = 1,
		Position = UDim2.new(1, -70, 0, 0),
		Size = UDim2.new(0, 60, 1, 0),
		TextXAlignment = Enum.TextXAlignment.Right,
		theme = SMALL,
		Parent = row,
	})
	row.Activated:Connect(onClick)

	return function(selected: boolean)
		using.Visible = selected
		Theme.bind(stroke, { Color = if selected then "ToggleBackgroundColor" else "BorderColor" })
	end
end

return Tab
