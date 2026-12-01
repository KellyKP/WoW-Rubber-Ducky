-- Rubber Ducky: opening what you fish up. With the setting on, clams, Bloated
-- fish and the crates and trunks that come up on your line are opened for you,
-- one at a time, a moment after the loot window closes.
--
-- Only fishing finds (never a gift or anything else you might be keeping), only
-- ones that aren't locked (lockboxes are for lockpicking or a key), never in a
-- fight, never while a vendor, bank, mailbox, trade or auction window is open
-- (using an item there would sell, store or send it), never mid-cast (it would
-- stop your line), and only with room in your bags for what's inside.

local ADDON, ns = ...
local Opener = {}
ns.Opener = Opener

Opener.ROOM = 2     -- free bag slots needed first
Opener.DELAY = 0.4  -- after the loot window closes

-- what counts: the fishing finds that open (the clam, crates, trunks...) and the Bloated fish
function Opener.Openable(id)
    local D = ns.JournalData
    if not (D and id) then return false end
    local f = D.FINDS and D.FINDS[id]
    if f and f[1] == "treasure" then return true end
    return Opener.BLOATED[id] or false
end
Opener.BLOATED = { [6643] = true, [6645] = true, [6647] = true, [8366] = true, [13881] = true, [13891] = true,
    [21162] = true, [21164] = true, [21243] = true }

-- a window open where using an item would do something else with it
local BUSY = { "MerchantFrame", "BankFrame", "MailFrame", "SendMailFrame", "TradeFrame", "GuildBankFrame",
    "AuctionHouseFrame", "AuctionFrame", "LootFrame" }
function Opener.Busy()
    if InCombatLockdown and InCombatLockdown() then return true end
    if UnitCastingInfo and UnitCastingInfo("player") then return true end
    if UnitChannelInfo and UnitChannelInfo("player") then return true end
    for _, name in ipairs(BUSY) do
        local f = _G[name]
        if f and f.IsShown and f:IsShown() then return true end
    end
    return false
end

local function FreeSlots()
    local free = 0
    local get = C_Container and C_Container.GetContainerNumFreeSlots
    if not get then return 0 end
    for b = 0, 4 do free = free + (ns.Safe(get, b) or 0) end
    return free
end

-- the game's tooltip says "Locked" on lockboxes and locked chests
local function Locked(bag, slot)
    local d = C_TooltipInfo and C_TooltipInfo.GetBagItem and ns.Safe(C_TooltipInfo.GetBagItem, bag, slot)
    local word = LOCKED or "Locked"
    for _, l in ipairs(d and d.lines or {}) do
        if l.leftText == word then return true end
    end
    return false
end

-- the next thing to open: { bag, slot } or nil
function Opener.Next()
    local nslots = C_Container and C_Container.GetContainerNumSlots
    local info = C_Container and C_Container.GetContainerItemInfo
    if not (nslots and info) then return nil end
    for b = 0, 4 do
        for s = 1, (ns.Safe(nslots, b) or 0) do
            local i = ns.Safe(info, b, s)
            if i and i.itemID and i.hasLoot and not i.isLocked and Opener.Openable(i.itemID) and not Locked(b, s) then
                return b, s
            end
        end
    end
end

-- open one, if it's a good moment; the loot window closing brings the next
function Opener.Try()
    if not (ns.db and ns.db.autoOpen) then return false end
    if Opener.Busy() or FreeSlots() < Opener.ROOM then return false end
    local b, s = Opener.Next()
    if not b then return false end
    return ns.Safe(C_Container.UseContainerItem, b, s) ~= false
end

local f = CreateFrame("Frame")
f:RegisterEvent("LOOT_CLOSED")
f:SetScript("OnEvent", function()
    if not (ns.db and ns.db.autoOpen) then return end
    if C_Timer then C_Timer.After(Opener.DELAY, Opener.Try) else Opener.Try() end
end)
