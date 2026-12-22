local _, ns = ...
if not ns.isMage then return end
local PAD, HEADER, ROW = 8, 32, 26
local MENU_SCALE = 0.70
local panel, header
local rows = {}
local r, g, b

-- Optional, read-only style queries. All frames belong to Arcanum Travel.
-- The menu also works from /atravel without a broker display installed.
local function Style(key, ...)
    local fn = EllesmereUI and EllesmereUI[key]
    if type(fn) == "function" then
        local ok, a, b, c, d = pcall(fn, ...)
        if ok then return a, b, c, d end
    end
end

function ns.Accent()
    local red, green, blue = Style("GetAccentColor")
    if red and green and blue then return red, green, blue end
    return 0.047, 0.824, 0.616
end

local path, flags
local function Font(text, size)
    if not text:SetFont(path, size, flags) then text:SetFont(STANDARD_TEXT_FONT, size, "") end
    text:SetWordWrap(false)
end

local function Text(parent, side, offset)
    local text = parent:CreateFontString(nil, "OVERLAY")
    text:SetPoint(side, parent, side, offset, 0)
    text:SetJustifyH(side)
    return text
end

local function Icon(parent, size, offset)
    local icon = parent:CreateTexture(nil, "ARTWORK")
    icon:SetSize(size, size)
    icon:SetPoint("LEFT", offset, 0)
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    return icon
end

local function Highlight(parent)
    local hl = parent:CreateTexture(nil, "HIGHLIGHT")
    hl:SetAllPoints()
    return hl
end

local function NewHeader()
    local header = CreateFrame("Frame", nil, panel)
    header.icon = Icon(header, 20, 6)
    header.nameText = Text(header, "LEFT", 33)
    header.count = Text(header, "RIGHT", -8)
    return header
end

local function RowColor(row, focus)
    if row.entry.ancient then
        row.nameText:SetTextColor(1, 0.73, 0.39)
        row.hint:SetTextColor(1, 0.73, 0.39)
    elseif focus then
        row.nameText:SetTextColor(r, g, b)
        row.hint:SetTextColor(0.95, 0.95, 0.95)
    else
        row.nameText:SetTextColor(0.93, 0.94, 0.96)
        row.hint:SetTextColor(0.66, 0.69, 0.74)
    end
end

local function RowEnter(self)
    RowColor(self, true)
    -- Keep the spell tooltip outside the list.
    local x = (panel:GetCenter() or 0) * panel:GetEffectiveScale()
    local left = x > UIParent:GetWidth() * UIParent:GetEffectiveScale() / 2
    local edge = left and panel:GetLeft() or panel:GetRight()
    local top = self:GetTop()
    if edge and top then
        GameTooltip:SetOwner(self, "ANCHOR_NONE")
        GameTooltip:ClearAllPoints()
        local ratio = panel:GetEffectiveScale() / GameTooltip:GetEffectiveScale()
        GameTooltip:SetPoint(left and "TOPRIGHT" or "TOPLEFT", UIParent, "BOTTOMLEFT",
            edge * ratio + (left and -8 or 8), top * ratio)
    else
        GameTooltip:SetOwner(self, left and "ANCHOR_LEFT" or "ANCHOR_RIGHT")
    end
    GameTooltip:SetSpellByID(self.entry.id)
    if self.entry.ancient then
        GameTooltip:AddLine("High drop above Dalaran Crater.", 1, 0.73, 0.39)
    end
    GameTooltip:Show()
end

local function RowLeave(self)
    if GameTooltip:IsOwned(self) then GameTooltip:Hide() end
    if self.entry then RowColor(self, false) end
end

