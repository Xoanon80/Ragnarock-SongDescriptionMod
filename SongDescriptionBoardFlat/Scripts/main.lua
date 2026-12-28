local SONGS_JSON_PATH = "C:\\Program Files (x86)\\Steam\\steamapps\\common\\Ragnarock\\Ragnarock\\Binaries\\Win64\\songs.json"
local HASHINDEX_JSON_PATH = "C:\\Program Files (x86)\\Steam\\steamapps\\common\\Ragnarock\\Ragnarock\\Binaries\\Win64\\hashindex.json"
local SONGBRIDGE_TXT_PATH = "C:\\Program Files (x86)\\Steam\\steamapps\\common\\Ragnarock\\Ragnarock\\Binaries\\Win64\\SongBridge.txt"

local wblCDO = nil
local woodClass = nil
local msgClass = nil
local titleClass = nil

local persistentWoodWidget = nil
local persistentTitleWidget = nil
local persistentMsgBox = nil

local isCreatingBoard = false
local generation = 0

local EMOJI_MAP = {
    -- multi-codepoint sequence, must be replaced before the rainbow entry
    ["🏳️‍🌈"] = "(*pride flag*)",

    ["😊"] = ":-)",
    ["🙂"] = ":-)",
    ["😄"] = ":-D",
    ["😃"] = ":-D",
    ["😁"] = ":-D",
    ["😆"] = "xD",
    ["😂"] = "xD",
    ["🤣"] = "xD",
    ["😉"] = ";-)",
    ["😜"] = ";-P",
    ["😝"] = ";-P",
    ["😛"] = ":-P",
    ["🤭"] = ";-)",
    ["😏"] = ";-)",
    ["🙃"] = ":-)",
    ["😅"] = ":-)",
    ["🥰"] = "<3 :-)",
    ["😍"] = "<3 :-)",
    ["❤️"] = "<3",
    ["🤘"] = "\\m/",
    ["🙏"] = "_/\\_",
    ["💅"] = "(*nail polish*)",
    ["🔥"] = "(*fire*)",
    ["👍"] = "(*thumbs up*)",
    ["😢"] = ":-(",
    ["😭"] = ":'(",
    ["😱"] = ":-O",
    ["🥀"] = "(*wilted rose*)",
    ["🦝"] = "(*raccoon*)",
    ["🌈"] = "(*rainbow*)",
    ["♫"] = "♪",
    ["🫡"] = "o7",
    ["😋"] = ":-9",
    ["✨"] = "(*sparkle*)",
    ["🤯"] = ":-O",
    ["😀"] = ":-D",
    ["😎"] = "B-)",
    ["😐"] = ":-|",
    ["😑"] = ":-|",
    ["😕"] = ":-/",
    ["🙁"] = ":-(",
    ["😟"] = ":-(",
    ["😣"] = ":-(",
    ["😖"] = ">:(",
    ["😠"] = ">:(",
    ["😡"] = ">:(",
    ["🥺"] = ":-(",
    ["😴"] = "(-.-)Zzz",
    ["🤔"] = ":-/",
    ["🙄"] = "(*rolling eyes*)",
    ["😳"] = ":-O",
    ["🥵"] = "(*hot*)",
    ["🥶"] = "(*cold*)",
    ["🤗"] = "(*hug*)",
    ["🤞"] = "(*fingers crossed*)",
    ["👌"] = "(*ok*)",
    ["👏"] = "(*clap*)",
    ["🙌"] = "\\o/",
    ["💪"] = "(*strong*)",
    ["🎵"] = "♪",
    ["🎶"] = "♪♪",
    ["🎸"] = "(*guitar*)",
    ["🥁"] = "(*drums*)",
    ["🎤"] = "(*mic*)",
    ["🎧"] = "(*headphones*)",
    ["💃"] = "(*dancing*)",
    ["🕺"] = "(*dancing*)",
    ["💀"] = "(*skull*)",
    ["👻"] = "(*ghost*)",
    ["🎃"] = "(*pumpkin*)",
    ["🧛"] = "(*vampire*)",
    ["💔"] = "</3",
    ["💕"] = "<3<3",
    ["💖"] = "<3",
    ["💯"] = "(*100*)",
    ["⭐"] = "*",
    ["🌟"] = "*",
    ["💤"] = "(*Zzz*)",
    ["⚡"] = "(*lightning*)",
    ["🫶"] = "<3",
    ["😈"] = ">:-)",
    ["🤖"] = "(*robot*)",
    ["👀"] = "(*eyes*)",
    ["🔨"] = "(*hammer*)",
    ["🪓"] = "(*axe*)",
    ["🩸"] = "(*blood drop*)",
    ["🔫"] = "(*pewpew*)",
    ["🫢"] = ":-O",
    ["👶"] = "(*baby*)",
    ["🐔"] = "(*chicken*)",
    ["🦶"] = "(*foot*)",
}

