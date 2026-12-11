local addonName, ns = ...
local L = ns.L

local UI = {}
ns.UI = UI

local ICON_PATH = "Interface\\AddOns\\" .. addonName .. "\\Media\\Icon"
local ICON_ROSE_PATH = "Interface\\AddOns\\" .. addonName .. "\\Media\\IconRose"
local MIN_WIDTH, MAX_WIDTH, DEFAULT_WIDTH = 164, 420, 248
local PAD = 8
local MENU_HEIGHT = 24
local COMPACT_HEIGHT = 28
local FOOTER_HEIGHT = 18
local HOVER_HIDE_DELAY = 0.08

local COLOR_SCHEMES = {
    classic = {
        icon = ICON_PATH,
        iconTint = { 1, 1, 1 },
        bg = { 0.03, 0.03, 0.03, 0.88 },
        menuBg = { 0.03, 0.03, 0.03, 0.94 },
        border = { 1, 1, 1, 1 },
        sheen = nil,
        menuSheen = nil,
        topLine = nil,
        menuLine = { 1, 0.82, 0, 0.25 },
        footerLine = { 1, 0.82, 0, 0.18 },
        titleColor = { 1, 0.82, 0 },
        pausedTagHex = "|cff999999",
        btnTint = { 1, 1, 1 },
        totalHex = "|cffffd100",
        dmgHex = "|cffffa64d",
        healHex = "|cff4ce68a",
        valueHex = "|cffffffff",
        mutedColor = { 0.5, 0.5, 0.5 },
        accHex = "|cffffd100",
        flashRecord = { 1, 0.82, 0.1, 0.28 },
        flashHeal = { 0.2, 0.9, 0.45, 0.22 },
        flashDamage = nil,
        ttHeader = nil,
        ttCurrent = { 0.3, 1, 0.5 },
        ttCharTotal = { 1, 0.82, 0 },
        ttDmgRec = { 1, 0.78, 0.45 },
        ttHealRec = { 0.35, 0.95, 0.55 },
        ttAccount = { 0.2, 0.85, 1 },
        ttAccRec = { 1, 0.82, 0 },
        ttSection = { 1, 0.82, 0 },
        ttBtn = { 1, 0.82, 0 },
    },
    velvet_rose = {
        icon = ICON_ROSE_PATH,
        iconTint = { 0.94, 0.84, 0.88 },
        bg = { 0.149, 0.075, 0.118, 0.92 },
        menuBg = { 0.122, 0.055, 0.094, 0.96 },
        border = { 0.902, 0.600, 0.710, 0.95 },
        sheen = { 0.969, 0.776, 0.851, 0.14 },
        menuSheen = { 0.969, 0.776, 0.851, 0.09 },
        topLine = { 0.969, 0.776, 0.851, 0.24 },
        menuLine = { 0.949, 0.655, 0.765, 0.48 },
        footerLine = { 0.949, 0.655, 0.765, 0.34 },
        titleColor = { 0.969, 0.776, 0.851 },
        pausedTagHex = "|cff9c7486",
        btnTint = { 0.949, 0.722, 0.808 },
        totalHex = "|cffF5C2D1",
        dmgHex = "|cffF47CA8",
        healHex = "|cff9EE6C8",
        valueHex = "|cffFFF5F8",
        mutedColor = { 0.788, 0.600, 0.678 },
        accHex = "|cffF7C6D9",
        flashRecord = { 0.980, 0.831, 0.722, 0.34 },
        flashHeal = { 0.620, 0.902, 0.784, 0.24 },
        flashDamage = { 0.949, 0.475, 0.659, 0.26 },
        ttHeader = { 0.957, 0.604, 0.757 },
        ttCurrent = { 0.969, 0.722, 0.816 },
        ttCharTotal = { 0.961, 0.761, 0.820 },
        ttDmgRec = { 0.957, 0.486, 0.659 },
        ttHealRec = { 0.620, 0.902, 0.784 },
        ttAccount = { 0.961, 0.816, 0.722 },
        ttAccRec = { 0.969, 0.776, 0.851 },
        ttSection = { 0.949, 0.655, 0.765 },
        ttBtn = { 0.969, 0.776, 0.851 },
    },
    vivid_rose = {
        icon = ICON_ROSE_PATH,
        iconTint = { 1, 1, 1 },
        bg = { 0.361, 0.082, 0.239, 0.92 },
        menuBg = { 0.282, 0.055, 0.184, 0.96 },
        border = { 1.0, 0.361, 0.659, 0.98 },
        sheen = { 1.0, 0.541, 0.769, 0.26 },
        menuSheen = { 1.0, 0.541, 0.769, 0.16 },
        topLine = { 1.0, 0.761, 0.878, 0.38 },
        menuLine = { 1.0, 0.502, 0.749, 0.68 },
        footerLine = { 1.0, 0.549, 0.776, 0.48 },
        titleColor = { 1.0, 0.839, 0.925 },
        pausedTagHex = "|cffc98aa8",
        btnTint = { 1.0, 0.702, 0.855 },
        totalHex = "|cffFFE2B8",
        dmgHex = "|cffFF77BD",
        healHex = "|cff72F5C8",
        valueHex = "|cffffffff",
        mutedColor = { 0.949, 0.659, 0.808 },
        accHex = "|cffFFE2B8",
        flashRecord = { 1.0, 0.824, 0.588, 0.38 },
        flashHeal = { 0.392, 0.961, 0.765, 0.30 },
        flashDamage = { 1.0, 0.302, 0.651, 0.34 },
        ttHeader = { 1.0, 0.467, 0.741 },
        ttCurrent = { 1.0, 0.682, 0.847 },
        ttCharTotal = { 1.0, 0.886, 0.722 },
        ttDmgRec = { 1.0, 0.467, 0.741 },
        ttHealRec = { 0.447, 0.961, 0.784 },
        ttAccount = { 1.0, 0.886, 0.722 },
        ttAccRec = { 1.0, 0.886, 0.722 },
        ttSection = { 1.0, 0.541, 0.780 },
        ttBtn = { 1.0, 0.839, 0.925 },
    },
}

local function GetScheme()
    local key = ns.GetColorScheme and ns:GetColorScheme() or "classic"
    return COLOR_SCHEMES[key] or COLOR_SCHEMES.classic
end

