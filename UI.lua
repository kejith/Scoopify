local addonName, ns = ...
local L = ns.L

local UI = {}
ns.UI = UI

local ICON_PATH = "Interface\\AddOns\\" .. addonName .. "\\Media\\Icon"
local MIN_WIDTH, MAX_WIDTH, DEFAULT_WIDTH = 164, 420, 240
local PAD = 8
local TITLE_HEIGHT = 20
local BAR_HEIGHT = 18
local BAR_GAP = 2
local FOOTER_HEIGHT = 18

local TEXTURE = {
    bar = "Interface\\TargetingFrame\\UI-StatusBar",
    play = "Interface\\Buttons\\UI-SpellbookIcon-NextPage-Up",
    pause = "Interface\\TimeManager\\PauseButton",
    reset = "Interface\\TimeManager\\ResetButton",
    settings = "Interface\\Buttons\\UI-GuildButton-PublicNote-Up",
    highlight = "Interface\\Buttons\\UI-Common-MouseHilight",
    damageIcon = "Interface\\Icons\\ability_criticalstrike",
    healIcon = "Interface\\Icons\\spell_holy_flashheal",
}

local function Clamp(v, lo, hi)
    if v < lo then return lo end
    if v > hi then return hi end
    return v
end

-- GoldPerHour-style native WoW tooltip window frame
local modernBorder = TooltipBackdropTemplateMixin ~= nil
local frame = CreateFrame("Frame", "ScoopifyCounterFrame", UIParent,
    modernBorder and "TooltipBackdropTemplate" or "BackdropTemplate")
frame:SetSize(DEFAULT_WIDTH, 96)
frame:SetPoint("CENTER", 0, 150)
frame:SetClampedToScreen(true)
frame:SetMovable(true)
frame:SetResizable(true)
if frame.SetResizeBounds then
    frame:SetResizeBounds(MIN_WIDTH, 32, MAX_WIDTH, 220)
elseif frame.SetMinResize and frame.SetMaxResize then
    frame:SetMinResize(MIN_WIDTH, 32)
    frame:SetMaxResize(MAX_WIDTH, 220)
end
frame:EnableMouse(true)
frame:RegisterForDrag("LeftButton")

if not modernBorder and frame.SetBackdrop then
    frame:SetBackdrop({
        bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        edgeSize = 12,
        insets = { left = 3, right = 3, top = 3, bottom = 3 },
    })
end
if frame.SetBackdropColor then
    frame:SetBackdropColor(0.03, 0.03, 0.03, 0.88)
end

-- Title bar (exact GoldPerHour proportions and warm golden hairline)
local titleBar = frame:CreateTexture(nil, "ARTWORK", nil, -2)
titleBar:SetPoint("TOPLEFT", 3, -3)
titleBar:SetPoint("TOPRIGHT", -3, -3)
titleBar:SetHeight(TITLE_HEIGHT)
titleBar:SetColorTexture(0, 0, 0, 0.45)

local titleLine = frame:CreateTexture(nil, "ARTWORK", nil, -1)
titleLine:SetPoint("TOPLEFT", titleBar, "BOTTOMLEFT")
titleLine:SetPoint("TOPRIGHT", titleBar, "BOTTOMRIGHT")
titleLine:SetHeight(1)
titleLine:SetColorTexture(1, 0.82, 0, 0.25)

local titleIcon = frame:CreateTexture(nil, "OVERLAY")
titleIcon:SetSize(14, 14)
titleIcon:SetPoint("LEFT", titleBar, "LEFT", 4, 0)
titleIcon:SetTexture(ICON_PATH)
titleIcon:SetTexCoord(0.08, 0.92, 0.08, 0.92)

local function AttachButtonTooltip(btn, text)
    btn:SetScript("OnEnter", function(self)
        if not GameTooltip then return end
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText(text, 1, 0.82, 0, 1, true)
        GameTooltip:Show()
    end)
    btn:SetScript("OnLeave", function()
        if GameTooltip then GameTooltip:Hide() end
    end)
end