-- pairs() has no defined order: replace longest keys first so multi-codepoint
-- sequences (pride flag) are handled before their parts (rainbow)
local EMOJI_ORDER = {}
for emoji in pairs(EMOJI_MAP) do
    EMOJI_ORDER[#EMOJI_ORDER + 1] = emoji
end
table.sort(EMOJI_ORDER, function(a, b) return #a > #b end)

local function ReplaceEmojis(text)
    if not text or text == "" then return text end

    for _, emoji in ipairs(EMOJI_ORDER) do
        text = text:gsub(emoji, EMOJI_MAP[emoji])
    end

    -- Catch remaining emoji-like sequences not in the map above:
    -- 4-byte UTF-8 sequences (U+1F000-U+1FFFF, most modern emoji)
    text = text:gsub("\240\159[\128-\191][\128-\191]", "[*?*]")
    -- 3-byte UTF-8 sequences in the misc symbols/dingbats range (U+2600-U+27BF),
    -- except U+266A (musical note): it is the replacement for the note symbols in the map
    text = text:gsub("\226[\152-\158][\128-\191]", function(symbol)
        if symbol == "\226\153\170" then return symbol end
        return "[*?*]"
    end)

    return text
end

local function ReadFile(path)
    local file = io.open(path, "r")
    if not file then return nil end
    local content = file:read("*a")
    file:close()
    return content
end

local function UnescapeJsonString(str)
    if not str then return str end
    str = str:gsub('\\n', '\n')
    str = str:gsub('\\"', '"')
    str = str:gsub('\\\\', '\\')
	str = ReplaceEmojis(str)
    return str
end

local function ExtractHashFromSongBridge()
    local content = ReadFile(SONGBRIDGE_TXT_PATH)
    if not content then return nil end
    return content:match("Hash=([%d%-]+)")
end

local function ReadSongBridgeIsCustom()
    local content = ReadFile(SONGBRIDGE_TXT_PATH)
    if not content then return false end
    local isCustom = content:match("IsCustom=(%a+)")
    return isCustom == "true"
end

local function LookupSongKey(hash)
    local content = ReadFile(HASHINDEX_JSON_PATH)
    if not content or not hash then return nil end
    return content:match('"' .. hash .. '"%s*:%s*"([%w_%-]+)"')
end

local function ExtractJsonBlock(content, key)
    local startPos = content:find('"' .. key .. '"%s*:%s*{')
    if not startPos then return nil end
    local braceStart = content:find("{", startPos)
    if not braceStart then return nil end

    local depth = 0
    local pos = braceStart
    local len = #content
    local insideString = false
    while pos <= len do
        local ch = content:sub(pos, pos)
        if insideString then
            if ch == "\\" then
                pos = pos + 1
            elseif ch == '"' then
                insideString = false
            end
        elseif ch == '"' then
            insideString = true
        elseif ch == "{" then
            depth = depth + 1
        elseif ch == "}" then
            depth = depth - 1
            if depth == 0 then
                return content:sub(braceStart, pos)
            end
        end
        pos = pos + 1
    end
    return nil
end

local function ExtractJsonStringField(block, fieldName)
    if not block then return nil end
    local _, valueStart = block:find('"' .. fieldName .. '"%s*:%s*"')
    if not valueStart then return nil end

    -- walk the value, skipping escaped characters, until the closing quote
    local pos = valueStart + 1
    local len = #block
    while pos <= len do
        local ch = block:sub(pos, pos)
        if ch == "\\" then
            pos = pos + 2
        elseif ch == '"' then
            return block:sub(valueStart + 1, pos - 1)
        else
            pos = pos + 1
        end
    end
    return nil
end

local function GetSongDescriptionInfo()
    local hash = ExtractHashFromSongBridge()
    if not hash then return nil, false end

    local key = LookupSongKey(hash)
    if not key then return nil, false end

    local songsContent = ReadFile(SONGS_JSON_PATH)
    if not songsContent then return nil, false end

    local block = ExtractJsonBlock(songsContent, key)
    if not block then return nil, false end

    local description = ExtractJsonStringField(block, "Description")
    local lastCheck = ExtractJsonStringField(block, "LastDescriptionCheck")

    local hasBeenChecked = lastCheck ~= nil and lastCheck ~= ""
    return UnescapeJsonString(description), hasBeenChecked
end

local function EnsureBoardExists()
    if persistentWoodWidget and persistentMsgBox then
        local stillValid = false
        pcall(function() stillValid = persistentWoodWidget:IsValid() and persistentMsgBox:IsValid() end)
        if stillValid then
            return true
        else
            print("[DescBoard] Previous widgets became invalid (menu changed), recreating.")
            persistentWoodWidget = nil
            persistentTitleWidget = nil
            persistentMsgBox = nil
        end
    end

    if isCreatingBoard then
        return false
    end
    isCreatingBoard = true

    if not wblCDO then wblCDO = StaticFindObject("/Script/UMG.Default__WidgetBlueprintLibrary") end
    if not woodClass then woodClass = StaticFindObject("/Game/Flat/Blueprints/UI/WidgetBasePanel.WidgetBasePanel_C") end
    if not msgClass then msgClass = StaticFindObject("/Game/UI/StartMenu/MenuItems/Item_PopupMessage.Item_PopupMessage_C") end
    if not titleClass then titleClass = StaticFindObject("/Game/Flat/Blueprints/UI/FlatTitle.FlatTitle_C") end

    local playerController = FindFirstOf("PlayerController")
    if not playerController or not playerController:IsValid() then
        isCreatingBoard = false
        return false
    end

    local woodWidget = nil
    pcall(function() woodWidget = wblCDO:Create(playerController, woodClass, playerController) end)
    if not woodWidget then
        isCreatingBoard = false
        return false
    end

    pcall(function() woodWidget:SetVisibility(1) end)
    pcall(function() woodWidget:AddToViewport(0) end)
    pcall(function()
        woodWidget:SetPositionInViewport({X=1290, Y=170}, true)
        woodWidget:SetDesiredSizeInViewport({X=550, Y=750})
    end)

    local woodSuffix = woodWidget:GetFullName():match("(%S+)$")
    local woodCanvas = nil
    ForEachUObject(function(obj, index)
        local ok, fullName = pcall(function() return obj:GetFullName() end)
        if ok and fullName and woodSuffix and fullName:find(woodSuffix, 1, true) then
            if fullName:match("CanvasPanel_0$") then
                woodCanvas = obj
            end
        end
    end)
    if not woodCanvas then
        isCreatingBoard = false
        return false
    end

    local msgWidget = nil
    pcall(function() msgWidget = wblCDO:Create(playerController, msgClass, playerController) end)
    if not msgWidget then
        isCreatingBoard = false
        return false
    end

    pcall(function() msgWidget:RemoveFromViewport() end)
    pcall(function() msgWidget:RemoveFromParent() end)

    local newSlot = nil
    pcall(function()
        msgWidget.MsgBox:RemoveFromParent()
        newSlot = woodCanvas:AddChildToCanvas(msgWidget.MsgBox)
        msgWidget.MsgBox:SetAutoWrapText(true)
        pcall(function()
            local currentFont = msgWidget.MsgBox.Font
            currentFont.Size = 16
            msgWidget.MsgBox:SetFont(currentFont)
        end)
    end)
    if newSlot then
        pcall(function()
            newSlot:SetPosition({X=80, Y=195})
            newSlot:SetSize({X=390, Y=610})
        end)
    end

    local titleWidget = nil
    pcall(function() titleWidget = wblCDO:Create(playerController, titleClass, playerController) end)
    if titleWidget then
        pcall(function() titleWidget:SetVisibility(1) end)
        pcall(function() titleWidget:AddToViewport(2) end)
        pcall(function()
            titleWidget:SetPositionInViewport({X=1440, Y=230}, true)
            titleWidget:SetDesiredSizeInViewport({X=220, Y=100})
        end)
        pcall(function() titleWidget.TitleText:SetText(FText("Map Description")) end)
        pcall(function() titleWidget.FlatInputIconOnly_1:SetVisibility(1) end)
    end

    pcall(function() woodWidget:SetVisibility(1) end)
    pcall(function() msgWidget.MsgBox:SetVisibility(1) end)
    if titleWidget then pcall(function() titleWidget:SetVisibility(1) end) end

    persistentWoodWidget = woodWidget
    persistentTitleWidget = titleWidget
    persistentMsgBox = msgWidget.MsgBox
    isCreatingBoard = false

    print("[DescBoard] Board widgets created ONCE and reused from now on.")
    return true
end

local function UpdateBoardText(descriptionText, isVisible)
    if not persistentMsgBox then return end
    local stillValid = false
    pcall(function() stillValid = persistentMsgBox:IsValid() end)
    if not stillValid then
        print("[DescBoard] MsgBox invalid, skipping update.")
        return
    end
    pcall(function()
        persistentMsgBox:SetText(FText(descriptionText or "No description available."))
    end)
    local vis = isVisible and 0 or 1
    pcall(function() if persistentWoodWidget then persistentWoodWidget:SetVisibility(vis) end end)
    pcall(function() persistentMsgBox:SetVisibility(vis) end)
    pcall(function() if persistentTitleWidget then persistentTitleWidget:SetVisibility(vis) end end)
end

local function TryLoadDescriptionWithRetry(myGeneration, attemptsLeft)
    if myGeneration ~= generation then return end

    local description, hasBeenChecked = GetSongDescriptionInfo()

    if description and description ~= "" then
        UpdateBoardText(description, true)
        print("[DescBoard] Description loaded successfully.")
        return
    end

    if hasBeenChecked then
        UpdateBoardText("No description available.", true)
        print("[DescBoard] Confirmed: no description available.")
        return
    end

    if attemptsLeft <= 0 then
        UpdateBoardText("No description available.", true)
        print("[DescBoard] Gave up waiting after retries.")
        return
    end

    ExecuteWithDelay(1000, function()
        TryLoadDescriptionWithRetry(myGeneration, attemptsLeft - 1)
    end)
end

local function OnSongSelected()
    generation = generation + 1
    local myGeneration = generation

    if not ReadSongBridgeIsCustom() then
        if persistentMsgBox then UpdateBoardText(nil, false) end
        print("[DescBoard] Not a custom song, hiding.")
        return
    end

    if not EnsureBoardExists() then
        ExecuteWithDelay(100, function()
            if myGeneration ~= generation then return end
            OnSongSelected()
        end)
        return
    end

    UpdateBoardText("Loading...", true)

    ExecuteWithDelay(50, function()
        TryLoadDescriptionWithRetry(myGeneration, 12)
    end)
end

local function TryRegisterSetSongHook()
    local success = pcall(function()
        RegisterHook("/Game/Flat/Blueprints/UI/InGame/FlatStartSongPanel.FlatStartSongPanel_C:SetSong", function(Context)
            OnSongSelected()
        end)
    end)
    if success then
        print("[DescBoard] Hook registered successfully.")
    else
        ExecuteWithDelay(2000, TryRegisterSetSongHook)
    end
end

TryRegisterSetSongHook()

local COUNTDOWN_HOOKS = {
    { path = "/Game/Blueprints/Base/BP_VikingGameMode.BP_VikingGameMode_C:StartCountdownAsked", message = "[DescBoard] Countdown starting, hiding board." },
    { path = "/Game/Flat/Blueprints/FlatGameModeSolo.FlatGameModeSolo_C:ResumeFromPause", message = "[DescBoard] Resume from pause, hiding board." },
    { path = "/Game/Flat/Blueprints/FlatGameModeSolo.FlatGameModeSolo_C:Restart", message = "[DescBoard] Restart, hiding board." },
    { path = "/Game/Blueprints/Base/BP_VikingGameModeSolo.BP_VikingGameModeSolo_C:QuickRestart", message = "[DescBoard] QuickRestart, hiding board." },
    { path = "/Game/Blueprints/Base/BP_VikingGameModeSolo.BP_VikingGameModeSolo_C:PrepareRestart", message = "[DescBoard] PrepareRestart, hiding board." },
    { path = "/Game/Flat/Blueprints/UI/InGame/FlatInGamePauseAdvanced.FlatInGamePauseAdvanced_C:BndEvt__FlatInGameMainMenu_Home_K2Node_ComponentBoundEvent_0_ButtonClicked__DelegateSignature", message = "[DescBoard] Home clicked, hiding board." },
    { path = "/Game/Flat/Blueprints/UI/InGame/FlatInGameMainMenu.FlatInGameMainMenu_C:BndEvt__FlatInGameMainMenu_Home_K2Node_ComponentBoundEvent_0_ButtonClicked__DelegateSignature", message = "[DescBoard] Home clicked from main menu, hiding board." },
    { path = "/Game/Flat/Blueprints/UI/InGame/FlatInGameMainMenu.FlatInGameMainMenu_C:ButtonClicked_Event_1", message = "[DescBoard] ButtonClicked_Event_1, hiding board." },
    { path = "/Game/Flat/Blueprints/UI/InGame/FlatInGameMainMenu.FlatInGameMainMenu_C:ButtonClicked_Event_2", message = "[DescBoard] ButtonClicked_Event_2, hiding board." },
    { path = "/Game/Flat/Blueprints/UI/InGame/FlatInGamePauseAdvanced.FlatInGamePauseAdvanced_C:BndEvt__FlatInGamePauseAdvanced_ChangeSong_K2Node_ComponentBoundEvent_3_ButtonClicked__DelegateSignature", message = "[DescBoard] Change clicked from pause menu, hiding board." },
}

-- remember which hooks are already registered: a retry must not register them a second time
local registeredCountdownHooks = {}

local function TryRegisterCountdownHooks()
    local allRegistered = true

    for index, hook in ipairs(COUNTDOWN_HOOKS) do
        if not registeredCountdownHooks[index] then
            local success = pcall(function()
                RegisterHook(hook.path, function(Context)
                    print(hook.message)
                    UpdateBoardText(nil, false)
                end)
            end)
            if success then
                registeredCountdownHooks[index] = true
            else
                allRegistered = false
            end
        end
    end

    if allRegistered then
        print("[DescBoard] All hooks registered successfully.")
    else
        ExecuteWithDelay(2000, TryRegisterCountdownHooks)
    end
end

TryRegisterCountdownHooks()

print("[DescBoard] Mod loaded.")