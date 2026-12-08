local addonName, ns = ...
local L = ns.L

local UI = {}
ns.UI = UI

local ICON_PATH = "Interface\\AddOns\\" .. addonName .. "\\Media\\Icon"
local MIN_WIDTH, MAX_WIDTH = 136, 460
local MIN_HEIGHT, MAX_HEIGHT = 42, 180
local DEFAULT_WIDTH, DEFAULT_HEIGHT = 196, 56

local BORDER_NORMAL = { 0.42, 0.34, 0.18, 0.85 }
local BORDER_ACTIVE = { 1, 0.82, 0, 1 }

local function HasAtlas(name)
    return C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo(name) ~= nil
end

local function Clamp(v, lo, hi)
    if v < lo then return lo end
    if v > hi then return hi end
    return v
end

local frame = CreateFrame("Frame", "ScoopifyCounterFrame", UIParent, "BackdropTemplate")
frame:SetSize(DEFAULT_WIDTH, DEFAULT_HEIGHT)
frame:SetPoint("CENTER", 0, 150)
frame:SetMovable(true)
frame:SetResizable(true)
if frame.SetResizeBounds then
    frame:SetResizeBounds(MIN_WIDTH, MIN_HEIGHT, MAX_WIDTH, MAX_HEIGHT)
elseif frame.SetMinResize and frame.SetMaxResize then
    frame:SetMinResize(MIN_WIDTH, MIN_HEIGHT)
    frame:SetMaxResize(MAX_WIDTH, MAX_HEIGHT)
end
frame:EnableMouse(true)
frame:RegisterForDrag("LeftButton")
frame:SetClampedToScreen(true)

-- Flat solid dark Warcraft frame (no gradient) with crisp bronze-gold 1px border
frame:SetBackdrop({
    bgFile = "Interface\\Buttons\\WHITE8X8",
    edgeFile = "Interface\\Buttons\\WHITE8X8",
    edgeSize = 1,
})
frame:SetBackdropColor(0.06, 0.06, 0.07, 0.84)
frame:SetBackdropBorderColor(unpack(BORDER_NORMAL))

-- Flat solid header strip + crisp gold divider line
local headerBg = frame:CreateTexture(nil, "BACKGROUND", nil, 1)
headerBg:SetPoint("TOPLEFT", frame, "TOPLEFT", 1, -1)
headerBg:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -1, -1)
headerBg:SetHeight(22)
headerBg:SetColorTexture(0.03, 0.03, 0.04, 0.9)

local headerLine = frame:CreateTexture(nil, "BORDER")
headerLine:SetPoint("TOPLEFT", headerBg, "BOTTOMLEFT", 0, 0)
headerLine:SetPoint("TOPRIGHT", headerBg, "BOTTOMRIGHT", 0, 0)
headerLine:SetHeight(1)
headerLine:SetColorTexture(0.82, 0.65, 0.18, 0.72)

-- Header icon & title
local headerIcon = frame:CreateTexture(nil, "OVERLAY")
headerIcon:SetSize(14, 14)
headerIcon:SetPoint("LEFT", headerBg, "LEFT", 5, 0)
headerIcon:SetTexture(ICON_PATH)
headerIcon:SetTexCoord(0.06, 0.94, 0.06, 0.94)

local headerTitle = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
headerTitle:SetPoint("LEFT", headerIcon, "RIGHT", 4, 0)
headerTitle:SetJustifyH("LEFT")
if headerTitle.SetWordWrap then
    headerTitle:SetWordWrap(false)
end
local baseFont = headerTitle:GetFont()
if baseFont then
    headerTitle:SetFont(baseFont, 12, "OUTLINE")
end
headerTitle:SetText(L.ADDON_TITLE)
headerTitle:SetTextColor(1, 0.82, 0)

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

-- Button 1 (rightmost): Collapse / Expand
local minimizeBtn = CreateFrame("Button", nil, frame)
minimizeBtn:SetSize(15, 16)
minimizeBtn:SetPoint("RIGHT", headerBg, "RIGHT", -3, 0)
minimizeBtn:SetFrameLevel(frame:GetFrameLevel() + 3)

