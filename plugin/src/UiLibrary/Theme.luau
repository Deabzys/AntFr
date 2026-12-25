--!strict
-- Colors and fonts. Instances are bound to theme keys, so switching the theme
-- (or Studio's own light/dark setting) repaints everything in one place.
local Theme = {}

local DEFAULTS: RawTheme = {
	Font = "BuilderSans",
	TextSize = 15,
	TextColor = { Enum.StudioStyleGuideColor.MainText.Name },
	DimmedTextColor = { Enum.StudioStyleGuideColor.DimmedText.Name },
	BorderColor = { Enum.StudioStyleGuideColor.Border.Name },
	BackgroundColor = { Enum.StudioStyleGuideColor.Light.Name },
	ForegroundColor = { Enum.StudioStyleGuideColor.MainBackground.Name },
	UnselectedColor = { Enum.StudioStyleGuideColor.Button.Name },
	SelectedColor = { Enum.StudioStyleGuideColor.Button.Name, Enum.StudioStyleGuideModifier.Pressed.Name },
	ToggleBackgroundColor = { Enum.StudioStyleGuideColor.DialogMainButton.Name },
	ErrorColor = { Enum.StudioStyleGuideColor.ErrorText.Name },
}

-- The menu and the header can have their own colors. A theme without them uses these,
-- which are filled in from top to bottom.
local OPTIONAL_COLORS = {
	{ key = "MenuColor", fallback = "BackgroundColor" },
	{ key = "MenuTextColor", fallback = "TextColor" },
	{ key = "MenuDimmedTextColor", fallback = "DimmedTextColor" },
	{ key = "MenuMarkerColor", fallback = "ToggleBackgroundColor" },
	{ key = "HeaderColor", fallback = "MenuColor" },
	{ key = "HeaderTextColor", fallback = "MenuTextColor" },
}

export type RawTheme = { [string]: any }
export type Theme = { [string]: any }

-- Always available, and their names can't be taken by imported themes.
local BUILT_IN: { [string]: RawTheme } = {
	-- The red of the logo with the blacks and whites of the Anthill site.
	Anthill = {
		Name = "Anthill",
		BackgroundColor = { 11, 11, 13 },
		ForegroundColor = { 17, 17, 20 },
		BorderColor = { 58, 58, 68 },
		UnselectedColor = { 28, 28, 34 },
		SelectedColor = { 44, 44, 53 },
		TextColor = { 245, 245, 247 },
		DimmedTextColor = { 161, 161, 170 },
		ToggleBackgroundColor = { 202, 17, 48 },
		ErrorColor = { 255, 158, 104 },
		HeaderColor = { 202, 17, 48 },
		HeaderTextColor = { 255, 255, 255 },
	},
	["Anthill Light"] = {
		Name = "Anthill Light",
		BackgroundColor = { 244, 244, 246 },
		ForegroundColor = { 255, 255, 255 },
		BorderColor = { 210, 210, 217 },
		UnselectedColor = { 246, 246, 248 },
		SelectedColor = { 225, 225, 231 },
		TextColor = { 20, 20, 24 },
		DimmedTextColor = { 92, 92, 102 },
		ToggleBackgroundColor = { 202, 17, 48 },
		ErrorColor = { 154, 61, 0 },
		HeaderColor = { 202, 17, 48 },
		HeaderTextColor = { 255, 255, 255 },
	},
	Studio = { Name = "Studio" },
}
local DEFAULT_THEME = "Anthill"
-- Older versions wrote "Studio" to CurrentTheme even when nobody had picked it.
local SELECTED_SETTING = "SelectedTheme"

local currentTheme: Theme
local plugin: Plugin
local themes: { [string]: RawTheme } = table.clone(BUILT_IN)
local bindings: { [Instance]: { [string]: string } } = {}

local function getFont(raw: any): Font
	if type(raw) == "string" then
		return Font.fromName(raw)
	end
	assert(type(raw) == "table" and type(raw[1]) == "string", "Font is not valid")

	local weight = Enum.FontWeight:FromName(raw[2] or "Regular")
	local style = Enum.FontStyle:FromName(raw[3] or "Normal")
	assert(weight and style, "Font has a weight or style that doesn't exist")
	return Font.fromName(raw[1], weight :: any, style :: any)
end

local function getColor(key: string, value: any): Color3
	assert(type(value) == "table", `{key} must be a list`)

	if type(value[1]) == "string" then
		local color = Enum.StudioStyleGuideColor:FromName(value[1])
		local modifier = Enum.StudioStyleGuideModifier:FromName(value[2] or "Default")
		assert(color and modifier, `{key} uses a Studio color that doesn't exist`)
		return (settings().Studio.Theme :: StudioTheme):GetColor(color :: any, modifier :: any)
	end

	assert(#value == 3, `{key} needs 3 numbers`)
	for _, channel in value do
		assert(type(channel) == "number", `{key} needs 3 numbers`)
	end
	return Color3.fromRGB(value[1], value[2], value[3])
end

local function luminance(color: Color3): number
	local function channel(value: number): number
		return if value <= 0.04045 then value / 12.92 else ((value + 0.055) / 1.055) ^ 2.4
	end
	return 0.2126 * channel(color.R) + 0.7152 * channel(color.G) + 0.0722 * channel(color.B)
end

local function contrast(a: Color3, b: Color3): number
	local lighter, darker = math.max(luminance(a), luminance(b)), math.min(luminance(a), luminance(b))
	return (lighter + 0.05) / (darker + 0.05)
end

-- Studio's own dimmed text is hard to read on its panels, so it is moved towards the
-- normal text color until it reaches a readable contrast.
local function readable(dimmed: Color3, text: Color3, backgrounds: { Color3 }): Color3
	for step = 0, 10 do
		local color = dimmed:Lerp(text, step / 10)
		local enough = true
		for _, background in backgrounds do
			enough = enough and contrast(color, background) >= 4.5
		end
		if enough then
			return color
		end
	end
	return text
end

local function resolve(raw: RawTheme, id: string): Theme
	local theme: Theme = { Id = id, Name = raw.Name }

	for key, default in DEFAULTS do
		local value = if raw[key] ~= nil then raw[key] else default
		if key == "Font" then
			theme.Font = getFont(value)
		elseif key == "TextSize" then
			assert(type(value) == "number", "TextSize must be a number")
			theme.TextSize = math.clamp(value, 10, 22)
		else
			theme[key] = getColor(key, value)
		end
	end

	theme.BoldFont = Font.new(theme.Font.Family, Enum.FontWeight.Bold, theme.Font.Style)
	theme.TitleSize = theme.TextSize + 6
	theme.SmallSize = theme.TextSize - 2

	theme.DimmedTextColor = readable(theme.DimmedTextColor, theme.TextColor, {
		theme.ForegroundColor,
		theme.BackgroundColor,
		theme.UnselectedColor,
	})
	for _, color in OPTIONAL_COLORS do
		local value = raw[color.key]
		theme[color.key] = if value ~= nil then getColor(color.key, value) else theme[color.fallback]
	end
	theme.MenuDimmedTextColor = readable(theme.MenuDimmedTextColor, theme.MenuTextColor, { theme.MenuColor })

	-- text on the accent color stays readable whatever accent a theme picks
	local accent: Color3 = theme.ToggleBackgroundColor
	local brightness = accent.R * 0.299 + accent.G * 0.587 + accent.B * 0.114
	theme.AccentTextColor = if brightness > 0.6 then Color3.fromRGB(18, 22, 26) else Color3.new(1, 1, 1)
	return theme
end

local function paint(instance: Instance, map: { [string]: string })
	for property, key in map do
		(instance :: any)[property] = currentTheme[key]
	end
end

function Theme.bind(instance: Instance, map: { [string]: string })
	if not bindings[instance] then
		instance.Destroying:Once(function()
			bindings[instance] = nil
		end)
	end
	bindings[instance] = map
	paint(instance, map)
end

local function apply(id: string)
	local raw = themes[id]
	assert(raw, "the theme doesn't exist")

	currentTheme = resolve(raw, id)
	for instance, map in bindings do
		paint(instance, map)
	end
end

-- Applies a theme and remembers it.
function Theme.set(id: string)
	apply(id)
	plugin:SetSetting(SELECTED_SETTING, id)
end

-- Paints everything again, for when Studio's own colors change.
function Theme.refresh()
	apply(currentTheme.Id)
end

function Theme.get(): Theme
	return currentTheme
end

function Theme.getThemes(): { [string]: RawTheme }
	return themes
end

-- Saves a theme under its own name, so adding it again replaces it.
function Theme.add(raw: RawTheme): string
	assert(type(raw) == "table" and type(raw.Name) == "string" and raw.Name ~= "", "the theme needs a Name")
	local id = raw.Name
	assert(not BUILT_IN[id], `the name {id} is reserved`)
	resolve(raw, id)

	themes[id] = raw
	local saved = {}
	for themeId, theme in themes do
		if not BUILT_IN[themeId] then
			saved[themeId] = theme
		end
	end
	plugin:SetSetting("Themes", saved)
	return id
end

function Theme.init(currentPlugin: Plugin)
	plugin = currentPlugin

	local saved = plugin:GetSetting("Themes")
	if type(saved) == "table" then
		for id, raw in saved :: any do
			themes[id] = BUILT_IN[id] or raw
		end
	end

	-- a saved theme that no longer loads must not take the whole plugin down
	local id = plugin:GetSetting(SELECTED_SETTING)
	if id == "Anthill escuro" then -- 1.5.0 had a dark theme apart, now the default is dark
		id = "Anthill"
	end
	if type(id) ~= "string" or not pcall(apply, id) then
		apply(DEFAULT_THEME)
	end
end

return Theme
