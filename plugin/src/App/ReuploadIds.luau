--!strict
local AssetIdFilter = require("./AssetIdFilter")
local Chunker = require("./Chunker")
local Connection = require("./Connection")
local ConvertWorker = require("./ConvertWorker")
local Endpoint = require("./Endpoint")
local retry = require("./Retry")
local StatusCodes = require("./StatusCodes")
local UiLibrary = require("../UiLibrary")

local MarketplaceService = game:GetService("MarketplaceService")
local ScriptEditorService = game:GetService("ScriptEditorService")
local HttpService = game:GetService("HttpService")

local currentVersion = script.Parent.Parent.Parent.Version.Value
local busy = false

type ProductInfo = {
    AssetTypeId: number,
    TargetId: number,
    IsNew: boolean,
    Updated: string,
    AssetId: number,
    ProductId: number,
    MinimumMembershipLevel: number,
    Created: string,
    Creator: {
        Name: string,
        CreatorTargetId: number,
        Id: number,
        HasVerifiedBadge: boolean,
        CreatorType: string
    },
    IsLimited: boolean,
    ContentRatingTypeId: number,
    Sales: number,
    IsPublicDomain: boolean,
    Name: string,
    IsForSale: boolean,
    Description: string,
    IconImageAssetId: number,
    IsLimitedUnique: boolean
}

type Request = {
	placeId: number,
	creatorId: number,
	ids: { number },
	defaultPlaceIds: { number },
	pluginVersion: string,
	assetType: string,
	exportJson: boolean,
	isGroup: boolean,
	chunkIndex: number,
	chunkCount: number,
	chunkSizes: { number },
	totalIds: number,
	animationConvert: string
}

local function scriptInjectionEnabled()
    local testScript = Instance.new("Script")
	local success = pcall(ScriptEditorService.UpdateSourceAsync, ScriptEditorService, testScript, function() 
		return "" 
	end)
	
	testScript:Destroy()
	return success
end

function getGameInfo(): (boolean, number, number)
    local creatorId, placeId = game.CreatorId, game.PlaceId

    if placeId == 0 then
        return false, creatorId, placeId 
    end

    if creatorId ~= 0 then
        local isGroup =  game.CreatorType == Enum.CreatorType.Group
        return isGroup, creatorId, placeId
    end

    local success, result = retry(3, MarketplaceService.GetProductInfo, MarketplaceService, placeId)
    if not success then
        return false, creatorId, placeId
    end

    local creatorInfo = (result :: ProductInfo).Creator
    local isGroup = creatorInfo.CreatorType == "Group"
    return isGroup, creatorInfo.CreatorTargetId, placeId
end