local function NewRow()
    local row = CreateFrame("Button", nil, panel, "SecureActionButtonTemplate")
    row:RegisterForClicks("LeftButtonUp")
    row:SetAttribute("useOnKeyDown", false)
    row:SetAttribute("*type1", "spell")
    row.icon = Icon(row, 20, 6)
    row.nameText = Text(row, "LEFT", 33)
    row.hint = Text(row, "RIGHT", -8)
    row.highlight = Highlight(row)
    local cd = CreateFrame("Cooldown", nil, row, "CooldownFrameTemplate")
    cd:SetAllPoints(row.icon)
    cd:SetHideCountdownNumbers(true)
    cd:SetDrawEdge(false)
    cd:SetDrawBling(false)
    cd:EnableMouse(false)
    row.cd = cd
    row:SetScript("OnEnter", RowEnter)
    row:SetScript("OnLeave", RowLeave)
    row:SetScript("OnHide", function(self)
        if GameTooltip:IsOwned(self) then GameTooltip:Hide() end
    end)
    row:SetScript("PostClick", function()
        if not InCombatLockdown() then panel:Hide() end
    end)
    return row
end

local function RefreshCooldowns()
    if InCombatLockdown() then return end
    for i = 1, panel.active do
        local row = rows[i]
        local duration = C_Spell.GetSpellCooldownDuration(row.entry.id, true)
        if duration then
            row.cd:SetCooldownFromDurationObject(duration)
        else
            row.cd:Clear()
        end
    end
end

local function Build()
    panel = CreateFrame("Frame", "ArcanumTravelMenu", UIParent, "SecureHandlerStateTemplate,BackdropTemplate")
    panel:Hide()
    panel:SetSize(300, 150)
    panel:SetFrameStrata("DIALOG")
    panel:SetFrameLevel(100)
    panel:SetClampedToScreen(true)
    panel:EnableMouse(true)
    local white = "Interface\\Buttons\\WHITE8X8"
    panel:SetBackdrop({ bgFile = white, edgeFile = white, edgeSize = 1 })
    panel:SetBackdropBorderColor(1, 1, 1, 0.19)
    tinsert(UISpecialFrames, "ArcanumTravelMenu")
    -- Let the secure environment dismiss the entire menu as combat starts.
    -- No 'show' branch: leaving combat must never reopen a stale menu.
    panel:SetAttribute("_onstate-combat", [[
        if newstate == "locked" then self:Hide() end
    ]])
    RegisterStateDriver(panel, "combat", "[combat] locked; free")
    panel.divider = panel:CreateTexture(nil, "BORDER")
    panel.divider:SetColorTexture(1, 1, 1, 0.11)
    panel.divider:SetPoint("TOPLEFT", PAD, -PAD - HEADER)
    panel.divider:SetPoint("TOPRIGHT", -PAD, -PAD - HEADER)
    panel.divider:SetHeight(1)
    panel.empty = panel:CreateFontString(nil, "OVERLAY")
    panel.empty:SetPoint("CENTER", 0, -HEADER / 2)
    panel.empty:SetTextColor(0.75, 0.78, 0.82)
    header = NewHeader()
    panel:SetScript("OnShow", function(self)
        self:RegisterEvent("GLOBAL_MOUSE_DOWN")
        self:RegisterEvent("SPELL_UPDATE_COOLDOWN")
    end)
    panel:SetScript("OnHide", function(self)
        self:UnregisterEvent("GLOBAL_MOUSE_DOWN")
        self:UnregisterEvent("SPELL_UPDATE_COOLDOWN")
        if not self:IsShown() then self.owner = nil end
    end)
    panel:SetScript("OnEvent", function(self, event)
        if InCombatLockdown() then return end
        if event == "SPELL_UPDATE_COOLDOWN" then
            RefreshCooldowns()
        elseif not self:IsMouseOver() and not (self.owner and self.owner:IsVisible() and self.owner:IsMouseOver()) then
            self:Hide()
        end
    end)
end

-- Work in UIParent coordinates. Anchoring a secure child directly to the
-- broker would also restrict DataBars' layout while fighting.
local function Place(owner, width, height)
    local sw, sh = UIParent:GetWidth(), UIParent:GetHeight()
    local scale = math.min(MENU_SCALE * (Style("TooltipFontScale") or 1), (sw - 16) / width, (sh - 16) / height)
    panel:SetScale(scale)
    panel:SetSize(width, height)
    panel:ClearAllPoints()
    if not owner or not owner:GetCenter() then
        panel:SetPoint("CENTER", UIParent, "CENTER")
        return
    end
    local x, y = owner:GetCenter()
    local ratio = owner:GetEffectiveScale() / UIParent:GetEffectiveScale()
    x, y = x * ratio, y * ratio
    local half = owner:GetHeight() * ratio / 2 + 6
    local left = math.max(6, math.min(x - width * scale / 2, sw - width * scale - 6))
    local top = (y >= sh / 2) and (y - half) or (y + half + height * scale)
    panel:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left / scale, top / scale)
