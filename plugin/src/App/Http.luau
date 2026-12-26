--!strict
-- Every request to the AntFr program goes through here.
local Http = {}

local HttpService = game:GetService("HttpService")

local Endpoint = require("./Endpoint")
local StatusCodes = require("./StatusCodes")

-- Studio refuses an empty table of headers, so they only go along when there are any.
function Http.get(endpoint: Endpoint.Endpoint, path: string): string
	if next(endpoint.headers) == nil then
		return HttpService:GetAsync(endpoint.base .. path, true)
	end
	return HttpService:GetAsync(endpoint.base .. path, true, endpoint.headers)
end

function Http.post(endpoint: Endpoint.Endpoint, path: string, json: string): string
	if next(endpoint.headers) == nil then
		return HttpService:PostAsync(endpoint.base .. path, json, Enum.HttpContentType.ApplicationJson, false)
	end
	return HttpService:PostAsync(endpoint.base .. path, json, Enum.HttpContentType.ApplicationJson, false, endpoint.headers)
end

-- Turns the error of a failed request into something the user can act on.
function Http.explain(endpoint: Endpoint.Endpoint, err: any): string
	local reason = tostring(err)
	local known = (StatusCodes :: any)[reason]
	if known then
		return known
	elseif string.find(reason, "ConnectFail", 1, true) then
		return `No answer at {endpoint.base}. Open AntFr.exe, finish its setup and leave it open.`
	elseif string.find(reason, "private/reserved", 1, true) then
		return `Studio doesn't allow the address {endpoint.label}. Use the computer's name as the Host.`
	end
	return `Couldn't reach AntFr at {endpoint.base}: {reason}`
end

return Http