local function SetBackdropTint(target, bg, border)
    if target.SetBackdropColor then
        target:SetBackdropColor(bg[1], bg[2], bg[3], bg[4])
    elseif target.NineSlice and target.NineSlice.SetCenterColor then
        target.NineSlice:SetCenterColor(bg[1], bg[2], bg[3], bg[4])
    end
    if border then
        if target.SetBackdropBorderColor then
            target:SetBackdropBorderColor(border[1], border[2], border[3], border[4])
        elseif target.NineSlice and target.NineSlice.SetBorderColor then
            target.NineSlice:SetBorderColor(border[1], border[2], border[3], border[4])
        end
    end
end

local function ApplyVerticalFade(tex, color)
    if not color then
        tex:Hide()
        return
    end
    local r, g, b, topAlpha = color[1], color[2], color[3], color[4]
    tex:SetColorTexture(1, 1, 1, 1)
    local createColor = _G and _G.CreateColor
    if tex.SetGradient and type(createColor) == "function" then
        local ok = pcall(tex.SetGradient, tex, "VERTICAL", createColor(r, g, b, 0), createColor(r, g, b, topAlpha))
        if ok then
            tex:Show()
            return
        end
    end
    if tex.SetGradientAlpha then
        local ok = pcall(tex.SetGradientAlpha, tex, "VERTICAL", r, g, b, 0, r, g, b, topAlpha)
        if ok then
            tex:Show()
            return
        end
    end
    tex:SetColorTexture(r, g, b, topAlpha * 0.65)
    tex:Show()
end

local function TintButtonTexture(btn, tint)
    if not btn or not btn.GetNormalTexture then return end
    local tex = btn:GetNormalTexture()
    if tex and tex.SetVertexColor then
        tex:SetVertexColor(tint[1], tint[2], tint[3], 1)
    end
end

local TEXTURE = {
    play = "Interface\\Buttons\\UI-SpellbookIcon-NextPage-Up",
    pause = "Interface\\TimeManager\\PauseButton",
    reset = "Interface\\TimeManager\\ResetButton",
    settings = "Interface\\Buttons\\UI-GuildButton-PublicNote-Up",
    highlight = "Interface\\Buttons\\UI-Common-MouseHilight",
}

local function Clamp(v, lo, hi)
    if v < lo then return lo end
    if v > hi then return hi end
    return v
end

local function ApplyTooltipBackdrop(target, bgAlpha)
    local modernBorder = TooltipBackdropTemplateMixin ~= nil
    if not modernBorder and target.SetBackdrop then
        target:SetBackdrop({
            bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
            edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
            edgeSize = 12,
            insets = { left = 3, right = 3, top = 3, bottom = 3 },
        })
    end
    if target.SetBackdropColor then
        target:SetBackdropColor(0.03, 0.03, 0.03, bgAlpha)
    end
end

-- GoldPerHour-style native WoW tooltip window frame (compact 1-line bar by default)
local modernBorder = TooltipBackdropTemplateMixin ~= nil
local frameTemplate = modernBorder and "TooltipBackdropTemplate" or "BackdropTemplate"

local frame = CreateFrame("Frame", "ScoopifyCounterFrame", UIParent, frameTemplate)
frame:SetSize(DEFAULT_WIDTH, COMPACT_HEIGHT)
frame:SetPoint("CENTER", 0, 150)
frame:SetClampedToScreen(true)
frame:SetMovable(true)
frame:SetResizable(true)
if frame.SetResizeBounds then
    frame:SetResizeBounds(MIN_WIDTH, COMPACT_HEIGHT, MAX_WIDTH, 200)
elseif frame.SetMinResize and frame.SetMaxResize then
    frame:SetMinResize(MIN_WIDTH, COMPACT_HEIGHT)
    frame:SetMaxResize(MAX_WIDTH, 200)
end
frame:EnableMouse(true)
frame:RegisterForDrag("LeftButton")
ApplyTooltipBackdrop(frame, 0.88)

-- Subtle satin top sheen & inner hairline (shown for Velvet Rose scheme)
local frameSheen = frame:CreateTexture(nil, "ARTWORK", nil, -2)
frameSheen:SetPoint("TOPLEFT", frame, "TOPLEFT", 3, -3)
frameSheen:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -3, -3)
frameSheen:SetHeight(16)
frameSheen:Hide()

local frameTopLine = frame:CreateTexture(nil, "ARTWORK", nil, -1)
frameTopLine:SetPoint("TOPLEFT", frame, "TOPLEFT", 4, -3)
frameTopLine:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -4, -3)
frameTopLine:SetHeight(1)
frameTopLine:Hide()

-- Auto-hiding hover menu bar attached flush above (or below near screen top) the main bar
local menuBar = CreateFrame("Frame", "ScoopifyMenuBar", frame, frameTemplate)
menuBar:SetHeight(MENU_HEIGHT)
menuBar:SetClampedToScreen(true)
menuBar:EnableMouse(true)
menuBar:RegisterForDrag("LeftButton")
menuBar:SetFrameLevel(frame:GetFrameLevel() + 2)
ApplyTooltipBackdrop(menuBar, 0.94)
menuBar:Hide()

local menuSheen = menuBar:CreateTexture(nil, "ARTWORK", nil, -2)
menuSheen:SetPoint("TOPLEFT", menuBar, "TOPLEFT", 3, -3)
menuSheen:SetPoint("TOPRIGHT", menuBar, "TOPRIGHT", -3, -3)
menuSheen:SetHeight(12)
menuSheen:Hide()

local menuLine = menuBar:CreateTexture(nil, "ARTWORK", nil, -1)
menuLine:SetHeight(1)
menuLine:SetColorTexture(1, 0.82, 0, 0.25)

local isResizing = false
local isDragging = false
local isHovered = false
local hoverToken = 0
local flashToken = 0

local HandleHoverEnter
local HandleHoverLeave

local function IsMenuBelow()
    if frame.GetTop and UIParent and UIParent.GetTop then
        local top = frame:GetTop()
        local screenTop = UIParent:GetTop()
        if top and screenTop and (screenTop - top) < (MENU_HEIGHT + 4) then
            return true
        end
    end
    return false
end

