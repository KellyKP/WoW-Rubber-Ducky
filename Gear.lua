-- Rubber Ducky: pole swap. The "Pole" character macro runs
-- "/ducky swap", which equips your pole or the last weapons you held.

local _, ns = ...
local Gear = {}
ns.Gear = Gear

local MH, OH = 16, 17
local MACRO, MACRO_BODY = "Pole", "/ducky swap"
local POLE_ICON = "Interface\\Icons\\INV_Fishingpole_02"

local function Info(id)
    if not id then return end
    return ns.Safe(function()
        local _, _, _, _, icon, classID, subclassID = C_Item.GetItemInfoInstant(id)
        return icon, classID, subclassID
    end)
end

local function IsPole(id)
    local _, classID, subclassID = Info(id)
    return classID == 2 and subclassID == 20
end
Gear.IsPole = IsPole

-- remembered gear is per character: { pole = id, weapons = { mh, oh } }
function Gear.Mine()
    local key = (UnitName("player") or "?") .. "-" .. (GetRealmName() or "?")
    ns.db.gear = ns.db.gear or {}
    ns.db.gear[key] = ns.db.gear[key] or {}
    return ns.db.gear[key]
end

local function Equipped(slot) return ns.Safe(GetInventoryItemID, "player", slot) end
function Gear.PoleEquipped() return IsPole(Equipped(MH)) end

local function InBags(id)
    if not id then return false end
    return (ns.Safe(function() return C_Item.GetItemCount(id) end) or 0) > 0
end

-- Broken: in your bags, but worn down to nothing (0 durability). The game
-- still lets you hold it, it just does nothing until it's repaired.
local function Broken(id)
    if not id then return false end
    local broken, whole = false, false
    ns.Safe(function()
        for bag = 0, (NUM_BAG_SLOTS or 4) do
            for slot = 1, C_Container.GetContainerNumSlots(bag) or 0 do
                if C_Container.GetContainerItemID(bag, slot) == id then
                    local cur, max = C_Container.GetContainerItemDurability(bag, slot)
                    if max and max > 0 and cur == 0 then broken = true else whole = true end
                end
            end
        end
    end)
    return broken and not whole
end
Gear.Broken = Broken

-- last pole used if you still have it, else the first in your bags
local function FindPole()
    local last = Gear.Mine().pole
    if last and (InBags(last) or Equipped(MH) == last) then return last end
    local found
    ns.Safe(function()
        for bag = 0, (NUM_BAG_SLOTS or 4) do
            for slot = 1, C_Container.GetContainerNumSlots(bag) or 0 do
                local id = C_Container.GetContainerItemID(bag, slot)
                if id and IsPole(id) then found = id; return end
            end
        end
    end)
    return found
end
Gear.FindPole = FindPole

-------------------------------------------------------------------------------
-- Fishing gear: when the pole goes on (however it got there), anything in your
-- bags with a fishing bonus goes on too, the best one for each slot; when the
-- pole comes off, what you had on goes back. Found by its tooltip ("+5 Fishing"),
-- so it covers Forever's own pieces too. Out of combat only, like the pole.
-------------------------------------------------------------------------------

local LOC_SLOT = {
    INVTYPE_HEAD = 1, INVTYPE_NECK = 2, INVTYPE_SHOULDER = 3, INVTYPE_BODY = 4, INVTYPE_CHEST = 5,
    INVTYPE_ROBE = 5, INVTYPE_WAIST = 6, INVTYPE_LEGS = 7, INVTYPE_FEET = 8, INVTYPE_WRIST = 9,
    INVTYPE_HAND = 10, INVTYPE_FINGER = 11, INVTYPE_TRINKET = 13, INVTYPE_CLOAK = 15,
}
Gear.LOC_SLOT = LOC_SLOT

-- the fishing bonus on a tooltip, or 0
local function Bonus(data)
    if not (data and data.lines) then return 0 end
    for _, line in ipairs(data.lines) do
        local t = (line.leftText or ""):lower()
        if t:find("fishing") then
            local n = tonumber(t:match("%+%s*(%d+)") or t:match("by (%d+)") or "")
            if n and n > 0 then return n end
        end
    end
    return 0
end
Gear.Bonus = Bonus

local function WornBonus(slot)
    local d = C_TooltipInfo and C_TooltipInfo.GetInventoryItem and ns.Safe(C_TooltipInfo.GetInventoryItem, "player", slot)
    return Bonus(d)
end