local function IconButton(texture)
    local button = CreateFrame("Button", nil, frame)
    button:SetSize(18, 18)
    button:SetNormalTexture(texture)
    button:SetDisabledTexture(texture)
    button:SetHighlightTexture(TEXTURE.highlight, "ADD")
    if button.SetMotionScriptsWhileDisabled then
        button:SetMotionScriptsWhileDisabled(true)
    end
    local disabled = button.GetDisabledTexture and button:GetDisabledTexture()
    if disabled then
        if disabled.SetDesaturated then disabled:SetDesaturated(true) end
        disabled:SetAlpha(0.35)
    end
    button:SetFrameLevel(frame:GetFrameLevel() + 2)
    return button
end

-- Right-side controls matching GoldPerHour: [Settings] [Pause/Play] [Reset] [Close]
local closeButton = CreateFrame("Button", nil, frame, "UIPanelCloseButton")
closeButton:SetSize(18, 18)
closeButton:SetPoint("RIGHT", titleBar, "RIGHT", -1, 0)
closeButton:SetFrameLevel(frame:GetFrameLevel() + 2)
AttachButtonTooltip(closeButton, L.BTN_TT_CLOSE)
closeButton:SetScript("OnClick", function()
    if not ScoopifyDB then return end
    ScoopifyDB.showUI = false
    ns:Print(L.HUD_CLOSE_HINT)
    ns:NotifyVisuals()
end)

local resetButton = IconButton(TEXTURE.reset)
resetButton:SetPoint("RIGHT", closeButton, "LEFT", -1, 0)
AttachButtonTooltip(resetButton, L.BTN_TT_RESET)
resetButton:SetScript("OnClick", function()
    ns:ResetCurrent()
end)

local toggleButton = IconButton(TEXTURE.pause)
toggleButton:SetPoint("RIGHT", resetButton, "LEFT", 0, 0)
AttachButtonTooltip(toggleButton, L.BTN_TT_TOGGLE)
toggleButton:SetScript("OnClick", function()
    if not ScoopifyDB then return end
    ScoopifyDB.active = not ScoopifyDB.active
    ns:Print(ScoopifyDB.active and L.ENABLED_MSG or L.DISABLED_MSG)
    ns:NotifyVisuals()
end)

local settingsButton = IconButton(TEXTURE.settings)
settingsButton:SetSize(15, 15)
settingsButton:SetPoint("RIGHT", toggleButton, "LEFT", -2, 0)
AttachButtonTooltip(settingsButton, L.BTN_TT_SETTINGS)
settingsButton:SetScript("OnClick", function()
    if ns.Options and ns.Options.Open then
        ns.Options:Open()
    end
end)

local titleText = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
titleText:SetPoint("LEFT", titleIcon, "RIGHT", 4, 0)
titleText:SetPoint("RIGHT", settingsButton, "LEFT", -4, 0)
titleText:SetJustifyH("LEFT")
if titleText.SetWordWrap then titleText:SetWordWrap(false) end
titleText:SetText(L.ADDON_TITLE)

-- Subtle additive crit flash overlay inside the frame
local flashOverlay = frame:CreateTexture(nil, "ARTWORK", nil, 3)
flashOverlay:SetPoint("TOPLEFT", titleLine, "BOTTOMLEFT", 0, 0)
flashOverlay:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -3, 3)
flashOverlay:SetColorTexture(1, 0.82, 0, 0)
flashOverlay:SetBlendMode("ADD")
flashOverlay:Hide()

-- Section 1: Big Current Counter headline (GoldPerHour style)
local bigCountText = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightLarge")
bigCountText:SetJustifyH("LEFT")

local bigCountLabel = frame:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
bigCountLabel:SetPoint("BOTTOMLEFT", bigCountText, "BOTTOMRIGHT", 5, 1)
bigCountLabel:SetText(L.HUD_CURRENT_LABEL)

local pausedSubtext = frame:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
pausedSubtext:SetJustifyH("RIGHT")
pausedSubtext:SetText(L.HUD_PAUSED_HINT)
pausedSubtext:Hide()