local function PositionMenuBar()
    menuBar:ClearAllPoints()
    menuLine:ClearAllPoints()
    if IsMenuBelow() then
        menuBar:SetPoint("TOPLEFT", frame, "BOTTOMLEFT", 0, 2)
        menuBar:SetPoint("TOPRIGHT", frame, "BOTTOMRIGHT", 0, 2)
        menuLine:SetPoint("TOPLEFT", menuBar, "TOPLEFT", 3, -2)
        menuLine:SetPoint("TOPRIGHT", menuBar, "TOPRIGHT", -3, -2)
    else
        menuBar:SetPoint("BOTTOMLEFT", frame, "TOPLEFT", 0, -2)
        menuBar:SetPoint("BOTTOMRIGHT", frame, "TOPRIGHT", 0, -2)
        menuLine:SetPoint("BOTTOMLEFT", menuBar, "BOTTOMLEFT", 3, 2)
        menuLine:SetPoint("BOTTOMRIGHT", menuBar, "BOTTOMRIGHT", -3, 2)
    end
end

local function AttachButtonTooltip(btn, text)
    btn:SetScript("OnEnter", function(self)
        HandleHoverEnter()
        if not GameTooltip then return end
        local scheme = GetScheme()
        GameTooltip:SetOwner(self, IsMenuBelow() and "ANCHOR_BOTTOM" or "ANCHOR_TOP")
        GameTooltip:SetText(text, scheme.ttBtn[1], scheme.ttBtn[2], scheme.ttBtn[3], 1, true)
        GameTooltip:Show()
    end)
    btn:SetScript("OnLeave", function()
        if GameTooltip then GameTooltip:Hide() end
        HandleHoverLeave()
    end)
end

local function IconButton(parent, texture)
    local button = CreateFrame("Button", nil, parent)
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
    button:SetFrameLevel(parent:GetFrameLevel() + 2)
    return button
end

-- Right-side controls in menu bar: [Settings] [Pause/Play] [Reset] [Close]
local closeButton = CreateFrame("Button", nil, menuBar, "UIPanelCloseButton")
closeButton:SetSize(18, 18)
closeButton:SetPoint("RIGHT", menuBar, "RIGHT", -3, 0)
closeButton:SetFrameLevel(menuBar:GetFrameLevel() + 2)
AttachButtonTooltip(closeButton, L.BTN_TT_CLOSE)
closeButton:SetScript("OnClick", function()
    if not ScoopifyDB then return end
    ScoopifyDB.showUI = false
    ns:Print(L.HUD_CLOSE_HINT)
    ns:NotifyVisuals()
end)

local resetButton = IconButton(menuBar, TEXTURE.reset)
resetButton:SetPoint("RIGHT", closeButton, "LEFT", -1, 0)
AttachButtonTooltip(resetButton, L.BTN_TT_RESET)
resetButton:SetScript("OnClick", function()
    ns:ResetCurrent()
end)

local toggleButton = IconButton(menuBar, TEXTURE.pause)
toggleButton:SetPoint("RIGHT", resetButton, "LEFT", 0, 0)
AttachButtonTooltip(toggleButton, L.BTN_TT_TOGGLE)
toggleButton:SetScript("OnClick", function()
    if not ScoopifyDB then return end
    ScoopifyDB.active = not ScoopifyDB.active
    ns:Print(ScoopifyDB.active and L.ENABLED_MSG or L.DISABLED_MSG)
    ns:NotifyVisuals()
end)

local settingsButton = IconButton(menuBar, TEXTURE.settings)
settingsButton:SetSize(15, 15)
settingsButton:SetPoint("RIGHT", toggleButton, "LEFT", -2, 0)
AttachButtonTooltip(settingsButton, L.BTN_TT_SETTINGS)
settingsButton:SetScript("OnClick", function()
    if ns.Options and ns.Options.Open then
        ns.Options:Open()
    end
end)

local titleText = menuBar:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
titleText:SetPoint("LEFT", menuBar, "LEFT", PAD, 0)
titleText:SetPoint("RIGHT", settingsButton, "LEFT", -4, 0)
titleText:SetJustifyH("LEFT")
if titleText.SetWordWrap then titleText:SetWordWrap(false) end
titleText:SetText(L.ADDON_TITLE)

-- Subtle additive crit flash overlay inside the main bar
local flashOverlay = frame:CreateTexture(nil, "ARTWORK", nil, 3)
flashOverlay:SetPoint("TOPLEFT", frame, "TOPLEFT", 3, -3)
flashOverlay:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -3, 3)
flashOverlay:SetColorTexture(1, 0.82, 0, 0)
flashOverlay:SetBlendMode("ADD")
flashOverlay:Hide()

-- Compact Row 1: [Icon] Total: X   DMG: Y   HEAL: Z (all on a single line)
local statusIcon = frame:CreateTexture(nil, "OVERLAY")
statusIcon:SetSize(14, 14)
statusIcon:SetPoint("TOPLEFT", frame, "TOPLEFT", PAD, -7)
statusIcon:SetTexture(ICON_PATH)
statusIcon:SetTexCoord(0.08, 0.92, 0.08, 0.92)

local totalText = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
totalText:SetJustifyH("LEFT")
if totalText.SetWordWrap then totalText:SetWordWrap(false) end

local dmgText = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
dmgText:SetJustifyH("LEFT")
if dmgText.SetWordWrap then dmgText:SetWordWrap(false) end
dmgText:Hide()

local healText = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
healText:SetJustifyH("LEFT")
if healText.SetWordWrap then healText:SetWordWrap(false) end
healText:Hide()

local streakText = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
streakText:SetJustifyH("LEFT")
if streakText.SetWordWrap then streakText:SetWordWrap(false) end
streakText:Hide()

-- Optional Row 2: Crit Records (off by default, shown in tooltip)
local recordsLeft = frame:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
recordsLeft:SetJustifyH("LEFT")
recordsLeft:Hide()

local recordsRight = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
recordsRight:SetJustifyH("RIGHT")
recordsRight:Hide()

-- Optional Footer strip: Char / Account totals (off by default, shown in tooltip)
local footerLine = frame:CreateTexture(nil, "ARTWORK")
footerLine:SetHeight(1)
footerLine:SetColorTexture(1, 0.82, 0, 0.18)
footerLine:Hide()

local footerLeft = frame:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
footerLeft:SetPoint("BOTTOMLEFT", PAD, 5)
footerLeft:SetJustifyH("LEFT")
footerLeft:Hide()

