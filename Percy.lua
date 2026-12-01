-- Rubber Ducky: Percy's Request Board. Percy the pelican carries little
-- fishing requests from folk around Azeroth (real NPCs): catch what they asked
-- for, Percy takes it round to show them (the fish stays in your bags: it's
-- proof, not a delivery), and a letter comes back with their thanks and a few
-- Shiny Fishbones. He also carries gifts of Fishbones between Fellow Ducky
-- Anglers fishing near each other.
--
-- Everything's kept per character, in the journal's saved data (j.percy).

local ADDON, ns = ...
local Percy = {}
ns.Percy = Percy

local ROWS = 4
local AWAY_MIN, AWAY_MAX = 60, 120   -- how long Percy's off showing it round, in seconds
Percy.GIFT_CAP = 50                  -- Fishbones you can give away in a day
Percy.GIFT_IN_CAP = 200              -- and take in, so nobody floods anyone
local DIR = ns.MEDIA .. "Percy\\"
local HAND = ns.MEDIA .. "Fonts\\PatrickHand-Regular.ttf"
local INK = { 0.27, 0.16, 0.08 }

local function Data() return ns.JournalData or {} end
local function Now() return time() end
local function R(a, b) return math.random(a, b) end
local function Print(fmt, ...)
    local cf = DEFAULT_CHAT_FRAME
    local text = select("#", ...) > 0 and fmt:format(...) or fmt
    if cf and cf.AddMessage then cf:AddMessage("|cffe6cc80Percy:|r " .. text) end
end
local function Sound(s) if ns.UI then ns.UI.Sound(s) end end

-- Percy has something to tell you: on his board if it's open, else in a speech
-- bubble by his mailbox on the log; in chat only when both are closed. (The log
-- can be a moment behind your pole going on, so a closed one gets a second look.)
local function Announce(said, chat, again)
    local board = _G.RubberDuckyPercy
    if board and board:IsShown() and Percy.Speak then Percy.Speak(said); return "board" end
    local log = _G.RubberDuckyLog
    if log and log:IsShown() then
        if ns.Log and ns.Log.MailSay and ns.Log.MailSay(said) and Percy.Squawk then Percy.Squawk() end
        return "mailbox"
    end
    if not again and C_Timer and C_Timer.After then
        C_Timer.After(0.6, function() Announce(said, chat, true) end)
        return "later"
    end
    Print(chat)
    return "chat"
end
Percy.Announce = Announce

-------------------------------------------------------------------------------
-- Who writes in: real folk, by faction (nil: anyone). npc and display are their
-- creature and model ids (from wowhead.com/forever), for their portrait on the board. Their letters: {fish} is
-- the fish, {n} how many, {lb} the weight, {zone} where.
-------------------------------------------------------------------------------

