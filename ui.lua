local addonName, ns = ...

-- 1. Create the Window
local MainFrame = CreateFrame("Frame", "AltlienMainFrame", UIParent, "BasicFrameTemplateWithInset")
MainFrame:SetSize(400, 450)
MainFrame:SetPoint("CENTER")
MainFrame:Hide()
MainFrame:SetMovable(true)
MainFrame:EnableMouse(true)
MainFrame:RegisterForDrag("LeftButton")
MainFrame:SetScript("OnDragStart", MainFrame.StartMoving)
MainFrame:SetScript("OnDragStop", MainFrame.StopMovingOrSizing)

MainFrame.title = MainFrame:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
MainFrame.title:SetPoint("CENTER", MainFrame.TitleBg, "CENTER", 0, 0)
MainFrame.title:SetText("altlien: Weekly Overview")

-- 2. Create the Scroll Container (Safer version)
local ScrollFrame = CreateFrame("ScrollFrame", "AltlienScrollFrame", MainFrame, "UIPanelScrollFrameTemplate")
ScrollFrame:SetPoint("TOPLEFT", 10, -35)
ScrollFrame:SetPoint("BOTTOMRIGHT", -30, 10)

local Content = CreateFrame("Frame", "AltlienContentFrame", ScrollFrame)
Content:SetSize(350, 1) -- Height will be updated in UpdateOverview
ScrollFrame:SetScrollChild(Content)

ns.MainFrame = MainFrame
ns.Content = Content -- Store content directly for easier access

function ns.CreateMaxLevelDisplay(row, data)
    local v = data.vault or {raid = 0, dungeon = 0, world = 0}
    local tw = data.tw or {started = false, done = false, item = false}
    local dmf = data.dmf or {
        isActive = ns.IsDarkmoonFaireActive(),
        hasWhee = false,
        completedQuests = {} 
    }
 
    local isTW, title = ns.GetTimewalkingStatus()
    local isDMF = ns.IsDarkmoonFaireActive()


    local vText = row:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    vText:SetPoint("RIGHT", row, "RIGHT", -10, 0)
    
    local rStr = (v.raid > 0) and "" or "R: |cFFFF00000|r"
    local dStr = (v.dungeon > 0) and "" or " D: |cFFFF00000|r"
    local wStr = (v.world > 0) and "" or " W: |cFFFF00000|r"
    local tStr = (not isTW) and "" or (tw.done) and " TW:|cFF00FF00D|r" or (tw.started) and " TW:|cFF00FF00S|r" or " TW:|cFFFF0000NS|r"
    local iStr = (not isTW) and "" or (tw.item) and " TI:|cFF00FF00D|r" or " TI:|cFFFF0000NS|r"
    local fStr = (not isDMF) and "" or (dmf.completedQuests) and " D: " .. #dmf.completedQuests .. "" or ""


    vText:SetText(string.format("%s%s%s%s%s%s", rStr, dStr, wStr, tStr, iStr, fStr))
    return vText
end

function ns.CreateLevelingDisplay(row, data)
    local rightText = row:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    rightText:SetPoint("RIGHT", row, "RIGHT", -10, 0)

    local dmf = data.dmf or { isActive = false, hasWhee = false }
    local tw = data.tw or { started = false, done = false, item = false }
    local isTW, _ = ns.GetTimewalkingStatus() -- Added this

    local dmfStr = ""
    if not dmf.isActive then
        dmfStr = "|cff888888No Faire|r"
    else
        dmfStr = dmf.hasWhee and "|cff00ff00WHEE!|r" or "|cffff0000NO WHEE!|r"
    end
    
    -- Added TW status for leveling alts
    local tStr = (not isTW) and "" or (tw.done) and " TW:|cFF00FF00D|r" or (tw.started) and " TW:|cFF00FF00S|r" or " TW:|cFFFF0000NS|r"
    local iStr = (not isTW) and "" or (tw.item) and " TI:|cFF00FF00D|r" or " TI:|cFFFF0000NS|r"

    rightText:SetText(dmfStr .. tStr .. iStr)
    return rightText
end

-- 3. The Draw Function
function ns.UpdateOverview()
    local container = _G["AltlienContentFrame"]
    local scrollParent = _G["AltlienScrollFrame"] -- Look up the ScrollFrame
    
    if not container or not scrollParent then return end

    -- Clear current children
    local children = { container:GetChildren() }
    for _, child in ipairs(children) do
        child:Hide()
        child:SetParent(nil)
    end

    if not altlienDB then return end

    local lastReset = ns.GetLastResetTime()
    local offset = 0
    for charKey, data in pairs(altlienDB) do
        if type(data) == "table" and charKey:find("-") then
            -- Determine if this data is from the current week
	    if not data then 
		    data = { vault = {raid=0, dungeon=0, world=0}, tw = {started = false, done=false, item=false}, dmf = {isActive = false, hasWhee = false}, lastLogin = 0 }

	    end

            local isCurrentWeek = (data.lastLogin or 0) > lastReset
            
            -- Prepare a "cloned" data object for display
            -- If it's old data, we treat the progress as empty
            local displayData = data
            if not isCurrentWeek then
                -- Shallow copy to avoid overwriting the actual DB
                displayData = {
                    level = data.level,
                    class = data.class,
                    lastLogin = data.lastLogin,
                    vault = {raid=0, dungeon=0, world=0},
                    tw = {started=false, done=false, item=false},
                    dmf = data.dmf -- DMF might still be active, keep for context
                }
            end

	    local ignore = ns.CalculateIgnoreStatus(displayData)

	    if(not ignore) then
	        local row = CreateFrame("Frame", nil, container)
                row:SetSize(350, 15)
                row:SetPoint("TOPLEFT", container, "TOPLEFT", 0, -offset)
                row:Show()

                -- [Left Side: Name and Level]
                local name = row:CreateFontString(nil, "OVERLAY", "GameFontNormal")
                name:SetPoint("TOPLEFT", row, "TOPLEFT", 10, 0)
                local color = RAID_CLASS_COLORS[data.class] or {r=1, g=1, b=1}
                name:SetText(string.format("|cff%02x%02x%02x%s|r", 
                (color.r or 0)*255, (color.g or 0)*255, (color.b or 0)*255, charKey))

                -- [Right Side: Contextual Info]
                -- local rightText = row:CreateFontString(nil, "OVERLAY", "GameFontNormal")
                -- rightText:SetPoint("RIGHT", row, "RIGHT", -10, 0)

                if (displayData.level or 0) >= 80 then
 		    ns.CreateMaxLevelDisplay(row, displayData)  
	        else
		    ns.CreateLevelingDisplay(row, displayData)
	        end

                if not isCurrentWeek then
	            name:SetAlpha(0.5)
                else
                    name:SetAlpha(1.0)
                end
                offset = offset + 15
	     end
	 end
    end
    
    container:SetHeight(offset)
end

