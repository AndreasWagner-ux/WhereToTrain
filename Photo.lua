-- Where to Train? [Forever] - /wtt fotos: takes screenshots of every window by itself (22 Dec 2026).
-- Opens the spell list, the profession recipes and the setup one after another and takes a picture
-- of each with the game's own screenshot (WoW keeps them in _forever_\Screenshots). The direction
-- arrow is on every picture: if it has no target, it points to the nearest trainer for the time.
-- Afterwards everything is as before. Not in combat.
-- License: GPL-3.0-or-later

local ADDON, ns = ...
local TX = ns.TX

local WAIT = 0.8 -- seconds for a window to draw before the picture

local running, queue, step, after
local ev = CreateFrame("Frame")

local function ListOpen() return ns.List and ns.List.IsShown and ns.List.IsShown() end

local function Next()
    step = table.remove(queue, 1)
    if not step then
        if after then after() end
        running, after = nil, nil
        ns.Print(TX("Pictures done. They are in the folder _forever_\\Screenshots."))
        return
    end
    if InCombatLockdown() then
        queue, step = {}, nil
        if after then after() end
        running, after = nil, nil
        ns.Print(TX("Pictures stopped: you are in combat."))
        return
    end
    step.show()
    C_Timer.After(WAIT, function()
        if not running then return end
        GameTooltip:Hide()
        Screenshot()
    end)
end

ev:SetScript("OnEvent", function(_, event)
    if not running then return end
    if event == "SCREENSHOT_FAILED" then
        ns.Print(TX("A picture failed: ") .. (step and step.name or "?"))
    end
    if step and step.hide then step.hide() end
    C_Timer.After(0.3, Next)
end)
ev:RegisterEvent("SCREENSHOT_SUCCEEDED")
ev:RegisterEvent("SCREENSHOT_FAILED")

function ns.Photos()
    if running then return end
    if InCombatLockdown() then
        ns.Print(TX("Not in combat."))
        return
    end
    running = true

    -- how things are now, to put them back afterwards
    local wasList, wasMode = ListOpen(), ns.List.GetMode()
    local wasSetup = ns.SetupOpen()
    local arrowSet = false
    if not ns.Arrow.Active() then
        local t = ns.NearestTrainer()
        if t then ns.Arrow.Set(t, true, false); arrowSet = true end
    end
    if wasSetup then ns.ToggleSetup() end
    if wasList then ns.List.Toggle() end

    local function CloseList() if ListOpen() then ns.List.Toggle() end end
    queue = {
        { name = TX("spell list"),
          show = function() ns.List.Toggle(); ns.List.Mode(false) end, hide = CloseList },
        { name = TX("profession recipes"),
          show = function() ns.List.Toggle(); ns.List.Mode(true) end, hide = CloseList },
        { name = TX("weapon masters"),
          show = function() ns.List.Toggle(); ns.List.Mode("arms") end, hide = CloseList },
        { name = TX("setup"),
          show = function() ns.ToggleSetup() end, hide = function() if ns.SetupOpen() then ns.ToggleSetup() end end },
    }
    after = function()
        if arrowSet then ns.Arrow.Clear() end
        if wasList then
            ns.List.Toggle()
            ns.List.Mode(wasMode)
        end
        if wasSetup and not ns.SetupOpen() then ns.ToggleSetup() end
    end
    ns.Print(TX("Taking %s pictures, please wait a moment."):format(#queue))
    Next()
end