local function UpdateMinimizeButtonArt(isMinimized)
    local normalAtlas = isMinimized and "ui-questtrackerbutton-expand-all" or "ui-questtrackerbutton-collapse-all"
    local pushedAtlas = isMinimized and "ui-questtrackerbutton-expand-all-pressed" or "ui-questtrackerbutton-collapse-all-pressed"
    if minimizeBtn.SetNormalAtlas and HasAtlas(normalAtlas) then
        minimizeBtn:SetNormalAtlas(normalAtlas)
        minimizeBtn:SetPushedAtlas(pushedAtlas)
        if HasAtlas("ui-questtrackerbutton-red-highlight") then
            minimizeBtn:SetHighlightAtlas("ui-questtrackerbutton-red-highlight", "ADD")
        end
    else
        minimizeBtn:SetNormalTexture(isMinimized and "Interface\\Buttons\\UI-PlusButton-Up" or "Interface\\Buttons\\UI-MinusButton-Up")
        minimizeBtn:SetPushedTexture(isMinimized and "Interface\\Buttons\\UI-PlusButton-Down" or "Interface\\Buttons\\UI-MinusButton-Down")
        minimizeBtn:SetHighlightTexture("Interface\\Buttons\\UI-PlusButton-Hilight", "ADD")
    end
end
UpdateMinimizeButtonArt(false)
AttachButtonTooltip(minimizeBtn, L.BTN_TT_MINIMIZE)
minimizeBtn:SetScript("OnClick", function()
    if not ScoopifyDB then return end
    ScoopifyDB.minimized = not ScoopifyDB.minimized
    UI:Update()
end)

-- Button 2: Settings gear
local settingsBtn = CreateFrame("Button", nil, frame)
settingsBtn:SetSize(17, 17)
settingsBtn:SetPoint("RIGHT", minimizeBtn, "LEFT", -2, 0)
settingsBtn:SetFrameLevel(frame:GetFrameLevel() + 3)
if settingsBtn.SetNormalAtlas and HasAtlas("common-dropdown-a-button-settings-shadowless") then
    settingsBtn:SetNormalAtlas("common-dropdown-a-button-settings-shadowless")
    if HasAtlas("common-dropdown-a-button-settings-pressed-shadowless") then
        settingsBtn:SetPushedAtlas("common-dropdown-a-button-settings-pressed-shadowless")
    end
    if HasAtlas("common-dropdown-a-button-settings-hover-shadowless") then
        settingsBtn:SetHighlightAtlas("common-dropdown-a-button-settings-hover-shadowless")
    end
else
    settingsBtn:SetNormalTexture("Interface\\Buttons\\UI-OptionsButton")
    settingsBtn:SetHighlightTexture("Interface\\Buttons\\UI-Common-MouseHilight", "ADD")
end
AttachButtonTooltip(settingsBtn, L.BTN_TT_SETTINGS)
settingsBtn:SetScript("OnClick", function()
    if ns.Options and ns.Options.Open then
        ns.Options:Open()
    end
end)

-- Button 3: Reset Current counter
local resetBtn = CreateFrame("Button", nil, frame)
resetBtn:SetSize(17, 17)
resetBtn:SetPoint("RIGHT", settingsBtn, "LEFT", -2, 0)
resetBtn:SetFrameLevel(frame:GetFrameLevel() + 3)
if resetBtn.SetNormalAtlas and HasAtlas("common-dropdown-a-button-shadowless") then
    resetBtn:SetNormalAtlas("common-dropdown-a-button-shadowless")
    if HasAtlas("common-dropdown-a-button-pressed") then
        resetBtn:SetPushedAtlas("common-dropdown-a-button-pressed")
    end
    if HasAtlas("common-dropdown-a-button-hover") then
        resetBtn:SetHighlightAtlas("common-dropdown-a-button-hover")
    end
    local icon = resetBtn:CreateTexture(nil, "OVERLAY")
    icon:SetSize(10, 10)
    icon:SetPoint("CENTER", 0, 0)
    if icon.SetAtlas and HasAtlas("common-icon-undo") then
        icon:SetAtlas("common-icon-undo", false)
        icon:SetVertexColor(1, 0.82, 0, 0.95)
    else
        icon:SetTexture("Interface\\TimeManager\\ResetButton")
    end
else
    resetBtn:SetNormalTexture("Interface\\TimeManager\\ResetButton")
    resetBtn:SetHighlightTexture("Interface\\Buttons\\UI-Common-MouseHilight", "ADD")
