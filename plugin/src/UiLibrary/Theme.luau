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

-- The menu and the status bar have their own colors. A theme without them uses these.
local MENU_FALLBACKS = {
	MenuColor = "BackgroundColor",
	MenuTextColor = "TextColor",
	MenuDimmedTextColor = "DimmedTextColor",
	MenuMarkerColor = "ToggleBackgroundColor",
}

export type RawTheme = { [string]: any }
export type Theme = { [string]: any }

-- Always available, and their names can't be taken by imported themes.
local BUILT_IN: { [string]: RawTheme } = {
	Anthill = {
		Name = "Anthill",
		BackgroundColor = { 255, 255, 255 },
		ForegroundColor = { 255, 255, 255 },
		BorderColor = { 226, 206, 211 },
		UnselectedColor = { 250, 242, 244 },
		SelectedColor = { 152, 10, 33 },
		TextColor = { 32, 20, 24 },
		DimmedTextColor = { 109, 88, 94 },
		ToggleBackgroundColor = { 202, 17, 48 },
		ErrorColor = { 154, 61, 0 },
		MenuColor = { 202, 17, 48 },
		MenuTextColor = { 255, 255, 255 },
		MenuDimmedTextColor = { 255, 222, 227 },
		MenuMarkerColor = { 255, 255, 255 },
	},
	["Anthill escuro"] = {
		Name = "Anthill escuro",
		BackgroundColor = { 16, 12, 13 },
		ForegroundColor = { 112, 8, 27 },
		BorderColor = { 168, 48, 68 },
		UnselectedColor = { 80, 5, 19 },
		SelectedColor = { 202, 17, 48 },
		TextColor = { 255, 247, 248 },
		DimmedTextColor = { 230, 190, 197 },
		ToggleBackgroundColor = { 255, 255, 255 },
		ErrorColor = { 255, 190, 120 },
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
	assert(type(raw) == "table" and type(raw[1]) == "string", "Font inválida")

	local weight = Enum.FontWeight:FromName(raw[2] or "Regular")
	local style = Enum.FontStyle:FromName(raw[3] or "Normal")
	assert(weight and style, "Font tem peso ou estilo inválido")
	return Font.fromName(raw[1], weight :: any, style :: any)
end

local function getColor(key: string, value: any): Color3
	assert(type(value) == "table", `{key} precisa ser uma lista`)

	if type(value[1]) == "string" then
		local color = Enum.StudioStyleGuideColor:FromName(value[1])
		local modifier = Enum.StudioStyleGuideModifier:FromName(value[2] or "Default")
		assert(color and modifier, `{key} usa uma cor do Studio que não existe`)
		return (settings().Studio.Theme :: StudioTheme):GetColor(color :: any, modifier :: any)
	end

	assert(#value == 3, `{key} precisa de 3 números`)
	for _, channel in value do
		assert(type(channel) == "number", `{key} precisa de 3 números`)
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
			assert(type(value) == "number", "TextSize precisa ser um número")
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
	for key, fallback in MENU_FALLBACKS do
		theme[key] = if raw[key] ~= nil then getColor(key, raw[key]) else theme[fallback]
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
	assert(raw, "tema não existe")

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
	assert(type(raw) == "table" and type(raw.Name) == "string" and raw.Name ~= "", "o tema precisa de um Name")
	local id = raw.Name
	assert(not BUILT_IN[id], `o nome {id} é reservado`)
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
	if type(id) ~= "string" or not pcall(apply, id) then
		apply(DEFAULT_THEME)
	end
end

return Theme