return function(plugin: Plugin, ui: UiLibrary.Ui, filterOptions: AssetIdFilter.FilterOptions, assetType: "Animation" | "Sound" | "Mesh" | "GamePass" | "DevProduct", placeArray: { number }?)
    if busy then
        ui:Notify("info", "Já tem um reupload rodando.")
        return 
    end
    busy = true

    if not scriptInjectionEnabled() then
        ui:Notify("error", "O plugin precisa de permissão para editar scripts. Libere em Plugins > Gerenciar plugins.")
        busy = false
        return
    end

    local isGroup, creatorId, placeId = getGameInfo()
    if placeId == 0 then
        ui:Notify("error", "Publique o jogo primeiro e depois reabra o lugar.")
        busy = false
        return
    elseif creatorId == 0 then
        ui:Notify("error", "Não deu para identificar o dono do jogo. Tente de novo ou reabra o lugar.")
        busy = false
        return
    end
    
    local filteredIds = AssetIdFilter.filterInstances(filterOptions)
    if next(filteredIds) == nil then
        ui:Notify("info", "Nenhum ID encontrado. Confira o que está marcado em Filtros.")
        busy = false
        return
    end

    local endpoint = Endpoint.fromPlugin(plugin)

    local pollSeconds = 1
    local settingsFetched, settingsBody = pcall(HttpService.GetAsync, HttpService, `{endpoint.base}/settings`, false, endpoint.headers)
    if settingsFetched then
        local decoded, settingsData = pcall(HttpService.JSONDecode, HttpService, settingsBody)
        if decoded and type(settingsData) == "table" and type(settingsData.settings) == "table" then
            local pollMs = settingsData.settings.pollMs
            if type(pollMs) == "number" then
                pollSeconds = pollMs / 1000
            end
        end
    end

    local connection, response = Connection.new(endpoint, pollSeconds)
    if not connection then
        ui:Notify("error", `Sem resposta em {endpoint.base}. Abra o AntFr.exe e confira os Ajustes.`)
        busy = false
        return
    end

    local convertMode: string? = nil
    if assetType == "Animation" then
        local saved = plugin:GetSetting("AnimationConvert")
        if saved == "r15_to_r6" or saved == "r6_to_r15" then
            convertMode = saved
        end
    end

    local idArray = AssetIdFilter.getIdArray(filteredIds)
    local request: Request = {
        pluginVersion = currentVersion,
        creatorId = creatorId,
        isGroup = isGroup,
        assetType = assetType,
        ids = {},
        placeId = placeId,
        defaultPlaceIds = placeArray or {},
        exportJson = plugin:GetSetting("ExportJSON"),
        chunkIndex = 1,
        chunkCount = 1,
        chunkSizes = {},
        totalIds = #idArray,
        animationConvert = convertMode or ""
    }

    local chunks = Chunker.split(idArray, #HttpService:JSONEncode(request) + 4096)
    local chunkCount = #chunks
    local chunkSizes = {}
    for index, chunk in chunks do
        chunkSizes[index] = #chunk
    end
    request.chunkCount = chunkCount
    request.chunkSizes = chunkSizes

    local currentChunk = 0

    local applier = AssetIdFilter.createApplier(filteredIds)
    local finishing = false
    local convertWorker: { Destroy: (any) -> () }? = nil

    local function finish(message: string?, succeeded: boolean?)
        if finishing then return end
        finishing = true
        connection:Destroy()
        if convertWorker then convertWorker:Destroy() end

        task.spawn(function()
            if applier:Pending() > 0 or succeeded then
                ui:SetStatus("Trocando IDs no jogo")
            end
            applier:Finish()

            if message then ui:Notify(if succeeded then "success" else "error", message) end
            ui:SetStatus(nil)
            busy = false
        end)
    end

    local function sendChunk(index: number): boolean
        request.chunkIndex = index
        request.ids = chunks[index]

        local body = HttpService:JSONEncode(request)
        if #body > Chunker.hardLimitBytes then
            finish(`O lote {index} de {chunkCount} é grande demais para enviar ({#body} bytes).`)
            return false
        end

        local success, statusCode = connection:Send("/reupload", body)
        if not success then
            local message: string = (StatusCodes :: any)[statusCode] or ("Não deu para enviar ao AntFr: " .. statusCode)
            if chunkCount > 1 then
                message = `O lote {index} de {chunkCount} falhou. {message}`
            end
            finish(message)
            return false
        end

        currentChunk = index
        ui:SetStatus(if chunkCount > 1 then `Enviando, lote {index} de {chunkCount}` else "Enviando")
        if chunkCount > 1 then
            warn(`AntFr: sent chunk {index}/{chunkCount} ({#chunks[index]} ids)`)
        end
        return true
    end

    local function onDataRecieved(data: string)
        local success, result = pcall(HttpService.JSONDecode, HttpService, data)
        if not success then
            if data == "failed" then
                finish("O reupload não começou. Veja o motivo na janela do AntFr.exe.")
                return
            end

            if data ~= "done" then return end

            if currentChunk < chunkCount then
                warn(`AntFr: chunk {currentChunk}/{chunkCount} finished`)
                task.spawn(sendChunk, currentChunk + 1)
                return
            end

            finish("Reupload concluído.", true)
            return
        end

        if type(result) ~= "table" or #result == 0 then return end -- "null" when there is nothing new
        applier:Add(result :: any)
    end

    connection.onDataRecieved = onDataRecieved
    connection.onDisconnect = function()
        finish("A conexão com o AntFr caiu. Os IDs já recebidos foram trocados.")
    end

    if convertMode then
        convertWorker = ConvertWorker.start(endpoint, pollSeconds)
    end

    if not sendChunk(1) then return end

    ui:Notify("info", `{#idArray} IDs encontrados. Detalhes em {endpoint.base}/ui`)

    -- The status bar mirrors the dashboard's count.
    task.spawn(function()
        while not finishing do
            local fetched, body = pcall(HttpService.GetAsync, HttpService, `{endpoint.base}/status`, true, endpoint.headers)
            if fetched and not finishing then
                local decoded, status = pcall(HttpService.JSONDecode, HttpService, body)
                if decoded and type(status) == "table" and type(status.doneIds) == "number" and type(status.totalIds) == "number" then
                    ui:SetProgress(status.doneIds, status.totalIds)
                end
            end
            task.wait(2)
        end
    end)

    if response and response ~= "done" and response ~= "failed" then
        onDataRecieved(response)
    end
end