end
AttachButtonTooltip(resetBtn, L.BTN_TT_RESET)
resetBtn:SetScript("OnClick", function()
    ns:ResetCurrent()
end)

headerTitle:SetPoint("RIGHT", resetBtn, "LEFT", -4, 0)

-- Body container
local body = CreateFrame("Frame", nil, frame)
body:SetPoint("TOPLEFT", headerLine, "BOTTOMLEFT", 0, 0)
body:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -1, 1)

-- Flat solid split bars (used in "split" mode)
local primaryRowBg = body:CreateTexture(nil, "BACKGROUND", nil, 1)
primaryRowBg:SetColorTexture(0.78, 0.42, 0.12, 0.22)
primaryRowBg:Hide()

local primaryRowAccent = body:CreateTexture(nil, "BACKGROUND", nil, 2)
primaryRowAccent:SetWidth(2)
primaryRowAccent:SetColorTexture(1, 0.65, 0.25, 0.9)
primaryRowAccent:Hide()

local secondRowBg = body:CreateTexture(nil, "BACKGROUND", nil, 1)
secondRowBg:SetColorTexture(0.16, 0.68, 0.36, 0.22)
secondRowBg:Hide()

local secondRowAccent = body:CreateTexture(nil, "BACKGROUND", nil, 2)
secondRowAccent:SetWidth(2)
secondRowAccent:SetColorTexture(0.3, 0.9, 0.55, 0.9)
secondRowAccent:Hide()

-- Additive crit flash overlays
local flashGlow = body:CreateTexture(nil, "ARTWORK", nil, 2)
flashGlow:SetAllPoints(body)
flashGlow:SetColorTexture(1, 0.82, 0, 0)
flashGlow:SetBlendMode("ADD")
flashGlow:Hide()

local flashGlowHeal = body:CreateTexture(nil, "ARTWORK", nil, 2)
flashGlowHeal:SetAllPoints(secondRowBg)
flashGlowHeal:SetColorTexture(0.2, 0.9, 0.45, 0)
flashGlowHeal:SetBlendMode("ADD")
flashGlowHeal:Hide()

-- Bar texts ("split" mode)
local primaryLabel = body:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
primaryLabel:SetJustifyH("LEFT")
primaryLabel:SetTextColor(1, 0.78, 0.45)
primaryLabel:Hide()

local primaryValue = body:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
primaryValue:SetJustifyH("RIGHT")
primaryValue:SetTextColor(1, 0.84, 0.12)
primaryValue:Hide()

local secondLabel = body:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
secondLabel:SetJustifyH("LEFT")
secondLabel:SetTextColor(0.6, 0.95, 0.72)
secondLabel:Hide()

local secondValue = body:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
secondValue:SetJustifyH("RIGHT")
secondValue:SetTextColor(0.35, 0.95, 0.55)
secondValue:Hide()

-- Compact row 1 (DMG / HEAL in "all" mode)
local splitLeft = body:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
splitLeft:SetJustifyH("LEFT")
splitLeft:Hide()

local splitRight = body:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
splitRight:SetJustifyH("RIGHT")
splitRight:Hide()

-- Totals row (Char / Gesamt)
local secondaryLeft = body:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
secondaryLeft:SetJustifyH("LEFT")
secondaryLeft:SetTextColor(0.84, 0.8, 0.72)

local secondaryRight = body:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
secondaryRight:SetJustifyH("RIGHT")
secondaryRight:SetTextColor(0.84, 0.8, 0.72)

-- Native bottom-right resize handle
local resizeBtn = CreateFrame("Button", nil, frame)
resizeBtn:SetSize(14, 14)
resizeBtn:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -1, 1)
resizeBtn:SetFrameLevel(frame:GetFrameLevel() + 4)
resizeBtn:SetAlpha(0.65)
if resizeBtn.SetNormalAtlas and HasAtlas("damagemeters-scalehandle") then
    resizeBtn:SetNormalAtlas("damagemeters-scalehandle")
    if HasAtlas("damagemeters-scalehandle-hover") then
        resizeBtn:SetHighlightAtlas("damagemeters-scalehandle-hover")
    end
    if HasAtlas("damagemeters-scalehandle-pressed") then
        resizeBtn:SetPushedAtlas("damagemeters-scalehandle-pressed")
    end
else
    resizeBtn:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
    resizeBtn:SetHighlightTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight")
    resizeBtn:SetPushedTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Down")
end

