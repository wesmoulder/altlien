local addonName, ns = ...

local LDB = LibStub("LibDataBroker-1.1"):NewDataObject("altlien", {
    type = "launcher",
    text = "altlien",
    icon = "Interface\\AddOns\\altlien\\altlien.png",
    OnClick = function(self, button)
        if ns.MainFrame:IsShown() then
            ns.MainFrame:Hide()
        else
            ns.UpdateOverview()
            ns.MainFrame:Show()
        end
    end,
})

local f = CreateFrame("Frame")
f:RegisterEvent("ADDON_LOADED")
f:RegisterEvent("PLAYER_ENTERING_WORLD")

local function RefreshCurrentCharData()
    local charKey = UnitName("player") .. "-" .. GetRealmName()
    if not altlienDB[charKey] then return end

    -- 1. Gather current versions of data we want to keep 
    local currentVault = ns.ScanVault()
    local currentDMF = ns.ScanDMF()
    local currentTW = ns.ScanTW()

    -- 2. Store it in the database
    altlienDB[charKey].vault = currentVault
    altlienDB[charKey].dmf = currentDMF
    altlienDB[charKey].tw = currentTW

    -- 3. While we're at it, update other live stats
    altlienDB[charKey].level = UnitLevel("player")
    altlienDB[charKey].lastLogin = time()
    altlienDB[charKey].class = select(2, UnitClass("player"))  
end

f:SetScript("OnEvent", function(self, event, arg1)
    if event == "ADDON_LOADED" and arg1 == "altlien" then
        ns.InitializeDB() -- Call from namespace
        LibStub("LibDBIcon-1.0"):Register("altlien", LDB, altlienDB.minimap)
    elseif event == "PLAYER_ENTERING_WORLD" then
        C_Timer.After(1, RefreshCurrentCharData)
    end
end)

_G["AltlienTestDMF"] = ns.IsDarkmoonFaireActive