Percy.FOLK = {
    heming = { keep = { "Just a look, mind. I've more fish than I know what to do with." }, npc = 2626, display = 4491, name = "Old Man Heming", place = "Booty Bay", hi = "Ahoy there, angler.", lines = {
        "Percy flapped in with your {fish} and I nearly fell off the pier. Not bad. Not bad at all. Reminds me of me, forty years back.",
        "Well, I'll be. A proper {fish}. You keep fishing like that and they'll name a pier after you. A small one.",
    } },
    pagle = { keep = { "Don't need to keep it. Just want to see it." }, npc = 12919, display = 13099, name = "Nat Pagle", place = "Dustwallow Marsh", hi = "Got a moment, friend?", lines = {
        "That {fish}'s a fine one. I've caught bigger, mind, but I've been at this longer than you've been alive. Keep at it.",
        "Percy showed me your {fish}. Good line work. Now go sit by the water a while. That's the real secret.",
    } },
    riggle = { npc = 15077, display = 15235, name = "Riggle Bassbait", place = "Booty Bay", hi = "Hey there, champ!", lines = {
        "Now THAT'S a {fish}! I'd put you on the leaderboard if I had one handy. Here, for your trouble!",
        "Percy waddled in with your {fish} and the whole dock came to look. You've got a crowd now, friend!",
    } },
    dizzywig = { keep = { "Inspection only. No fish will be retained." }, npc = 3453, display = 7053, name = "Wharfmaster Dizzywig", place = "Ratchet", hi = "A business proposition for you.", lines = {
        "Received: one (1) {fish}, inspected and approved. Payment enclosed. Pleasure doing business!",
        "Your {fish} checks out. Percy's the only courier I trust: he never eats the cargo. Well, hardly ever.",
    } },
    noggen = { npc = 7564, display = 7185, name = "Marin Noggenfogger", place = "Gadgetzan", hi = "Greetings from Gadgetzan!", lines = {
        "A {fish}! Out here, a fish is practically a legend. The whole town came out to see it. Thank you!",
        "Percy brought your {fish} through the desert and it still looked splendid. Remarkable bird. Remarkable fish.",
    } },
    leland = { npc = 5493, display = 3285, faction = "Alliance", name = "Arnold Leland", place = "Stormwind City", hi = "Hello from Stormwind!", lines = {
        "I showed your {fish} to my students. Now they all want to learn fishing. Thanks for that, truly.",
        "A lovely {fish}. Clean catch, good size. I'd say you're past needing lessons from me.",
    } },
    brown = { npc = 1651, display = 3272, faction = "Alliance", name = "Lee Brown", place = "Elwynn Forest", hi = "Hi! It's Lee, from Crystal Lake.", lines = {
        "Wow! Is that a real {fish}? Percy let me hold it. Well, almost. He's very protective.",
        "That {fish}'s bigger than anything in Crystal Lake! Thank you for letting me see it.",
    } },
    blump = { npc = 10216, display = 9550, faction = "Alliance", name = "Gubber Blump", place = "Darkshore", hi = "Hello from the Auberdine dock!", lines = {
        "Your {fish}! I've been fishing off this dock for years and never seen one like it. Here's a little something.",
        "Percy brought your {fish} by the dock and I just about cried. A beauty. Thank you.",
    } },
    riggs = { npc = 3179, display = 3470, faction = "Alliance", name = "Harold Riggs", place = "Wetlands", hi = "Greetings from Menethil.", lines = {
        "Menethil's been rainy all week, so your {fish} was a sight for sore eyes. Thank you, angler.",
        "A cracking {fish}. I've pinned your name up by the harbour. Well done.",
    } },
    salma = { npc = 235, display = 1691, faction = "Alliance", name = "Salma Saldean", place = "Westfall", hi = "Hello, dear!", lines = {
        "The children squealed when Percy showed them your {fish}! Thank you, dear. You've made our week.",
        "Oh, what a {fish}. Percy wouldn't let me cook it, of course. That's alright. It was lovely just to see it.",
    } },
    deepwater = { npc = 1684, display = 1843, faction = "Alliance", name = "Khara Deepwater", place = "Loch Modan", hi = "Hail from the loch!",
        across = { hi = "I'll not pretend I trust yer lot, Horde. But I trust Percy.",
            thanks = "Still don't trust ye. Percy, though, I'd trust with me beard.", keep = { "Percy'll show me. Ye can keep it." } }, lines = {
        "Now there's a {fish}! The lads at the loch owe me a round. I said you'd do it.",
        "Your {fish} made it all the way to the loch. Percy's a marvel and so are you.",
    } },
    astaia = { npc = 4156, display = 2211, faction = "Alliance", name = "Astaia", place = "Darnassus", hi = "Ishnu-alah, angler.", lines = {
        "A {fish}, caught with care. The waters favour you. Thank you for sharing it.",
        "Percy brought your {fish} beneath the great tree. Elune smiles on a patient angler.",
    } },
    lumak = { npc = 3332, display = 1332, faction = "Horde", name = "Lumak", place = "Orgrimmar", hi = "Throm-ka, angler.",
        across = { hi = "Lumak does not trust Alliance. Lumak trusts the bird.",
            thanks = "Lumak still does not trust you. But the bird does.", keep = { "The bird shows Lumak. You keep the fish." } }, lines = {
        "Good {fish}. Strong catch. You fish like an orc. That is a compliment.",
        "Percy showed me your {fish}. My grunts didn't believe it. Now they do. Lok'tar!",
    } },
    mistrunner = { npc = 3028, display = 2088, faction = "Horde", name = "Kah Mistrunner", place = "Thunder Bluff", hi = "Greetings, young one.", lines = {
        "The Earth Mother provides, and you have the patience to receive. A fine {fish}.",
        "Your {fish} made the elders smile. Walk with the waters, friend.",
    } },
    cromwell = { keep = { "Merely to look. I've no appetite these days." }, npc = 4573, display = 2612, faction = "Horde", name = "Armand Cromwell", place = "Undercity", hi = "A word, if you'd permit.", lines = {
        "A {fish}. How... vivid. Things down here are rarely this lively. Thank you.",
        "Percy brought your {fish} through the canals. Most impressive. Few things impress me now.",
    } },
    zansoa = { npc = 5942, display = 4610, faction = "Horde", name = "Zansoa", place = "Durotar", hi = "Hey dere, mon!", lines = {
        "Dat {fish} be a good one, mon! Sen'jin be talkin' about it all week.",
        "Ya done good wit dat {fish}. Da spirits of da sea be likin' you, mon.",
    } },
    boorand = { npc = 3934, display = 3881, faction = "Horde", name = "Innkeeper Boorand Plainswind", place = "The Barrens", hi = "Howdy from the Crossroads!", lines = {
        "Your {fish} is the talk of the Crossroads! Travellers came from all over to look. Thank you!",
        "A {fish}! I'd hang it over the bar if Percy would let go of it.",
    } },
    renee = { npc = 5688, display = 8190, faction = "Horde", name = "Innkeeper Renee", place = "Tirisfal Glades", hi = "Hello from Brill!", lines = {
        "Brill doesn't see many fish like your {fish}. The patrons were delighted. Here, with my thanks.",
        "Percy showed your {fish} round the inn. Everyone wants to know your secret now.",
    } },
    -- the little ones (and one very small murloc)
    timmy = { keep = { "I only wanna look, I promise!", "I only wanna look! Mr. Whiskers promises too." }, faction = "Alliance", npc = 8666, display = 7935, name = "Lil Timmy", place = "Stormwind City", hi = "Hi!! It's Timmy! Wanna buy a kitten?", lines = {
        "WOW! Is that a real {fish}?! Percy let me pet it. It was slimy! Mr. Whiskers wanted it. NO, Mr. Whiskers!",
        "Your {fish} is the coolest thing I ever saw. Even cooler than kittens. Don't tell the kittens.",
    } },
    tommyjoe = { keep = { "I just wanna look at it! I won't put it in the well. Probably." }, faction = "Alliance", npc = 252, display = 3331, name = "Tommy Joe Stonefield", place = "Elwynn Forest", hi = "Howdy! It's Tommy Joe!", lines = {
        "That {fish} is HUGE! Ma says I can't keep it in the well. I asked twice.",
        "I showed Gramma your {fish} and she said \"my stars!\" She only says that for the real good stuff!",
    } },
    billy = { keep = { "I only wanna LOOK. Pa says no more pets." }, faction = "Alliance", npc = 247, display = 221, name = "Billy Maclure", place = "Elwynn Forest", hi = "Hey! It's Billy, from the vineyard!", lines = {
        "Your {fish} is SO COOL. Pa says I talk too much, so I'll only say it once more. So cool!",
        "Your {fish} is bigger than my sister Maybell's head. I measured. She was NOT happy.",
    } },
    sworphan = { keep = { "We just want to look. Matron says no fish in the dormitory." }, faction = "Alliance", npc = 14496, display = 144326, name = "Stormwind Orphan", place = "Stormwind City", hi = "Hello! Matron Nightingale is helping me spell.", lines = {
        "We never get to go fishing, so Percy brought your {fish} to the orphanage. Everybody cheered!",
        "I drew a picture of your {fish}. It's on the wall now, right next to the dragon one.",
    } },
    hordeorphan = { keep = { "Just to look! I won't arm-wrestle it. Probably." }, faction = "Horde", npc = 14499, display = 14589, name = "Horde Orphan", place = "Orgrimmar", hi = "Lok'tar! Matron says I have to say please. PLEASE!", lines = {
        "Your {fish} is the strongest fish ever! When I grow up I'm going to catch two of them. At once.",
        "Percy showed us your {fish} and everybody wanted to arm-wrestle it. The fish won.",
    } },
    murloc = { npc = 222451, display = 15394, name = "Itty Bitty Murloc", place = "Stranglethorn Vale", hi = "Mrglglgl!",
        ask = "Mrrgl mrgl {fish}?! (Percy says this means: \"{what}, please.\" He's fairly sure.)", lines = {
        "MRGLGLGL!! (Percy says: they danced round your {fish}, hugged it, then tried to wear it as a hat.)",
        "Mrrrgl mrgl {fish} mrglgl! (That's murloc for \"best fish ever\". Probably.)",
    } },
}
-- what they ask for, in their letter
local ASK = {
    count = "Could you catch {n} {fish} for me? I'd love to see them.",
    weight = "I hear a {fish} can top {lb}. Could you catch one that big?",
    place = "Could you catch {n} {fish} from {zone}? It has to be from there!",
    dark = "Could you catch {n} {fish} after dark? They're best by moonlight.",
}
-- how they sign off a request (it's only a look: you keep the fish), unless
-- they've a way of their own (keep, below)
local ASK_END = {
    "Percy will show me. You keep the fish!",
    "Just send Percy round with it. I only need a look.",
    "Percy says he'll bring it by for a peek.",
    "No need to part with it. A look will do!",
}

-- what each kind of request adds to the letter
local DETAIL = {
    count = "All {n} of them! Percy had to make two trips.",
    weight = "{lb}! Percy nearly dropped it.",
    place = "And from {zone}, just like I asked.",
    dark = "Caught after dark, too. The best ones bite by moonlight.",
}

-- Percy's line in the bubble
local BUBBLE = {
    "Morning! Any fish for the post?",
    "I don't keep the fish. I just show 'em round. Promise.",
    "Special delivery! Well, special pick-up.",
    "Folk all over want to see what you can catch.",
    "Four requests, no rush. Fish at your own pace.",
}

-------------------------------------------------------------------------------
-- Saved state
-------------------------------------------------------------------------------

function Percy.Saved()
    local j = ns.Journal and ns.Journal.DB and ns.Journal.DB()
    if not j then return { rows = {}, gifts = {} } end
    local p = j.percy
    if not p then
        p = { rows = {}, done = 0, gifts = {} }
        j.percy = p
    end
    p.rows, p.gifts = p.rows or {}, p.gifts or {}
    return p
end

-------------------------------------------------------------------------------
-- What you can catch: your skill against each zone's, in waters right for your
-- level and faction
-------------------------------------------------------------------------------

-- grey, bloated, seasonal and event fish don't make good requests
local SKIP = {
    [6643] = true, [6645] = true, [6647] = true, [8366] = true, [13881] = true, [13891] = true,
    [21162] = true, [21164] = true, [21243] = true, [19808] = true, [13756] = true,
    [6360] = true, [1467] = true, [6458] = true, [19975] = true,
}

local function ZoneSkill(z)
    if z[3] then return z[3] end
    local lv = z[1] or 1 -- no skill logged: go by the zone's level
    return lv < 20 and 1 or lv < 30 and 55 or lv < 40 and 130 or lv < 50 and 205 or 330
end
Percy.ZoneSkill = ZoneSkill

local function MySkill()
    local r = ns.Rank and ns.Rank.Skill and ns.Rank.Skill()
    return r or 1
end

local function Fits(zone, skill, level, faction)
    local z = Data().ZONES and Data().ZONES[zone]
    if not z then return false end
    if ZoneSkill(z) > skill then return false end
    if (z[1] or 1) > level + 2 then return false end
    local side = Data().FACTION and Data().FACTION[zone]
    if side and faction and side ~= faction then return false end
    return true
end

-- every fish you could land now: { id, zones = {...}, need = the easiest zone's skill }
function Percy.Candidates(skill, level, faction)
    skill = skill or MySkill()
    level = level or (UnitLevel and UnitLevel("player")) or 1
    faction = faction or (UnitFactionGroup and UnitFactionGroup("player"))
    local out = {}
    for id, f in pairs(Data().FISH or {}) do
        if not SKIP[id] and Data().WEIGHTS and Data().WEIGHTS[id] then
            local zones, need = {}, nil
            for _, z in ipairs(f.zones or {}) do
                if Fits(z, skill, level, faction) then
                    zones[#zones + 1] = z
                    local s = ZoneSkill(Data().ZONES[z])
                    if not need or s < need then need = s end
                end
            end
            if #zones > 0 then out[#out + 1] = { id = id, zones = zones, need = need } end
        end
    end
    table.sort(out, function(a, b) return a.id < b.id end)
    return out
end

local function FishName(id)
    local n = C_Item and C_Item.GetItemNameByID and ns.Safe(C_Item.GetItemNameByID, id)
    if not n and GetItemInfo then n = ns.Safe(GetItemInfo, id) end
    -- like the log: "Raw Brilliant Smallfish" is a Brilliant Smallfish
    return n and ns.FishName and ns.FishName(n) or n or "fish"
end
local function FishIcon(id)
    local icon = C_Item and C_Item.GetItemIconByID and ns.Safe(C_Item.GetItemIconByID, id)
    if not icon and GetItemIcon then icon = ns.Safe(GetItemIcon, id) end
    return icon or "Interface\\Icons\\INV_Misc_Fish_02"
end
Percy.FishName = FishName

local function IsDark()
    local h = GetGameTime and GetGameTime()
    if not h then return false end
    return h >= 20 or h < 6
end
Percy.IsDark = IsDark

-- folk who'd write to you, and not someone already on the board
-- now and then (one request in eight) someone from the other side writes in:
-- they don't trust you, but they trust Percy
Percy.ACROSS_CHANCE = 8
local function PickFolk(p, faction)
    local busy = {}
    for i = 1, ROWS do if p.rows[i] then busy[p.rows[i].who] = true end end
    local keys, across = {}, {}
    for k, f in pairs(Percy.FOLK) do
        if not busy[k] then
            if not f.faction or f.faction == faction then keys[#keys + 1] = k
            elseif f.across and faction then across[#across + 1] = k end
        end
    end
    table.sort(keys); table.sort(across)
    if #across > 0 and R(1, Percy.ACROSS_CHANCE) == 1 then return across[R(1, #across)], true end
    if #keys == 0 then return "pagle" end
    return keys[R(1, #keys)]
end

-- a fresh request, or nil if there's nothing you can catch yet
function Percy.New(p)
    p = p or Percy.Saved()
    local faction = UnitFactionGroup and UnitFactionGroup("player")
    local list = Percy.Candidates(nil, nil, faction)
    if #list == 0 then return nil end
    -- not the same fish as another row, if there's a choice
    local taken = {}
    for i = 1, ROWS do if p.rows[i] then taken[p.rows[i].fish] = true end end
    local free = {}
    for _, c in ipairs(list) do if not taken[c.id] then free[#free + 1] = c end end
    if #free > 0 then list = free end
    local c = list[R(1, #list)]
    local who, across = PickFolk(p, faction)
    local q = { fish = c.id, who = who, across = across or nil, state = "offer", have = 0, at = Now() }
    local bonus = math.floor((c.need or 1) / 100) -- harder waters pay a little more
    local roll = R(1, 10)
    if roll <= 4 then
        q.kind, q.n = "count", R(3, 6)
        q.reward = 4 + q.n + bonus
    elseif roll <= 7 then
        local lim = Data().WEIGHTS[c.id]
        local lb = lim[1] + (lim[2] - lim[1]) * 0.3 -- about one catch in two clears it
        q.kind, q.n, q.lb = "weight", 1, math.floor(lb * 10) / 10
        q.reward = 9 + bonus
    elseif roll <= 9 then
        q.kind, q.n = "place", R(2, 3)
        q.zone = c.zones[R(1, math.min(2, #c.zones))]
        q.reward = 6 + q.n * 2 + bonus
    else
        q.kind, q.n = "dark", R(2, 3)
        q.reward = 6 + q.n * 2 + bonus
    end
    return q
end

-- what they're asking for, in a line
function Percy.Ask(q)
    local fish = FishName(q.fish)
    if q.kind == "count" then return ("%d %s"):format(q.n, fish)
    elseif q.kind == "weight" then return ("One %s over %s"):format(fish, ns.Journal and ns.Journal.Pounds(q.lb) or (q.lb .. " lb"))
    elseif q.kind == "place" then return ("%d %s from %s"):format(q.n, fish, q.zone)
    else return ("%d %s after dark"):format(q.n, fish) end
end

-- a reply is waiting on the board
function Percy.HasMail()
    for i = 1, ROWS do
        local q = Percy.Saved().rows[i]
        if q and q.state == "back" then return true end
    end
    return false
end

-- the requests you've taken on, for a tooltip (the log's tracker, the mailbox)
function Percy.TipLines(tip)
    if not ns.db or ns.db.percy == false then return end
    local p = Percy.Saved()
    local any = false
    for i = 1, ROWS do
        local q = p.rows[i]
        if q and q.state ~= "offer" then
            if not any then
                any = true
                tip:AddLine(" ")
                tip:AddLine("Percy's requests", 1, 0.82, 0)
            end
            local f = Percy.FOLK[q.who] or {}
            local right, r, g, b
            if q.state == "on" then right, r, g, b = ("%d / %d"):format(q.have or 0, q.n), 0.8, 0.8, 0.8
            elseif q.state == "ready" then right, r, g, b = "Ready to send", 0.2, 1, 0.2
            elseif q.state == "away" then right, r, g, b = "With Percy " .. ("%d:%02d"):format(math.floor(Percy.Left(q) / 60), Percy.Left(q) % 60), 0.7, 0.7, 0.7
            else right, r, g, b = "A letter's back!", 1, 0.82, 0 end
            tip:AddDoubleLine(Percy.Ask(q), right, 1, 1, 1, r, g, b)
            tip:AddLine("   for " .. (f.name or "?"), 0.6, 0.6, 0.6)
        end
    end
end

-- the letter they send back
function Percy.Letter(q, short)
    local f = Percy.FOLK[q.who] or Percy.FOLK.pagle
    local i = (q.line or 1)
    local text = f.lines[(i - 1) % #f.lines + 1]
    if q.across and f.across then text = f.across.thanks .. " " .. text end
    -- what they noticed (left off with short, when the page is full)
    local d = DETAIL[q.kind]
    if d and not short then text = text .. " " .. d end
    local lb = q.best and ns.Journal and ns.Journal.Pounds(q.best) or ""
    text = text:gsub("{fish}", FishName(q.fish)):gsub("{n}", tostring(q.n or 1)):gsub("{lb}", lb):gsub("{zone}", q.zone or "")
    return text, f.name
end

-- their letter asking for it
function Percy.Request(q)
    local f = Percy.FOLK[q.who] or Percy.FOLK.pagle
    local hi = q.across and f.across and f.across.hi or f.hi or "Hello!"
    -- ("you keep the fish" only when there's room: the page has four lines)
    local ask = f.ask or (ASK[q.kind] or ASK.count)
    local text = hi .. " " .. ask
    local keep = q.across and f.across and f.across.keep or f.keep or ASK_END
    local tail = keep[((q.line or 1) - 1) % #keep + 1]
    if not f.ask and #hi + #ask + #tail < 140 then text = text .. " " .. tail end
    local lb = q.lb and ns.Journal and ns.Journal.Pounds(q.lb) or ""
    text = text:gsub("{what}", function() return (Percy.Ask(q):gsub("^%u", string.lower)) end)
    text = text:gsub("{fish}", FishName(q.fish)):gsub("{n}", tostring(q.n or 1)):gsub("{lb}", lb):gsub("{zone}", q.zone or "")
    return text, f.name
end

-------------------------------------------------------------------------------
-- The board going round: requests arrive, catches count, Percy comes back
-------------------------------------------------------------------------------

local function PoleOut() return ns.Gear and ns.Gear.PoleEquipped() end

-- empty rows get a new request, when your pole's out
function Percy.Refill(quiet)
    if not PoleOut() then return 0 end
    local p, n, who = Percy.Saved(), 0, nil
    p.wait = p.wait or {}
    local now = Now()
    for i = 1, ROWS do
        if not p.rows[i] and (p.wait[i] or 0) <= now then
            p.wait[i] = nil
            local q = Percy.New(p)
            if not q then break end
            q.line = R(1, 2)
            p.rows[i] = q
            n, who = n + 1, q.who
        end
    end
    if n > 0 then
        if not quiet and ns.db and ns.db.percyNews ~= false then
            local f = Percy.FOLK[who]
            if n == 1 then
                local who = f and f.name or "someone"
                Announce(("A new request from %s!"):format(who), ("a new request from %s is on the board."):format(who))
            else
                Announce(("%d new requests for you!"):format(n), ("%d new requests are on the board."):format(n))
            end
        end
        Percy.Refresh()
    end
    return n
end

-- not for you: it comes off the board, and another turns up in a few minutes
Percy.DECLINE_WAIT = { 180, 420 }
function Percy.Decline(i)
    local p = Percy.Saved()
    local q = p.rows[i]
    if not q or q.state ~= "offer" then return end
    p.rows[i] = false
    p.wait = p.wait or {}
    p.wait[i] = Now() + R(Percy.DECLINE_WAIT[1], Percy.DECLINE_WAIT[2])
    Sound("page")
    Percy.Line("decline")
end

-- give up on one you'd taken on: it comes off the board, and another turns up later
function Percy.Abandon(i)
    local p = Percy.Saved()
    local q = p.rows[i]
    if not q or (q.state ~= "on" and q.state ~= "ready") then return end
    p.rows[i] = false
    p.wait = p.wait or {}
    p.wait[i] = Now() + R(Percy.DECLINE_WAIT[1], Percy.DECLINE_WAIT[2])
    Sound("page")
    Percy.Line("abandon")
end

-- asks first, in a little box of our own (the game's own confirm box can't be
-- borrowed: using it from an addon gets the addon blocked)
local confirm
function Percy.AskAbandon(i)
    local q = Percy.Saved().rows[i]
    if not q then return end
    local f = Percy.FOLK[q.who] or {}
    if not confirm then
        confirm = CreateFrame("Frame", "RubberDuckyPercyConfirm", UIParent, "BackdropTemplate")
        confirm:SetSize(320, 110)
        confirm:SetFrameStrata("FULLSCREEN_DIALOG")
        confirm:EnableMouse(true)
        if confirm.SetBackdrop then
            confirm:SetBackdrop({ bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background-Dark", edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Gold-Border",
                tile = true, tileSize = 32, edgeSize = 24, insets = { left = 6, right = 6, top = 6, bottom = 6 } })
        end
        confirm.text = confirm:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        confirm.text:SetPoint("TOP", 0, -22); confirm.text:SetWidth(280)
        local yes = CreateFrame("Button", nil, confirm, "UIPanelButtonTemplate")
        yes:SetSize(110, 24); yes:SetPoint("BOTTOMLEFT", 36, 16); yes:SetText(YES or "Yes")
        yes:SetScript("OnClick", function() confirm:Hide(); if confirm.row then Percy.Abandon(confirm.row) end end)
        local no = CreateFrame("Button", nil, confirm, "UIPanelButtonTemplate")
        no:SetSize(110, 24); no:SetPoint("BOTTOMRIGHT", -36, 16); no:SetText(NO or "No")
        no:SetScript("OnClick", function() confirm:Hide() end)
        confirm.yes, confirm.no = yes, no
        confirm:Hide()
        tinsert(UISpecialFrames, "RubberDuckyPercyConfirm")
        if ns.Pad and ns.Pad.Attach then
            -- A: yes, B: no
            Percy.confirmPad = ns.Pad.Attach(confirm, { close = function() confirm:Hide() end,
                extra = { button = "PAD1", fn = function() yes:Click() end },
                badges = function(nav)
                    nav:Badge(yes, "PAD1", "LEFT", -12, 0, 20)
                    nav:Badge(no, "PAD2", "RIGHT", 12, 0, 20)
                end })
        end
    end
    confirm.row = i
    confirm.text:SetText(("Give up on %s's request?"):format(f.name or "their"))
    confirm:ClearAllPoints()
    confirm:SetPoint("CENTER", _G.RubberDuckyPercy or UIParent, "CENTER", 0, 0)
    confirm:Show()
    confirm:Raise()
end

-- read the request: their letter, with Accept and Decline
function Percy.Open(i)
    local q = Percy.Saved().rows[i]
    if not q or q.state ~= "offer" then return end
    Percy.ShowLetter(q, i)
end

function Percy.Accept(i)
    local q = Percy.Saved().rows[i]
    if not q or q.state ~= "offer" then return end
    q.state, q.have = "on", 0
    Sound("on")
    Percy.Line("accept")
end

-- your catch: does it count for anything on the board? (weighed: Journal's
-- weights for this cast, [id] = { w = ... })
function Percy.Catch(items, weighed, zone)
    local p = Percy.Saved()
    local changed = false
    for i = 1, ROWS do
        local q = p.rows[i]
        if q and q.state == "on" then
            for _, it in ipairs(items or {}) do
                if it.id == q.fish then
                    local n = math.max(1, it.count or 1)
                    local w = weighed and weighed[it.id] and weighed[it.id].w
                    local counts
                    if q.kind == "weight" then counts = w and w >= q.lb and 1 or 0
                    elseif q.kind == "place" then counts = zone == q.zone and n or 0
                    elseif q.kind == "dark" then counts = IsDark() and n or 0
                    else counts = n end
                    if w and (not q.best or w > q.best) and counts > 0 then q.best = w end
                    if counts > 0 then
                        q.have = math.min(q.n, (q.have or 0) + counts)
                        changed = true
                        if q.have >= q.n then
                            q.state = "ready"
                            local f = Percy.FOLK[q.who]
                            local who = f and f.name or "them"
                            Announce(("That's everything for %s! Shall I take it round?"):format(who),
                                ("that's everything for %s! Open the board to send it with Percy."):format(who))
                            Sound("challenge")
                        end
                    end
                end
            end
        end
    end
    Percy.Refill()
    if changed then Percy.Refresh() end
end

function Percy.Send(i)
    local q = Percy.Saved().rows[i]
    if not q or q.state ~= "ready" then return end
    q.state = "away"
    q.due = Now() + R(AWAY_MIN, AWAY_MAX)
    Sound("shopBought")
    Percy.Line("send")
end

-- Percy's back: a letter for you
function Percy.Tick(now)
    now = now or Now()
    local p, back = Percy.Saved(), nil
    for i = 1, ROWS do
        local q = p.rows[i]
        if q and q.state == "away" and now >= (q.due or 0) then
            q.state = "back"
            back = q
        end
    end
    if back then
        local f = Percy.FOLK[back.who]
        local who = f and f.name or "someone"
        Announce(("I'm back! A letter from %s."):format(who), ("Percy's back with a letter from %s."):format(who))
        Sound("challenge")
        Percy.Refresh()
    end
    return back
end

-- read the letter: the bones are yours, and the next request is a few minutes off
function Percy.Read(i)
    local p = Percy.Saved()
    local q = p.rows[i]
    if not q or q.state ~= "back" then return end
    p.rows[i] = false
    p.done = (p.done or 0) + 1
    if ns.Flair then ns.Safe(ns.Flair.Add, q.reward or 0) end
    -- the next one's a few minutes off, as after a decline
    p.wait = p.wait or {}
    p.wait[i] = Now() + R(Percy.DECLINE_WAIT[1], Percy.DECLINE_WAIT[2])
    Percy.ShowLetter(q)
    Percy.Line("read")
    return q
end

function Percy.Left(q, now)
    return math.max(0, (q.due or 0) - (now or Now()))
end

-------------------------------------------------------------------------------
-- Gifts: Fishbones to a Fellow Ducky Angler fishing near you
-------------------------------------------------------------------------------

local function Day() return date("%Y%m%d") end
local function GiftDay(g)
    if g.day ~= Day() then g.day, g.sent, g.got = Day(), 0, 0 end
    return g
end

function Percy.GiftsOn() return ns.db and ns.db.socialEnabled and ns.db.gifts ~= false end

-- anglers you could give to: fishing in your zone, gifts on
function Percy.Anglers()
    local S, out = ns.Social, {}
    if not (S and S.seen and S.IsActive and S:IsActive()) then return out end
    local here = S.MyMap and S.MyMap()
    for who, v in pairs(S.seen) do
        if v.gifts and v.map == here and (GetTime() - (v.at or 0)) <= 200 then out[#out + 1] = who end
    end
    table.sort(out)
    return out
end

function Percy.CanGive()
    local g = GiftDay(Percy.Saved().gifts)
    local bal = ns.Flair and ns.Flair.Balance() or 0
    return math.max(0, math.min(Percy.GIFT_CAP - (g.sent or 0), bal))
end

function Percy.Give(who, n, note)
    n = math.floor(tonumber(n) or 0)
    if not who or n <= 0 or not Percy.GiftsOn() then return false end
    if n > Percy.CanGive() then return false end
    local S = ns.Social
    if not (S and S.SendGift) then return false end
    note = (note or ""):gsub("|", ""):sub(1, 80)
    if not S.SendGift(who, n, note) then return false end
    local f = ns.Flair.Saved()
    f.bones = (f.bones or 0) - n
    f.gave = (f.gave or 0) + n
    local g = GiftDay(Percy.Saved().gifts)
    g.sent = (g.sent or 0) + n
    ns.Flair.Changed()
    Print("off he goes: %s for %s.", ns.Flair.Bones(n), who)
    Sound("shopBought")
    return true
end

-- a gift for you: the box pops up with their note
function Percy.GiftIn(who, n, note)
    n = math.floor(tonumber(n) or 0)
    if n <= 0 or n > Percy.GIFT_CAP or not Percy.GiftsOn() or not PoleOut() then return false end
    local g = GiftDay(Percy.Saved().gifts)
    if (g.got or 0) + n > Percy.GIFT_IN_CAP then return false end
    g.got = (g.got or 0) + n
    local f = ns.Flair and ns.Flair.Saved()
    if not f then return false end
    f.bones = (f.bones or 0) + n
    f.gifted = (f.gifted or 0) + n
    ns.Flair.Changed()
    Percy.ShowGift(who, n, (note or ""):sub(1, 80))
    return true
end

-------------------------------------------------------------------------------
-- The board window. Positions are in the board art's own pixels (the scene is
-- 1490 x 838, drawn at 1024 wide)
-------------------------------------------------------------------------------

-- his eyes (a 240 x 128 picture in a 256 wide texture), his beak, and where you can click him,
-- in the board art's pixels
local EYES = { 214, 131, 194.7, 103.6 }
local MOUTH = { 208, 185, 242.2, 214.5 } -- 256 x 227 in a 256 square texture
local BODY = { 26, 73, 424, 719 }         -- 302 x 512 in a 512 square texture
local PERCY_BOX = { 130, 110, 400, 690 }

-- a blink: half, shut, half, then open again (nil when it's done)
local BLINK = { { 0.05, 2 }, { 0.14, 3 }, { 0.20, 2 } }
function Percy.BlinkFrame(t)
    for _, b in ipairs(BLINK) do if t < b[1] then return b[2] end end
end

-- what he says when you poke him
Percy.PICKED = { "Hey! I'm on the clock!", "Careful, the hat's new.", "Squawk! Sorry. Habit.",
    "No, you can't look in the pouch.", "I'd shake hands, but... wings." }

-- a squawk: Forever's own bird calls (from wowhead.com/forever), one at random:
-- the tallstrider's pre-aggro, aggro and attack honks, and the parrot's chirp
Percy.SQUAWKS = { 1480, 1481, 1476, 4004 }
function Percy.Squawk()
    if not PlaySound then return end
    local id = Percy.SQUAWKS[R(1, #Percy.SQUAWKS)]
    -- a beat after whatever clicked, so the two sounds don't land on top of each other
    if C_Timer and C_Timer.After then C_Timer.After(0.12, function() pcall(PlaySound, id, "SFX") end)
    else pcall(PlaySound, id, "SFX") end
    return id
end

-- /ducky squawks: each of his calls in turn, a second apart, so you can hear which work
function Percy.TestSquawks()
    for n, id in ipairs(Percy.SQUAWKS) do
        local play = function() Print("squawk %d of %d (sound %d)", n, #Percy.SQUAWKS, id); pcall(PlaySound, id, "SFX") end
        if C_Timer and C_Timer.After then C_Timer.After((n - 1) * 1.5, play) else play() end
    end
end

local WIDTH = 820
local K = WIDTH / 1490
local function X(x) return (x - 15) * K end
local function Y(y) return -y * K end
local ROW_Y = { { 202, 288 }, { 323, 410 }, { 448, 531 }, { 566, 652 } }
local BTN = { 1272, 1384, 33 }     -- the red button's left, right and height
local BTN_Y = { 251, 372, 493, 617 } -- each row's button middle (they sit lower than the row's middle)
-- Percy's speech bubble (Percy\speech: 256 x 156, its tail's tip at 12, 153): the tip
-- by his beak, the bubble up and to the right of him; its width
local SAY = { 430, 175, 330 }
local REWARD = { 1185, 1244 }
local SLOT = { 661, 742 }

local win, rows, bubble, giftBtn
Percy.win = function() return win end

local function SetHand(fs, size)
    if not fs:SetFont(HAND, size, "") then fs:SetFontObject(ns.UI and ns.UI.FONT.ink or "GameFontHighlight") end
    fs:SetTextColor(INK[1], INK[2], INK[3])
    fs:SetShadowOffset(0, 0)
end

local function Clock(s)
    return ("%d:%02d"):format(math.floor(s / 60), s % 60)
end

-- the row's middle line: one line for a request, two for a note (an empty row,
-- or Percy away), which has the row to itself
function Percy.AskLines(r, n)
    r.ask:SetWordWrap(n > 1)
    if r.ask.SetMaxLines then r.ask:SetMaxLines(n) end
end

local function PaintRow(r, q)
    local now = Now()
    r.q = q
    r.icon:SetShown(q and true or false)
    Percy.Face(r.face, q and Percy.FOLK[q.who])
    r.bones:SetShown(q and true or false)
    r.count:SetText(q and q.reward or "")
    if not q then
        r.name:SetText("")
        local p = Percy.Saved()
        local waiting = p.wait and p.wait[r.i] and p.wait[r.i] > now
        r.ask:SetText(waiting and "A new request is on its way." or PoleOut() and "Nothing you can catch yet. Fish a little more!"
            or "Percy brings a new request next time your pole is out.")
        r.ask:SetAlpha(0.7)
        Percy.AskLines(r, 2)
        r.status:SetText("")
        r.btn.label:SetText("")
        r.btn:Disable()
        r.abandon:Hide()
        return
    end
    r.abandon:SetShown(q.state == "on" or q.state == "ready")
    if q.state == "away" then
        -- Percy's off with it: the row just says so
        r.icon:Hide(); r.bones:Hide(); r.count:SetText("")
        Percy.Face(r.face, nil)
        r.name:SetText("")
        r.ask:SetText(("Percy's taking it round. Back in %s..."):format(Clock(Percy.Left(q, now))))
        r.ask:SetAlpha(0.7)
        Percy.AskLines(r, 2)
        r.status:SetText("")
        r.btn.label:SetText("")
        r.btn:Disable()
        r.abandon:Hide()
        return
    end
    r.ask:SetAlpha(1)
    Percy.AskLines(r, 1)
    local f = Percy.FOLK[q.who] or {}
    r.icon:SetTexture(FishIcon(q.fish))
    r.name:SetText(("%s  |cff7a5a30%s|r"):format(f.name or "?", f.place or ""))
    r.ask:SetText(Percy.Ask(q))
    local label, can, status = "", false, ""
    if q.state == "offer" then
        label, can, status = "Read", true, "A new request! Read their letter."
    elseif q.state == "on" then
        label, status = ("%d / %d"):format(q.have or 0, q.n), ""
    elseif q.state == "ready" then
        label, can, status = "Send", true, "All caught! Send it with Percy."
    elseif q.state == "away" then
        label, status = Clock(Percy.Left(q, now)), "Awaiting response..."
    elseif q.state == "back" then
        label, can, status = "Read", true, "|cff2e7d1eResponse Received!|r"
    end
    r.status:SetText(status)
    r.btn.label:SetText(label)
    if can then r.btn:Enable() else r.btn:Disable() end
    r.btn.label:SetAlpha(can and 1 or 0.75)
end

-- a requester's face in a model frame (their head, close up); nothing for an empty row
function Percy.Face(model, f)
    if not model then return end
    if not f then model:Hide(); model.shownFor = nil; return end
    model:Show()
    if model.shownFor == f then return end
    model.shownFor = f
    if model.ClearModel then pcall(model.ClearModel, model) end
    local ok = f.display and model.SetDisplayInfo and pcall(model.SetDisplayInfo, model, f.display)
    if not ok and f.npc and model.SetCreature then pcall(model.SetCreature, model, f.npc) end
    if model.SetPortraitZoom then pcall(model.SetPortraitZoom, model, 1) end
    if model.SetCamDistanceScale then pcall(model.SetCamDistanceScale, model, 1) end
    if model.SetAnimation then pcall(model.SetAnimation, model, 0) end
end

-- a new line in his bubble: he says it, with a squawk
function Percy.Say(text)
    if not bubble then return end
    if bubble:GetText() ~= text then
        bubble:SetText(text)
        if Percy.Talk then Percy.Talk(text) end
        Percy.Squawk()
    end
end

-- something he says now (and keeps saying, till the board changes)
function Percy.Speak(text)
    if not bubble then Percy.Refresh(); return end
    bubble.said = text
    bubble:SetText("")
    Percy.Refresh()
end

-- what he says when you do things on the board
Percy.LINES = {
    accept = { "Splendid! I'll let them know you're on it.", "Lovely. They'll be ever so pleased." },
    decline = { "No trouble. I'll find someone else.", "Fair enough! Plenty more fish in the sea." },
    abandon = { "No worries, I'll let them know. Someone else will turn up.", "Happens to the best of us! I'll find you another." },
    send = { "Off I go! Back in a jiffy.", "Right, I'll show 'em round. Mind the board while I'm gone!" },
    read = { "Here you go, straight from their hand to yours.", "Special delivery! Well, the other way round." },
}
function Percy.Line(kind) local l = Percy.LINES[kind]; Percy.Speak(l[R(1, #l)]) end

function Percy.Refresh()
    if not (win and win:IsShown()) then return end
    local p = Percy.Saved()
    local any = { back = false, ready = false }
    for i = 1, ROWS do
        local q = p.rows[i] or nil
        PaintRow(rows[i], q)
        if q and q.state == "back" then any.back = true end
        if q and q.state == "ready" then any.ready = true end
    end
    local say
    if any.back then say = "A letter came back for you! Have a read."
    elseif any.ready then say = "Got one ready? I'll take it round to show 'em!"
    else
        if not bubble.said then bubble.said = BUBBLE[R(1, #BUBBLE)] end
        say = bubble.said
    end
    Percy.Say(say)
    if giftBtn then giftBtn:SetShown(Percy.GiftsOn()) end
end

local function Build()
    win = CreateFrame("Frame", "RubberDuckyPercy", UIParent)
    win:SetSize(WIDTH, 838 * K)
    win:SetPoint("CENTER", 0, 40)
    win:SetFrameStrata("DIALOG")
    win:SetToplevel(true)
    win:EnableMouse(true)
    win:SetMovable(true)
    win:RegisterForDrag("LeftButton")
    win:SetScript("OnDragStart", win.StartMoving)
    win:SetScript("OnDragStop", win.StopMovingOrSizing)
    win:SetClampedToScreen(true)
    win:Hide()
    tinsert(UISpecialFrames, "RubberDuckyPercy")
    local bg = win:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints()
    bg:SetTexture(DIR .. "board")
    bg:SetTexCoord(0, 1, 0, 576 / 1024)

    -- Percy himself, standing in front of his mailbox (his beak's drawn on its own, below)
    local body = win:CreateTexture(nil, "BORDER")
    body:SetSize(BODY[3] * K, BODY[4] * K)
    body:SetPoint("TOPLEFT", win, "TOPLEFT", X(BODY[1]), Y(BODY[2]))
    body:SetTexCoord(0, 302 / 512, 0, 1)
    body:SetTexture(DIR .. "percy")
    win.percy = body

    -- Percy's eyes: open, half and shut, laid over his face, and he blinks
    local eyes = win:CreateTexture(nil, "ARTWORK")
    eyes:SetSize(EYES[3] * K, EYES[4] * K)
    eyes:SetPoint("TOPLEFT", win, "TOPLEFT", X(EYES[1]), Y(EYES[2]))
    eyes:SetTexCoord(0, 240 / 256, 0, 1)
    eyes:SetTexture(DIR .. "eyes1")
    win.eyes = eyes
    local blink = CreateFrame("Frame", nil, win)
    local nextBlink, at = 0, nil
    blink:SetScript("OnUpdate", function()
        local now = GetTime()
        if not at then
            if now < nextBlink then return end
            at = now
        end
        local f = Percy.BlinkFrame(now - at)
        if f then
            eyes:SetTexture(DIR .. "eyes" .. f)
        else
            eyes:SetTexture(DIR .. "eyes1")
            at = nil
            -- now and then a double blink
            nextBlink = now + (math.random(1, 6) == 1 and 0.25 or (2.5 + math.random() * 4))
        end
    end)
    Percy.Blink = function() at = GetTime() end

    -- his beak: shut, wide and half open, laid over his face (above the eyes'
    -- picture, which reaches down onto it); he talks when his bubble changes
    local mouth = win:CreateTexture(nil, "ARTWORK", nil, 1)
    mouth:SetSize(MOUTH[3] * K, MOUTH[4] * K)
    mouth:SetPoint("TOPLEFT", win, "TOPLEFT", X(MOUTH[1]), Y(MOUTH[2]))
    mouth:SetTexCoord(0, 1, 0, 227 / 256)
    mouth:SetTexture(DIR .. "mouth1")
    win.mouth = mouth
    local talk = CreateFrame("Frame", nil, win)
    local untilT, wide, nextF, shown = 0, false, 0, 1
    talk:SetScript("OnUpdate", function()
        local now = GetTime()
        local f = 1
        if now < untilT then
            if wide then f = 2
            elseif now >= nextF then
                -- flap: open (wide or half), shut, open...
                f = shown == 1 and (math.random(1, 3) == 1 and 2 or 3) or 1
                nextF = now + 0.08 + math.random() * 0.06
            else f = shown end
        end
        if f ~= shown then mouth:SetTexture(DIR .. "mouth" .. f); shown = f end
    end)
    -- talk for a while (about as long as the line takes to say), or squawk: beak wide open
    Percy.Talk = function(text, squawk)
        wide = squawk and true or false
        local d = squawk or math.min(2.4, 0.35 + #(text or "") * 0.035)
        untilT, nextF = GetTime() + d, 0
    end

    -- click Percy: a squawk and a blink
    local me = CreateFrame("Button", nil, win)
    me:SetSize((PERCY_BOX[3] - PERCY_BOX[1]) * K, (PERCY_BOX[4] - PERCY_BOX[2]) * K)
    me:SetPoint("TOPLEFT", win, "TOPLEFT", X(PERCY_BOX[1]), Y(PERCY_BOX[2]))
    me:SetScript("OnClick", function()
        Percy.Blink()
        Percy.Speak(Percy.PICKED[R(1, #Percy.PICKED)])
    end)

    -- Percy's speech bubble, up beside his head
    local sw = SAY[3]
    local say = CreateFrame("Frame", nil, win)
    say:SetSize(sw * K, sw * 156 / 256 * K)
    say:SetPoint("TOPLEFT", win, "TOPLEFT", X(SAY[1] - 12 * sw / 256), Y(SAY[2] - 153 * sw / 256))
    say:SetFrameLevel(win:GetFrameLevel() + 8)
    local sbg = say:CreateTexture(nil, "BACKGROUND")
    sbg:SetAllPoints(); sbg:SetTexture(DIR .. "speech"); sbg:SetTexCoord(0, 1, 0, 156 / 256)
    bubble = say:CreateFontString(nil, "OVERLAY")
    SetHand(bubble, 14)
    bubble:SetPoint("TOPLEFT", say, "TOPLEFT", 16 * sw / 256 * K, -12 * sw / 256 * K)
    bubble:SetPoint("BOTTOMRIGHT", say, "TOPLEFT", 240 * sw / 256 * K, -114 * sw / 256 * K)
    bubble:SetJustifyH("CENTER"); bubble:SetJustifyV("MIDDLE")
    win.say = say

    rows = {}
    for i, ry in ipairs(ROW_Y) do
        local r = { i = i }
        local mid = (ry[1] + ry[2]) / 2
        local size = (SLOT[2] - SLOT[1]) * K - 10
        -- who's asking: their face, from the game's own model
        r.face = CreateFrame("PlayerModel", nil, win)
        r.face:SetSize(size, size)
        r.face:SetPoint("CENTER", win, "TOPLEFT", X((SLOT[1] + SLOT[2]) / 2), Y(mid))
        -- and what they're after, small in the corner
        -- (in a frame of its own above the model: a model draws over anything in
        -- its parent, whatever the layer)
        local badge = CreateFrame("Frame", nil, win)
        badge:SetFrameLevel(r.face:GetFrameLevel() + 3)
        badge:SetSize(size * 0.45, size * 0.45)
        badge:SetPoint("BOTTOMRIGHT", r.face, "BOTTOMRIGHT", 3, -3)
        r.icon = badge:CreateTexture(nil, "OVERLAY")
        r.icon:SetAllPoints()
        r.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
        local hot = CreateFrame("Frame", nil, win)
        hot:SetAllPoints(r.face)
        hot:SetFrameLevel(r.face:GetFrameLevel() + 2)
        hot:EnableMouse(true)
        hot:SetScript("OnEnter", function(self)
            if not r.q then return end
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            pcall(GameTooltip.SetItemByID, GameTooltip, r.q.fish)
            local f = Percy.FOLK[r.q.who]
            if f then GameTooltip:AddLine(" "); GameTooltip:AddLine("Asked by " .. f.name .. ", " .. f.place, 1, 0.82, 0) end
            GameTooltip:Show()
        end)
        hot:SetScript("OnLeave", function() GameTooltip:Hide() end)
        local tx, tw = X(762), (1160 - 762) * K
        r.name = win:CreateFontString(nil, "OVERLAY")
        SetHand(r.name, 15)
        r.name:SetPoint("TOPLEFT", win, "TOPLEFT", tx, Y(ry[1] + 4))
        r.name:SetWidth(tw); r.name:SetJustifyH("LEFT"); r.name:SetWordWrap(false)
        r.ask = win:CreateFontString(nil, "OVERLAY")
        SetHand(r.ask, 14)
        r.ask:SetPoint("TOPLEFT", r.name, "BOTTOMLEFT", 0, -1)
        r.ask:SetWidth(tw); r.ask:SetJustifyH("LEFT"); r.ask:SetWordWrap(false)
        if r.ask.SetMaxLines then r.ask:SetMaxLines(1) end
        r.status = win:CreateFontString(nil, "OVERLAY")
        SetHand(r.status, 13)
        r.status:SetTextColor(0.45, 0.3, 0.15)
        r.status:SetPoint("TOPLEFT", r.ask, "BOTTOMLEFT", 0, -1)
        r.status:SetWidth(tw); r.status:SetJustifyH("LEFT"); r.status:SetWordWrap(false)
        -- what it pays
        local rw = (REWARD[2] - REWARD[1]) * K
        r.bones = win:CreateTexture(nil, "ARTWORK")
        r.bones:SetSize(rw - 6, rw - 6)
        r.bones:SetPoint("CENTER", win, "TOPLEFT", X((REWARD[1] + REWARD[2]) / 2), Y(mid))
        r.bones:SetTexture(ns.Flair and ns.Flair.ICON_SMALL or (ns.MEDIA .. "Flair\\fishbone"))
        r.count = win:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
        r.count:SetPoint("BOTTOMRIGHT", r.bones, "BOTTOMRIGHT", 4, -3)
        -- the red button
        local b = CreateFrame("Button", nil, win)
        b:SetSize((BTN[2] - BTN[1]) * K, BTN[3] * K)
        b:SetPoint("LEFT", win, "TOPLEFT", X(BTN[1]), Y(BTN_Y[i]))
        local hl = b:CreateTexture(nil, "HIGHLIGHT")
        hl:SetAllPoints(); hl:SetColorTexture(1, 0.85, 0.5, 0.18)
        b.label = b:CreateFontString(nil, "OVERLAY")
        if not b.label:SetFont(HAND, 15, "") then b.label:SetFontObject("GameFontNormal") end
        b.label:SetTextColor(1, 0.9, 0.7)
        b.label:SetShadowOffset(1, -1)
        b.label:SetPoint("CENTER", 1, 0)
        b.label:SetJustifyH("CENTER"); b.label:SetJustifyV("MIDDLE")
        b:SetScript("OnClick", function()
            local q = r.q
            if not q then return end
            if q.state == "offer" then Percy.Open(i)
            elseif q.state == "ready" then Percy.Send(i)
            elseif q.state == "back" then Percy.Read(i) end
        end)
        b:SetScript("OnEnter", function(self)
            local q = r.q
            if not q then return end
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            local tip = ({ offer = "Read their letter, then accept or decline.", ready = "Send it with Percy. He'll show it round and bring back an answer.",
                back = "Read their letter." })[q.state]
            if tip then GameTooltip:SetText(tip, 1, 1, 1, 1, true); GameTooltip:Show() end
        end)
        b:SetScript("OnLeave", function() GameTooltip:Hide() end)
        r.btn = b
        -- give up on it (once you've taken it on): a little x by the divider
        local x = CreateFrame("Button", nil, win, "UIPanelCloseButton")
        x:SetSize(24, 24)
        x:SetPoint("CENTER", win, "TOPLEFT", X(1166), Y(ry[1] + 16))
        x:SetScript("OnClick", function() Percy.AskAbandon(i) end)
        x:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:SetText("Abandon this request")
            GameTooltip:AddLine("It comes off the board, and someone new writes in a few minutes later.", 1, 1, 1, true)
            GameTooltip:Show()
        end)
        x:SetScript("OnLeave", function() GameTooltip:Hide() end)
        x:Hide()
        r.abandon = x
        rows[i] = r
    end

    -- close (the painted X)
    local close = CreateFrame("Button", nil, win)
    close:SetSize((1495 - 1437) * K, (135 - 78) * K)
    close:SetPoint("TOPLEFT", win, "TOPLEFT", X(1437), Y(78))
    local chl = close:CreateTexture(nil, "HIGHLIGHT")
    chl:SetAllPoints(); chl:SetColorTexture(1, 0.9, 0.6, 0.2)
    close:SetScript("OnClick", function() Percy:Hide() end)
    win.close = close

    -- the envelope medallion: send a gift
    giftBtn = CreateFrame("Button", nil, win)
    giftBtn:SetSize((1002 - 908) * K, (785 - 695) * K)
    giftBtn:SetPoint("TOPLEFT", win, "TOPLEFT", X(908), Y(695))
    local ghl = giftBtn:CreateTexture(nil, "HIGHLIGHT")
    ghl:SetPoint("TOPLEFT", -6, 6); ghl:SetPoint("BOTTOMRIGHT", 6, -6)
    ghl:SetTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight"); ghl:SetBlendMode("ADD")
    giftBtn:SetScript("OnClick", function() Percy.ShowGiving() end)
    giftBtn:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText("Send a gift")
        GameTooltip:AddLine("Send some Shiny Fishbones to a Fellow Ducky Angler fishing near you.", 1, 1, 1, true)
        GameTooltip:Show()
    end)
    giftBtn:SetScript("OnLeave", function() GameTooltip:Hide() end)

    -- the countdowns
    local acc = 0
    win:SetScript("OnUpdate", function(_, e)
        acc = acc + e
        if acc < 0.5 then return end
        acc = 0
        Percy.Refresh()
    end)
    win:SetScript("OnHide", function() Sound("challengesClose") end)

    -- a controller: the D-pad moves between the row buttons, A presses, Y sends
    -- a gift, B closes. While a letter, gift or the gift card is up, it has the
    -- buttons, not the board.
    if ns.Pad and ns.Pad.Attach then
        Percy.pad = ns.Pad.Attach(win, { roots = function() return { win } end,
            close = function() Percy:Hide() end,
            extra = { button = "PAD4", fn = function() if Percy.GiftsOn() then Percy.ShowGiving() end end },
            badges = function(nav)
                nav:Badge(close, "PAD2", "TOPLEFT", -6, 6, 22)
                nav:Badge(giftBtn, "PAD4", "TOPLEFT", -8, 8, 22, function() return giftBtn:IsShown() end)
            end })
        for k, f in pairs(Percy.pad.PAD) do
            Percy.pad.PAD[k] = function(...) if not Percy.Covered() then return f(...) end end
        end
    end
end

-- the controller's first stop on the board: a button you can press, else the first row
function Percy.FocusFirst()
    if not (Percy.pad and win and win:IsShown()) then return end
    for _, r in ipairs(rows) do
        if r.btn:IsEnabled() then Percy.pad:Focus(r.btn); return end
    end
    Percy.pad:Clear()
end

function Percy:Show()
    if ns.db and ns.db.percy == false then
        Print("the request board is off. Turn it on in Rubber Ducky's settings, under Game & Social.")
        return
    end
    if not win then Build() end
    Percy.Tick()
    Percy.Refill()
    bubble.said = nil
    bubble:SetText("") -- so his opening line is always said (and squawked)
    win:Show()
    Sound("challengesOpen")
    Percy.Refresh()
    if ns.OneKey and ns.OneKey.GamepadUIOn and ns.OneKey.GamepadUIOn() then Percy.FocusFirst() end
end
function Percy:Hide() if win then win:Hide() end end
function Percy:Toggle()
    if win and win:IsShown() then self:Hide() else self:Show() end
end

-- something's open over the board: it takes the controller
function Percy.Covered()
    for _, n in ipairs({ "RubberDuckyPercyLetter", "RubberDuckyPercyGive", "RubberDuckyPercyGift", "RubberDuckyPercyConfirm" }) do
        local f = _G[n]
        if f and f:IsShown() then return true end
    end
    return false
end

-------------------------------------------------------------------------------
-- The letter: the envelope opens, then the page
-------------------------------------------------------------------------------

local letter

-- the toss: the envelope flies in from Percy, lands, a beat, then opens
local FLY, LAND, OPEN_AT, FRAME_T, EMERGE = 0.75, 0.18, 1.15, 0.08, 0.5
local PAPER = 1209 -- PutDownParchment_Paper
local function PlayKit(id) if PlaySound then pcall(PlaySound, id, "SFX") end end
local function Ease(x) return 1 - (1 - x) * (1 - x) * (1 - x) end

-- where Percy is on the board (his head), in the board art's pixels
local PERCY_AT = { 420, 300 }

local function BuildLetter()
    letter = CreateFrame("Frame", "RubberDuckyPercyLetter", UIParent)
    letter:SetSize(460, 460)
    letter:SetPoint("CENTER", 0, 30)
    letter:SetFrameStrata("FULLSCREEN_DIALOG")
    letter:EnableMouse(true)
    letter:Hide()
    tinsert(UISpecialFrames, "RubberDuckyPercyLetter")
    -- the envelope: its five frames loaded once and swapped, so nothing flickers
    letter.fly = CreateFrame("Frame", nil, letter)
    letter.fly:SetSize(256, 256)
    letter.fly:SetPoint("CENTER")
    letter.env = {}
    for i = 1, 5 do
        local t = letter.fly:CreateTexture(nil, "ARTWORK")
        t:SetAllPoints()
        t:SetTexture(DIR .. "env" .. i)
        t:SetAlpha(i == 1 and 1 or 0)
        letter.env[i] = t
    end
    letter.page = CreateFrame("Frame", nil, letter)
    letter.page:SetSize(460, 460)
    letter.page:SetPoint("CENTER")
    local pg = letter.page:CreateTexture(nil, "ARTWORK")
    pg:SetAllPoints(); pg:SetTexture(DIR .. "letter")
    -- the page's lines, in its own pixels (512 square): written from x 108, 297 wide
    local S = 460 / 512
    local LX, LW = 108, 297
    local function Line(y, size)
        local fs = letter.page:CreateFontString(nil, "OVERLAY")
        SetHand(fs, size or 17)
        fs:SetPoint("BOTTOMLEFT", letter.page, "TOPLEFT", LX * S, -(y - 3) * S)
        fs:SetWidth(LW * S); fs:SetJustifyH("LEFT")
        return fs
    end
    letter.dear = Line(162)
    letter.body = letter.page:CreateFontString(nil, "OVERLAY")
    SetHand(letter.body, 17)
    letter.body:SetPoint("TOPLEFT", letter.page, "TOPLEFT", LX * S, -(162 + 13) * S)
    letter.body:SetWidth(LW * S); letter.body:SetJustifyH("LEFT"); letter.body:SetJustifyV("TOP")
    letter.body:SetSpacing(37.7 * S - 17)
    letter.sign = Line(349)
    letter.sign:SetJustifyH("RIGHT")
    letter.paid = Line(390, 16)
    -- the fish they're after: its name stands out in the writing (inked in blue),
    -- and hovering the writing shows its tooltip
    local function FishTip(self)
        if not letter.q then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        pcall(GameTooltip.SetItemByID, GameTooltip, letter.q.fish)
        GameTooltip:Show()
    end
    local over = CreateFrame("Frame", nil, letter.page)
    over:SetPoint("TOPLEFT", letter.body, "TOPLEFT", 0, 4)
    over:SetSize(LW * S, 4 * 37.7 * S)
    over:SetScript("OnEnter", FishTip)
    over:SetScript("OnLeave", function() GameTooltip:Hide() end)
    if over.SetMouseClickEnabled then over:EnableMouse(true); over:SetMouseClickEnabled(false) end
    letter.over = over
    -- a request: Accept and Decline, either side of the flourish
    local function Btn(text, cx, fn)
        local b = CreateFrame("Button", nil, letter.page, "UIPanelButtonTemplate")
        b:SetSize(110, 26)
        b:SetPoint("CENTER", letter.page, "TOPLEFT", cx * S, -452 * S)
        b:SetText(text)
        b:SetScript("OnClick", fn)
        return b
    end
    letter.accept = Btn("Accept", 171, function()
        local i = letter.ask
        Sound("on")
        letter:Hide()
        if i then Percy.Accept(i) end
    end)
    letter.decline = Btn("Decline", 340, function()
        local i = letter.ask
        letter:Hide()
        if i then Percy.Decline(i) end
    end)
    -- put it down for now: no answer yet, it stays on the board
    local shut = CreateFrame("Button", nil, letter.page, "UIPanelCloseButton")
    shut:SetPoint("TOPRIGHT", letter.page, "TOPRIGHT", -40 * S, -40 * S)
    shut:SetScript("OnClick", function() letter:Hide() end)
    shut:SetScript("OnEnter", function(self)
        if not letter.ask then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText("Decide later")
        GameTooltip:AddLine("Their request stays on the board.", 1, 1, 1, true)
        GameTooltip:Show()
    end)
    shut:SetScript("OnLeave", function() GameTooltip:Hide() end)
    letter.shut = shut
    letter.page:Hide()
    letter.page:EnableMouse(false)
    letter:SetScript("OnMouseUp", function()
        if letter.page:IsShown() and not letter.ask then letter:Hide() end
    end)
    letter:SetScript("OnUpdate", function(self, e)
        if not self.t then return end
        self.t = self.t + e
        local t = self.t
        if t < FLY then
            -- in an arc from Percy, spinning down to rest, growing as it comes
            local k = Ease(t / FLY)
            local sx, sy = self.from[1], self.from[2]
            local u = 1 - k
            local cx, cy = sx * 0.45, math.max(sy, 0) + 200
            local x = u * u * sx + 2 * u * k * cx
            local y = u * u * sy + 2 * u * k * cy
            local sc = 0.3 + 0.7 * k
            self.fly:SetScale(sc)
            self.fly:ClearAllPoints()
            self.fly:SetPoint("CENTER", self, "CENTER", x / sc, y / sc)
            local r = self.spin * u * u
            for _, tx in ipairs(self.env) do pcall(tx.SetRotation, tx, r) end
            return
        end
        if not self.landed then
            self.landed = true
            self.fly:ClearAllPoints(); self.fly:SetPoint("CENTER")
            for _, tx in ipairs(self.env) do pcall(tx.SetRotation, tx, 0) end
            PlayKit(PAPER)
        end
        if t < FLY + LAND then
            -- a little bump as it lands
            local b = math.sin((t - FLY) / LAND * math.pi)
            self.fly:SetScale(1 + 0.06 * b)
            return
        end
        self.fly:SetScale(1)
        local f = 1
        if t >= OPEN_AT then
            if not self.opening then self.opening = true; Sound("letterOpen") end
            f = math.min(6, 2 + math.floor((t - OPEN_AT) / FRAME_T))
        end
        if f <= 5 then
            if f ~= self.frame then
                for i, tx in ipairs(self.env) do tx:SetAlpha(i == f and 1 or 0) end
                self.frame = f
            end
            return
        end
        -- the letter slides up out of the open envelope and grows to fill the
        -- screen while the envelope fades away
        if not self.page:IsShown() then
            self.page:Show()
            self.pageAt = t
            Sound("page")
        end
        local u = math.min(1, (t - self.pageAt) / EMERGE)
        local k = Ease(u)
        local sc = 0.3 + 0.7 * k -- from about the size of the page showing in the open envelope
        local oy = 20 * (1 - k)
        self.page:SetScale(sc)
        self.page:ClearAllPoints()
        self.page:SetPoint("CENTER", self, "CENTER", 0, oy / sc)
        self.page:SetAlpha(math.min(1, u / 0.2))
        self.fly:SetAlpha(1 - u)
        if u >= 1 then
            self.fly:Hide()
            self.fly:SetAlpha(1)
            self.t = nil
        end
    end)
    if ns.Pad and ns.Pad.Attach then
        -- a reply: A or B closes it. A request: A accepts, X declines, B closes (decide later)
        Percy.letterPad = ns.Pad.Attach(letter, { roots = function() return {} end, close = function() letter:Hide() end,
            extra = { button = "PAD1", fn = function()
                if not letter.page:IsShown() then return end
                if letter.ask then letter.accept:Click() else letter:Hide() end
            end },
            badges = function(nav)
                nav:Badge(letter.page, "PAD1", "BOTTOMRIGHT", -40, 40, 26, function() return not letter.ask end)
                nav:Badge(letter.accept, "PAD1", "LEFT", -12, 0, 22)
                nav:Badge(letter.decline, "PAD3", "RIGHT", 12, 0, 22)
            end })
        Percy.letterPad.PAD.PAD3 = function()
            if letter.ask and letter.page:IsShown() then letter.decline:Click() end
        end
    end
end

-- where the envelope starts, from the letter's middle: Percy on the board, else
-- off the bottom left of the screen
local function TossFrom()
    local lx, ly = letter:GetCenter()
    if win and win:IsShown() and lx and win:GetLeft() then
        local s = (win:GetEffectiveScale() or 1) / (letter:GetEffectiveScale() or 1)
        local px = (win:GetLeft() + X(PERCY_AT[1])) * s
        local py = (win:GetTop() + Y(PERCY_AT[2])) * s
        return px - lx, py - ly
    end
    local w = UIParent and UIParent.GetWidth and UIParent:GetWidth() or 1200
    return -(w / 2) - 100, -250
end

-- a reply (thanks and Fishbones), or with ask (its row) their request
function Percy.ShowLetter(q, ask)
    if not letter then BuildLetter() end
    letter.ask = ask
    letter.q = q
    local text, from
    if ask then text, from = Percy.Request(q) else text, from = Percy.Letter(q) end
    local me = UnitName and UnitName("player") or "friend"
    letter.dear:SetText(("Dear %s,"):format(me))
    -- four lines on the page: too long, and the reply drops what they noticed,
    -- then the writing gets a little smaller
    local function Fit(size)
        SetHand(letter.body, size)
        letter.body:SetSpacing(37.7 * (460 / 512) - size)
    end
    Fit(17)
    -- the fish's name, inked in blue so it stands out (hover the writing for its tooltip)
    local name = FishName(q.fish)
    local function Mark(t)
        local plain = name:gsub("%p", "%%%0")
        return (t:gsub(plain, "|cff1d5a8c" .. name:gsub("%%", "%%%%") .. "|r"))
    end
    text = Mark(text)
    letter.body:SetText(text)
    local function Lines() return letter.body.GetNumLines and letter.body:GetNumLines() or 0 end
    if Lines() > 4 and not ask then letter.body:SetText(Mark((Percy.Letter(q, true)))) end
    if Lines() > 4 then Fit(15); letter.body:SetText(letter.body:GetText()) end
    letter.sign:SetText("- " .. from)
    local bones = ns.Flair and ns.Flair.Bones(q.reward or 0, 16) or tostring(q.reward)
    letter.paid:SetText((ask and "For your trouble: %s Shiny Fishbones" or "Enclosed: %s Shiny Fishbones"):format(bones))
    letter.accept:SetShown(ask and true or false)
    letter.decline:SetShown(ask and true or false)
    letter.page:Hide()
    letter.page:SetScale(1); letter.page:ClearAllPoints(); letter.page:SetPoint("CENTER")
    letter.fly:SetAlpha(1)
    for i, tx in ipairs(letter.env) do tx:SetAlpha(i == 1 and 1 or 0) end
    letter.frame, letter.landed, letter.opening = 1, false, false
    letter:Show()
    local fx, fy = TossFrom()
    letter.from = { fx or 0, fy or 0 }
    letter.spin = (fx or 0) < 0 and 2.6 or -2.6
    letter.fly:Show()
    letter.fly:SetScale(0.3)
    letter.fly:ClearAllPoints()
    letter.fly:SetPoint("CENTER", letter, "CENTER", letter.from[1] / 0.3, letter.from[2] / 0.3)
    letter.t = 0
    Sound("button")
    if not ask and C_Timer then C_Timer.After(1.9, function() Sound("shopBought") end) end
end

-------------------------------------------------------------------------------
-- Gifts: giving (a little card over the board) and getting (the gift box)
-------------------------------------------------------------------------------

local giving, gotBox
local NOTES = { "For your tackle box!", "Tight lines, friend!", "Fishing's better together.", "A little something from the dock." }

local function BuildGiving()
    giving = CreateFrame("Frame", "RubberDuckyPercyGive", win or UIParent, "BackdropTemplate")
    giving:SetSize(300, 260)
    giving:SetPoint("CENTER", win or UIParent, "CENTER", 60, 0)
    giving:SetFrameStrata("FULLSCREEN_DIALOG")
    giving:EnableMouse(true)
    if giving.SetBackdrop then
        giving:SetBackdrop({ bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background-Dark", edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Gold-Border",
            tile = true, tileSize = 32, edgeSize = 24, insets = { left = 6, right = 6, top = 6, bottom = 6 } })
    end
    giving:Hide()
    tinsert(UISpecialFrames, "RubberDuckyPercyGive")
    local t = giving:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    t:SetPoint("TOP", 0, -14); t:SetText("Send a gift")
    giving.who = {}
    for i = 1, 5 do
        local b = CreateFrame("Button", nil, giving, "UIPanelButtonTemplate")
        b:SetSize(240, 22)
        b:SetPoint("TOP", 0, -40 - (i - 1) * 24)
        b:SetScript("OnClick", function(self) giving.pick = self.name; Percy.PaintGiving() end)
        giving.who[i] = b
    end
    giving.none = giving:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    giving.none:SetPoint("TOP", 0, -50); giving.none:SetWidth(260)
    giving.none:SetText("No Fellow Ducky Anglers fishing near you right now. Both of you need your poles out.")
    local minus = CreateFrame("Button", nil, giving, "UIPanelButtonTemplate")
    minus:SetSize(30, 22); minus:SetPoint("TOPLEFT", 40, -168); minus:SetText("-")
    local plus = CreateFrame("Button", nil, giving, "UIPanelButtonTemplate")
    plus:SetSize(30, 22); plus:SetPoint("TOPRIGHT", -40, -168); plus:SetText("+")
    giving.amount = giving:CreateFontString(nil, "OVERLAY", "GameFontHighlightLarge")
    giving.amount:SetPoint("TOP", 0, -170)
    minus:SetScript("OnClick", function() giving.n = math.max(1, (giving.n or 5) - 5); Percy.PaintGiving() end)
    plus:SetScript("OnClick", function() giving.n = math.min(Percy.CanGive(), (giving.n or 5) + 5); Percy.PaintGiving() end)
    giving.cap = giving:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    giving.cap:SetPoint("TOP", 0, -196)
    local send = CreateFrame("Button", nil, giving, "UIPanelButtonTemplate")
    send:SetSize(110, 24); send:SetPoint("BOTTOMLEFT", 30, 16); send:SetText("Send")
    send:SetScript("OnClick", function()
        if Percy.Give(giving.pick, giving.n, giving.note) then giving:Hide() end
    end)
    giving.send = send
    local cancel = CreateFrame("Button", nil, giving, "UIPanelButtonTemplate")
    cancel:SetSize(110, 24); cancel:SetPoint("BOTTOMRIGHT", -30, 16); cancel:SetText("Cancel")
    cancel:SetScript("OnClick", function() giving:Hide() end)
    giving.cancel = cancel
    if ns.Pad and ns.Pad.Attach then
        -- left and right change the amount, A picks or sends, Y sends, B cancels
        Percy.givePad = ns.Pad.Attach(giving, { close = function() giving:Hide() end,
            extra = { button = "PAD4", fn = function() if giving.send:IsEnabled() then giving.send:Click() end end },
            badges = function(nav)
                nav:Badge(cancel, "PAD2", "TOPLEFT", -6, 6, 20)
                nav:Badge(send, "PAD4", "TOPLEFT", -6, 6, 20)
            end })
        Percy.givePad.PAD.PADDLEFT = function() minus:Click() end
        Percy.givePad.PAD.PADDRIGHT = function() plus:Click() end
    end
end

function Percy.PaintGiving()
    if not giving then return end
    local list = Percy.Anglers()
    local found = false
    for i, b in ipairs(giving.who) do
        local name = list[i]
        b.name = name
        b:SetShown(name ~= nil)
        if name then
            b:SetText((name == giving.pick and "|cff2eff2e> |r" or "") .. name)
            if name == giving.pick then found = true end
        end
    end
    if not found then giving.pick = list[1] end
    if giving.pick and not found then return Percy.PaintGiving() end
    giving.none:SetShown(#list == 0)
    local can = Percy.CanGive()
    giving.n = math.max(0, math.min(giving.n or 5, can))
    giving.amount:SetText(ns.Flair and ns.Flair.Bones(giving.n, 18) or tostring(giving.n))
    local g = GiftDay(Percy.Saved().gifts)
    giving.cap:SetText(("You can give %d more today."):format(math.max(0, Percy.GIFT_CAP - (g.sent or 0))))
    if giving.pick and giving.n > 0 then giving.send:Enable() else giving.send:Disable() end
end

function Percy.ShowGiving()
    if not giving then BuildGiving() end
    giving.note = NOTES[R(1, #NOTES)]
    giving.n = 5
    Percy.PaintGiving()
    giving:Show()
    Sound("button")
    if Percy.givePad and ns.OneKey and ns.OneKey.GamepadUIOn and ns.OneKey.GamepadUIOn() then
        local first = giving.who[1]:IsShown() and giving.who[1] or giving.cancel
        Percy.givePad:Focus(first)
    end
end

local function BuildGot()
    gotBox = CreateFrame("Frame", "RubberDuckyPercyGift", UIParent)
    gotBox:SetSize(320, 330)
    gotBox:SetPoint("CENTER", 0, 80)
    gotBox:SetFrameStrata("FULLSCREEN_DIALOG")
    gotBox:EnableMouse(true)
    gotBox:Hide()
    tinsert(UISpecialFrames, "RubberDuckyPercyGift")
    gotBox.box = gotBox:CreateTexture(nil, "ARTWORK")
    gotBox.box:SetSize(200, 200); gotBox.box:SetPoint("TOP")
    gotBox.box:SetTexture(DIR .. "gift")
    gotBox.title = gotBox:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    gotBox.title:SetPoint("TOP", gotBox.box, "BOTTOM", 0, 4); gotBox.title:SetWidth(320)
    gotBox.note = gotBox:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    gotBox.note:SetPoint("TOP", gotBox.title, "BOTTOM", 0, -6); gotBox.note:SetWidth(300)
    local ok = CreateFrame("Button", nil, gotBox, "UIPanelButtonTemplate")
    ok:SetSize(120, 24); ok:SetPoint("BOTTOM", 0, 6); ok:SetText("Thanks!")
    ok:SetScript("OnClick", function() gotBox:Hide() end)
    -- a little hop as it lands
    local ag = gotBox.box:CreateAnimationGroup()
    local up = ag:CreateAnimation("Translation"); up:SetOffset(0, 18); up:SetDuration(0.15); up:SetOrder(1); up:SetSmoothing("OUT")
    local dn = ag:CreateAnimation("Translation"); dn:SetOffset(0, -18); dn:SetDuration(0.2); dn:SetOrder(2); dn:SetSmoothing("IN")
    gotBox.hop = ag
    if ns.Pad and ns.Pad.Attach then
        Percy.gotPad = ns.Pad.Attach(gotBox, { close = function() gotBox:Hide() end,
            extra = { button = "PAD1", fn = function() gotBox:Hide() end },
            badges = function(nav) nav:Badge(ok, "PAD1", "LEFT", -14, 0, 22) end })
    end
end

function Percy.ShowGift(who, n, note)
    if not gotBox then BuildGot() end
    gotBox.title:SetText(("%s sent you %s Shiny Fishbones!"):format(who or "Someone", ns.Flair and ns.Flair.Bones(n, 18) or n))
    gotBox.note:SetText(note and note ~= "" and ('"' .. note .. '"') or "")
    gotBox:Show()
    if gotBox.hop then gotBox.hop:Play() end
    Sound("shopBought")
    Print("%s sent you a gift: %s.", who or "Someone", ns.Flair and ns.Flair.Bones(n) or n)
end

-------------------------------------------------------------------------------
-- Keeping an eye on the clock, and the pole
-------------------------------------------------------------------------------

local ticker = CreateFrame("Frame")
local acc, poleWas = 0, false
ticker:SetScript("OnUpdate", function(_, e)
    acc = acc + e
    if acc < 1 then return end
    acc = 0
    if not (ns.Journal and ns.Journal.DB and ns.db) or ns.db.percy == false then return end
    Percy.Tick()
    local pole = PoleOut() and true or false
    if pole then
        local p = Percy.Saved()
        local due = not poleWas
        for i = 1, ROWS do
            if not p.rows[i] and p.wait and p.wait[i] and p.wait[i] <= Now() then due = true end
        end
        if due then Percy.Refill() end
    end
    poleWas = pole
end)