local isResizing = false
local flashToken = 0

local function IsHeaderOnlyMode()
    if not ScoopifyDB then return false end
    local mode = ScoopifyDB.displayMode or "all"
    return (ScoopifyDB.minimized and true or false)
        or mode == "current"
        or mode == "char"
        or mode == "total"
end

resizeBtn:SetScript("OnEnter", function(self)
    self:SetAlpha(1)
end)
resizeBtn:SetScript("OnLeave", function(self)
    if not isResizing then
        self:SetAlpha(0.65)
    end
end)
resizeBtn:SetScript("OnMouseDown", function(_, button)
    if button ~= "LeftButton" then return end
    if not ScoopifyDB or ScoopifyDB.lockUI then return end
    isResizing = true
    frame:SetBackdropBorderColor(unpack(BORDER_ACTIVE))
    local direction = IsHeaderOnlyMode() and "RIGHT" or "BOTTOMRIGHT"
    if frame.StartSizing then
        frame:StartSizing(direction)
    end
end)
resizeBtn:SetScript("OnMouseUp", function()
    if not isResizing then return end
    isResizing = false
    resizeBtn:SetAlpha(0.65)
    frame:SetBackdropBorderColor(unpack(BORDER_NORMAL))
    if frame.StopMovingOrSizing then
        frame:StopMovingOrSizing()
    end
    if ScoopifyDB then
        ScoopifyDB.uiWidth = math.floor(Clamp(frame:GetWidth() or DEFAULT_WIDTH, MIN_WIDTH, MAX_WIDTH) + 0.5)
        if not IsHeaderOnlyMode() then
            ScoopifyDB.uiHeight = math.floor(Clamp(frame:GetHeight() or DEFAULT_HEIGHT, MIN_HEIGHT, MAX_HEIGHT) + 0.5)
        end
    end
    UI:Layout()
end)

local function SetSizedFont(fs, size, flags)
    if not baseFont then return end
    fs:SetFont(baseFont, size, flags or "")
end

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
    local h = Clamp(tonumber(ScoopifyDB.uiHeight) or DEFAULT_HEIGHT, MIN_HEIGHT, MAX_HEIGHT)
    frame:SetSize(w, h)
end

