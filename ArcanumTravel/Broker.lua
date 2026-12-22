local _, ns = ...
if not ns.isMage then return end
local broker, book

local function Tooltip(owner)
    if ns.IsOpen() then return end
    local _, y = owner:GetCenter()
    local top = y and y * owner:GetEffectiveScale() > UIParent:GetHeight() * UIParent:GetEffectiveScale() / 2
    GameTooltip:SetOwner(owner, "ANCHOR_NONE")
    GameTooltip:ClearAllPoints()
    if top then
        GameTooltip:SetPoint("TOP", owner, "BOTTOM", 0, -6)
    else
        GameTooltip:SetPoint("BOTTOM", owner, "TOP", 0, 6)
    end
    GameTooltip:ClearLines()
    local r, g, b = ns.Accent()
    GameTooltip:AddLine("Arcanum Travel", r, g, b)
    if InCombatLockdown() then
        GameTooltip:AddLine("Unavailable in combat", 0.8, 0.8, 0.8)
    else
        GameTooltip:AddLine("Click Teleport or Portal to open its list.", 1, 1, 1)
        GameTooltip:AddLine("Left icon for Teleport, right icon for Portal.", 0.72, 0.75, 0.8)
    end
    GameTooltip:Show()
end

local function BarText()
    local left = book and book[1].title or "Teleport"
    local right = book and book[2].title or "Portal"
    local icon = book and book[2].icon or 135748
    return left .. "   |T" .. icon .. ":0:0:0:0:64:64:5:59:5:59|t " .. right
end

-- DataBars forwards both labels through one button. Measure its visible
-- text in our own hidden FontString. No overlay or hooks on the display.
local measure
local function PickLabel(owner, button)
    local compact = ns.CompactClick(owner, button)
    if compact then return compact end
    local x, y = GetCursorPosition()
    local scale = owner:GetEffectiveScale()
    local hasText = false
    for _, region in ipairs({owner:GetRegions()}) do
        if region:GetObjectType() == "FontString" and region:IsShown() then
            local text = region:GetText() or ""
            local divider = text:find("   ", 1, true) or text:find("|T", 1, true)
            if text ~= "" and text ~= "Arcanum Travel" then hasText = true end
            if divider and divider > 1 then
                local left = region:GetLeft()
                local file, size, flags = region:GetFont()
                local units = region.GetEffectiveScale and region:GetEffectiveScale() or scale
                if region.GetNumLines and region:GetNumLines() > 1 and region:GetTop() then
                    -- Vertical bars can wrap the second label onto the next line.
                    return y / units >= region:GetTop() - region:GetStringHeight() / region:GetNumLines() and 1 or 2
                end
                if left and file and size then
                    if not measure then
                        measure = UIParent:CreateFontString(nil, "OVERLAY")
                        measure:Hide()
                    end
                    measure:SetFont(file, size, flags or "")
                    local prefix = text:sub(1, divider - 1):gsub("%s+$", "")
                    measure:SetText(prefix)
                    local w = measure:GetUnboundedStringWidth()
                    if w > 0 then
                        local split = left + w + size * 0.4
                        return x / units < split and 1 or 2
                    end
                end
            end
        end
    end
    if not hasText then return button == "RightButton" and 2 or 1 end
    return x / scale < owner:GetCenter() and 1 or 2
end

local function OnClick(owner, button)
    if button ~= "LeftButton" and button ~= "RightButton" then return end
    if InCombatLockdown() then ns.Toggle(owner, 1) return end
    local ok, kind = pcall(PickLabel, owner, button)
    if not ok then
        local center = owner:GetCenter()
        kind = center and GetCursorPosition() / owner:GetEffectiveScale() >= center and 2 or 1
    end
    ns.Toggle(owner, kind)
end

local function Register()
    if broker or not LibStub then return end
    local ldb = LibStub:GetLibrary("LibDataBroker-1.1", true)
    if not ldb then return end
    broker = ldb:NewDataObject("Arcanum Travel", {
        type = "launcher", label = "Arcanum Travel", text = BarText(),
        icon = book and book[1].icon or 135763,
        iconCoords = { 0.08, 0.92, 0.08, 0.92 },
        OnEnter = Tooltip,
        OnLeave = function(owner)
            if GameTooltip:IsOwned(owner) then GameTooltip:Hide() end
        end,
        OnClick = OnClick,
    })
    ns.BindBroker(broker)
end
Register()

local events = CreateFrame("Frame")
local needsIcons, queued = true, false
function ns.RefreshBook()
    if not book then
        book = ns.ReadBook()
        ns.UpdateDisplay(book)
        needsIcons = not (book[1].flyout and book[2].flyout)
        if book[1].pending or book[2].pending then
            events:RegisterEvent("SPELL_DATA_LOAD_RESULT")
        else
            events:UnregisterEvent("SPELL_DATA_LOAD_RESULT")
        end
    end
    return book
end

-- Collapse bursts of spell updates. Once the two flyout icons are known,
-- a closed menu only invalidates the cache. No polling or combat scans.
events:RegisterEvent("PLAYER_LOGIN")
events:RegisterEvent("PLAYER_ENTERING_WORLD")
events:RegisterEvent("SPELLS_CHANGED")
events:RegisterEvent("PLAYER_REGEN_ENABLED")
events:SetScript("OnEvent", function(_, event, spellID, success)
    if event == "PLAYER_LOGIN" then Register() return end
    if event == "SPELL_DATA_LOAD_RESULT" and not success then return end
    if event ~= "PLAYER_REGEN_ENABLED" then book = nil end
    if queued or InCombatLockdown() or (not needsIcons and not ns.IsOpen()) then return end
    queued = true
    C_Timer.After(0.15, function()
        queued = false
        if InCombatLockdown() then return end
        if ns.IsOpen() then
            ns.RefreshOpenMenu()
        elseif needsIcons then
            ns.RefreshBook()
        end
    end)
end)

SLASH_ARCANUMTRAVEL1 = "/atravel"
SlashCmdList.ARCANUMTRAVEL = function(message)
    local arg = (message or ""):lower():match("^%s*(.-)%s*$")
    if arg == "status" then
        if InCombatLockdown() then print("Arcanum Travel: try again after combat.") return end
        book = nil
        local current = ns.RefreshBook()
        local function Summary(list)
            return ("%s %d (%s)"):format(list.title, #list, list.flyout and ("flyout " .. list.flyout) or "spell IDs")
        end
        print("|cffb266e6Arcanum Travel|r  " .. Summary(current[1]) .. "  /  " .. Summary(current[2]))
        if not broker then print("No LibDataBroker display detected.") end
    elseif arg == "" or arg == "teleport" or arg == "portal" then
        ns.Toggle(nil, arg == "portal" and 2 or 1)
    else
        print("Use /atravel, /atravel portal or /atravel status.")
    end
end