-- the best fishing piece in your bags for each slot: [slot] = { id, bonus }
function Gear.FishingGear()
    local best = {}
    if not (C_TooltipInfo and C_TooltipInfo.GetBagItem) then return best end
    ns.Safe(function()
        for bag = 0, (NUM_BAG_SLOTS or 4) do
            for slot = 1, C_Container.GetContainerNumSlots(bag) or 0 do
                local id = C_Container.GetContainerItemID(bag, slot)
                if id then
                    local _, _, _, loc = C_Item.GetItemInfoInstant(id)
                    local to = loc and LOC_SLOT[loc]
                    if to then
                        local b = Bonus(ns.Safe(C_TooltipInfo.GetBagItem, bag, slot))
                        if b > 0 and (not best[to] or b > best[to].bonus) then best[to] = { id = id, bonus = b } end
                    end
                end
            end
        end
    end)
    return best
end

local outfitPending -- a change waiting for the fight to end: true (pole on), false (off)

-- the pole's gone on (on = true) or come off (false): the fishing gear follows
function Gear.Outfit(on)
    if ns.db and ns.db.fishingGear == false then return end
    if InCombatLockdown() or (UnitAffectingCombat and UnitAffectingCombat("player")) then
        outfitPending = on; return
    end
    outfitPending = nil
    local equip = (C_Item and C_Item.EquipItemByName) or EquipItemByName
    local mine = Gear.Mine()
    if on then
        local was = mine.outfit or {} -- (still there from last time: keep what you had on then)
        for slot, pick in pairs(Gear.FishingGear()) do
            if WornBonus(slot) < pick.bonus then
                local before = Equipped(slot) or false
                if was[slot] then before = was[slot].before end
                ns.Safe(equip, pick.id, slot)
                was[slot] = { before = before, fishing = pick.id }
            end
        end
        mine.outfit = next(was) and was or nil
    else
        local was = mine.outfit
        mine.outfit = nil
        if not was then return end
        for slot, w in pairs(was) do
            -- only if the fishing piece is still on (you may have changed it since)
            if Equipped(slot) == w.fishing then
                if w.before and InBags(w.before) then
                    ns.Safe(equip, w.before, slot)
                elseif w.before == false and PickupInventoryItem and PutItemInBackpack then
                    -- it was empty: take the fishing piece off again
                    ns.Safe(function()
                        PickupInventoryItem(slot)
                        if CursorHasItem and CursorHasItem() then PutItemInBackpack() end
                        if CursorHasItem and CursorHasItem() and ClearCursor then ClearCursor() end
                    end)
                end
            end
        end
    end
end

-- called once gear changes settle, so a half-done swap isn't recorded
-- The swap splash follows what actually changed, not what was asked for, so a
-- manual swap in between can't make it show the wrong one.
local swapAt = 0      -- when /ducky swap last equipped something
local wasPole         -- main hand held a pole at the last look (nil before login)

local function CheckSwapSplash()
    local mh = Equipped(MH)
    if not mh then return end
    local isPole = IsPole(mh)
    if wasPole ~= nil and isPole ~= wasPole then
        if GetTime() - swapAt < 3 and ns.Splash then
            swapAt = 0
            ns.Safe(ns.Splash.ShowSwap, ns.Splash, isPole and "pole" or "weapon")
        end
        -- the fishing gear follows the pole, however it went on or came off
        C_Timer.After(0.2, function() Gear.Outfit(isPole) end)
    end
    wasPole = isPole
end

function Gear:Remember()
    local mh, oh = Equipped(MH), Equipped(OH)
    if mh and IsPole(mh) then
        Gear.Mine().pole = mh
    elseif mh then
        Gear.Mine().weapons = { mh = mh, oh = oh }
    end
end

-- icon: what the next press puts on
function Gear:NextIcon()
    if Gear.PoleEquipped() then
        local w = Gear.Mine().weapons
        return (w and w.mh and Info(w.mh)) or POLE_ICON
    end
    local pole = FindPole()
    return (pole and Info(pole)) or POLE_ICON
end

local function MacroIndex() return ns.MacroIndex(MACRO) end

local pending, lastIcon, waiting = false, nil, false

-- EditMacro while the Macros window is open can throw away an edit in
-- progress, so wait for it to close
local function MacroWindowOpen() return MacroFrame and MacroFrame:IsShown() end