-- Responsive layout based on live frame width & height
function UI:Layout()
    if not ScoopifyDB or not frame:IsShown() then return end

    local charData = ns:GetCharData()
    local currentStr = ns:FormatNumber(charData.currentScoops)
    local curDmgStr = ns:FormatNumber(charData.currentDamageScoops)
    local curHealStr = ns:FormatNumber(charData.currentHealScoops)
    local charStr = ns:FormatNumber(charData.scoops)
    local totalStr = ns:FormatNumber(ScoopifyDB.totalScoops)
    local mode = ScoopifyDB.displayMode or "all"
    local headerOnly = IsHeaderOnlyMode()

    local w = frame:GetWidth() or DEFAULT_WIDTH
    local h = frame:GetHeight() or DEFAULT_HEIGHT

    -- Header sizing responds smoothly when window is tall
    local headerH = headerOnly and 22 or Clamp(math.floor(h * 0.32), 20, 26)
    headerBg:SetHeight(headerH)
    local iconSz = Clamp(headerH - 8, 12, 16)
    headerIcon:SetSize(iconSz, iconSz)
    local btnSz = Clamp(headerH - 5, 15, 18)
    settingsBtn:SetSize(btnSz, btnSz)
    resetBtn:SetSize(btnSz, btnSz)
    minimizeBtn:SetSize(btnSz - 2, btnSz - 1)

    local headerFontSz = Clamp(math.floor(headerH * 0.54), 11, 14)
    SetSizedFont(headerTitle, headerFontSz, "OUTLINE")

    -- Compact header text when narrow so number never clips behind buttons
    local headerNum = (mode == "char" and charStr) or (mode == "total" and totalStr) or currentStr
    if w < 168 then
        headerTitle:SetText("|cffffffff" .. headerNum .. "|r")
    else
        headerTitle:SetText(L.ADDON_TITLE .. " |cffffffff" .. headerNum .. "|r")
    end

    -- Resize handle visibility
    if ScoopifyDB.lockUI then
        resizeBtn:Hide()
    else
        resizeBtn:Show()
    end

    if headerOnly then
        body:Hide()
        return
    end

    body:Show()
    local bodyH = math.max(18, h - headerH - 3)
    local padX = Clamp(math.floor(w * 0.035), 5, 10)
    local narrow = w < 172

    -- Hide optional elements before positioning active ones
    primaryRowBg:Hide()
    primaryRowAccent:Hide()
    primaryLabel:Hide()
    primaryValue:Hide()
    secondRowBg:Hide()
    secondRowAccent:Hide()
    secondLabel:Hide()
    secondValue:Hide()
    splitLeft:Hide()
    splitRight:Hide()
    secondaryLeft:Hide()
    secondaryRight:Hide()

    local dmgTag = narrow and "D" or L.HUD_DAMAGE_LABEL
    local healTag = narrow and "H" or L.HUD_HEAL_LABEL
    local charTag = narrow and "C" or L.HUD_CHAR_LABEL
    local totalTag = narrow and "G" or L.HUD_TOTAL_LABEL

    if mode == "split" then
        local showFooter = bodyH >= 48
        local footerH = showFooter and Clamp(math.floor(bodyH * 0.24), 13, 18) or 0
        local gap = 3
        local barsArea = math.max(24, bodyH - footerH - (showFooter and 8 or 6))
        local barH = math.max(12, math.floor((barsArea - gap) / 2))
        local barFontSz = Clamp(math.floor(barH * 0.65), 10, 16)

        primaryRowBg:ClearAllPoints()
        primaryRowBg:SetPoint("TOPLEFT", body, "TOPLEFT", padX, -3)
        primaryRowBg:SetPoint("TOPRIGHT", body, "TOPRIGHT", -padX, -3)
        primaryRowBg:SetHeight(barH)
        primaryRowBg:Show()

        primaryRowAccent:ClearAllPoints()
        primaryRowAccent:SetPoint("TOPLEFT", primaryRowBg, "TOPLEFT", 0, 0)
        primaryRowAccent:SetPoint("BOTTOMLEFT", primaryRowBg, "BOTTOMLEFT", 0, 0)
        primaryRowAccent:Show()

        primaryLabel:ClearAllPoints()
        primaryLabel:SetPoint("LEFT", primaryRowBg, "LEFT", 6, 0)
        SetSizedFont(primaryLabel, barFontSz, "")
        primaryLabel:SetText(narrow and dmgTag or L.HUD_DAMAGE_FULL)
        primaryLabel:Show()

        primaryValue:ClearAllPoints()
        primaryValue:SetPoint("RIGHT", primaryRowBg, "RIGHT", -6, 0)
        SetSizedFont(primaryValue, barFontSz, "OUTLINE")
        primaryValue:SetText(curDmgStr)
        primaryValue:Show()

        secondRowBg:ClearAllPoints()
        secondRowBg:SetPoint("TOPLEFT", primaryRowBg, "BOTTOMLEFT", 0, -gap)
        secondRowBg:SetPoint("TOPRIGHT", primaryRowBg, "BOTTOMRIGHT", 0, -gap)
        secondRowBg:SetHeight(barH)
        secondRowBg:Show()

        secondRowAccent:ClearAllPoints()
        secondRowAccent:SetPoint("TOPLEFT", secondRowBg, "TOPLEFT", 0, 0)
        secondRowAccent:SetPoint("BOTTOMLEFT", secondRowBg, "BOTTOMLEFT", 0, 0)
        secondRowAccent:Show()

        secondLabel:ClearAllPoints()
        secondLabel:SetPoint("LEFT", secondRowBg, "LEFT", 6, 0)
        SetSizedFont(secondLabel, barFontSz, "")
        secondLabel:SetText(narrow and healTag or L.HUD_HEAL_FULL)
        secondLabel:Show()

        secondValue:ClearAllPoints()
        secondValue:SetPoint("RIGHT", secondRowBg, "RIGHT", -6, 0)
        SetSizedFont(secondValue, barFontSz, "OUTLINE")
        secondValue:SetText(curHealStr)
        secondValue:Show()

        if showFooter then
            local footerFontSz = Clamp(math.floor(footerH * 0.72), 9, 13)
            SetSizedFont(secondaryLeft, footerFontSz, "")
            SetSizedFont(secondaryRight, footerFontSz, "")
            secondaryLeft:ClearAllPoints()
            secondaryLeft:SetPoint("BOTTOMLEFT", body, "BOTTOMLEFT", padX, 3)
            secondaryRight:ClearAllPoints()
            secondaryRight:SetPoint("BOTTOMRIGHT", body, "BOTTOMRIGHT", -padX - (ScoopifyDB.lockUI and 0 or 8), 3)
            secondaryLeft:SetText(charTag .. ": |cffffffff" .. charStr .. "|r")
            secondaryRight:SetText(totalTag .. ": |cffffd100" .. totalStr .. "|r")
            secondaryLeft:Show()
            secondaryRight:Show()
        end
    elseif mode == "both" then
        local rowFontSz = Clamp(math.floor(math.min(bodyH * 0.56, w * 0.068)), 10, 16)
        SetSizedFont(secondaryLeft, rowFontSz, "")
        SetSizedFont(secondaryRight, rowFontSz, "")
        secondaryLeft:ClearAllPoints()
        secondaryLeft:SetPoint("LEFT", body, "LEFT", padX, 0)
        secondaryRight:ClearAllPoints()
        secondaryRight:SetPoint("RIGHT", body, "RIGHT", -padX - (ScoopifyDB.lockUI and 0 or 6), 0)
        secondaryLeft:SetText(charTag .. ": |cffffffff" .. charStr .. "|r")
        secondaryRight:SetText(totalTag .. ": |cffffd100" .. totalStr .. "|r")
        secondaryLeft:Show()
        secondaryRight:Show()
    else
        local showSplit = (ScoopifyDB.trackDamage ~= false) and (ScoopifyDB.trackHeal ~= false)
        local rightInset = padX + (ScoopifyDB.lockUI and 0 or 6)

        if showSplit and w >= 290 and bodyH < 30 then
            -- Wide & flat single-row responsive layout
            local rowFontSz = Clamp(math.floor(bodyH * 0.54), 10, 14)
            SetSizedFont(splitLeft, rowFontSz, "")
            SetSizedFont(secondaryRight, rowFontSz, "")
            splitLeft:ClearAllPoints()
            splitLeft:SetPoint("LEFT", body, "LEFT", padX, 0)
            splitLeft:SetText("|cffffa64d" .. dmgTag .. ":|r |cffffffff" .. curDmgStr .. "|r  |cff4ce68a" .. healTag .. ":|r |cffffffff" .. curHealStr .. "|r")
            splitLeft:Show()

            secondaryRight:ClearAllPoints()
            secondaryRight:SetPoint("RIGHT", body, "RIGHT", -rightInset, 0)
            secondaryRight:SetText(charTag .. ": |cffffffff" .. charStr .. "|r  " .. totalTag .. ": |cffffd100" .. totalStr .. "|r")
            secondaryRight:Show()
        elseif showSplit then
            -- Balanced 2-row responsive layout scaling with window height & width
            local rowFontSz = Clamp(math.floor(math.min(bodyH * 0.34, w * 0.062)), 10, 16)
            SetSizedFont(splitLeft, rowFontSz, "")
            SetSizedFont(splitRight, rowFontSz, "")
            SetSizedFont(secondaryLeft, rowFontSz, "")
            SetSizedFont(secondaryRight, rowFontSz, "")

            local topOffset = math.floor(bodyH * 0.25)
            local botOffset = math.floor(bodyH * 0.25)

            splitLeft:ClearAllPoints()
            splitLeft:SetPoint("LEFT", body, "TOPLEFT", padX, -topOffset)
            splitRight:ClearAllPoints()
            splitRight:SetPoint("RIGHT", body, "TOPRIGHT", -rightInset, -topOffset)
            splitLeft:SetText("|cffffa64d" .. dmgTag .. ":|r |cffffffff" .. curDmgStr .. "|r")
            splitRight:SetText("|cff4ce68a" .. healTag .. ":|r |cffffffff" .. curHealStr .. "|r")
            splitLeft:Show()
            splitRight:Show()

            secondaryLeft:ClearAllPoints()
            secondaryLeft:SetPoint("LEFT", body, "BOTTOMLEFT", padX, botOffset)
            secondaryRight:ClearAllPoints()
            secondaryRight:SetPoint("RIGHT", body, "BOTTOMRIGHT", -rightInset, botOffset)
            secondaryLeft:SetText(charTag .. ": |cffffffff" .. charStr .. "|r")
            secondaryRight:SetText(totalTag .. ": |cffffd100" .. totalStr .. "|r")
            secondaryLeft:Show()
            secondaryRight:Show()
        else
            local rowFontSz = Clamp(math.floor(math.min(bodyH * 0.56, w * 0.068)), 10, 16)
            SetSizedFont(secondaryLeft, rowFontSz, "")
            SetSizedFont(secondaryRight, rowFontSz, "")
            secondaryLeft:ClearAllPoints()
            secondaryLeft:SetPoint("LEFT", body, "LEFT", padX, 0)
            secondaryRight:ClearAllPoints()
            secondaryRight:SetPoint("RIGHT", body, "RIGHT", -rightInset, 0)
            secondaryLeft:SetText(charTag .. ": |cffffffff" .. charStr .. "|r")
            secondaryRight:SetText(totalTag .. ": |cffffd100" .. totalStr .. "|r")
            secondaryLeft:Show()
            secondaryRight:Show()
        end
    end
