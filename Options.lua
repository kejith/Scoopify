local _, ns = ...
local L = ns.L

local Options = {}
ns.Options = Options

local optionsCategory = nil
local panel = nil
local content = nil
local refreshCallbacks = {}
local sectionHeaders = {}
local summaryText = nil
local poolContainer = nil
local customSectionAnchor = nil
local customContainer = nil
local countersSectionAnchor = nil
local popupMenu = nil

-- Confirmation dialogs
if StaticPopupDialogs then
    StaticPopupDialogs["SCOOPIFY_CONFIRM_RESET_CHAR"] = {
        text = "%s",
        button1 = YES or "Yes",
        button2 = NO or "No",
        OnAccept = function()
            ns:ResetCharacter()
        end,
        timeout = 0,
        whileDead = true,
        hideOnEscape = true,
        preferredIndex = 3,
    }

    StaticPopupDialogs["SCOOPIFY_CONFIRM_RESET_ALL"] = {
        text = L.CONFIRM_RESET_ALL,
        button1 = YES or "Yes",
        button2 = NO or "No",
        OnAccept = function()
            ns:ResetAll()
        end,
        timeout = 0,
        whileDead = true,
        hideOnEscape = true,
        preferredIndex = 3,
    }
end

local function HidePopupMenu()
    if popupMenu then
        popupMenu:Hide()
    end
end

local function ApplyPopupTheme()
    if not popupMenu then return end
    local scheme = ns.GetColorScheme and ns:GetColorScheme() or "classic"
    if scheme == "velvet_rose" then
        popupMenu:SetBackdropColor(0.122, 0.055, 0.094, 0.96)
        popupMenu:SetBackdropBorderColor(0.902, 0.600, 0.710, 1)
    elseif scheme == "vivid_rose" then
        popupMenu:SetBackdropColor(0.282, 0.055, 0.184, 0.96)
        popupMenu:SetBackdropBorderColor(1.0, 0.361, 0.659, 1)
    else
        popupMenu:SetBackdropColor(0.08, 0.09, 0.12, 0.96)
        popupMenu:SetBackdropBorderColor(0.5, 0.5, 0.55, 1)
    end
    for _, row in ipairs(popupMenu.rows or {}) do
        if row.bg then
            if scheme == "velvet_rose" then
                row.bg:SetColorTexture(0.902, 0.600, 0.710, 0.28)
            elseif scheme == "vivid_rose" then
                row.bg:SetColorTexture(1.0, 0.361, 0.659, 0.35)
            else
                row.bg:SetColorTexture(0.25, 0.45, 0.7, 0.45)
            end
        end
    end
end