function Gear:Update(create)
    if InCombatLockdown() then pending = true; return end
    pending = false
    local index = MacroIndex()
    local icon = self:NextIcon()
    if index then
        if icon ~= lastIcon then
            if MacroWindowOpen() then
                if not waiting then
                    waiting = true
                    C_Timer.After(1, function() waiting = false; Gear:Update() end)
                end
                return index
            end
            ns.Safe(EditMacro, index, MACRO, icon, MACRO_BODY)
            lastIcon = icon
        end
    elseif create then
        local ok, i = pcall(CreateMacro, MACRO, icon, MACRO_BODY, true) -- per character
        if not ok or not i then
            ns.Print("pole swap: couldn't create the macro (%s)", tostring(i or "your character macros may be full"))
            return
        end
        index = i
        lastIcon = icon
    end
    if Gear.onChange then Gear.onChange() end
    return index
end

function Gear:Pickup()
    if InCombatLockdown() then return end
    local index = self:Update(true)
    if index then ns.Safe(PickupMacro, index) end
end

-- you pressed something, so problems go to chat
local Say = function(msg) ns.Chat(msg) end

-- what Ducky says if you try mid-fight, depending on which way you were going
Gear.FIGHT_POLE = {
    "Whoa! Should we really fish right now? Let's wait until the fight's over!",
    "Fishing? Mid-fight?! Let's deal with this first, then we'll cast.",
    "The fish can wait! Let's finish this fight first.",
    "Hold that line! No fishing till the fighting's done.",
}
Gear.FIGHT_WEAPON = {
    "Whoa, not in the middle of a fight! Let's swap once it's over.",
    "Can't swap mid-scuffle! Hang in there till the fight's done.",
    "Hands are a bit full right now! We'll swap when the fight's over.",
}

-- target: "pole", "weapon", or nil to toggle
function Gear:Swap(target)
    local function toPoleNext()
        if target == "pole" then return true elseif target == "weapon" then return false end
        return not Gear.PoleEquipped()
    end
    -- not in a fight at all, either way: a pole that goes on mid-fight can't come
    -- off again until it's over
    if InCombatLockdown() or (UnitAffectingCombat and UnitAffectingCombat("player")) then
        local lines = toPoleNext() and Gear.FIGHT_POLE or Gear.FIGHT_WEAPON
        Say(lines[math.random(#lines)]); return false
    end
    if GetTime() - swapAt < 1 then return false end -- previous swap still going through
    local toPole
    if target == "pole" then toPole = true
    elseif target == "weapon" then toPole = false
    else toPole = not Gear.PoleEquipped() end
    local equip = (C_Item and C_Item.EquipItemByName) or EquipItemByName
    if toPole then
        if Gear.PoleEquipped() then return false end
        local pole = FindPole()
        if not pole then Say("Oops! Can't find your fishing pole. Did you misplace it?"); return false end
        if Broken(pole) then Say("Heads up: your fishing pole's broken! It won't catch a thing until it's repaired.") end
        swapAt = GetTime()
        ns.Safe(equip, pole, MH)
    else
        if not Gear.PoleEquipped() and target == "weapon" then return false end
        local w = Gear.Mine().weapons
        if not (w and w.mh) then Say("I don't know your weapon yet! Equip it once and I'll remember it."); return false end
        if not InBags(w.mh) and Equipped(MH) ~= w.mh then
            Say("Oops! Can't find your weapon. Did you misplace it?"); return false
        end
        if Broken(w.mh) or Broken(w.oh) then
            Say("Heads up: your weapon's broken! It won't do much until it's repaired.")
        end
        swapAt = GetTime()
        ns.Safe(equip, w.mh, MH)
        if w.oh then ns.Safe(equip, w.oh, OH) end
    end
    return true
end

-------------------------------------------------------------------------------
local settle = 0
local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_LOGIN")
events:RegisterEvent("PLAYER_EQUIPMENT_CHANGED")
events:RegisterEvent("BAG_UPDATE_DELAYED")
events:RegisterEvent("PLAYER_REGEN_ENABLED")
events:SetScript("OnEvent", function(_, event, slot)
    if not ns.db then return end
    if event == "PLAYER_EQUIPMENT_CHANGED" or event == "PLAYER_LOGIN" then
        if event == "PLAYER_EQUIPMENT_CHANGED" and slot ~= MH and slot ~= OH then return end
        if event == "PLAYER_LOGIN" then wasPole = nil end
        if slot == MH or event == "PLAYER_LOGIN" then CheckSwapSplash() end
        settle = settle + 1
        local token = settle
        C_Timer.After(0.3, function()
            if token ~= settle then return end
            Gear:Remember()
            Gear:Update()
        end)
    elseif event == "PLAYER_REGEN_ENABLED" then
        if pending then Gear:Update() end
        if outfitPending ~= nil and outfitPending == Gear.PoleEquipped() then Gear.Outfit(outfitPending) end
    else
        Gear:Update()
    end
end)
