--!strict
local Endpoint = require("../Endpoint")
local UiLibrary = require("../../UiLibrary")

local HttpService = game:GetService("HttpService")

return function(ui: UiLibrary.Ui, plugin: Plugin)
	local tab = ui:CreateTab("AntFr", "Ajustes", "Como o plugin encontra o AntFr.exe. Neste computador, o padrão já funciona.")

	local port: any
	port = tab:Input("Porta", tostring(plugin:GetSetting("Port")), "38073", function(text)
		local number = tonumber(text)
		if not number or number % 1 ~= 0 or number < 1024 or number > 49151 then
			ui:Notify("error", "A porta vai de 1024 a 49151.")
			port:SetText(tostring(plugin:GetSetting("Port")))
			return
		end
		plugin:SetSetting("Port", number)
	end)

	local host: any
	host = tab:Input("Host", Endpoint.normalizeHost(plugin:GetSetting("Host")), "localhost", function(text)
		local name = Endpoint.normalizeHost(text)
		plugin:SetSetting("Host", name)
		host:SetText(name)
	end)

	-- The token is never shown again after it is typed.
	local token: any
	local function tokenHint(): string
		local saved = plugin:GetSetting("Token")
		return if type(saved) == "string" and saved ~= "" then "Definido. Digite outro para trocar" else "Só para outro aparelho"
	end
	token = tab:Input("Token", "", tokenHint(), function(text)
		if text == "" then
			return
		end
		plugin:SetSetting("Token", text)
		token:SetText("")
		token.box.PlaceholderText = tokenHint()
	end)

	tab:Buttons({
		{
			text = "Testar conexão",
			onClick = function()
				local endpoint = Endpoint.fromPlugin(plugin)
				local reached, body = pcall(HttpService.GetAsync, HttpService, `{endpoint.base}/status`, true, endpoint.headers)
				local parsed, status = false, nil :: any
				if reached then
					parsed, status = pcall(HttpService.JSONDecode, HttpService, body)
				end
				if parsed and type(status) == "table" and type(status.version) == "string" then
					ui:Notify("success", `Conectado ao {status.version}.`)
				elseif reached then
					ui:Notify("error", `Outro programa está respondendo em {endpoint.base}.`)
				else
					ui:Notify("error", `Sem resposta em {endpoint.base}. Abra o AntFr.exe e confira porta, host e token.`)
				end
			end,
		},
		{
			text = "Apagar token",
			onClick = function()
				plugin:SetSetting("Token", "")
				token.box.PlaceholderText = tokenHint()
			end,
		},
	}, true)

	tab:Heading("Depois do reupload")
	tab:Toggle("Salvar JSON com os IDs antigos e novos", plugin:GetSetting("ExportJSON") == true, function(state)
		plugin:SetSetting("ExportJSON", state)
	end)
end
