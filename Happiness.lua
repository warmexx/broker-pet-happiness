local AddOn, LDB = unpack(Broker_PetHappiness)
local DataObject = {}
local AE = LibStub("AceEvent-3.0"):Embed(DataObject)

AddOn.HappinessObject = DataObject

-- Forever has the pet happiness of Classic in C_PetInfo
local GetPetHappiness = GetPetHappiness or (C_PetInfo and C_PetInfo.GetPetHappiness)
local GetPetFoodTypes = GetPetFoodTypes or (C_PetInfo and C_PetInfo.GetPetFoodTypes)

-- Forever draws the happiness with atlases; Classic with parts of one texture
local HAPPINESS_ATLAS = { "UI-PetMad", "UI-PetNeutral", "UI-PetHappiness" }
local HAPPINESS_TEXTURE = "Interface\\PetPaperDollFrame\\UI-PetHappiness"
local HAPPINESS_COORDS = {
    {0.375, 0.5625, 0, 0.359375},
    {0.1875, 0.375, 0, 0.359375},
    {0, 0.1875, 0, 0.359375}
}

local function GetHappinessIcon(happiness)
    local info = C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo(HAPPINESS_ATLAS[happiness])
    local file = info and (info.file or info.filename)
    if file then
        return file, {info.leftTexCoord, info.rightTexCoord, info.topTexCoord, info.bottomTexCoord}
    end
    return HAPPINESS_TEXTURE, HAPPINESS_COORDS[happiness]
end

-- Classic returns the food types one by one, Forever as a table
local function GetFoodTypes()
    if not GetPetFoodTypes then return end
    local foodTypes = { GetPetFoodTypes() }
    if type(foodTypes[1]) == "table" then
        foodTypes = foodTypes[1]
    end
    if #foodTypes > 0 then
        return foodTypes
    end
end

-- A string the client lacks must not stop the update
local function SafeFormat(fmt, ...)
    return fmt and format(fmt, ...)
end

local function Update()
    local happiness, damagePercentage, loyaltyRate
    if GetPetHappiness then
        happiness, damagePercentage, loyaltyRate = GetPetHappiness()
    end
    local hasPetUI, isHunterPet = HasPetUI()
    local petFoodTypes = GetFoodTypes()
    if not happiness or not HAPPINESS_COORDS[happiness] or not isHunterPet or not petFoodTypes then
        DataObject.icon = nil
        DataObject.text = nil
        DataObject.iconCoords = nil
        return
    end

    damagePercentage = damagePercentage or 0
    loyaltyRate = loyaltyRate or 0

    DataObject.icon, DataObject.iconCoords = GetHappinessIcon(happiness)
    DataObject.text = format(PERCENTAGE_STRING, damagePercentage)

    DataObject.tooltip = _G["PET_HAPPINESS" .. happiness] or HAPPINESS
    DataObject.tooltipDamage = SafeFormat(PET_DAMAGE_PERCENTAGE, damagePercentage)
    DataObject.tooltipDiet = SafeFormat(PET_DIET_TEMPLATE, BuildListString(unpack(petFoodTypes)))
    if loyaltyRate < 0 then
        DataObject.tooltipLoyalty = _G["LOSING_LOYALTY"]
        DataObject.text = DataObject.text .. " " .. loyaltyRate
    elseif loyaltyRate > 0 then
        DataObject.tooltipLoyalty = _G["GAINING_LOYALTY"]
        DataObject.text = DataObject.text .. " +" .. loyaltyRate
    else
        DataObject.tooltipLoyalty = nil
    end
end

function DataObject.OnInitialize(self)
    self:RegisterEvent("UNIT_HAPPINESS", Update)
    self:RegisterEvent("UNIT_PET", Update)
    self:RegisterEvent("PET_UI_UPDATE", Update)
    Update()
end

function DataObject.OnTooltipShow(tooltip)
    if not DataObject.text then
        tooltip:SetText(HAPPINESS, 1, 1, 1)
        tooltip:AddLine(ERR_NO_PET)
        return
    end

    tooltip:SetText(DataObject.tooltip, 1, 1, 1)
    if DataObject.tooltipDamage then
        tooltip:AddLine(DataObject.tooltipDamage)
    end
    if DataObject.tooltipLoyalty then
        tooltip:AddLine(DataObject.tooltipLoyalty)
    end
    if DataObject.tooltipDiet then
        tooltip:AddLine(" ")
        tooltip:AddLine(DataObject.tooltipDiet)
    end

    local currXP, nextXP = GetPetExperience()
    if not nextXP or nextXP == 0 then
        return
    end
    GameTooltip_ShowProgressBar(tooltip, min(0, currXP), nextXP, currXP, PERCENTAGE_STRING:format(math.floor((currXP/nextXP) * 100)))
end