local function ShowSoundPopup(anchor, items, selectedId, onSelect)
    if not popupMenu then
        popupMenu = CreateFrame("Frame", "ScoopifySoundPopupMenu", UIParent, "BackdropTemplate")
        popupMenu:SetFrameStrata("FULLSCREEN_DIALOG")
        popupMenu:SetClampedToScreen(true)
        popupMenu:SetBackdrop({
            bgFile = "Interface\\Buttons\\WHITE8X8",
            edgeFile = "Interface\\Buttons\\WHITE8X8",
            edgeSize = 1,
        })
        popupMenu.rows = {}
        popupMenu:EnableMouse(true)
        popupMenu:SetScript("OnHide", function(self)
            self.owner = nil
        end)
    end

    if popupMenu:IsShown() and popupMenu.owner == anchor then
        popupMenu:Hide()
        return
    end
    popupMenu.owner = anchor

    for _, row in ipairs(popupMenu.rows) do
        row:Hide()
    end

    local rowHeight = 20
    local maxVisible = math.min(#items, 18)
    local width = 230
    local scheme = ns.GetColorScheme and ns:GetColorScheme() or "classic"
    local selHex = (scheme == "velvet_rose" and "|cffF5C2D1* ")
        or (scheme == "vivid_rose" and "|cffFFE2B8* ")
        or "|cffFFD100* "

    for i = 1, maxVisible do
        local item = items[i]
        local row = popupMenu.rows[i]
        if not row then
            row = CreateFrame("Button", nil, popupMenu)
            row:SetHeight(rowHeight)
            row.bg = row:CreateTexture(nil, "BACKGROUND")
            row.bg:SetAllPoints()
            row.bg:SetColorTexture(0.25, 0.45, 0.7, 0.45)
            row.bg:Hide()

            row.label = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            row.label:SetPoint("LEFT", 8, 0)
            row.label:SetPoint("RIGHT", -8, 0)
            row.label:SetJustifyH("LEFT")

            row:SetScript("OnEnter", function(self) self.bg:Show() end)
            row:SetScript("OnLeave", function(self) self.bg:Hide() end)
            popupMenu.rows[i] = row
        end

        row:ClearAllPoints()
        row:SetPoint("TOPLEFT", popupMenu, "TOPLEFT", 4, -4 - (i - 1) * rowHeight)
        row:SetPoint("TOPRIGHT", popupMenu, "TOPRIGHT", -4, -4 - (i - 1) * rowHeight)

        local isSelected = (item.id == selectedId)
        row.label:SetText((isSelected and selHex or "  ") .. item.name .. (isSelected and "|r" or ""))
        row:SetScript("OnClick", function()
            popupMenu:Hide()
            onSelect(item.id)
        end)
        row:Show()
    end

    ApplyPopupTheme()
    popupMenu:SetSize(width, maxVisible * rowHeight + 8)
    popupMenu:ClearAllPoints()
    popupMenu:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -2)
    popupMenu:Show()
end

