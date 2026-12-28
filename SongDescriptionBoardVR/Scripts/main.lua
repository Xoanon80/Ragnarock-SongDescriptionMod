local previousOwnMsgBoxName = nil
local showHookRegistered = false
local function ApplyFix(dialogWidget, source)
    local okName, dwName = pcall(function() return dialogWidget:GetFullName() end)
    print("[ScalingFix] ApplyFix triggered via " .. tostring(source))
    local dialogWidgetPath = dwName and dwName:match("^%S+%s+(.+)$")
    local dialogCanvas = nil
    if dialogWidgetPath then
        ForEachUObject(function(obj, index)
            local ok, fullName = pcall(function() return obj:GetFullName() end)
            if ok and fullName and fullName:find(dialogWidgetPath, 1, true) and fullName:match("WidgetTree%.CanvasPanel_0$") then
                dialogCanvas = obj
            end
        end)
    end
    if not dialogCanvas then
        print("[ScalingFix] Could not find exact canvas match for this instance.")
        return
    end
    local existingMessage = nil
    pcall(function() existingMessage = dialogWidget.Message:ToString() end)
    local text = existingMessage or "No description available."
    -- font sizes / shorteners
    local textLength = #text
    if textLength > 750 then
        text = text:gsub("\n\n+", "\n")
    end
    local fontSize
    if textLength > 1000 then
        fontSize = 10
    elseif textLength > 850 then
        fontSize = 11
    elseif textLength > 500 then
        fontSize = 12
	elseif textLength > 350 then
        fontSize = 13
    elseif textLength > 250 then
        fontSize = 14
    elseif textLength > 200 then
        fontSize = 16
    elseif textLength > 150 then
        fontSize = 17
    elseif textLength > 50 then
        fontSize = 23
    else
        fontSize = 25
    end
    -- hide message from dialog box
    local messageScaleBox = nil
    if dialogWidgetPath then
        ForEachUObject(function(obj, index)
            local ok, fullName = pcall(function() return obj:GetFullName() end)
            if ok and fullName and fullName:find(dialogWidgetPath, 1, true) and fullName:match("WidgetTree%.ScaleBox_70$") then
                messageScaleBox = obj
            end
        end)
    end
    if messageScaleBox then
        local okHide = pcall(function() messageScaleBox:SetVisibility(1) end) -- Collapsed
        if not okHide then print("[ScalingFix] Could not hide the native message ScaleBox.") end
    else
        print("[ScalingFix] Native message ScaleBox not found.")
    end
    -- Remove our own previously-reparented text
    if previousOwnMsgBoxName then
        local prevMsgBox = nil
        ForEachUObject(function(obj, index)
            local ok, fullName = pcall(function() return obj:GetFullName() end)
            if ok and fullName == previousOwnMsgBoxName then
                prevMsgBox = obj
            end
        end)
        if prevMsgBox then
            pcall(function() prevMsgBox:RemoveFromParent() end)
        end
        previousOwnMsgBoxName = nil
    end
    local wblCDO = StaticFindObject("/Script/UMG.Default__WidgetBlueprintLibrary")
    local msgClass = StaticFindObject("/Game/UI/StartMenu/MenuItems/Item_PopupMessage.Item_PopupMessage_C")
    local playerController = FindFirstOf("PlayerController")
    if not (wblCDO and msgClass and playerController) then
        print("[ScalingFix] Missing required classes.")
        return
    end
    local msgWidget = nil
    pcall(function() msgWidget = wblCDO:Create(playerController, msgClass, playerController) end)
    if not msgWidget then
        print("[ScalingFix] Could not create message widget.")
        return
    end
    pcall(function() msgWidget:RemoveFromViewport() end)
    pcall(function() msgWidget:RemoveFromParent() end)
    local newSlot = nil
    pcall(function()
        msgWidget.MsgBox:RemoveFromParent()
        newSlot = dialogCanvas:AddChildToCanvas(msgWidget.MsgBox)
        msgWidget.MsgBox:SetAutoWrapText(true)
        local currentFont = msgWidget.MsgBox.Font
        currentFont.Size = fontSize
        msgWidget.MsgBox:SetFont(currentFont)
    end)
    local okSetMessage = pcall(function() msgWidget:SetMessage(FText(text), false) end)
    if not okSetMessage then print("[ScalingFix] SetMessage failed.") end
    if newSlot then
        pcall(function()
            newSlot:SetPosition({X=65, Y=100})
            newSlot:SetSize({X=350, Y=700})
        end)
        pcall(function() previousOwnMsgBoxName = msgWidget.MsgBox:GetFullName() end)
    else
        print("[ScalingFix] Reparenting failed.")
    end
end
-- Fallback: if the show() hook isn't registered yet when a dialog
-- appears, briefly poll THIS dialog's text for a change (e.g.
-- "Loading..." -> real description) instead of waiting indefinitely.
-- Stops as soon as either a change is detected, the hook registers
-- (letting the hook take over normally), or ~10 seconds pass.
local function PollForTextChange(dialogWidget, initialText, attemptsLeft)
    if showHookRegistered then
        print("[ScalingFix] Polling stopped early - show() hook is now registered.")
        return
    end
    if attemptsLeft <= 0 then
        print("[ScalingFix] Polling gave up after ~10s without a text change.")
        return
    end
    ExecuteWithDelay(300, function()
        local currentText = nil
        pcall(function() currentText = dialogWidget.Message:ToString() end)
        if currentText and currentText ~= initialText then
            ApplyFix(dialogWidget, "polling fallback")
        else
            PollForTextChange(dialogWidget, initialText, attemptsLeft - 1)
        end
    end)
end

NotifyOnNewObject("/Game/UI/InGame/Dialog.Dialog_C", function(dialogWidget)
    ExecuteWithDelay(50, function()
        ApplyFix(dialogWidget, "NotifyOnNewObject")

        if not showHookRegistered then
            print("[ScalingFix] show() hook not registered yet - starting short polling fallback for this dialog.")
            local initialText = nil
            pcall(function() initialText = dialogWidget.Message:ToString() end)
            PollForTextChange(dialogWidget, initialText, 30)
        end
    end)
end)

local hookAttemptCount = 0
local function TryRegisterShowHook()
    hookAttemptCount = hookAttemptCount + 1
    local success, err = pcall(function()
        RegisterHook("/Game/UI/InGame/Dialog.Dialog_C:show", function(Context)
            local self = nil
            pcall(function() self = Context:get() end)
            if self then
                ExecuteWithDelay(50, function()
                    ApplyFix(self, "show() hook")
                end)
            end
        end)
    end)
    local shouldLog = success or hookAttemptCount <= 3 or (hookAttemptCount % 15 == 0)
    if shouldLog then
        print("[ScalingFix] show() hook registration: " .. tostring(success) .. " " .. tostring(err) .. " (attempt #" .. hookAttemptCount .. ")")
    end
    if success then
        showHookRegistered = true
    else
        ExecuteWithDelay(2000, TryRegisterShowHook)
    end
end
TryRegisterShowHook()
print("[ScalingFix] Loaded.")