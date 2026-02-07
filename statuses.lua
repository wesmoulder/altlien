local addonName, ns = ...

function ns.GetTimewalkingStatus()
    local today = date("*t")
    C_Calendar.SetAbsMonth(today.year, today.month)
    
    local numEvents = C_Calendar.GetNumDayEvents(0, today.day)
    for i = 1, numEvents do
        local event = C_Calendar.GetDayEvent(0, today.day, i)
        if event and event.title then
            local title = event.title
            -- Look for "Timewalking" OR any expansion-specific "Dungeon Event"
            if title:find("Timewalking") or title:find("Dungeon Event") then
                -- Final safety: Make sure it's not a standard "Heroic Dungeon Event"
                if not title:find("Heroic") then
                    return true, title
                end
            end
        end
    end
    return false, nil
end

function ns.IsDarkmoonFaireActive()
    -- Get current time data (Standard Lua date table)
    local today = date("*t")
    local day = today.day
    local weekday = today.wday -- 1 is Sunday, 2 is Monday... 7 is Saturday
    
    -- 1. Calculate the day of the month for the First Sunday
    -- We find how many days it's been since the most recent Sunday
    -- and walk backwards to the start of the month.
    local firstSunday = day - (weekday - 1)
    while firstSunday > 1 do
        firstSunday = firstSunday - 7
    end
    
    -- If we landed on a negative number or 0, it means the Sunday 
    -- is actually the next week
    if firstSunday < 1 then
        firstSunday = firstSunday + 7
    end

    -- 2. The Rule: Faire starts on the 1st Sunday and lasts 7 days
    -- (Sunday to the following Saturday)
    local faireStart = firstSunday
    local faireEnd = firstSunday + 6

    -- 3. Check if today's date is within that range
    if day >= faireStart and day <= faireEnd then
        return true
    else
        return false
    end
end

function ns.GetLastResetTime()
    -- Get seconds remaining until the NEXT reset
    local secondsToReset = C_DateAndTime.GetSecondsUntilWeeklyReset()
    local now = time()
    local nextReset = now + secondsToReset
    
    -- Subtract 7 days to find the start of the current weekly cycle
    local lastReset = nextReset - (7 * 24 * 60 * 60)
    return lastReset
end

-- Need to refactor this to cover the separation of values into components
function ns.CalculateIgnoreStatus(data)
    -- Default to not ignoring
    local ignore = false

    -- 1. Great Vault Check (Ignore if 3+ rewards available)
    local v = data.vault or {raid=0, dungeon=0, world=0}
    local totalVaultRewards = v.raid + v.dungeon + v.world
    if totalVaultRewards >= 1 then
        ignore = true
    end

    -- 2. Timewalking Exception
    -- If TW is active, we check if we're "done". 
    -- If we aren't done, we show the row (ignore = false)
    local isTWActive, _ = ns.GetTimewalkingStatus()
    if isTWActive then
        local tw = data.tw or {done = false, started = false, item = false}
        if not tw.done and not tw.item then
            ignore = false
        end
    end

    return ignore
end