local function CreateSectionHeader(parent, text, y)
    local header = parent:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    header:SetPoint("TOPLEFT", 16, y)
    header:SetText(text)
    header:SetTextColor(1, 0.82, 0)

    local line = parent:CreateTexture(nil, "ARTWORK")
    line:SetPoint("TOPLEFT", 16, y - 16)
    line:SetPoint("TOPRIGHT", parent, "TOPRIGHT", -24, y - 16)
    line:SetHeight(1)
    line:SetColorTexture(1, 1, 1, 0.18)

    sectionHeaders[#sectionHeaders + 1] = { header = header, line = line }
    return y - 24
end

local function CreateCheckbox(parent, label, x, y, getFn, setFn)
    local cb = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
    cb:SetSize(24, 24)
    cb:SetPoint("TOPLEFT", x, y)
    cb.Text:SetFontObject("GameFontHighlight")
    cb.Text:SetText(label)
    cb:SetScript("OnClick", function(self)
        setFn(self:GetChecked() and true or false)
        ns:NotifyVisuals()
    end)
    refreshCallbacks[#refreshCallbacks + 1] = function()
        cb:SetChecked(getFn() and true or false)
    end
    return cb
end

local function CreateRadioRow(parent, labelText, y, options, getFn, setFn)
    local label = parent:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    label:SetPoint("TOPLEFT", 16, y)
    label:SetText(labelText)

    local cols = 3
    local buttons = {}
    for i, opt in ipairs(options) do
        local col = (i - 1) % cols
        local row = math.floor((i - 1) / cols)
        local cb = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
        cb:SetSize(22, 22)
        cb:SetPoint("TOPLEFT", 16 + col * 165, y - 18 - row * 24)
        cb.Text:SetFontObject("GameFontHighlightSmall")
        cb.Text:SetText(opt.text)
        cb.value = opt.value
        cb:SetScript("OnClick", function()
            setFn(opt.value)
            for _, other in ipairs(buttons) do
                other:SetChecked(other.value == opt.value)
            end
            ns:NotifyVisuals()
        end)
        buttons[i] = cb
    end

    refreshCallbacks[#refreshCallbacks + 1] = function()
        local current = getFn()
        for _, cb in ipairs(buttons) do
            cb:SetChecked(cb.value == current)
        end
    end
    local rows = math.max(1, math.ceil(#options / cols))
    return y - 22 - rows * 24
end

local function CreateSoundSelectorRow(parent, labelText, y, includeNone, getFn, setFn)
    local label = parent:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    label:SetPoint("TOPLEFT", 16, y - 4)
    label:SetWidth(140)
    label:SetJustifyH("LEFT")
    label:SetText(labelText)

    local btn = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    btn:SetSize(220, 22)
    btn:SetPoint("TOPLEFT", 160, y)
    btn:SetScript("OnClick", function(self)
        local list = ns.Sounds:GetAll()
        local items = {}
        if includeNone then
            items[#items + 1] = { id = "none", name = L.SOUND_NONE }
        end
        for _, entry in ipairs(list) do
            items[#items + 1] = { id = entry.id, name = entry.name }
        end
        ShowSoundPopup(self, items, getFn(), function(newId)
            setFn(newId)
            ns:NotifyVisuals()
        end)
    end)

    local testBtn = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    testBtn:SetSize(64, 22)
    testBtn:SetPoint("LEFT", btn, "RIGHT", 8, 0)
    testBtn:SetText(L.BTN_TEST)
    testBtn:SetScript("OnClick", function()
        local id = getFn()
        if id and id ~= "none" then
            ns.Sounds:PlayById(id, true)
        end
    end)

    refreshCallbacks[#refreshCallbacks + 1] = function()
        local id = getFn()
        btn:SetText(ns.Sounds:GetDisplayName(id))
    end

    return y - 28
end

local function RebuildPoolCheckboxes()
    if not poolContainer or not ScoopifyDB then return end
    poolContainer.checks = poolContainer.checks or {}
    for _, cb in ipairs(poolContainer.checks) do
        cb:Hide()
    end

    local list = ns.Sounds:GetAll()
    local cols = 2
    local rowHeight = 22
    local index = 0

    for _, entry in ipairs(list) do
        if not entry.isLSM then
            index = index + 1
            local cb = poolContainer.checks[index]
            if not cb then
                cb = CreateFrame("CheckButton", nil, poolContainer, "UICheckButtonTemplate")
                cb:SetSize(22, 22)
                cb.Text:SetFontObject("GameFontHighlightSmall")
                poolContainer.checks[index] = cb
            end
            local col = (index - 1) % cols
            local row = math.floor((index - 1) / cols)
            cb:ClearAllPoints()
            cb:SetPoint("TOPLEFT", col * 240, -row * rowHeight)
            cb.Text:SetText(entry.name)
            cb:SetChecked(ScoopifyDB.soundPool and ScoopifyDB.soundPool[entry.id] and true or false)
            cb:SetScript("OnClick", function(self)
                ScoopifyDB.soundPool = ScoopifyDB.soundPool or {}
                ScoopifyDB.soundPool[entry.id] = self:GetChecked() and true or nil
                ns:NotifyVisuals()
            end)
            cb:Show()
        end
    end

    local totalRows = math.max(1, math.ceil(index / cols))
    poolContainer:SetHeight(totalRows * rowHeight + 4)
end

local function UpdateContentHeight()
    if not content then return end
    local poolH = poolContainer and poolContainer:GetHeight() or 120
    local customH = customContainer and customContainer:GetHeight() or 24
    content:SetHeight(800 + poolH + customH)
end

local function RebuildCustomSoundList()
    if not customContainer or not ScoopifyDB then return end
    customContainer.rows = customContainer.rows or {}
    for _, row in ipairs(customContainer.rows) do
        row:Hide()
    end

    local customs = ScoopifyDB.customSounds or {}
    if #customs == 0 then
        if not customContainer.emptyLabel then
            customContainer.emptyLabel = customContainer:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
            customContainer.emptyLabel:SetPoint("TOPLEFT", 0, -2)
        end
        customContainer.emptyLabel:SetText(L.CUSTOM_NONE)
        customContainer.emptyLabel:Show()
        customContainer:SetHeight(20)
        return
    end

    if customContainer.emptyLabel then
        customContainer.emptyLabel:Hide()
    end

    local rowHeight = 24
    for i, entry in ipairs(customs) do
        local row = customContainer.rows[i]
        if not row then
            row = CreateFrame("Frame", nil, customContainer)
            row:SetSize(500, rowHeight)

            row.label = row:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
            row.label:SetPoint("LEFT", 0, 0)
            row.label:SetWidth(340)
            row.label:SetJustifyH("LEFT")

            row.testBtn = CreateFrame("Button", nil, row, "UIPanelButtonTemplate")
            row.testBtn:SetSize(56, 20)
            row.testBtn:SetPoint("LEFT", row.label, "RIGHT", 6, 0)
            row.testBtn:SetText(L.BTN_TEST)

            row.removeBtn = CreateFrame("Button", nil, row, "UIPanelButtonTemplate")
            row.removeBtn:SetSize(74, 20)
            row.removeBtn:SetPoint("LEFT", row.testBtn, "RIGHT", 6, 0)
            row.removeBtn:SetText(L.BTN_REMOVE)

            customContainer.rows[i] = row
        end

        row:ClearAllPoints()
        row:SetPoint("TOPLEFT", 0, -(i - 1) * rowHeight)
        local detail = entry.path or ("SoundKit #" .. tostring(entry.kit))
        row.label:SetText(entry.name .. " |cff888888(" .. detail .. ")|r")

        local entryId = entry.id
        row.testBtn:SetScript("OnClick", function()
            ns.Sounds:PlayById(entryId, true)
        end)
        row.removeBtn:SetScript("OnClick", function()
            local removed = ns.Sounds:RemoveCustom(entryId)
            if removed then
                ns:Print(string.format(L.CUSTOM_REMOVED, removed.name))
                ns:NotifyVisuals()
            end
        end)
        row:Show()
    end

    customContainer:SetHeight(#customs * rowHeight + 4)
end

function Options:RefreshSummary()
    if not summaryText or not ScoopifyDB then return end
    local charData = ns:GetCharData()
    summaryText:SetText(string.format(
        L.SUMMARY_LINE,
        ns:FormatNumber(charData.currentScoops),
        ns:FormatNumber(charData.currentDamageScoops),
        ns:FormatNumber(charData.currentHealScoops),
        charData.name,
        ns:FormatNumber(charData.scoops),
        ns:FormatNumber(charData.damageScoops),
        ns:FormatNumber(charData.healScoops),
        ns:FormatNumber(ScoopifyDB.totalScoops)
    ))
end

local function ApplyOptionsColorScheme()
    local scheme = ns.GetColorScheme and ns:GetColorScheme() or "classic"
    for _, entry in ipairs(sectionHeaders) do
        if scheme == "velvet_rose" then
            entry.header:SetTextColor(0.949, 0.655, 0.765)
            entry.line:SetColorTexture(0.949, 0.655, 0.765, 0.34)
        elseif scheme == "vivid_rose" then
            entry.header:SetTextColor(1.0, 0.541, 0.780)
            entry.line:SetColorTexture(1.0, 0.502, 0.749, 0.45)
        else
            entry.header:SetTextColor(1, 0.82, 0)
            entry.line:SetColorTexture(1, 1, 1, 0.18)
        end
    end
    ApplyPopupTheme()
end

function Options:Refresh()
    if not ScoopifyDB or not panel then return end
    for _, fn in ipairs(refreshCallbacks) do
        fn()
    end
    ApplyOptionsColorScheme()
    RebuildPoolCheckboxes()
    RebuildCustomSoundList()
    UpdateContentHeight()
    self:RefreshSummary()
end

function Options:Open()
    if Settings and Settings.OpenToCategory and optionsCategory then
        local categoryID = optionsCategory
        if type(optionsCategory) == "table" then
            if optionsCategory.GetID then
                categoryID = optionsCategory:GetID()
            elseif optionsCategory.ID then
                categoryID = optionsCategory.ID
            end
        end
        Settings.OpenToCategory(categoryID)
    elseif InterfaceOptionsFrame_OpenToCategory and panel then
        InterfaceOptionsFrame_OpenToCategory(panel)
        InterfaceOptionsFrame_OpenToCategory(panel)
    end
end

function Options:Init()
    if panel then return end

    panel = CreateFrame("Frame", "ScoopifyConfigPanel", UIParent)
    panel.name = L.ADDON_TITLE
    panel:SetScript("OnHide", HidePopupMenu)

    local scrollFrame = CreateFrame("ScrollFrame", "ScoopifyConfigScrollFrame", panel, "UIPanelScrollFrameTemplate")
    scrollFrame:SetPoint("TOPLEFT", 0, -4)
    scrollFrame:SetPoint("BOTTOMRIGHT", -28, 4)

    content = CreateFrame("Frame", nil, scrollFrame)
    content:SetSize(560, 820)
    scrollFrame:SetScrollChild(content)

    local title = content:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", 16, -12)
    title:SetText(L.SETTINGS_TITLE .. "  |cff888888v" .. ns.VERSION .. "|r")

    local y = -44

    -- Section 1: General & Display
    y = CreateSectionHeader(content, L.SEC_GENERAL, y)

    CreateCheckbox(content, L.OPT_ACTIVE, 16, y,
        function() return ScoopifyDB.active end,
        function(v) ScoopifyDB.active = v end
    )
    CreateCheckbox(content, L.OPT_CHAT, 240, y,
        function() return ScoopifyDB.chat end,
        function(v) ScoopifyDB.chat = v end
    )
    y = y - 26

    CreateCheckbox(content, L.OPT_SHOW_UI, 16, y,
        function() return ScoopifyDB.showUI end,
        function(v) ScoopifyDB.showUI = v end
    )
    CreateCheckbox(content, L.OPT_LOCK_UI, 240, y,
        function() return ScoopifyDB.lockUI end,
        function(v) ScoopifyDB.lockUI = v end
    )
    y = y - 26

    CreateCheckbox(content, L.OPT_TRACK_DAMAGE, 16, y,
        function() return ScoopifyDB.trackDamage ~= false end,
        function(v) ScoopifyDB.trackDamage = v end
    )
    CreateCheckbox(content, L.OPT_TRACK_HEAL, 240, y,
        function() return ScoopifyDB.trackHeal ~= false end,
        function(v) ScoopifyDB.trackHeal = v end
    )
    y = y - 32

    -- Color picker
    local colorLabel = content:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    colorLabel:SetPoint("TOPLEFT", 16, y - 3)
    colorLabel:SetText(L.OPT_CHAT_COLOR)

    local colorButton = CreateFrame("Button", nil, content)
    colorButton:SetSize(22, 22)
    colorButton:SetPoint("LEFT", colorLabel, "RIGHT", 10, 0)
    colorButton.border = colorButton:CreateTexture(nil, "BACKGROUND")
    colorButton.border:SetAllPoints()
    colorButton.border:SetColorTexture(1, 1, 1, 0.9)
    colorButton.swatch = colorButton:CreateTexture(nil, "OVERLAY")
    colorButton.swatch:SetPoint("TOPLEFT", 1, -1)
    colorButton.swatch:SetPoint("BOTTOMRIGHT", -1, 1)

    local function ApplyColor(r, g, b)
        ScoopifyDB.color = ns:RGBToHex(r, g, b)
        colorButton.swatch:SetColorTexture(r, g, b)
    end

    colorButton:SetScript("OnClick", function()
        if not ScoopifyDB or not ColorPickerFrame then return end
        local r, g, b = ns:HexToRGB(ScoopifyDB.color)
        if ColorPickerFrame.SetupColorPickerAndShow then
            ColorPickerFrame:SetupColorPickerAndShow({
                r = r,
                g = g,
                b = b,
                hasOpacity = false,
                swatchFunc = function()
                    local nr, ng, nb = ColorPickerFrame:GetColorRGB()
                    ApplyColor(nr, ng, nb)
                end,
                cancelFunc = function()
                    ApplyColor(r, g, b)
                end,
            })
        else
            ColorPickerFrame:SetColorRGB(r, g, b)
            ColorPickerFrame.hasOpacity = false
            ColorPickerFrame.previousValues = { r, g, b }
            ColorPickerFrame.func = function()
                local nr, ng, nb = ColorPickerFrame:GetColorRGB()
                ApplyColor(nr, ng, nb)
            end
            ColorPickerFrame.cancelFunc = function()
                local pr, pg, pb = unpack(ColorPickerFrame.previousValues)
                ApplyColor(pr, pg, pb)
            end
            ColorPickerFrame:Hide()
            ColorPickerFrame:Show()
        end
    end)

    refreshCallbacks[#refreshCallbacks + 1] = function()
        local r, g, b = ns:HexToRGB(ScoopifyDB.color)
        colorButton.swatch:SetColorTexture(r, g, b)
    end

    local testCritBtn = CreateFrame("Button", nil, content, "UIPanelButtonTemplate")
    testCritBtn:SetSize(100, 22)
    testCritBtn:SetPoint("TOPLEFT", 240, y)
    testCritBtn:SetText(L.BTN_TEST_CRIT)
    testCritBtn:SetScript("OnClick", function()
        ns:TestCrit()
    end)
    y = y - 34

    -- Color Scheme selector
    y = CreateRadioRow(content, L.OPT_COLOR_SCHEME, y, {
        { text = L.SCHEME_CLASSIC, value = "classic" },
        { text = L.SCHEME_VELVET_ROSE, value = "velvet_rose" },
        { text = L.SCHEME_VIVID_ROSE, value = "vivid_rose" },
    }, function() return ns:GetColorScheme() end, function(v) ScoopifyDB.colorScheme = v end)
    y = y - 6

    -- Window element visibility toggles (individually configurable)
    local displayLabel = content:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    displayLabel:SetPoint("TOPLEFT", 16, y)
    displayLabel:SetText(L.OPT_DISPLAY_MODE)
    y = y - 20

    CreateCheckbox(content, L.OPT_SHOW_CURRENT, 16, y,
        function() return ScoopifyDB.showCurrent ~= false end,
        function(v) ScoopifyDB.showCurrent = v end
    )
    CreateCheckbox(content, L.OPT_SHOW_DMG, 185, y,
        function() return ScoopifyDB.showDamage ~= false end,
        function(v) ScoopifyDB.showDamage = v end
    )
    CreateCheckbox(content, L.OPT_SHOW_HEAL, 355, y,
        function() return ScoopifyDB.showHeal ~= false end,
        function(v) ScoopifyDB.showHeal = v end
    )
    y = y - 24

    CreateCheckbox(content, L.OPT_SHOW_RECORDS, 16, y,
        function() return ScoopifyDB.showRecords == true end,
        function(v) ScoopifyDB.showRecords = v end
    )
    CreateCheckbox(content, L.OPT_SHOW_CHAR_TOTAL, 185, y,
        function() return ScoopifyDB.showCharTotal == true end,
        function(v) ScoopifyDB.showCharTotal = v end
    )
    CreateCheckbox(content, L.OPT_SHOW_ACC_TOTAL, 355, y,
        function() return ScoopifyDB.showAccountTotal == true end,
        function(v) ScoopifyDB.showAccountTotal = v end
    )
    y = y - 24

    CreateCheckbox(content, L.OPT_AUTO_HIDE_MENU, 16, y,
        function() return ScoopifyDB.autoHideMenu ~= false end,
        function(v) ScoopifyDB.autoHideMenu = v end
    )
    y = y - 30

    y = CreateRadioRow(content, L.OPT_GROUP_FILTER, y, {
        { text = L.GROUP_SMART, value = "smart" },
        { text = L.GROUP_AGGRO, value = "aggro" },
        { text = L.GROUP_ALWAYS, value = "always" },
    }, function() return ScoopifyDB.groupFilter end, function(v) ScoopifyDB.groupFilter = v end)

    -- Section 2: Sounds
    y = CreateSectionHeader(content, L.SEC_SOUNDS, y - 4)

    y = CreateRadioRow(content, L.OPT_CHANNEL, y, {
        { text = L.CHANNEL_MASTER, value = "Master" },
        { text = L.CHANNEL_SFX, value = "SFX" },
        { text = L.CHANNEL_DIALOG, value = "Dialog" },
    }, function() return ScoopifyDB.channel end, function(v) ScoopifyDB.channel = v end)

    y = CreateRadioRow(content, L.OPT_SOUND_MODE, y, {
        { text = L.SOUND_MODE_SINGLE, value = "single" },
        { text = L.SOUND_MODE_RANDOM, value = "random" },
        { text = L.SOUND_MODE_PER_CHAR, value = "per_char" },
    }, function() return ScoopifyDB.soundMode end, function(v) ScoopifyDB.soundMode = v end)

    y = CreateSoundSelectorRow(content, L.OPT_PRIMARY_SOUND, y, false,
        function() return ScoopifyDB.soundId end,
        function(v) ScoopifyDB.soundId = v end
    )

    y = CreateSoundSelectorRow(content, L.OPT_CHAR_SOUND, y, true,
        function()
            local c = ns:GetCharData()
            return c.soundId or "none"
        end,
        function(v)
            local c = ns:GetCharData()
            c.soundId = (v ~= "none") and v or nil
        end
    )

    y = CreateSoundSelectorRow(content, L.OPT_HEAL_SOUND, y, true,
        function() return ScoopifyDB.healSoundId or "none" end,
        function(v) ScoopifyDB.healSoundId = v end
    )

    y = CreateSoundSelectorRow(content, L.OPT_RECORD_SOUND, y, true,
        function() return ScoopifyDB.recordSoundId or "none" end,
        function(v) ScoopifyDB.recordSoundId = v end
    )

    -- Section 3: Random Sound Pool
    y = CreateSectionHeader(content, L.SEC_RANDOM_POOL, y - 6)
    poolContainer = CreateFrame("Frame", nil, content)
    poolContainer:SetPoint("TOPLEFT", 16, y)
    poolContainer:SetSize(500, 120)

    -- Section 4: Custom Sound Files (anchored below poolContainer so it never overlaps)
    customSectionAnchor = CreateFrame("Frame", nil, content)
    customSectionAnchor:SetPoint("TOPLEFT", poolContainer, "BOTTOMLEFT", -16, -12)
    customSectionAnchor:SetSize(540, 96)

    local cy = CreateSectionHeader(customSectionAnchor, L.SEC_CUSTOM_SOUNDS, 0)

    local hint = customSectionAnchor:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
    hint:SetPoint("TOPLEFT", 16, cy)
    hint:SetWidth(520)
    hint:SetJustifyH("LEFT")
    hint:SetText(L.CUSTOM_HINT)
    cy = cy - 28

    local fileLabel = customSectionAnchor:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    fileLabel:SetPoint("TOPLEFT", 16, cy - 4)
    fileLabel:SetText(L.CUSTOM_FILE_LABEL)

    local fileBox = CreateFrame("EditBox", nil, customSectionAnchor, "InputBoxTemplate")
    fileBox:SetSize(165, 22)
    fileBox:SetPoint("LEFT", fileLabel, "RIGHT", 8, 0)
    fileBox:SetAutoFocus(false)

    local nameLabel = customSectionAnchor:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    nameLabel:SetPoint("LEFT", fileBox, "RIGHT", 12, 0)
    nameLabel:SetText(L.CUSTOM_NAME_LABEL)

    local nameBox = CreateFrame("EditBox", nil, customSectionAnchor, "InputBoxTemplate")
    nameBox:SetSize(120, 22)
    nameBox:SetPoint("LEFT", nameLabel, "RIGHT", 8, 0)
    nameBox:SetAutoFocus(false)

    local addBtn = CreateFrame("Button", nil, customSectionAnchor, "UIPanelButtonTemplate")
    addBtn:SetSize(84, 22)
    addBtn:SetPoint("LEFT", nameBox, "RIGHT", 8, 0)
    addBtn:SetText(L.BTN_ADD)

    local function SubmitCustomSound()
        local entry, err = ns.Sounds:AddCustom(fileBox:GetText(), nameBox:GetText())
        if not entry then
            ns:Print(err or L.CUSTOM_INVALID)
            return
        end
        fileBox:SetText("")
        nameBox:SetText("")
        fileBox:ClearFocus()
        nameBox:ClearFocus()
        ns:Print(string.format(L.CUSTOM_ADDED, entry.name, entry.path or tostring(entry.kit)))
        ns:NotifyVisuals()
    end

    addBtn:SetScript("OnClick", SubmitCustomSound)
    fileBox:SetScript("OnEnterPressed", SubmitCustomSound)
    nameBox:SetScript("OnEnterPressed", SubmitCustomSound)

    customContainer = CreateFrame("Frame", nil, content)
    customContainer:SetPoint("TOPLEFT", customSectionAnchor, "BOTTOMLEFT", 16, 4)
    customContainer:SetSize(520, 24)

    -- Section 5: Counters & Reset (anchored below customContainer)
    countersSectionAnchor = CreateFrame("Frame", nil, content)
    countersSectionAnchor:SetPoint("TOPLEFT", customContainer, "BOTTOMLEFT", -16, -14)
    countersSectionAnchor:SetSize(540, 100)

    local ry = CreateSectionHeader(countersSectionAnchor, L.SEC_COUNTERS, 0)

    summaryText = countersSectionAnchor:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    summaryText:SetPoint("TOPLEFT", 16, ry)
    summaryText:SetWidth(520)
    summaryText:SetJustifyH("LEFT")
    ry = ry - 28

    local btnResetCurrent = CreateFrame("Button", nil, countersSectionAnchor, "UIPanelButtonTemplate")
    btnResetCurrent:SetPoint("TOPLEFT", 16, ry)
    btnResetCurrent:SetSize(145, 26)
    btnResetCurrent:SetText(L.BTN_RESET_CURRENT)
    btnResetCurrent:SetScript("OnClick", function()
        ns:ResetCurrent()
    end)

    local btnResetChar = CreateFrame("Button", nil, countersSectionAnchor, "UIPanelButtonTemplate")
    btnResetChar:SetPoint("LEFT", btnResetCurrent, "RIGHT", 10, 0)
    btnResetChar:SetSize(145, 26)
    btnResetChar:SetText(L.BTN_RESET_CHAR)
    btnResetChar:SetScript("OnClick", function()
        local charData = ns:GetCharData()
        if StaticPopup_Show then
            StaticPopup_Show("SCOOPIFY_CONFIRM_RESET_CHAR", string.format(L.CONFIRM_RESET_CHAR, charData.name))
        else
            ns:ResetCharacter()
        end
    end)

    local btnResetAll = CreateFrame("Button", nil, countersSectionAnchor, "UIPanelButtonTemplate")
    btnResetAll:SetPoint("LEFT", btnResetChar, "RIGHT", 10, 0)
    btnResetAll:SetSize(155, 26)
    btnResetAll:SetText(L.BTN_RESET_ALL)
    btnResetAll:SetScript("OnClick", function()
        if StaticPopup_Show then
            StaticPopup_Show("SCOOPIFY_CONFIRM_RESET_ALL")
        else
            ns:ResetAll()
        end
    end)

    panel.OnRefresh = function() Options:Refresh() end
    panel.refresh = function() Options:Refresh() end
    panel:SetScript("OnShow", function() Options:Refresh() end)

    if Settings and Settings.RegisterCanvasLayoutCategory then
        optionsCategory = Settings.RegisterCanvasLayoutCategory(panel, panel.name)
        Settings.RegisterAddOnCategory(optionsCategory)
    elseif InterfaceOptions_AddCategory then
        InterfaceOptions_AddCategory(panel)
    end
end