-- Section 2: Dynamic Damage & Heal StatusBars (exact GoldPerHour bar design)
local function CreateCategoryBar(iconPath, colorR, colorG, colorB, labelText)
    local bar = CreateFrame("StatusBar", nil, frame)
    bar:SetHeight(BAR_HEIGHT)
    bar:SetStatusBarTexture(TEXTURE.bar)
    bar:SetStatusBarColor(colorR, colorG, colorB, 0.9)
    bar:SetMinMaxValues(0, 1)
    bar:SetValue(0)

    local bg = bar:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints()
    bg:SetColorTexture(1, 1, 1, 0.06)

    local icon = bar:CreateTexture(nil, "OVERLAY")
    icon:SetSize(BAR_HEIGHT, BAR_HEIGHT)
    icon:SetPoint("LEFT")
    icon:SetTexture(iconPath)
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)

    local name = bar:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    name:SetPoint("LEFT", icon, "RIGHT", 4, 0)
    name:SetText(labelText)
    bar.nameText = name

    local amount = bar:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    amount:SetPoint("RIGHT", -4, 0)
    amount:SetJustifyH("RIGHT")
    bar.amountText = amount

    bar:Hide()
    return bar
end

local damageBar = CreateCategoryBar(TEXTURE.damageIcon, 0.90, 0.48, 0.16, L.HUD_DAMAGE_FULL)
local healBar = CreateCategoryBar(TEXTURE.healIcon, 0.22, 0.78, 0.42, L.HUD_HEAL_FULL)

-- Section 3: Optional Crit Records row
local recordsLeft = frame:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
recordsLeft:SetJustifyH("LEFT")
recordsLeft:Hide()

local recordsRight = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
recordsRight:SetJustifyH("RIGHT")
recordsRight:Hide()

-- Section 4: GoldPerHour-style footer strip with thin gold separator
local footerLine = frame:CreateTexture(nil, "ARTWORK")
footerLine:SetHeight(1)
footerLine:SetColorTexture(1, 0.82, 0, 0.18)

local footerLeft = frame:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
footerLeft:SetPoint("BOTTOMLEFT", PAD, 5)
footerLeft:SetJustifyH("LEFT")

local footerRight = frame:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
footerRight:SetPoint("BOTTOMRIGHT", -PAD, 5)
footerRight:SetJustifyH("RIGHT")

-- Subtle bottom-right horizontal resize grip (hidden when locked)
local resizeButton = CreateFrame("Button", nil, frame)
resizeButton:SetSize(12, 12)
resizeButton:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -2, 2)
resizeButton:SetFrameLevel(frame:GetFrameLevel() + 4)
resizeButton:SetAlpha(0.45)
resizeButton:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
resizeButton:SetHighlightTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight")
resizeButton:SetPushedTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Down")

local isResizing = false
local flashToken = 0

resizeButton:SetScript("OnEnter", function(self) self:SetAlpha(1) end)
resizeButton:SetScript("OnLeave", function(self)
    if not isResizing then self:SetAlpha(0.45) end
end)
resizeButton:SetScript("OnMouseDown", function(_, button)
    if button ~= "LeftButton" then return end
    if not ScoopifyDB or ScoopifyDB.lockUI then return end
    isResizing = true
    if frame.StartSizing then
        frame:StartSizing("RIGHT")
    end
end)
resizeButton:SetScript("OnMouseUp", function()
    if not isResizing then return end
    isResizing = false
    resizeButton:SetAlpha(0.45)
    if frame.StopMovingOrSizing then
        frame:StopMovingOrSizing()
    end
    if ScoopifyDB then
        ScoopifyDB.uiWidth = math.floor(Clamp(frame:GetWidth() or DEFAULT_WIDTH, MIN_WIDTH, MAX_WIDTH) + 0.5)
    end
    UI:Layout()
end)

local function GetClassColorHex(classFile)
    if classFile and RAID_CLASS_COLORS and RAID_CLASS_COLORS[classFile] then
        local c = RAID_CLASS_COLORS[classFile]
        return ns:RGBToHex(c.r, c.g, c.b)
    end
    return "|cffffffff"
end

function UI:ApplyPosition()
    if not ScoopifyDB then return end
    if type(ScoopifyDB.uiPoint) == "string" then
        frame:ClearAllPoints()
        frame:SetPoint(
            ScoopifyDB.uiPoint,
            UIParent,
            ScoopifyDB.uiRelativePoint or "CENTER",
            ScoopifyDB.uiX or 0,
            ScoopifyDB.uiY or 150
        )
    end
    local w = Clamp(tonumber(ScoopifyDB.uiWidth) or DEFAULT_WIDTH, MIN_WIDTH, MAX_WIDTH)
    frame:SetWidth(w)
