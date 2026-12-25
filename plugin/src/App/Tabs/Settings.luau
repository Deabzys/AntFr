--!strict
local Endpoint = require("../Endpoint")
local UiLibrary = require("../../UiLibrary")

local HttpService = game:GetService("HttpService")

return function(ui: UiLibrary.Ui, plugin: Plugin)
	local tab = ui:CreateTab("AntFr", "Settings", "How the plugin finds AntFr.exe. On this computer, the defaults already work.")

	local port: any
	port = tab:Input("Port", tostring(plugin:GetSetting("Port")), "38073", function(text)
		local number = tonumber(text)
		if not number or number % 1 ~= 0 or number < 1024 or number > 49151 then
			ui:Notify("error", "The port goes from 1024 to 49151.")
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
		return if type(saved) == "string" and saved ~= "" then "Set. Type another to change it" else "Only for another device"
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
			text = "Test connection",
			onClick = function()
				local endpoint = Endpoint.fromPlugin(plugin)
				local reached, body = pcall(HttpService.GetAsync, HttpService, `{endpoint.base}/status`, true, endpoint.headers)
				local parsed, status = false, nil :: any
				if reached then
					parsed, status = pcall(HttpService.JSONDecode, HttpService, body)
				end
				if parsed and type(status) == "table" and type(status.version) == "string" then
					ui:Notify("success", `Connected to {status.version}.`)
				elseif reached then
					ui:Notify("error", `Another program is answering at {endpoint.base}.`)
				else
					ui:Notify("error", `No answer at {endpoint.base}. Open AntFr.exe and check the port, host and token.`)
				end
			end,
		},
		{
			text = "Clear token",
			onClick = function()
				plugin:SetSetting("Token", "")
				token.box.PlaceholderText = tokenHint()
			end,
		},
	}, true)

	tab:Heading("After the reupload")
	tab:Toggle("Save a JSON with the old and new IDs", plugin:GetSetting("ExportJSON") == true, function(state)
		plugin:SetSetting("ExportJSON", state)
	end)
end
