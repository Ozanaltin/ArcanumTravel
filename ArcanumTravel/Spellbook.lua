local _, ns = ...
if select(2, UnitClass("player")) ~= "MAGE" then return end
ns.isMage = true

-- Identify the two class flyouts by their members, independent of language,
-- faction, or the position of the flyout in the book. These IDs also cover
-- standalone spells, e.g. Ancient Dalaran, and incomplete books during login.
local destinations = {
    {281403, 281400}, {281404, 281402}, {224869, 224871}, {53140, 53142},
    {3565, 11419}, {446540, 446534}, {32271, 32266}, {193759}, -- Hall of the Guardian
    {3562, 11416}, {344587, 344597}, {3567, 11417}, {33690, 33691},
    {35715, 35717}, {1259190, 1259194}, {32272, 32267}, {176248, 176246},
    {176242, 176244}, {3561, 10059}, {49359, 49360}, {49358, 49361},
    {3566, 11420}, {88342, 88345}, {88344, 88346}, {3563, 11418},
    {395277, 395289}, {132621, 132620}, {132627, 132626}, {120145, 120146},
}
local category = {}
for _, pair in ipairs(destinations) do
    for kind, id in ipairs(pair) do
        category[id] = kind
    end
end

local locale = GetLocale()
local english = locale == "enUS" or locale == "enGB"
local hints = {
    [53140] = "Northrend", [53142] = "Northrend",
    [224869] = "Broken Isles", [224871] = "Broken Isles",
    [1259190] = "Midnight", [1259194] = "Midnight",
    [32272] = "Legacy", [32267] = "Legacy",
}

local function Insert(group, base, id, slotName)
    if group.seen[id] or group.seen[base] then return end
    local info = C_Spell.GetSpellInfo(id)
    local name = info and info.name
    if not name or name == "" then name = slotName end
    if not name or name == "" then
        group.pending = true
        if C_Spell.RequestLoadSpellData then C_Spell.RequestLoadSpellData(id) end
        return
    end
    group.seen[base], group.seen[id] = true, true
    local ancient = base == 120145 or base == 120146
    local hint = hints[base] or ""
    if english then
        name = name:gsub("^Teleport:%s*", ""):gsub("^Portal:%s*", "")
        if base == 53140 or base == 53142 or base == 224869 or base == 224871 then
            name = "Dalaran"
        elseif ancient then
            name = "Dalaran Crater"
        end
    end
    group[#group + 1] = {
        id = id, name = name, icon = (info and info.iconID) or C_Spell.GetSpellTexture(id) or 134400,
        hint = ancient and "High drop" or hint, ancient = ancient,
    }
end

local function ReadFlyout(groups, item, index, bank)
    local title, _, count = GetFlyoutInfo(item.actionID)
    if not count or count == 0 then return end
    local slots, kind = {}
    for slot = 1, count do
        local base, override, known, name = GetFlyoutSlotInfo(item.actionID, slot)
        if base and base > 0 then
            local id = (override and override > 0) and override or base
            local match = category[base] or category[id]
            -- Never make a mixed travel flyout into a spell button list.
            if kind and match and kind ~= match then return end
            kind = kind or match
            slots[#slots + 1] = { base = base, id = id, known = known, name = name }
        end
    end
    if not kind then return end
    local group = groups[kind]
    group.flyout = item.actionID
    if title and title ~= "" then group.title = title end
    group.icon = item.iconID or C_SpellBook.GetSpellBookItemTexture(index, bank) or group.icon
    -- Preserve Blizzard's ordering, including newly added cities.
    for _, slot in ipairs(slots) do
        group.listed[slot.base], group.listed[slot.id] = true, true
        if slot.known then Insert(group, slot.base, slot.id, slot.name) end
    end
end

function ns.ReadBook()
    local groups = {
        { title = "Teleport", icon = C_Spell.GetSpellTexture(1259190) or 135763, seen = {}, listed = {} },
        { title = "Portal", icon = C_Spell.GetSpellTexture(1259194) or 135748, seen = {}, listed = {} },
    }
    local bank = Enum.SpellBookSpellBank.Player
    local direct, scanned = {}, {}
    for line = 1, C_SpellBook.GetNumSpellBookSkillLines() or 0 do
        local skill = C_SpellBook.GetSpellBookSkillLineInfo(line)
        if skill and not skill.shouldHide and (not skill.offSpecID or skill.offSpecID == 0) then
            for i = skill.itemIndexOffset + 1, skill.itemIndexOffset + skill.numSpellBookItems do
                local item = C_SpellBook.GetSpellBookItemInfo(i, bank)
                if item and item.itemType == Enum.SpellBookItemType.Flyout and item.actionID then
                    if not scanned[item.actionID] then
                        scanned[item.actionID] = true
                        ReadFlyout(groups, item, i, bank)
                    end
                elseif item and item.itemType == Enum.SpellBookItemType.Spell then
                    local base = category[item.actionID] and item.actionID or item.spellID
                    if category[base] then direct[base] = item.spellID or base end
                end
            end
        end
    end
    for _, pair in ipairs(destinations) do
        for kind, base in ipairs(pair) do
            local group = groups[kind]
            if not group.listed[base] and (direct[base] or IsPlayerSpell(base)) then
                Insert(group, base, direct[base] or base)
            end
        end
    end
    return groups
end