local footerRight = frame:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
footerRight:SetPoint("BOTTOMRIGHT", -PAD, 5)
footerRight:SetJustifyH("RIGHT")
footerRight:Hide()

-- Subtle bottom-right horizontal resize grip (hidden when locked or auto-hidden idle)
local resizeButton = CreateFrame("Button", nil, frame)
resizeButton:SetSize(12, 12)
resizeButton:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -2, 2)
resizeButton:SetFrameLevel(frame:GetFrameLevel() + 4)
resizeButton:SetAlpha(0.45)
resizeButton:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
resizeButton:SetHighlightTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight")
resizeButton:SetPushedTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Down")
resizeButton:Hide()

local function IsPointerOverHUD()
    if isResizing or isDragging then return true end
    if frame.IsMouseOver and frame:IsMouseOver() then return true end
    if menuBar:IsShown() and menuBar.IsMouseOver and menuBar:IsMouseOver() then return true end
    if settingsButton.IsMouseOver and settingsButton:IsMouseOver() then return true end
    if toggleButton.IsMouseOver and toggleButton:IsMouseOver() then return true end
    if resetButton.IsMouseOver and resetButton:IsMouseOver() then return true end
    if closeButton.IsMouseOver and closeButton:IsMouseOver() then return true end
    if resizeButton:IsShown() and resizeButton.IsMouseOver and resizeButton:IsMouseOver() then return true end
    return false
end

local function UpdateMenuVisibility()
    if not ScoopifyDB or not frame:IsShown() then
        menuBar:Hide()
        resizeButton:Hide()
        return
    end

    local autoHide = ScoopifyDB.autoHideMenu ~= false
    local showMenu = (not autoHide) or isHovered or isResizing or isDragging
    if showMenu then
        PositionMenuBar()
        menuBar:Show()
    else
        menuBar:Hide()
    end

    local showResize = (not ScoopifyDB.lockUI) and ((not autoHide) or isHovered or isResizing)
    if showResize then
        resizeButton:Show()
    else
        resizeButton:Hide()
    end
end

HandleHoverEnter = function()
    hoverToken = hoverToken + 1
    isHovered = true
    UpdateMenuVisibility()
end

HandleHoverLeave = function()
    hoverToken = hoverToken + 1
    local myToken = hoverToken
    local function CheckOut()
        if myToken ~= hoverToken then return end
        if IsPointerOverHUD() then return end
        isHovered = false
        UpdateMenuVisibility()
    end
    if C_Timer and C_Timer.After then
        C_Timer.After(HOVER_HIDE_DELAY, CheckOut)
    else
        CheckOut()
    end
end

