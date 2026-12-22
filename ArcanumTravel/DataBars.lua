local addonName, ns = ...
if not ns.isMage then return end

-- A broker has one native icon. In compact mode reserve that space with
-- transparent pixels and draw both spells in our own mouse-transparent
-- frame. The original broker button still receives all clicks.
local spacer = "Interface\\AddOns\\" .. addonName .. "\\Spacer.tga"
local layers = {}
local spellIcons = { 135763, 135748 }
local titles = { "Teleport", "Portal" }
local broker
local function LiveBars()
    local modules = EllesmereUI and EllesmereUI._ModuleNS
    local bars = modules and modules.EllesmereUIDataBars
    return bars and bars._live
end

local function Controls(inst)
    local content = inst.content
    if not content or not content.GetChildren then return end
    for _, button in ipairs({content:GetChildren()}) do
        if button:GetObjectType() == "Button" then
            local icon, text
            for _, region in ipairs({button:GetRegions()}) do
                if region:GetObjectType() == "Texture" then icon = icon or region end
                if region:GetObjectType() == "FontString" then text = text or region end
            end
            if icon and text then return button, icon, text end
        end
    end
end

local function Layer(button)
    local layer = layers[button]
    if not layer then
        layer = CreateFrame("Frame", nil, button)
        layer:EnableMouse(false)
        layer:SetAllPoints(button)
        layer.icons = {}
        for i = 1, 2 do
            local texture = layer:CreateTexture(nil, "ARTWORK")
            texture:SetTexCoord(0.08, 0.92, 0.08, 0.92)
            layer.icons[i] = texture
        end
        layers[button] = layer
    end
    return layer
end

local function Paint(layer, index, size, anchor, point, offset, tint)
    local tex = layer.icons[index]
    tex:SetTexture(spellIcons[index])
    tex:SetSize(size, size)
    tex:SetVertexColor(tint:GetVertexColor())
    tex:ClearAllPoints()
    tex:SetPoint("CENTER", anchor, point, offset, 0)
    tex:Show()
end

local function Draw(entry, blankIcon, blankMiddle)
    local owner, icon, label = entry.owner, entry.icon, entry.label
    local layer = Layer(owner)
    layer.compact = entry.compact
    layer.split = nil
    for _, tex in ipairs(layer.icons) do tex:Hide() end
    if entry.compact then
        -- Stay inside the host button even with zero left/right gap.
        local span = owner:GetWidth()
        local point = "CENTER"
        if entry.withLabel and not entry.vertical then
            span = math.min(span, (icon:GetWidth() or 15) + 8)
            point = "LEFT"
        end
        local sz = math.min(15, math.max(1, math.floor((span - 2) / 2)))
        local shift = point == "LEFT" and span / 2 or 0
        local anchor = entry.vertical and icon or owner
        Paint(layer, 1, sz, anchor, point, shift - (sz + 2) / 2, icon)
        Paint(layer, 2, sz, anchor, point, shift + (sz + 2) / 2, icon)
        if point == "LEFT" then layer.split = shift end
    else
        if blankIcon then Paint(layer, 1, icon:GetWidth(), icon, "CENTER", 0, icon) end
        if blankMiddle then
            local file, size, flags = label:GetFont()
            local prefix = (label:GetText() or ""):match("^(.-)|T")
            if prefix and file and size then
                local probe = layer.measure
                if not probe then
                    probe = layer:CreateFontString(nil, "OVERLAY")
                    probe:Hide()
                    layer.measure = probe
                end
                probe:SetFont(file, size, flags or "")
                probe:SetText(prefix .. ".")
                local width = probe:GetUnboundedStringWidth()
                probe:SetText(".")
                Paint(layer, 2, size, label, "LEFT", width - probe:GetUnboundedStringWidth() + size / 2, icon)
            end
        end
    end
    layer:Show()
end

function ns.CompactClick(owner, button)
    local layer = layers[owner]
    if not layer or not layer:IsShown() or not layer.compact then return end
    if button == "RightButton" then return 2 end
    local x = GetCursorPosition() / owner:GetEffectiveScale()
    local center = layer.split and owner:GetLeft() + layer.split or owner:GetCenter()
    return x > center and 2 or 1
end

local function Sync()
    if not broker or InCombatLockdown() then return end
    local entries, compact, textOnly, full = {}, false, false, false
    for _, bar in pairs(LiveBars() or {}) do
        if bar.enabled then
            for _, inst in pairs(bar.insts or {}) do
                local cfg = inst.cfg
                local s = cfg and cfg.settings
                if cfg and cfg.type == "ldb" and s and s.source == "Arcanum Travel" then
                    local owner, icon, text = Controls(inst)
                    if owner then
                        if s.showIcon == false then
                            if s.showText ~= false then textOnly = true end
                        else
                            local short = s.showText == false
                            if short then compact = true else full = true end
                            entries[owner] = {
                                owner = owner, icon = icon, label = text, compact = short,
                                withLabel = s.showLabel, vertical = inst.ctx and inst.ctx.IsVertical(),
                            }
                        end
                    end
                end
            end
        end
    end
    -- DataBroker fields are shared across displays. Only use a blank
    -- middle spacer when different blocks ask for conflicting modes.
    local middle = textOnly and full
    local gap = "   "
    if not textOnly or middle then
        gap = gap .. "|T" .. (middle and spacer or spellIcons[2]) .. ":0:0:0:0:64:64:5:59:5:59|t "
    end
    local icon = compact and spacer or spellIcons[1]
    local text = titles[1] .. gap .. titles[2]
    if broker.icon ~= icon then broker.icon = icon end
    if broker.text ~= text then broker.text = text end
    for owner, layer in pairs(layers) do
        if not entries[owner] or not (compact or middle) then
            layer:Hide()
            layer.compact = nil
        end
    end
    if compact or middle then
        for _, entry in pairs(entries) do Draw(entry, compact, middle) end
    end
end

function ns.BindBroker(obj)
    broker = obj
end

function ns.UpdateDisplay(book)
    for i = 1, 2 do
        titles[i], spellIcons[i] = book[i].title, book[i].icon
    end
    Sync()
end

-- Observe settings after DataBars applies them. No writes to its profile,
-- frame properties or code. No per-frame work or combat polling.
local events = CreateFrame("Frame")
local queued
local function Schedule()
    if not broker or queued or InCombatLockdown() then return end
    queued = true
    C_Timer.After(0, function()
        queued = false
        Sync()
    end)
end
events:RegisterEvent("PLAYER_ENTERING_WORLD")
events:RegisterEvent("PLAYER_REGEN_ENABLED")
events:RegisterEvent("UI_SCALE_CHANGED")
events:RegisterEvent("PLAYER_SPECIALIZATION_CHANGED")
events:RegisterEvent("GLOBAL_MOUSE_UP")
events:SetScript("OnEvent", function(_, event, unit)
    if event == "GLOBAL_MOUSE_UP" and not (EllesmereUIFrame and EllesmereUIFrame:IsShown()) then return end
    if event == "PLAYER_SPECIALIZATION_CHANGED" and unit ~= "player" then return end
    Schedule()
end)
