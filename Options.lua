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
    local MAX_VISIBLE = 14
    local ROW_HEIGHT = 20
    local WIDTH = 240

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
        popupMenu:EnableMouseWheel(true)
        popupMenu.scrollOffset = 0

        local dismissFrame = CreateFrame("Frame")
        dismissFrame:SetScript("OnEvent", function()
            if not popupMenu or not popupMenu:IsShown() then return end
            local overPopup = popupMenu.IsMouseOver and popupMenu:IsMouseOver()
            local overOwner = popupMenu.owner and popupMenu.owner.IsMouseOver and popupMenu.owner:IsMouseOver()
            if not overPopup and not overOwner then
                popupMenu:Hide()
            end
        end)
        popupMenu.dismissFrame = dismissFrame

        popupMenu:SetScript("OnShow", function(self)
            pcall(self.dismissFrame.RegisterEvent, self.dismissFrame, "GLOBAL_MOUSE_DOWN")
        end)
        popupMenu:SetScript("OnHide", function(self)
            self.owner = nil
            pcall(self.dismissFrame.UnregisterEvent, self.dismissFrame, "GLOBAL_MOUSE_DOWN")
        end)
        if UISpecialFrames then
            table.insert(UISpecialFrames, "ScoopifySoundPopupMenu")
        end

        popupMenu.scrollHint = popupMenu:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
        popupMenu.scrollHint:SetPoint("BOTTOM", 0, 3)
        popupMenu.scrollHint:Hide()

        local searchBox = CreateFrame("EditBox", nil, popupMenu, "InputBoxTemplate")
        searchBox:SetSize(WIDTH - 20, 20)
        searchBox:SetPoint("TOPLEFT", popupMenu, "TOPLEFT", 12, -6)
        if searchBox.SetAutoFocus then searchBox:SetAutoFocus(false) end
        searchBox:Hide()
        popupMenu.searchBox = searchBox
    end

    if popupMenu:IsShown() and popupMenu.owner == anchor then
        popupMenu:Hide()
        return
    end
    popupMenu.owner = anchor
    popupMenu.allItems = items or {}
    popupMenu.items = popupMenu.allItems
    popupMenu.selectedId = selectedId
    popupMenu.onSelect = onSelect
    popupMenu.scrollOffset = 0

    local showSearch = #popupMenu.allItems > MAX_VISIBLE
    local topOffset = showSearch and 30 or 4
    local visibleCount = math.min(#popupMenu.allItems, MAX_VISIBLE)
    local scheme = ns.GetColorScheme and ns:GetColorScheme() or "classic"
    local selHex = (scheme == "velvet_rose" and "|cffF5C2D1* ")
        or (scheme == "vivid_rose" and "|cffFFE2B8* ")
        or "|cffFFD100* "

    local function RenderPopupRows()
        local list = popupMenu.items
        local needsScroll = #list > MAX_VISIBLE
        local maxOff = math.max(0, #list - MAX_VISIBLE)
        if popupMenu.scrollOffset < 0 then popupMenu.scrollOffset = 0 end
        if popupMenu.scrollOffset > maxOff then popupMenu.scrollOffset = maxOff end

        for _, row in ipairs(popupMenu.rows) do row:Hide() end
        for i = 1, math.min(#list, MAX_VISIBLE) do
            local item = list[popupMenu.scrollOffset + i]
            local row = popupMenu.rows[i]
            if not row then
                row = CreateFrame("Button", nil, popupMenu)
                row:SetHeight(ROW_HEIGHT)
                row.bg = row:CreateTexture(nil, "BACKGROUND")
                row.bg:SetAllPoints()
                row.bg:SetColorTexture(0.25, 0.45, 0.7, 0.45)
                row.bg:Hide()

                row.label = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
                row.label:SetPoint("LEFT", 8, 0)
                row.label:SetPoint("RIGHT", -8, 0)
                row.label:SetJustifyH("LEFT")
                row.label:SetWordWrap(false)

                row:SetScript("OnEnter", function(self) self.bg:Show() end)
                row:SetScript("OnLeave", function(self) self.bg:Hide() end)
                popupMenu.rows[i] = row
            end
            if item then
                row:ClearAllPoints()
                row:SetPoint("TOPLEFT", popupMenu, "TOPLEFT", 4, -topOffset - (i - 1) * ROW_HEIGHT)
                row:SetPoint("TOPRIGHT", popupMenu, "TOPRIGHT", -4, -topOffset - (i - 1) * ROW_HEIGHT)
                local isSelected = (item.id == popupMenu.selectedId)
                row.label:SetText((isSelected and selHex or "  ") .. item.name .. (isSelected and "|r" or ""))
                row:SetScript("OnClick", function()
                    popupMenu:Hide()
                    if popupMenu.onSelect then popupMenu.onSelect(item.id) end
                end)
                row:Show()
            end
        end
        if needsScroll then
            popupMenu.scrollHint:SetText(string.format("%d-%d / %d (scroll)",
                popupMenu.scrollOffset + 1,
                math.min(#list, popupMenu.scrollOffset + MAX_VISIBLE),
                #list))
            popupMenu.scrollHint:Show()
        else
            popupMenu.scrollHint:Hide()
        end
    end

    if showSearch and popupMenu.searchBox then
        popupMenu.searchBox:SetText("")
        popupMenu.searchBox:Show()
        popupMenu.searchBox:SetScript("OnTextChanged", function(self)
            local q = (self:GetText() or ""):lower():match("^%s*(.-)%s*$")
            if q == "" then
                popupMenu.items = popupMenu.allItems
            else
                local out = {}
                for _, it in ipairs(popupMenu.allItems) do
                    if (it.name or ""):lower():find(q, 1, true) then
                        out[#out + 1] = it
                    end
                end
                popupMenu.items = out
            end
            popupMenu.scrollOffset = 0
            RenderPopupRows()
        end)
    elseif popupMenu.searchBox then
        popupMenu.searchBox:Hide()
    end

    popupMenu:SetScript("OnMouseWheel", function(_, delta)
        if #popupMenu.items <= MAX_VISIBLE then return end
        popupMenu.scrollOffset = popupMenu.scrollOffset - (delta > 0 and 3 or -3)
        RenderPopupRows()
    end)

    RenderPopupRows()
    ApplyPopupTheme()
    popupMenu:SetSize(WIDTH, topOffset + visibleCount * ROW_HEIGHT + (showSearch and 20 or 8))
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

local function CreateCheckbox(parent, label, x, y, getFn, setFn, enabledFn)
    local cb = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
    cb:SetSize(24, 24)
    cb:SetPoint("TOPLEFT", x, y)
    cb.Text:SetFontObject("GameFontHighlight")
    cb.Text:SetText(label)
    cb:SetScript("OnClick", function(self)
        if enabledFn and not enabledFn() then
            self:SetChecked(getFn() and true or false)
            return
        end
        setFn(self:GetChecked() and true or false)
        ns:NotifyVisuals()
    end)
    refreshCallbacks[#refreshCallbacks + 1] = function()
        cb:SetChecked(getFn() and true or false)
        if enabledFn then
            local on = enabledFn() and true or false
            if cb.SetEnabled then cb:SetEnabled(on) end
            if cb.SetAlpha then cb:SetAlpha(on and 1 or 0.45) end
        end
    end
    return cb
end

local function CreateRadioRow(parent, labelText, y, options, getFn, setFn)
    local label = parent:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    label:SetPoint("TOPLEFT", 16, y)
    label:SetText(labelText)

    local cols = 3
    local buttons = {}
    local function PaintChoice(btn, selected)
        if btn.SetChecked then btn:SetChecked(selected) end
        if btn.bg then
            if selected then
                btn.bg:SetColorTexture(0.85, 0.68, 0.22, 0.28)
            else
                btn.bg:SetColorTexture(0.14, 0.14, 0.16, 0.55)
            end
        end
        if btn.dot then
            if selected then btn.dot:Show() else btn.dot:Hide() end
        end
        if btn.Text then
            if selected then
                btn.Text:SetTextColor(1, 0.88, 0.35)
            else
                btn.Text:SetTextColor(0.82, 0.82, 0.85)
            end
        end
    end

    for i, opt in ipairs(options) do
        local col = (i - 1) % cols
        local row = math.floor((i - 1) / cols)
        local btn = CreateFrame("Button", nil, parent, "BackdropTemplate")
        btn:SetSize(156, 22)
        btn:SetPoint("TOPLEFT", 16 + col * 165, y - 18 - row * 25)
        btn.bg = btn:CreateTexture(nil, "BACKGROUND")
        btn.bg:SetAllPoints()
        local ring = btn:CreateTexture(nil, "BORDER")
        ring:SetSize(10, 10)
        ring:SetPoint("LEFT", 7, 0)
        ring:SetColorTexture(0.55, 0.55, 0.60, 0.9)
        local dot = btn:CreateTexture(nil, "OVERLAY")
        dot:SetSize(6, 6)
        dot:SetPoint("CENTER", ring, "CENTER", 0, 0)
        dot:SetColorTexture(1, 0.82, 0.15, 1)
        dot:Hide()
        btn.dot = dot

        btn.Text = btn:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        btn.Text:SetPoint("LEFT", ring, "RIGHT", 6, 0)
        btn.Text:SetPoint("RIGHT", -6, 0)
        btn.Text:SetJustifyH("LEFT")
        btn.Text:SetWordWrap(false)
        btn.Text:SetText(opt.text)
        btn.value = opt.value

        btn:SetScript("OnClick", function()
            setFn(opt.value)
            for _, other in ipairs(buttons) do
                PaintChoice(other, other.value == opt.value)
            end
            ns:NotifyVisuals()
        end)
        buttons[i] = btn
    end

    refreshCallbacks[#refreshCallbacks + 1] = function()
        local current = getFn()
        for _, btn in ipairs(buttons) do
            PaintChoice(btn, btn.value == current)
        end
    end
    local rows = math.max(1, math.ceil(#options / cols))
    return y - 22 - rows * 25
end

local function CreateSoundSelectorRow(parent, labelText, y, includeNone, getFn, setFn, enabledFn)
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
        local rowEnabled = (not enabledFn) or (enabledFn() and true or false)
        if btn.SetEnabled then btn:SetEnabled(rowEnabled) end
        if btn.SetAlpha then btn:SetAlpha(rowEnabled and 1 or 0.45) end
        if label.SetAlpha then label:SetAlpha(rowEnabled and 1 or 0.45) end
        local canTest = rowEnabled and id ~= nil and id ~= "none"
        if testBtn.SetEnabled then testBtn:SetEnabled(canTest) end
        if testBtn.SetAlpha then testBtn:SetAlpha(canTest and 1 or 0.45) end
    end

    return y - 28
end

local function CreateCyclerRow(parent, labelText, x, y, values, getFn, setFn, fmtFn)
    local lbl = parent:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    lbl:SetPoint("TOPLEFT", x, y - 4)
    lbl:SetWidth(145)
    lbl:SetJustifyH("LEFT")
    lbl:SetText(labelText)

    local btn = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    btn:SetSize(92, 22)
    btn:SetPoint("TOPLEFT", x + 148, y)
    if btn.RegisterForClicks then btn:RegisterForClicks("LeftButtonUp", "RightButtonUp") end
    btn:SetScript("OnClick", function(_, mouseBtn)
        local cur = getFn()
        local idx = 1
        for i, v in ipairs(values) do
            if v == cur then idx = i break end
        end
        local nextIdx = (mouseBtn == "RightButton") and (((idx - 2) % #values) + 1) or ((idx % #values) + 1)
        setFn(values[nextIdx])
        ns:NotifyVisuals()
    end)
    refreshCallbacks[#refreshCallbacks + 1] = function()
        btn:SetText(fmtFn(getFn()))
    end
    return btn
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

    local hasLSM = false
    for _, entry in ipairs(list) do
        if entry.isLSM then
            hasLSM = true
        else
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
    local extraH = 4
    if hasLSM then
        if not poolContainer.lsmNote then
            poolContainer.lsmNote = poolContainer:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
            poolContainer.lsmNote:SetJustifyH("LEFT")
            poolContainer.lsmNote:SetWidth(490)
        end
        poolContainer.lsmNote:ClearAllPoints()
        poolContainer.lsmNote:SetPoint("TOPLEFT", 0, -(totalRows * rowHeight) - 2)
        poolContainer.lsmNote:SetText(L.LSM_POOL_NOTE)
        poolContainer.lsmNote:Show()
        extraH = 20
    elseif poolContainer.lsmNote then
        poolContainer.lsmNote:Hide()
    end
    poolContainer:SetHeight(totalRows * rowHeight + extraH)
end

local baseContentHeight = 1120

local function UpdateContentHeight()
    if not content then return end
    local poolH = poolContainer and poolContainer:GetHeight() or 120
    local customH = customContainer and customContainer:GetHeight() or 24
    content:SetHeight(baseContentHeight + poolH + customH)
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
        local isClassic = (ns:GetColorScheme() == "classic")
        if colorButton.SetEnabled then colorButton:SetEnabled(isClassic) end
        if colorButton.SetAlpha then colorButton:SetAlpha(isClassic and 1 or 0.35) end
        if colorLabel.SetAlpha then colorLabel:SetAlpha(isClassic and 1 or 0.45) end
    end

    local testCritBtn = CreateFrame("Button", nil, content, "UIPanelButtonTemplate")
    testCritBtn:SetSize(100, 22)
    testCritBtn:SetPoint("TOPLEFT", 240, y)
    testCritBtn:SetText(L.BTN_TEST_CRIT)
    testCritBtn:SetScript("OnClick", function()
        ns:TestCrit()
    end)

    local testBannerBtn = CreateFrame("Button", nil, content, "UIPanelButtonTemplate")
    testBannerBtn:SetSize(104, 22)
    testBannerBtn:SetPoint("LEFT", testCritBtn, "RIGHT", 8, 0)
    testBannerBtn:SetText(L.BTN_TEST_BANNER)
    testBannerBtn:SetScript("OnClick", function()
        if ns.UI and ns.UI.ShowRecordBanner then
            ns.UI:ShowRecordBanner("damage", "Pyroblast", 4210, "Ragnaros")
        end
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
        function(v) ScoopifyDB.showDamage = v end,
        function() return ScoopifyDB.trackDamage ~= false end
    )
    CreateCheckbox(content, L.OPT_SHOW_HEAL, 355, y,
        function() return ScoopifyDB.showHeal ~= false end,
        function(v) ScoopifyDB.showHeal = v end,
        function() return ScoopifyDB.trackHeal ~= false end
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
    CreateCheckbox(content, L.OPT_SHOW_STREAK, 185, y,
        function() return ScoopifyDB.showStreak == true end,
        function(v) ScoopifyDB.showStreak = v end
    )
    CreateCheckbox(content, L.OPT_MINIMAP, 355, y,
        function() return ScoopifyDB.minimapButton == true end,
        function(v) ScoopifyDB.minimapButton = v end
    )
    y = y - 30

    y = CreateRadioRow(content, L.OPT_GROUP_FILTER, y, {
        { text = L.GROUP_SMART, value = "smart" },
        { text = L.GROUP_AGGRO, value = "aggro" },
        { text = L.GROUP_ALWAYS, value = "always" },
    }, function() return ScoopifyDB.groupFilter end, function(v) ScoopifyDB.groupFilter = v end)

    -- Section: Filters, Records & Alerts (P0 / P1)
    y = CreateSectionHeader(content, L.SEC_FILTERS, y - 4)

    CreateCyclerRow(content, L.OPT_THROTTLE, 16, y, { 0, 0.1, 0.3, 0.5, 1, 2, 5 },
        function() return ScoopifyDB.soundThrottle or 0.1 end,
        function(v) ScoopifyDB.soundThrottle = v end,
        function(v) return v == 0 and "0s" or (tostring(v) .. "s") end)
    CreateCyclerRow(content, L.OPT_CHANCE, 275, y, { 100, 75, 50, 25, 10 },
        function() return ScoopifyDB.soundChance or 100 end,
        function(v) ScoopifyDB.soundChance = v end,
        function(v) return tostring(v) .. "%" end)
    y = y - 28

    CreateCyclerRow(content, L.OPT_MIN_DMG, 16, y, { 0, 100, 500, 1000, 2500, 5000 },
        function() return ScoopifyDB.minDamage or 0 end,
        function(v) ScoopifyDB.minDamage = v end,
        function(v) return v == 0 and L.ANNOUNCE_NONE or ns:FormatNumber(v) end)
    CreateCyclerRow(content, L.OPT_MIN_HEAL, 275, y, { 0, 100, 500, 1000, 2500, 5000 },
        function() return ScoopifyDB.minHeal or 0 end,
        function(v) ScoopifyDB.minHeal = v end,
        function(v) return v == 0 and L.ANNOUNCE_NONE or ns:FormatNumber(v) end)
    y = y - 28

    CreateCheckbox(content, L.OPT_TRACK_DOTS, 16, y,
        function() return ScoopifyDB.trackDots ~= false end,
        function(v) ScoopifyDB.trackDots = v end)
    CreateCheckbox(content, L.OPT_TRACK_HOTS, 240, y,
        function() return ScoopifyDB.trackHots ~= false end,
        function(v) ScoopifyDB.trackHots = v end)
    y = y - 24

    CreateCheckbox(content, L.OPT_TRACK_AUTO, 16, y,
        function() return ScoopifyDB.trackAutoAttacks ~= false end,
        function(v) ScoopifyDB.trackAutoAttacks = v end)
    CreateCheckbox(content, L.OPT_TRACK_PETS, 240, y,
        function() return ScoopifyDB.trackPets == true end,
        function(v) ScoopifyDB.trackPets = v end)
    y = y - 24

    CreateCheckbox(content, L.OPT_SPELL_TOOLTIPS, 16, y,
        function() return ScoopifyDB.showSpellTooltips ~= false end,
        function(v) ScoopifyDB.showSpellTooltips = v end)
    CreateCheckbox(content, L.OPT_RECORD_BANNER, 240, y,
        function() return ScoopifyDB.showRecordBanner ~= false end,
        function(v) ScoopifyDB.showRecordBanner = v end)
    y = y - 24

    CreateCheckbox(content, L.OPT_IGNORE_OVERHEAL, 16, y,
        function() return ScoopifyDB.ignoreOverheal == true end,
        function(v) ScoopifyDB.ignoreOverheal = v end)
    CreateCheckbox(content, L.OPT_IGNORE_TRIVIAL, 240, y,
        function() return ScoopifyDB.ignoreTrivialTargets == true end,
        function(v) ScoopifyDB.ignoreTrivialTargets = v end)
    y = y - 24

    CreateCheckbox(content, L.OPT_AUTO_SCREENSHOT, 16, y,
        function() return ScoopifyDB.autoScreenshot == true end,
        function(v) ScoopifyDB.autoScreenshot = v end)
    CreateCheckbox(content, L.OPT_COMBAT_ONLY, 240, y,
        function() return ScoopifyDB.combatOnly == true end,
        function(v) ScoopifyDB.combatOnly = v end)
    y = y - 24

    CreateCheckbox(content, L.OPT_MUTE_RAID, 16, y,
        function() return ScoopifyDB.muteInRaid == true end,
        function(v) ScoopifyDB.muteInRaid = v end)
    CreateCheckbox(content, L.OPT_MUTE_DUNGEON, 240, y,
        function() return ScoopifyDB.muteInDungeon == true end,
        function(v) ScoopifyDB.muteInDungeon = v end)
    y = y - 28

    y = CreateRadioRow(content, L.OPT_ANNOUNCE, y, {
        { text = L.ANNOUNCE_NONE, value = "none" },
        { text = L.ANNOUNCE_SAY, value = "SAY" },
        { text = L.ANNOUNCE_EMOTE, value = "EMOTE" },
        { text = L.ANNOUNCE_PARTY, value = "PARTY" },
        { text = L.ANNOUNCE_RAID, value = "RAID" },
        { text = L.ANNOUNCE_GUILD, value = "GUILD" },
    }, function() return ScoopifyDB.announceChannel or "none" end, function(v) ScoopifyDB.announceChannel = v end)

    y = CreateRadioRow(content, L.OPT_SPELL_FILTER_MODE, y, {
        { text = L.FILTER_OFF, value = "off" },
        { text = L.FILTER_BLACKLIST, value = "blacklist" },
        { text = L.FILTER_WHITELIST, value = "whitelist" },
    }, function() return ScoopifyDB.spellFilterMode or "off" end, function(v) ScoopifyDB.spellFilterMode = v end)

    local sfLbl = content:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    sfLbl:SetPoint("TOPLEFT", 16, y - 4)
    sfLbl:SetText(L.OPT_SPELL_FILTER_ADD)
    local sfBox = CreateFrame("EditBox", nil, content, "InputBoxTemplate")
    sfBox:SetSize(160, 22)
    sfBox:SetPoint("LEFT", sfLbl, "RIGHT", 8, 0)
    if sfBox.SetAutoFocus then sfBox:SetAutoFocus(false) end
    local sfAdd = CreateFrame("Button", nil, content, "UIPanelButtonTemplate")
    sfAdd:SetSize(64, 22)
    sfAdd:SetPoint("LEFT", sfBox, "RIGHT", 6, 0)
    sfAdd:SetText(L.BTN_ADD)
    sfAdd:SetScript("OnClick", function()
        local raw = (sfBox:GetText() or ""):match("^%s*(.-)%s*$")
        if raw ~= "" then
            ScoopifyDB.spellFilterList = ScoopifyDB.spellFilterList or {}
            local id = tonumber(raw)
            ScoopifyDB.spellFilterList[id or raw:lower()] = true
            sfBox:SetText("")
            ns:NotifyVisuals()
        end
    end)
    local sfClr = CreateFrame("Button", nil, content, "UIPanelButtonTemplate")
    sfClr:SetSize(64, 22)
    sfClr:SetPoint("LEFT", sfAdd, "RIGHT", 4, 0)
    sfClr:SetText(L.BTN_CLEAR)
    sfClr:SetScript("OnClick", function()
        ScoopifyDB.spellFilterList = {}
        ns:NotifyVisuals()
    end)
    y = y - 28

    local tbLbl = content:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    tbLbl:SetPoint("TOPLEFT", 16, y - 4)
    tbLbl:SetText(L.OPT_TARGET_BLACKLIST)
    local tbBox = CreateFrame("EditBox", nil, content, "InputBoxTemplate")
    tbBox:SetSize(150, 22)
    tbBox:SetPoint("LEFT", tbLbl, "RIGHT", 8, 0)
    if tbBox.SetAutoFocus then tbBox:SetAutoFocus(false) end
    local tbAdd = CreateFrame("Button", nil, content, "UIPanelButtonTemplate")
    tbAdd:SetSize(64, 22)
    tbAdd:SetPoint("LEFT", tbBox, "RIGHT", 6, 0)
    tbAdd:SetText(L.BTN_ADD)
    tbAdd:SetScript("OnClick", function()
        local raw = (tbBox:GetText() or ""):match("^%s*(.-)%s*$")
        if raw ~= "" then
            ScoopifyDB.targetBlacklist = ScoopifyDB.targetBlacklist or {}
            ScoopifyDB.targetBlacklist[raw:lower()] = true
            tbBox:SetText("")
            ns:NotifyVisuals()
        end
    end)
    local tbClr = CreateFrame("Button", nil, content, "UIPanelButtonTemplate")
    tbClr:SetSize(64, 22)
    tbClr:SetPoint("LEFT", tbAdd, "RIGHT", 4, 0)
    tbClr:SetText(L.BTN_CLEAR)
    tbClr:SetScript("OnClick", function()
        ScoopifyDB.targetBlacklist = {}
        ns:NotifyVisuals()
    end)
    y = y - 30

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
        function(v) ScoopifyDB.soundId = v end,
        function() return ScoopifyDB.soundMode ~= "random" end
    )

    y = CreateSoundSelectorRow(content, L.OPT_CHAR_SOUND, y, true,
        function()
            local c = ns:GetCharData()
            return c.soundId or "none"
        end,
        function(v)
            local c = ns:GetCharData()
            c.soundId = (v ~= "none") and v or nil
        end,
        function() return ScoopifyDB.soundMode == "per_char" end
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
    baseContentHeight = math.abs(y) + 260
    refreshCallbacks[#refreshCallbacks + 1] = function()
        if poolContainer and poolContainer.SetAlpha then
            poolContainer:SetAlpha(ScoopifyDB.soundMode == "random" and 1 or 0.45)
        end
    end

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
