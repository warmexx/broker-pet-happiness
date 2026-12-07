local AddOn, LDB = unpack(Broker_PetHappiness)
local DataObject = {}
local AE = LibStub("AceEvent-3.0"):Embed(DataObject)

AddOn.FeedEffectObject = DataObject

local SPELL_FEED_PET = 1539

-- Forever has no UnitBuff, and may hand out secret aura data that cannot be compared
local function IsSecret(value)
    return issecretvalue and issecretvalue(value)
end

local function GetPetBuff(index)
    if UnitBuff then
        local name, icon, _, _, _, _, _, _, _, spellId = UnitBuff("pet", index, "HELPFUL")
        return name, icon, spellId
    end
    local ok, aura = pcall(C_UnitAuras.GetAuraDataByIndex, "pet", index, "HELPFUL")
    if not ok or not aura then return end
    if (issecrettable and issecrettable(aura)) or IsSecret(aura.spellId) then
        return true
    end
    return aura.name, aura.icon, aura.spellId, aura.auraInstanceID
end

local function Update()
    DataObject.index = nil
    DataObject.auraInstanceID = nil
    DataObject.icon = nil
    DataObject.text = nil

    local index = 1
    repeat
        local name, icon, spellId, auraInstanceID = GetPetBuff(index)
        if spellId == SPELL_FEED_PET then
            DataObject.index = index
            DataObject.auraInstanceID = auraInstanceID
            DataObject.icon = icon
            DataObject.text = name
            return
        end
        index = index + 1
    until not name
end

function DataObject.OnInitialize(self)
    self:RegisterEvent("UNIT_AURA", Update)
end

function DataObject.OnTooltipShow(tooltip)
    if DataObject.auraInstanceID and tooltip.SetUnitBuffByAuraInstanceID then
        tooltip:SetUnitBuffByAuraInstanceID("pet", DataObject.auraInstanceID, "HELPFUL")
    elseif DataObject.index then
        tooltip:SetUnitBuff("pet", DataObject.index)
    end
end