end

function UI:Layout()
    if not ScoopifyDB or not frame:IsShown() then return end

    local charData = ns:GetCharData()
    local currentCount = charData.currentScoops or 0
    local curDmg = charData.currentDamageScoops or 0
    local curHeal = charData.currentHealScoops or 0
    local charTotal = charData.scoops or 0
    local accTotal = ScoopifyDB.totalScoops or 0

    local w = Clamp(frame:GetWidth() or DEFAULT_WIDTH, MIN_WIDTH, MAX_WIDTH)
    local narrow = w < 190

    -- Title icon & toggle button state (matching GoldPerHour active/paused feedback)
    if titleIcon.SetDesaturated then
        titleIcon:SetDesaturated(not ScoopifyDB.active)
    end
    titleIcon:SetAlpha(ScoopifyDB.active and 1 or 0.5)
    toggleButton:SetNormalTexture(ScoopifyDB.active and TEXTURE.pause or TEXTURE.play)

    if resetButton.SetEnabled then
        resetButton:SetEnabled(currentCount > 0)
    end

    if ScoopifyDB.lockUI then
        resizeButton:Hide()
    else
        resizeButton:Show()
    end

    local showCurrent = ScoopifyDB.showCurrent ~= false
    local showDmgBar = (ScoopifyDB.showDamageBar ~= false) and (ScoopifyDB.trackDamage ~= false)
    local showHealBar = (ScoopifyDB.showHealBar ~= false) and (ScoopifyDB.trackHeal ~= false)
    local showRecords = ScoopifyDB.showRecords == true
    local showChar = ScoopifyDB.showCharTotal ~= false
    local showAcc = ScoopifyDB.showAccountTotal ~= false
    local showFooter = showChar or showAcc

    -- If the user hides all body sections, show the live count in the title bar cleanly
    local hasBody = showCurrent or showDmgBar or showHealBar or showRecords
    if not hasBody then
        titleText:SetText(L.ADDON_TITLE .. " |cffffffff" .. ns:FormatNumber(currentCount) .. "|r")
    else
        titleText:SetText(L.ADDON_TITLE)
    end

    local y = TITLE_HEIGHT + 9

    -- 1) Big Current Counter
    if showCurrent then
        bigCountText:ClearAllPoints()
        bigCountText:SetPoint("TOPLEFT", frame, "TOPLEFT", PAD, -y)
        bigCountText:SetText(ns:FormatNumber(currentCount))
        bigCountText:Show()
        bigCountLabel:Show()
        if not ScoopifyDB.active and not narrow then
            pausedSubtext:ClearAllPoints()
            pausedSubtext:SetPoint("RIGHT", frame, "TOPRIGHT", -PAD, -(y + 8))
            pausedSubtext:Show()
        else
            pausedSubtext:Hide()
        end
        y = y + 22
    else
        bigCountText:Hide()
        bigCountLabel:Hide()
        pausedSubtext:Hide()
    end

    -- 2) Damage & Heal Bars (proportional fill like GoldPerHour category bars)
    local barMax = math.max(curDmg, curHeal, 1)
    if showDmgBar then
        damageBar:ClearAllPoints()
        damageBar:SetPoint("TOPLEFT", frame, "TOPLEFT", PAD, -y)
        damageBar:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -PAD, -y)
        damageBar.nameText:SetText(narrow and L.HUD_DAMAGE_LABEL or L.HUD_DAMAGE_FULL)
        damageBar.amountText:SetText(ns:FormatNumber(curDmg))
        damageBar:SetMinMaxValues(0, barMax)
        damageBar:SetValue(curDmg)
        damageBar:Show()
        y = y + BAR_HEIGHT + BAR_GAP
    else
        damageBar:Hide()
    end

    if showHealBar then
        healBar:ClearAllPoints()
        healBar:SetPoint("TOPLEFT", frame, "TOPLEFT", PAD, -y)
        healBar:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -PAD, -y)
        healBar.nameText:SetText(narrow and L.HUD_HEAL_LABEL or L.HUD_HEAL_FULL)
        healBar.amountText:SetText(ns:FormatNumber(curHeal))
        healBar:SetMinMaxValues(0, barMax)
        healBar:SetValue(curHeal)
        healBar:Show()
        y = y + BAR_HEIGHT + BAR_GAP
    else
        healBar:Hide()
    end

    if showDmgBar or showHealBar then
        y = y + 2
    end

    -- 3) Optional Records row
    if showRecords then
        recordsLeft:ClearAllPoints()
        recordsLeft:SetPoint("TOPLEFT", frame, "TOPLEFT", PAD, -y)
        recordsLeft:SetText(L.HUD_RECORDS_LABEL .. ":")
        recordsLeft:Show()

        recordsRight:ClearAllPoints()
        recordsRight:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -PAD, -y)
        local parts = {}
        if ScoopifyDB.trackDamage ~= false then
            parts[#parts + 1] = "|cffffa64d" .. ns:FormatNumber(charData.record) .. "|r"
        end
        if ScoopifyDB.trackHeal ~= false then
            parts[#parts + 1] = "|cff4ce68a" .. ns:FormatNumber(charData.recordHeal) .. "|r"
        end
        recordsRight:SetText(table.concat(parts, " / "))
        recordsRight:Show()
        y = y + 16
    else
        recordsLeft:Hide()
        recordsRight:Hide()
    end

    -- 4) Footer strip (exact GoldPerHour style)
    if showFooter then
        local footerPadRight = PAD + (ScoopifyDB.lockUI and 0 or 8)
        footerLine:ClearAllPoints()
        footerLine:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", PAD, FOOTER_HEIGHT + 4)
        footerLine:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -PAD, FOOTER_HEIGHT + 4)
        footerLine:Show()

        if showChar then
            footerLeft:ClearAllPoints()
            footerLeft:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", PAD, 5)
            footerLeft:SetText(L.HUD_CHAR_LABEL .. ": |cffffffff" .. ns:FormatNumber(charTotal) .. "|r")
            footerLeft:Show()
        else
            footerLeft:Hide()
        end

        if showAcc then
            footerRight:ClearAllPoints()
            footerRight:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -footerPadRight, 5)
            local label = narrow and L.HUD_TOTAL_LABEL or L.HUD_ACCOUNT_LABEL
            footerRight:SetText(label .. ": |cffffd100" .. ns:FormatNumber(accTotal) .. "|r")
            footerRight:Show()
        else
            footerRight:Hide()
        end

        y = y + FOOTER_HEIGHT + 8
    else
        footerLine:Hide()
        footerLeft:Hide()
        footerRight:Hide()
        y = y + 4
    end

    local targetH = hasBody or showFooter and math.max(TITLE_HEIGHT + 8, y) or (TITLE_HEIGHT + 6)
    if not hasBody and not showFooter then
        targetH = TITLE_HEIGHT + 6
    else
        targetH = math.max(TITLE_HEIGHT + 8, y)
    end
    frame:SetHeight(targetH)