end

local function ShowMenu(book, owner, kind)
    if InCombatLockdown() then return end
    if not panel then Build() end
    panel.owner, panel.kind = owner, kind
    local group = book[kind]
    r, g, b = ns.Accent()
    path = Style("GetFontPath", "dataBars") or STANDARD_TEXT_FONT
    flags = Style("GetFontOutlineFlag") or ""
    local br, bg, bb, ba = Style("GetTooltipBg")
    panel:SetBackdropColor(br or 0.055, bg or 0.063, bb or 0.075, math.max(0.94, ba or 0.97))
    Font(header.nameText, 14)
    Font(header.count, 12)
    header.nameText:SetText(group.title)
    header.count:SetText(tostring(#group))
    header.icon:SetTexture(group.icon)
    header.nameText:SetTextColor(r, g, b)
    header.count:SetTextColor(0.72, 0.75, 0.8)
    local width = math.max(210, 78 + header.nameText:GetUnboundedStringWidth())
    panel.active = #group
    for i, entry in ipairs(group) do
        local row = rows[i] or NewRow()
        rows[i] = row
        if GameTooltip:IsOwned(row) then GameTooltip:Hide() end
        row.entry = entry
        row:SetAttribute("*spell1", entry.id)
        Font(row.nameText, 13)
        Font(row.hint, 11)
        row.nameText:SetText(entry.name)
        row.hint:SetText(entry.hint)
        row.icon:SetTexture(entry.icon)
        row.highlight:SetColorTexture(r, g, b, 0.13)
        RowColor(row, false)
        local w = row.nameText:GetUnboundedStringWidth()
        if entry.hint ~= "" then w = w + 16 + row.hint:GetUnboundedStringWidth() end
        width = math.max(width, w + 46)
    end
    for i = #group + 1, #rows do
        local row = rows[i]
        row:Hide()
        row:SetAttribute("*spell1", nil)
        row.entry = nil
    end
    Font(panel.empty, 13)
    panel.empty:SetText(group.pending and "Loading spells..." or "No destinations learned yet.")
    panel.empty:SetShown(#group == 0)
    if #group == 0 then width = math.max(width, panel.empty:GetUnboundedStringWidth() + 16) end
    width = math.ceil(width)
    local height = PAD * 2 + HEADER + 6 + math.max(2, #group) * ROW
    Place(owner, width + PAD * 2, height)
    header:SetSize(width, HEADER)
    header:ClearAllPoints()
    header:SetPoint("TOPLEFT", PAD, -PAD)
    for i = 1, #group do
        local row = rows[i]
        row:SetSize(width, ROW - 1)
        row:ClearAllPoints()
        row:SetPoint("TOPLEFT", PAD, -PAD - HEADER - 6 - (i - 1) * ROW)
        row:Show()
    end
    RefreshCooldowns()
    panel:Show()
end

function ns.IsOpen()
    return panel and panel:IsShown()
end

function ns.Toggle(owner, kind)
    if InCombatLockdown() then
        print("|cffb266e6Arcanum Travel|r  Mage travel is unavailable in combat.")
        return
    end
    if owner and GameTooltip:IsOwned(owner) then GameTooltip:Hide() end
    if ns.IsOpen() and panel.owner == owner and panel.kind == kind then
        panel:Hide()
    else
        ShowMenu(ns.RefreshBook(), owner, kind)
    end
end

function ns.RefreshOpenMenu()
    if ns.IsOpen() and not InCombatLockdown() then
        ShowMenu(ns.RefreshBook(), panel.owner, panel.kind)
    end
end
