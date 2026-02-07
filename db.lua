local addonName, ns = ...

function ns.InitializeDB()
    if not altlienDB then altlienDB = {} end
    if not altlienDB.minimap then altlienDB.minimap = {} end

    local charKey = UnitName("player") .. "-" .. GetRealmName()
    if not altlienDB[charKey] then
        altlienDB[charKey] = { vault = {raid=0, dungeon=0, world=0}, tw = {started = false, done=false, item = false}, dmf = {isActive = false, hasWhee = false} }
    end
    
    -- Update "Live" data
    altlienDB[charKey].class = select(2, UnitClass("player"))
    altlienDB[charKey].level = UnitLevel("player")
    altlienDB[charKey].lastLogin = time()
end

function ns.ScanVault()
    -- Create a fresh table to return
    local vaultData = { raid = 0, dungeon = 0, world = 0 }

    -- Safety check for the API
    if not C_WeeklyRewards or not C_WeeklyRewards.GetActivities then
        return vaultData 
    end

    local activities = C_WeeklyRewards.GetActivities()
    for _, activity in ipairs(activities) do
        if activity.progress >= activity.threshold then
            if activity.type == Enum.WeeklyRewardChestThresholdType.Raid then
                vaultData.raid = vaultData.raid + 1
            elseif activity.type == Enum.WeeklyRewardChestThresholdType.MythicPlus then
                vaultData.dungeon = vaultData.dungeon + 1
            elseif activity.type == Enum.WeeklyRewardChestThresholdType.World then
                vaultData.world = vaultData.world + 1
            end
        end
    end

    return vaultData
end

-- Ids for the A * Journey Through Time 
local levelingQuests = {
    85947, -- Original
    85948, -- TBC
    85949, -- Wrath
    86556, -- Cata
    86560, -- MoP
    96563, -- WoD
    86564, -- Legion
    88808, -- BfA
    92647, -- Shadowlands
}

-- stolen shamelessly from a comment
local PT = {"Alch", "Arch", "BS", "Cook", "Ench", "Engr", "FA", "Fish", "Herb", "Insc", "JC", "LW", "Mine", "Skin", "Tail"}

-- search for quests that reward 500 or 200 badges and are level 1 
local itemQuests = {
    83285, -- Original
    40168, -- TBC  
    40173, -- Wrath
    40786, -- Cata horde
    40787, -- Cata alliance
    45563, -- MoP   
    55499, -- WoD horde
    55498, -- WoD alliance
    64710, -- Legion
    92650, -- Shadowlands
    89223, -- BFA horde
    89222, -- BFA alliance
}

function ns.ScanTW()
    local tw = {
	started = false,
        done = false, 
	item = false
    }

    -- A * Path Through Time are all part of the same quest line, so we short circuit to that
    local maxQuests = C_QuestLine.GetQuestLineQuests(1416)

    -- 2. Pick the right array based on player level
    local playerLevel = UnitLevel("player")
    local targetQuests = (playerLevel >= 80) and maxQuests or levelingQuests
    
    -- 3. Check if done or in quest log
    for _, questID in ipairs(targetQuests) do
	if not tw.done then 
	    tw.done = C_QuestLog.IsQuestFlaggedCompleted(questID)
        end

	if not tw.started then
	    local index = C_QuestLog.GetLogIndexForQuestID(questID)
	    tw.started = (index and index>0)
	end
    end

    for _, questID in ipairs(itemQuests) do
	if not tw.item then
	    tw.item = C_QuestLog.IsQuestFlaggedCompleted(questID)
	end

	if not tw.item then
            local index = C_QuestLog.GetLogIndexForQuestID(questID)
            tw.item = (index and index>0)
	end
    end

    return tw
end

function ns.ScanDMF()
    local dmf = {
        isActive = ns.IsDarkmoonFaireActive(),
        hasWhee = false,
	completedQuests = {}
    }

    -- Check for "WHEE!" buff (Spell ID 121037)
    for i = 1, 40 do
        local aura = C_UnitAuras.GetAuraDataByIndex("player", i, "HELPFUL")
        if not aura then break end 
        
        if aura.spellId == 121037 then
            dmf.hasWhee = true
            break
        end
    end

    local completedQuests = {} 

    for id=29506,29520,1 do 
	if (C_QuestLog.IsQuestFlaggedCompleted(id)) then 
		table.insert(completedQuests, PT[id-29505]) 
	end 
    end

    dmf.completedQuests = completedQuests
    return dmf
end

function ns.ScanProfessions()
    local profs = {}
    -- GetProfessions returns indices for (Prof1, Prof2, Archaeology, Fishing, Cooking)
    local p1, p2, arch, fishing, cooking = GetProfessions()
    local targetProfs = {p1, p2, cooking}

    for _, index in ipairs(targetProfs) do
        if index then
            local name, icon, rank, maxRank, _, _, spellID = GetProfessionInfo(index)
            table.insert(profs, {
                name = name,
                rank = rank,
                maxRank = maxRank,
                icon = icon
            })
        end
    end
    return profs
end