end

function UI:Update()
    if not ScoopifyDB or not ScoopifyDB.showUI then
        frame:Hide()
        return
    end
    frame:Show()

    if not isResizing then
        local w = Clamp(tonumber(ScoopifyDB.uiWidth) or DEFAULT_WIDTH, MIN_WIDTH, MAX_WIDTH)
        frame:SetWidth(w)
    end

    self:Layout()
end

frame:SetScript("OnSizeChanged", function()
    if isResizing then
        UI:Layout()
    end
end)

function UI:Flash(isRecord, kind)
    if not frame:IsShown() then return end
    flashToken = flashToken + 1
    local myToken = flashToken
    local isHeal = (kind == "heal")

    if isRecord then
        flashOverlay:SetColorTexture(1, 0.82, 0.1, 0.28)
    elseif isHeal then
        flashOverlay:SetColorTexture(0.2, 0.9, 0.45, 0.22)
    else
        local r, g, b = ns:HexToRGB(ScoopifyDB and ScoopifyDB.color)
        flashOverlay:SetColorTexture(r, g, b, 0.18)
    end
    flashOverlay:Show()

    if C_Timer and C_Timer.After then
        C_Timer.After(isRecord and 0.65 or 0.25, function()
            if myToken ~= flashToken then return end
            flashOverlay:Hide()
        end)
    end