end

function UI:Update()
    if not ScoopifyDB or not ScoopifyDB.showUI then
        frame:Hide()
        return
    end
    frame:Show()

    local isMinimized = ScoopifyDB.minimized and true or false
    UpdateMinimizeButtonArt(isMinimized)

    if not isResizing then
        local targetW = Clamp(tonumber(ScoopifyDB.uiWidth) or DEFAULT_WIDTH, MIN_WIDTH, MAX_WIDTH)
        local targetH
        if IsHeaderOnlyMode() then
            targetH = 24
        else
            local savedH = tonumber(ScoopifyDB.uiHeight) or DEFAULT_HEIGHT
            local mode = ScoopifyDB.displayMode or "all"
            local minModeH = (mode == "split") and 64 or MIN_HEIGHT
            targetH = Clamp(math.max(savedH, minModeH), MIN_HEIGHT, MAX_HEIGHT)
        end
        frame:SetSize(targetW, targetH)
    end

    if ScoopifyDB.active then
        frame:SetAlpha(1)
    else
        frame:SetAlpha(0.55)
    end

    self:Layout()
end

frame:SetScript("OnSizeChanged", function()
    UI:Layout()
end)

function UI:Flash(isRecord, kind)
    if not frame:IsShown() then return end
    flashToken = flashToken + 1
    local myToken = flashToken
    local isHeal = (kind == "heal")

    if body:IsShown() then
        local targetGlow = (isHeal and secondRowBg:IsShown()) and flashGlowHeal or flashGlow
        if isRecord then
            targetGlow:SetColorTexture(1, 0.82, 0.1, 0.38)
            frame:SetBackdropBorderColor(unpack(BORDER_ACTIVE))
        elseif isHeal then
            targetGlow:SetColorTexture(0.2, 0.9, 0.45, 0.28)
            frame:SetBackdropBorderColor(0.25, 0.85, 0.48, 0.95)
        else
            local r, g, b = ns:HexToRGB(ScoopifyDB and ScoopifyDB.color)
            targetGlow:SetColorTexture(r, g, b, 0.22)
            frame:SetBackdropBorderColor(r, g, b, 0.95)
        end
        targetGlow:Show()
    end

    if isRecord then
        headerTitle:SetTextColor(1, 0.96, 0.55)
    elseif isHeal then
        headerTitle:SetTextColor(0.4, 1, 0.65)
    else
        headerTitle:SetTextColor(1, 0.95, 0.6)
    end

    if C_Timer and C_Timer.After then
        C_Timer.After(isRecord and 0.65 or 0.25, function()
            if myToken ~= flashToken then return end
            flashGlow:Hide()
            flashGlowHeal:Hide()
            if not isResizing then
                frame:SetBackdropBorderColor(unpack(BORDER_NORMAL))
            end
            headerTitle:SetTextColor(1, 0.82, 0)
        end)
    end
end

frame:SetScript("OnDragStart", function(self)
    if not ScoopifyDB or not ScoopifyDB.showUI or ScoopifyDB.lockUI then return end
    self:StartMoving()
    self:SetBackdropBorderColor(unpack(BORDER_ACTIVE))
end)

frame:SetScript("OnDragStop", function(self)
    self:StopMovingOrSizing()
    self:SetBackdropBorderColor(unpack(BORDER_NORMAL))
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
UI.resetButton = resetBtn
UI.settingsButton = settingsBtn
UI.minimizeButton = minimizeBtn
UI.resizeButton = resizeBtn