resizeButton:SetScript("OnEnter", function(self)
    HandleHoverEnter()
    self:SetAlpha(1)
end)
resizeButton:SetScript("OnLeave", function(self)
    if not isResizing then self:SetAlpha(0.45) end
    HandleHoverLeave()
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
    HandleHoverLeave()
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

function UI:ApplyColorScheme()
    local scheme = GetScheme()
    SetBackdropTint(frame, scheme.bg, scheme.border)
    SetBackdropTint(menuBar, scheme.menuBg, scheme.border)

    ApplyVerticalFade(frameSheen, scheme.sheen)
    ApplyVerticalFade(menuSheen, scheme.menuSheen)
    if scheme.topLine then
        frameTopLine:SetColorTexture(scheme.topLine[1], scheme.topLine[2], scheme.topLine[3], scheme.topLine[4])
        frameTopLine:Show()
    else
        frameTopLine:Hide()
    end

    menuLine:SetColorTexture(scheme.menuLine[1], scheme.menuLine[2], scheme.menuLine[3], scheme.menuLine[4])
    footerLine:SetColorTexture(scheme.footerLine[1], scheme.footerLine[2], scheme.footerLine[3], scheme.footerLine[4])

    if titleText.SetTextColor then
        titleText:SetTextColor(scheme.titleColor[1], scheme.titleColor[2], scheme.titleColor[3])
    end
    if recordsLeft.SetTextColor then
        recordsLeft:SetTextColor(scheme.mutedColor[1], scheme.mutedColor[2], scheme.mutedColor[3])
    end
    if footerLeft.SetTextColor then
        footerLeft:SetTextColor(scheme.mutedColor[1], scheme.mutedColor[2], scheme.mutedColor[3])
    end
    if footerRight.SetTextColor then
        footerRight:SetTextColor(scheme.mutedColor[1], scheme.mutedColor[2], scheme.mutedColor[3])
    end

    statusIcon:SetTexture(scheme.icon)
    if statusIcon.SetVertexColor and scheme.iconTint then
        statusIcon:SetVertexColor(scheme.iconTint[1], scheme.iconTint[2], scheme.iconTint[3], 1)
    end
    TintButtonTexture(settingsButton, scheme.btnTint)
    TintButtonTexture(toggleButton, scheme.btnTint)
    TintButtonTexture(resetButton, scheme.btnTint)
    TintButtonTexture(closeButton, scheme.btnTint)
    TintButtonTexture(resizeButton, scheme.btnTint)
end

function UI:Layout()
    if not ScoopifyDB or not frame:IsShown() then return end

    local scheme = GetScheme()
    local charData = ns:GetCharData()
    local currentCount = charData.currentScoops or 0
    local curDmg = charData.currentDamageScoops or 0
    local curHeal = charData.currentHealScoops or 0
    local charTotal = charData.scoops or 0
    local accTotal = ScoopifyDB.totalScoops or 0

    local w = Clamp(frame:GetWidth() or DEFAULT_WIDTH, MIN_WIDTH, MAX_WIDTH)
    local active = ScoopifyDB.active ~= false

    -- Active / paused visual feedback on icon, title, and controls
    if statusIcon.SetDesaturated then
        statusIcon:SetDesaturated(not active)
    end
    statusIcon:SetAlpha(active and 1 or 0.45)
    toggleButton:SetNormalTexture(active and TEXTURE.pause or TEXTURE.play)
    local schemeKey = ns.GetColorScheme and ns:GetColorScheme() or "classic"
    if UI._lastSchemeKey ~= schemeKey then
        UI._lastSchemeKey = schemeKey
        self:ApplyColorScheme()
    end

    if active then
        titleText:SetText(L.ADDON_TITLE)
    else
        titleText:SetText(L.ADDON_TITLE .. " " .. scheme.pausedTagHex .. L.HUD_PAUSED_TAG .. "|r")
    end

    if resetButton.SetEnabled then
        resetButton:SetEnabled(currentCount > 0)
    end

    local showCurrent = ScoopifyDB.showCurrent ~= false
    local showDmg = (ScoopifyDB.showDamage ~= false) and (ScoopifyDB.trackDamage ~= false)
    local showHeal = (ScoopifyDB.showHeal ~= false) and (ScoopifyDB.trackHeal ~= false)
    local showRecords = ScoopifyDB.showRecords == true
    local showChar = ScoopifyDB.showCharTotal == true
    local showAcc = ScoopifyDB.showAccountTotal == true
    local showFooter = showChar or showAcc

    -- 1) Single-line Total / DMG / HEAL bar
    local statItems = {}
    local statAlpha = active and 1 or 0.65

    if showCurrent then
        totalText:SetText(scheme.totalHex .. L.HUD_TOTAL_LABEL .. ":|r " .. scheme.valueHex .. ns:FormatNumber(currentCount) .. "|r")
        totalText:SetAlpha(statAlpha)
        totalText:Show()
        statItems[#statItems + 1] = totalText
    elseif not showDmg and not showHeal then
        totalText:SetText(scheme.totalHex .. L.ADDON_TITLE .. ":|r " .. scheme.valueHex .. ns:FormatNumber(currentCount) .. "|r")
        totalText:SetAlpha(statAlpha)
        totalText:Show()
        statItems[#statItems + 1] = totalText
    else
        totalText:Hide()
    end

    if showDmg then
        dmgText:SetText(scheme.dmgHex .. L.HUD_DAMAGE_LABEL .. ":|r " .. scheme.valueHex .. ns:FormatNumber(curDmg) .. "|r")
        dmgText:SetAlpha(statAlpha)
        dmgText:Show()
        statItems[#statItems + 1] = dmgText
    else
        dmgText:Hide()
    end

    if showHeal then
        healText:SetText(scheme.healHex .. L.HUD_HEAL_LABEL .. ":|r " .. scheme.valueHex .. ns:FormatNumber(curHeal) .. "|r")
        healText:SetAlpha(statAlpha)
        healText:Show()
        statItems[#statItems + 1] = healText
    else
        healText:Hide()
    end

    if ScoopifyDB.showStreak == true then
        streakText:SetText(scheme.totalHex .. L.HUD_STREAK_LABEL .. ":|r " .. scheme.valueHex .. tostring(ns.currentStreak or 0) .. "x|r")
        streakText:SetAlpha(statAlpha)
        streakText:Show()
        statItems[#statItems + 1] = streakText
    else
        streakText:Hide()
    end

    local leftStart = PAD + 14 + 6
    local rightPad = PAD + (ScoopifyDB.lockUI and 0 or 8)
    local minGap = 10
    local sumW = 0
    for i = 1, #statItems do
        local sw = statItems[i].GetStringWidth and statItems[i]:GetStringWidth() or 48
        sumW = sumW + sw
    end

    local minNeeded = leftStart + sumW + math.max(0, #statItems - 1) * minGap + rightPad
    if not isResizing and w < minNeeded then
        w = Clamp(math.ceil(minNeeded), MIN_WIDTH, MAX_WIDTH)
        frame:SetWidth(w)
    end

    local avail = math.max(0, w - leftStart - rightPad)
    local gap = minGap
    if #statItems > 1 then
        gap = math.max(minGap, math.floor((avail - sumW) / (#statItems - 1)))
    end

    for i = 1, #statItems do
        local fs = statItems[i]
        fs:ClearAllPoints()
        if i == 1 then
            fs:SetPoint("LEFT", statusIcon, "RIGHT", 6, 0)
        else
            fs:SetPoint("LEFT", statItems[i - 1], "RIGHT", gap, 0)
        end
    end

    local y = COMPACT_HEIGHT
    local narrow = w < 190

    -- 2) Optional Records row (off by default; always available in tooltip)
    if showRecords then
        recordsLeft:ClearAllPoints()
        recordsLeft:SetPoint("TOPLEFT", frame, "TOPLEFT", PAD, -y)
        recordsLeft:SetText(L.HUD_RECORDS_LABEL .. ":")
        recordsLeft:Show()

        recordsRight:ClearAllPoints()
        recordsRight:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -PAD, -y)
        local parts = {}
        if ScoopifyDB.trackDamage ~= false then
            parts[#parts + 1] = scheme.dmgHex .. ns:FormatNumber(charData.record) .. "|r"
        end
        if ScoopifyDB.trackHeal ~= false then
            parts[#parts + 1] = scheme.healHex .. ns:FormatNumber(charData.recordHeal) .. "|r"
        end
        recordsRight:SetText(table.concat(parts, " / "))
        recordsRight:Show()
        y = y + 16
    else
        recordsLeft:Hide()
        recordsRight:Hide()
    end

    -- 3) Optional Footer strip (off by default; always available in tooltip)
    if showFooter then
        local footerPadRight = PAD + (ScoopifyDB.lockUI and 0 or 8)
        footerLine:ClearAllPoints()
        footerLine:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", PAD, FOOTER_HEIGHT + 4)
        footerLine:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -PAD, FOOTER_HEIGHT + 4)
        footerLine:Show()

        if showChar then
            footerLeft:ClearAllPoints()
            footerLeft:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", PAD, 5)
            footerLeft:SetText(L.HUD_CHAR_LABEL .. ": " .. scheme.valueHex .. ns:FormatNumber(charTotal) .. "|r")
            footerLeft:Show()
        else
            footerLeft:Hide()
        end

        if showAcc then
            footerRight:ClearAllPoints()
            footerRight:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -footerPadRight, 5)
            local label = narrow and L.HUD_TOTAL_LABEL or L.HUD_ACCOUNT_LABEL
            footerRight:SetText(label .. ": " .. scheme.accHex .. ns:FormatNumber(accTotal) .. "|r")
            footerRight:Show()
        else
            footerRight:Hide()
        end

        y = y + FOOTER_HEIGHT + 6
    else
        footerLine:Hide()
        footerLeft:Hide()
        footerRight:Hide()
    end

    frame:SetHeight(math.max(COMPACT_HEIGHT, y))
    UpdateMenuVisibility()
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

frame:SetScript("OnHide", function()
    isHovered = false
    isDragging = false
    isResizing = false
    menuBar:Hide()
    resizeButton:Hide()
end)

function UI:Flash(isRecord, kind)
    if not frame:IsShown() then return end
    flashToken = flashToken + 1
    local myToken = flashToken
    local isHeal = (kind == "heal")
    local scheme = GetScheme()

    if isRecord then
        local c = scheme.flashRecord
        flashOverlay:SetColorTexture(c[1], c[2], c[3], c[4])
    elseif isHeal then
        local c = scheme.flashHeal
        flashOverlay:SetColorTexture(c[1], c[2], c[3], c[4])
    elseif scheme.flashDamage then
        local c = scheme.flashDamage
        flashOverlay:SetColorTexture(c[1], c[2], c[3], c[4])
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

local function BeginDrag()
    if not ScoopifyDB or not ScoopifyDB.showUI or ScoopifyDB.lockUI then return end
    isDragging = true
    if GameTooltip then GameTooltip:Hide() end
    frame:StartMoving()
end

local function EndDrag()
    frame:StopMovingOrSizing()
    if ScoopifyDB then
        local point, _, relativePoint, xOfs, yOfs = frame:GetPoint()
        ScoopifyDB.uiPoint = point
        ScoopifyDB.uiRelativePoint = relativePoint
        ScoopifyDB.uiX = xOfs
        ScoopifyDB.uiY = yOfs
    end
    isDragging = false
    PositionMenuBar()
    HandleHoverLeave()
end

local function HandleRightClick(_, button)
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
end

frame:SetScript("OnDragStart", BeginDrag)
frame:SetScript("OnDragStop", EndDrag)
frame:SetScript("OnMouseUp", HandleRightClick)

menuBar:SetScript("OnDragStart", BeginDrag)
menuBar:SetScript("OnDragStop", EndDrag)
menuBar:SetScript("OnMouseUp", HandleRightClick)
menuBar:SetScript("OnEnter", function()
    HandleHoverEnter()
end)
menuBar:SetScript("OnLeave", function()
    HandleHoverLeave()
end)

local function ShowMainTooltip(owner)
    if not GameTooltip or not ScoopifyDB then return end
    local anchorOwner = owner
    local anchor = "ANCHOR_BOTTOM"
    if IsMenuBelow() then
        anchor = "ANCHOR_TOP"
    elseif frame.GetBottom and UIParent and UIParent.GetHeight then
        local bottom = frame:GetBottom()
        local screenH = UIParent:GetHeight()
        if bottom and screenH and bottom < (screenH * 0.45) then
            anchor = "ANCHOR_TOP"
            if menuBar:IsShown() then
                anchorOwner = menuBar
            end
        end
    end
    GameTooltip:SetOwner(anchorOwner, anchor)
    GameTooltip:ClearLines()

    local scheme = GetScheme()
    local charData, currentKey = ns:GetCharData()
    local r, g, b
    if scheme.ttHeader then
        r, g, b = scheme.ttHeader[1], scheme.ttHeader[2], scheme.ttHeader[3]
    else
        r, g, b = ns:HexToRGB(ScoopifyDB.color)
    end
    GameTooltip:AddLine(L.TT_HEADER, r, g, b)
    if not ScoopifyDB.active then
        GameTooltip:AddLine(L.HUD_PAUSED_HINT, 1, 0.55, 0.35)
    end
    GameTooltip:AddLine(" ")

    GameTooltip:AddDoubleLine(L.TT_CURRENT .. ":", ns:FormatNumber(charData.currentScoops), 1, 1, 1, scheme.ttCurrent[1], scheme.ttCurrent[2], scheme.ttCurrent[3])
    GameTooltip:AddDoubleLine("  " .. L.HUD_DAMAGE_FULL .. " / " .. L.HUD_HEAL_FULL .. ":",
        string.format(L.TT_BREAKDOWN, ns:FormatNumber(charData.currentDamageScoops), ns:FormatNumber(charData.currentHealScoops)),
        0.75, 0.75, 0.75, 0.95, 0.95, 0.95)
    GameTooltip:AddDoubleLine(L.TT_SESSION .. ":", ns:FormatNumber(ns.sessionScoops), 0.8, 0.8, 0.8, 1, 1, 1)
    GameTooltip:AddLine(" ")

    GameTooltip:AddDoubleLine(L.TT_THIS_CHAR .. " (" .. charData.name .. "):", ns:FormatNumber(charData.scoops), 1, 1, 1, scheme.ttCharTotal[1], scheme.ttCharTotal[2], scheme.ttCharTotal[3])
    GameTooltip:AddDoubleLine("  " .. L.HUD_DAMAGE_FULL .. " / " .. L.HUD_HEAL_FULL .. ":",
        string.format(L.TT_BREAKDOWN, ns:FormatNumber(charData.damageScoops), ns:FormatNumber(charData.healScoops)),
        0.75, 0.75, 0.75, 0.95, 0.95, 0.95)
    GameTooltip:AddDoubleLine(L.TT_CHAR_RECORD .. ":", ns:FormatNumber(charData.record), 0.8, 0.8, 0.8, scheme.ttDmgRec[1], scheme.ttDmgRec[2], scheme.ttDmgRec[3])
    GameTooltip:AddDoubleLine(L.TT_CHAR_HEAL_RECORD .. ":", ns:FormatNumber(charData.recordHeal), 0.8, 0.8, 0.8, scheme.ttHealRec[1], scheme.ttHealRec[2], scheme.ttHealRec[3])

    GameTooltip:AddLine(" ")
    GameTooltip:AddDoubleLine(L.TT_ACCOUNT_TOTAL .. ":", ns:FormatNumber(ScoopifyDB.totalScoops), 1, 1, 1, scheme.ttAccount[1], scheme.ttAccount[2], scheme.ttAccount[3])
    GameTooltip:AddDoubleLine("  " .. L.HUD_DAMAGE_FULL .. " / " .. L.HUD_HEAL_FULL .. ":",
        string.format(L.TT_BREAKDOWN, ns:FormatNumber(ScoopifyDB.totalDamageScoops), ns:FormatNumber(ScoopifyDB.totalHealScoops)),
        0.75, 0.75, 0.75, 0.95, 0.95, 0.95)
    local globalRecStr = ns:FormatNumber(ScoopifyDB.recordPlayer)
    if ScoopifyDB.recordChar and ScoopifyDB.recordChar ~= "" then
        globalRecStr = globalRecStr .. " (" .. ScoopifyDB.recordChar .. ")"
    end
    GameTooltip:AddDoubleLine(L.TT_ACCOUNT_RECORD .. ":", globalRecStr, 0.8, 0.8, 0.8, scheme.ttAccRec[1], scheme.ttAccRec[2], scheme.ttAccRec[3])
    local globalHealRecStr = ns:FormatNumber(ScoopifyDB.recordHeal)
    if ScoopifyDB.recordHealChar and ScoopifyDB.recordHealChar ~= "" then
        globalHealRecStr = globalHealRecStr .. " (" .. ScoopifyDB.recordHealChar .. ")"
    end
    GameTooltip:AddDoubleLine(L.TT_ACCOUNT_HEAL_RECORD .. ":", globalHealRecStr, 0.8, 0.8, 0.8, scheme.ttHealRec[1], scheme.ttHealRec[2], scheme.ttHealRec[3])

    local chars = ns:GetSortedCharacters()
    if #chars > 1 then
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine(L.TT_TOP_CHARS, scheme.ttSection[1], scheme.ttSection[2], scheme.ttSection[3])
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
    if (ns.currentStreak or 0) > 0 or (charData.bestStreak or 0) > 0 then
        GameTooltip:AddDoubleLine(L.TT_STREAK .. ":",
            string.format("%d / %d", ns.currentStreak or 0, charData.bestStreak or 0),
            0.75, 0.75, 0.75, 1, 0.82, 0)
    end
    if (ns.sessionHits or 0) > 0 then
        local pct = ((ns.sessionCrits or 0) / ns.sessionHits) * 100
        GameTooltip:AddDoubleLine(L.TT_CRIT_RATE .. ":",
            string.format("%.1f%% (%d/%d)", pct, ns.sessionCrits or 0, ns.sessionHits),
            0.75, 0.75, 0.75, 0.9, 0.9, 1)
    end
    GameTooltip:AddDoubleLine(L.TT_SOUND_MODE .. ":", ns.Sounds:GetModeLabel(ScoopifyDB.soundMode), 0.75, 0.75, 0.75, 1, 1, 1)
    if ScoopifyDB.soundMode == "random" then
        local pool = ns.Sounds:GetEnabledPool()
        GameTooltip:AddDoubleLine(L.TT_ACTIVE_SOUND .. ":", string.format(L.TT_POOL_COUNT, #pool), 0.75, 0.75, 0.75, 1, 1, 1)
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
end

frame:SetScript("OnEnter", function(self)
    HandleHoverEnter()
    ShowMainTooltip(self)
end)

frame:SetScript("OnLeave", function()
    if GameTooltip then
        GameTooltip:Hide()
    end
    HandleHoverLeave()
end)

-- On-Screen Record Splash Banner (CritMatic / Critline style)
local recordBanner
local bannerHideAt = 0

local function EnsureRecordBanner()
    if recordBanner then return recordBanner end
    local b = CreateFrame("Frame", "ScoopifyRecordBanner", UIParent, frameTemplate)
    b:SetSize(310, 58)
    b:SetPoint("TOP", UIParent, "TOP", 0, -170)
    b:SetFrameStrata("DIALOG")
    b:SetMovable(true)
    b:SetClampedToScreen(true)
    b:EnableMouse(true)
    b:RegisterForDrag("LeftButton")
    b:SetScript("OnDragStart", function(self) self:StartMoving() end)
    b:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        local p, _, rp, x, y = self:GetPoint()
        if ScoopifyDB and p then
            ScoopifyDB.bannerPos = { p, rp, x, y }
        end
    end)
    b:SetScript("OnMouseUp", function(self, btn)
        if btn == "RightButton" then self:Hide() end
    end)
    ApplyTooltipBackdrop(b, 0.92)

    local icon = b:CreateTexture(nil, "ARTWORK")
    icon:SetSize(36, 36)
    icon:SetPoint("LEFT", 12, 0)
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    b.icon = icon

    local title = b:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    title:SetPoint("TOPLEFT", icon, "TOPRIGHT", 10, -2)
    title:SetPoint("TOPRIGHT", -10, -2)
    title:SetJustifyH("LEFT")
    b.title = title

    local detail = b:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    detail:SetPoint("BOTTOMLEFT", icon, "BOTTOMRIGHT", 10, 3)
    detail:SetPoint("BOTTOMRIGHT", -10, 3)
    detail:SetJustifyH("LEFT")
    detail:SetWordWrap(false)
    b.detail = detail

    b:SetScript("OnUpdate", function(self)
        local now = GetTime and GetTime() or 0
        if bannerHideAt > 0 and now >= bannerHideAt then
            bannerHideAt = 0
            self:Hide()
        elseif bannerHideAt > 0 and (bannerHideAt - now) < 0.5 then
            self:SetAlpha(math.max(0, (bannerHideAt - now) / 0.5))
        else
            self:SetAlpha(1)
        end
    end)
    b:Hide()
    recordBanner = b
    UI.recordBanner = b
    return b
end

function UI:ShowRecordBanner(kind, spellName, amount, destName, spellID)
    local b = EnsureRecordBanner()
    if ScoopifyDB and type(ScoopifyDB.bannerPos) == "table" then
        b:ClearAllPoints()
        b:SetPoint(ScoopifyDB.bannerPos[1], UIParent, ScoopifyDB.bannerPos[2], ScoopifyDB.bannerPos[3], ScoopifyDB.bannerPos[4])
    end
    local iconTex = "Interface\\AddOns\\Scoopify\\Media\\Icon"
    if spellID and C_Spell and C_Spell.GetSpellTexture then
        local ok, tex = pcall(C_Spell.GetSpellTexture, spellID)
        if ok and tex then iconTex = tex end
    elseif spellID and GetSpellTexture then
        local ok, tex = pcall(GetSpellTexture, spellID)
        if ok and tex then iconTex = tex end
    end
    b.icon:SetTexture(iconTex)
    local isHeal = (kind == "heal")
    b.title:SetText(isHeal and L.BANNER_NEW_HEAL_RECORD or L.BANNER_NEW_DMG_RECORD)
    if isHeal then
        b.title:SetTextColor(0.30, 0.95, 0.55)
        SetBackdropTint(b, { 0.04, 0.12, 0.08, 0.94 }, { 0.30, 0.95, 0.55, 0.95 })
    else
        b.title:SetTextColor(1.0, 0.82, 0.15)
        SetBackdropTint(b, { 0.10, 0.08, 0.03, 0.94 }, { 1.0, 0.82, 0.15, 0.95 })
    end
    local line = (spellName and spellName ~= "" and (spellName .. " — ") or "") .. ns:FormatNumber(amount or 0)
    if type(destName) == "string" and destName ~= "" then
        line = line .. " (" .. destName .. ")"
    end
    b.detail:SetText(line)
    b:SetAlpha(1)
    bannerHideAt = (GetTime and GetTime() or 0) + 3.0
    b:Show()
end

function UI:ShowStreakBanner(streak)
    local b = EnsureRecordBanner()
    b.icon:SetTexture("Interface\\AddOns\\Scoopify\\Media\\Icon")
    b.title:SetText(string.format(L.BANNER_STREAK, streak or 0))
    b.title:SetTextColor(1.0, 0.72, 0.20)
    SetBackdropTint(b, { 0.12, 0.06, 0.03, 0.94 }, { 1.0, 0.72, 0.20, 0.95 })
    b.detail:SetText(L.ADDON_TITLE)
    b:SetAlpha(1)
    bannerHideAt = (GetTime and GetTime() or 0) + 2.2
    b:Show()
end

-- Optional Minimap Button & LibDataBroker-1.1 (LDB)
local minimapBtn
local ldbObj

local function PlaceMinimapButton(btn, angle)
    if not btn or not Minimap then return end
    local rad = math.rad(angle or 150)
    local r = ((Minimap.GetWidth and Minimap:GetWidth()) or 140) / 2 + 6
    btn:ClearAllPoints()
    btn:SetPoint("CENTER", Minimap, "CENTER", math.cos(rad) * r, math.sin(rad) * r)
end

function UI:SyncLauncher()
    if not ScoopifyDB then return end
    if ScoopifyDB.minimapButton and Minimap then
        if not minimapBtn then
            local b = CreateFrame("Button", "ScoopifyMinimapButton", Minimap)
            b:SetSize(31, 31)
            b:SetFrameStrata("MEDIUM")
            b:SetFrameLevel(8)
            b:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
            if b.RegisterForClicks then b:RegisterForClicks("LeftButtonUp", "RightButtonUp") end
            b:RegisterForDrag("LeftButton")
            local bg = b:CreateTexture(nil, "BACKGROUND")
            bg:SetSize(20, 20); bg:SetPoint("CENTER")
            bg:SetTexture("Interface\\Minimap\\UI-Minimap-Background")
            local icon = b:CreateTexture(nil, "ARTWORK")
            icon:SetSize(18, 18); icon:SetPoint("CENTER")
            icon:SetTexture("Interface\\AddOns\\Scoopify\\Media\\Icon")
            icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
            local border = b:CreateTexture(nil, "OVERLAY")
            border:SetSize(53, 53); border:SetPoint("TOPLEFT")
            border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
            local dragging = false
            b:SetScript("OnDragStart", function(self)
                dragging = true
                self:SetScript("OnUpdate", function()
                    if not dragging or not Minimap.GetCenter or not GetCursorPosition then return end
                    local mx, my = Minimap:GetCenter()
                    local scale = (Minimap.GetEffectiveScale and Minimap:GetEffectiveScale()) or 1
                    local cx, cy = GetCursorPosition()
                    if mx and my and cx and cy then
                        local angle = math.deg(math.atan2(cy / scale - my, cx / scale - mx))
                        ScoopifyDB.minimapAngle = angle
                        PlaceMinimapButton(self, angle)
                    end
                end)
            end)
            b:SetScript("OnDragStop", function(self) dragging = false; self:SetScript("OnUpdate", nil) end)
            b:SetScript("OnHide", function(self) dragging = false; self:SetScript("OnUpdate", nil) end)
            b:SetScript("OnClick", function(_, btn)
                if btn == "RightButton" then
                    if ns.Options and ns.Options.Open then ns.Options:Open() end
                else
                    ScoopifyDB.showUI = not ScoopifyDB.showUI
                    ns:NotifyVisuals()
                end
            end)
            b:SetScript("OnEnter", function(self) Scoopify_OnAddonCompartmentEnter(nil, self) end)
            b:SetScript("OnLeave", function() if GameTooltip and GameTooltip:IsOwned(b) then GameTooltip:Hide() end end)
            minimapBtn = b
            UI.minimapButton = b
        end
        PlaceMinimapButton(minimapBtn, ScoopifyDB.minimapAngle or 150)
        minimapBtn:Show()
    elseif minimapBtn then
        minimapBtn:Hide()
    end

    if not ldbObj and type(LibStub) == "function" then
        local ok, ldb = pcall(LibStub, "LibDataBroker-1.1", true)
        if ok and type(ldb) == "table" and type(ldb.NewDataObject) == "function" then
            ldbObj = ldb:NewDataObject("Scoopify", {
                type = "data source",
                text = "Scoopify",
                label = "Scoopify",
                icon = "Interface\\AddOns\\Scoopify\\Media\\Icon",
                OnClick = function(_, btn)
                    Scoopify_OnAddonCompartmentClick(nil, btn)
                end,
            })
        end
    end
    if ldbObj then
        local c = ns:GetCharData()
        ldbObj.text = ns:FormatNumber(c.currentScoops or 0) .. " Crits"
    end
end

local origUpdate = UI.Update
function UI:Update()
    origUpdate(self)
    self:SyncLauncher()
end

UI.frame = frame
UI.menuBar = menuBar
UI.statusIcon = statusIcon
UI.frameSheen = frameSheen
UI.flashOverlay = flashOverlay
UI.totalText = totalText
UI.dmgText = dmgText
UI.healText = healText
UI.footerLine = footerLine
UI.footerLeft = footerLeft
UI.footerRight = footerRight
UI.resetButton = resetButton
UI.toggleButton = toggleButton
UI.settingsButton = settingsButton
UI.closeButton = closeButton
UI.resizeButton = resizeButton