end

frame:SetScript("OnDragStart", function(self)
    if not ScoopifyDB or not ScoopifyDB.showUI or ScoopifyDB.lockUI then return end
    self:StartMoving()
end)

frame:SetScript("OnDragStop", function(self)
    self:StopMovingOrSizing()
    if ScoopifyDB then
        local point, _, relativePoint, xOfs, yOfs = self:GetPoint()
        ScoopifyDB.uiPoint = point
        ScoopifyDB.uiRelativePoint = relativePoint
        ScoopifyDB.uiX = xOfs
        ScoopifyDB.uiY = yOfs
    end
end)

frame:SetScript("OnMouseUp", function(_, button)
    if button ~= "RightButton" then return end
    if IsControlKeyDown and IsControlKeyDown() then
        ns:ResetCurrent()
    elseif IsShiftKeyDown and IsShiftKeyDown() then
        if ScoopifyDB then
            ScoopifyDB.lockUI = not ScoopifyDB.lockUI
            ns:Print(ScoopifyDB.lockUI and L.HUD_LOCKED_MSG or L.HUD_UNLOCKED_MSG)
            ns:NotifyVisuals()
        end
    elseif ns.Options and ns.Options.Open then
        ns.Options:Open()
    end
end)

frame:SetScript("OnEnter", function(self)
    if not GameTooltip or not ScoopifyDB then return end
    GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
    GameTooltip:ClearLines()

    local charData, currentKey = ns:GetCharData()
    local r, g, b = ns:HexToRGB(ScoopifyDB.color)
    GameTooltip:AddLine(L.TT_HEADER, r, g, b)
    GameTooltip:AddLine(" ")

    GameTooltip:AddDoubleLine(L.TT_CURRENT .. ":", ns:FormatNumber(charData.currentScoops), 1, 1, 1, 0.3, 1, 0.5)
    GameTooltip:AddDoubleLine("  " .. L.HUD_DAMAGE_FULL .. " / " .. L.HUD_HEAL_FULL .. ":",
        string.format(L.TT_BREAKDOWN, ns:FormatNumber(charData.currentDamageScoops), ns:FormatNumber(charData.currentHealScoops)),
        0.75, 0.75, 0.75, 0.95, 0.95, 0.95)
    GameTooltip:AddDoubleLine(L.TT_SESSION .. ":", ns:FormatNumber(ns.sessionScoops), 0.8, 0.8, 0.8, 1, 1, 1)
    GameTooltip:AddLine(" ")

    GameTooltip:AddDoubleLine(L.TT_THIS_CHAR .. " (" .. charData.name .. "):", ns:FormatNumber(charData.scoops), 1, 1, 1, 1, 0.82, 0)
    GameTooltip:AddDoubleLine("  " .. L.HUD_DAMAGE_FULL .. " / " .. L.HUD_HEAL_FULL .. ":",
        string.format(L.TT_BREAKDOWN, ns:FormatNumber(charData.damageScoops), ns:FormatNumber(charData.healScoops)),
        0.75, 0.75, 0.75, 0.95, 0.95, 0.95)
    GameTooltip:AddDoubleLine(L.TT_CHAR_RECORD .. ":", ns:FormatNumber(charData.record), 0.8, 0.8, 0.8, 1, 0.78, 0.45)
    GameTooltip:AddDoubleLine(L.TT_CHAR_HEAL_RECORD .. ":", ns:FormatNumber(charData.recordHeal), 0.8, 0.8, 0.8, 0.35, 0.95, 0.55)

    GameTooltip:AddLine(" ")
    GameTooltip:AddDoubleLine(L.TT_ACCOUNT_TOTAL .. ":", ns:FormatNumber(ScoopifyDB.totalScoops), 1, 1, 1, 0.2, 0.85, 1)
    GameTooltip:AddDoubleLine("  " .. L.HUD_DAMAGE_FULL .. " / " .. L.HUD_HEAL_FULL .. ":",
        string.format(L.TT_BREAKDOWN, ns:FormatNumber(ScoopifyDB.totalDamageScoops), ns:FormatNumber(ScoopifyDB.totalHealScoops)),
        0.75, 0.75, 0.75, 0.95, 0.95, 0.95)
    local globalRecStr = ns:FormatNumber(ScoopifyDB.recordPlayer)
    if ScoopifyDB.recordChar and ScoopifyDB.recordChar ~= "" then
        globalRecStr = globalRecStr .. " (" .. ScoopifyDB.recordChar .. ")"
    end
    GameTooltip:AddDoubleLine(L.TT_ACCOUNT_RECORD .. ":", globalRecStr, 0.8, 0.8, 0.8, 1, 0.82, 0)
    local globalHealRecStr = ns:FormatNumber(ScoopifyDB.recordHeal)
    if ScoopifyDB.recordHealChar and ScoopifyDB.recordHealChar ~= "" then
        globalHealRecStr = globalHealRecStr .. " (" .. ScoopifyDB.recordHealChar .. ")"
    end
    GameTooltip:AddDoubleLine(L.TT_ACCOUNT_HEAL_RECORD .. ":", globalHealRecStr, 0.8, 0.8, 0.8, 0.35, 0.95, 0.55)

    local chars = ns:GetSortedCharacters()
    if #chars > 1 then
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine(L.TT_TOP_CHARS, 1, 0.82, 0)
        local maxShow = math.min(#chars, 8)
        for i = 1, maxShow do
            local c = chars[i]
            local prefix = (c.key == currentKey) and "> " or "  "
            local coloredName = prefix .. GetClassColorHex(c.classFile) .. c.name .. "|r"
            local rightText = ns:FormatNumber(c.scoops)
            if c.healScoops > 0 then
                rightText = rightText .. " |cff888888(" .. ns:FormatNumber(c.damageScoops) .. "/" .. ns:FormatNumber(c.healScoops) .. ")|r"
            end
            GameTooltip:AddDoubleLine(coloredName, rightText, 1, 1, 1, 0.9, 0.9, 0.9)
        end
    end

    GameTooltip:AddLine(" ")
    GameTooltip:AddDoubleLine(L.TT_SOUND_MODE .. ":", ns.Sounds:GetModeLabel(ScoopifyDB.soundMode), 0.75, 0.75, 0.75, 1, 1, 1)
    if ScoopifyDB.soundMode == "random" then
        local pool = ns.Sounds:GetEnabledPool()
        GameTooltip:AddDoubleLine(L.TT_ACTIVE_SOUND .. ":", tostring(#pool) .. " Sounds", 0.75, 0.75, 0.75, 1, 1, 1)
    else
        local activeId = (ScoopifyDB.soundMode == "per_char" and charData.soundId) or ScoopifyDB.soundId
        GameTooltip:AddDoubleLine(L.TT_ACTIVE_SOUND .. ":", ns.Sounds:GetDisplayName(activeId), 0.75, 0.75, 0.75, 1, 1, 1)
    end
    GameTooltip:AddDoubleLine(L.TT_DETECTION .. ":", ns:GetDetectionLabel(), 0.75, 0.75, 0.75, 0.8, 0.9, 0.8)

    GameTooltip:AddLine(" ")
    GameTooltip:AddLine(ScoopifyDB.lockUI and L.TT_HINT_LOCKED or L.TT_HINT_MOVE, 0.6, 0.6, 0.6)
    if not ScoopifyDB.lockUI then
        GameTooltip:AddLine(L.TT_HINT_RESIZE, 0.6, 0.6, 0.6)
    end
    GameTooltip:AddLine(L.TT_HINT_MENU, 0.6, 0.6, 0.6)
    GameTooltip:AddLine(L.TT_HINT_RESET_CURRENT, 0.6, 0.6, 0.6)
    GameTooltip:AddLine(L.TT_HINT_LOCK, 0.6, 0.6, 0.6)

    GameTooltip:Show()
end)

frame:SetScript("OnLeave", function()
    if GameTooltip then
        GameTooltip:Hide()
    end
end)

UI.frame = frame
UI.resetButton = resetButton
UI.toggleButton = toggleButton
UI.settingsButton = settingsButton
UI.closeButton = closeButton
UI.resizeButton = resizeButton
UI.damageBar = damageBar
UI.healBar = healBar
