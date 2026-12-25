--!strict
local UiLibrary = require("../../UiLibrary")

local HttpService = game:GetService("HttpService")
local StudioService = game:GetService("StudioService")

local PRESETS = {
	{
		Name = "Meia-noite",
		BackgroundColor = { 16, 18, 27 },
		ForegroundColor = { 27, 30, 43 },
		BorderColor = { 54, 61, 84 },
		UnselectedColor = { 35, 39, 56 },
		SelectedColor = { 44, 50, 72 },
		TextColor = { 230, 234, 245 },
		DimmedTextColor = { 147, 156, 183 },
		ToggleBackgroundColor = { 67, 120, 255 },
		ErrorColor = { 240, 112, 104 },
	},
	{
		Name = "Esmeralda",
		BackgroundColor = { 14, 24, 22 },
		ForegroundColor = { 22, 36, 33 },
		BorderColor = { 56, 92, 84 },
		UnselectedColor = { 34, 56, 51 },
		SelectedColor = { 40, 66, 60 },
		TextColor = { 229, 248, 243 },
		DimmedTextColor = { 146, 185, 173 },
		ToggleBackgroundColor = { 56, 190, 145 },
		ErrorColor = { 240, 126, 108 },
	},
	{
		Name = "Pôr do sol",
		BackgroundColor = { 36, 25, 24 },
		ForegroundColor = { 53, 36, 35 },
		BorderColor = { 98, 74, 66 },
		UnselectedColor = { 71, 50, 46 },
		SelectedColor = { 84, 60, 54 },
		TextColor = { 253, 237, 230 },
		DimmedTextColor = { 207, 173, 159 },
		ToggleBackgroundColor = { 241, 132, 82 },
		ErrorColor = { 255, 122, 122 },
	},
	{
		Name = "Gelo",
		BackgroundColor = { 222, 236, 246 },
		ForegroundColor = { 238, 246, 252 },
		BorderColor = { 170, 198, 222 },
		UnselectedColor = { 214, 229, 242 },
		SelectedColor = { 198, 218, 236 },
		TextColor = { 33, 61, 90 },
		DimmedTextColor = { 78, 108, 138 },
		ToggleBackgroundColor = { 44, 108, 176 },
		ErrorColor = { 178, 48, 38 },
	},
}

local SWATCH_KEYS = { "BackgroundColor", "ForegroundColor", "ToggleBackgroundColor", "TextColor" }
local ANTHILL_THEMES = { "Anthill", "Anthill escuro" }

return function(ui: UiLibrary.Ui, _plugin: Plugin)
	local tab = ui:CreateTab("AntFr", "Temas", "\"Igual ao Studio\" acompanha o tema claro ou escuro dele.")

	local marks: { [string]: (selected: boolean) -> () } = {}
	local function apply(id: string)
		ui.theme.set(id)
		for name, mark in marks do
			mark(name == id)
		end
	end

	local function swatchColors(theme: any): { Color3 }
		local colors = {}
		for index, key in SWATCH_KEYS do
			local color = if index == 1 and theme.MenuColor then theme.MenuColor else theme[key]
			table.insert(colors, Color3.fromRGB(table.unpack(color)))
		end
		return colors
	end

	for _, id in ANTHILL_THEMES do
		marks[id] = tab:Swatch(id, swatchColors(ui.theme.getThemes()[id]), function()
			apply(id)
		end)
	end
	marks.Studio = tab:Swatch("Igual ao Studio", {}, function()
		apply("Studio")
	end)
	for _, preset in PRESETS :: { any } do
		marks[preset.Name] = tab:Swatch(preset.Name, swatchColors(preset), function()
			apply(ui.theme.add(preset))
		end)
	end
	for name, mark in marks do
		mark(name == ui.theme.get().Id)
	end

	tab:Buttons({
		{
			text = "Importar tema (JSON)",
			onClick = function()
				local file = StudioService:PromptImportFile({ "json" } :: any) :: File?
				if not file then
					return
				end
				local parsed, raw = pcall(HttpService.JSONDecode, HttpService, file:GetBinaryContents())
				if not parsed then
					ui:Notify("error", "Este arquivo não é um JSON válido.")
					return
				end
				local added, result = pcall(ui.theme.add, raw)
				if not added then
					local reason = string.gsub(tostring(result), "^.-:%d+: ", "")
					ui:Notify("error", `Este tema não pode ser usado: {reason}.`)
					return
				end
				apply(result :: string)
				ui:Notify("success", `Tema {result} aplicado.`)
			end,
		},
	}, true)
end
