-- Where an item comes from and what it is. Sources: our own BiS list, guild recipes, drops in runs this copy knows, and the addon Dungeon Journal (by Exehn) when the player has it.
-- Nothing of Dungeon Journal is copied into this addon, it is only read while it runs. Without it, the guild is asked about one item:
-- O;=GW?;item = where does it drop · O;=GW;item;place^boss^r|place^boss^q...   r = rare spawn, q = quest reward, t = trash
local _, T = ...
local C = T.core
local index
local function text(x) return type(x) == "string" and x:gsub("[|;%^%c]", " ") or nil end
local function journal()
  if index then return index end; local ns = _G.ForeverDungeonJournal_NS; if type(ns) ~= "table" or type(ns.DB) ~= "table" then return end; index = {}
  local function put(id, place, who, how) id = tonumber(id); who = text(who); if not id or not who then return end; local l = index[id]; if not l then l = {}; index[id] = l end; for _, x in ipairs(l) do if x[1] == place and x[2] == who then return end end; if #l < 12 then l[#l + 1] = {place, who, how} end end
  for place, d in pairs(ns.DB) do if type(d) == "table" and text(place) then
    for _, b in ipairs(type(d.bosses) == "table" and d.bosses or {}) do if type(b) == "table" then for _, l in ipairs(type(b.loot) == "table" and b.loot or {}) do if type(l) == "table" then put(l[1], text(place), b.trash and (l[5] or "Trash") or b.name, b.trash and "t" or b.rare and "r" or "") end end end end
    for _, q in ipairs(type(d.quests) == "table" and d.quests or {}) do if type(q) == "table" then for _, l in ipairs(type(q.rewardItems) == "table" and q.rewardItems or {}) do if type(l) == "table" then put(l[1], text(place), q.name, "q") end end end end
  end end
  for _, l in pairs(index) do table.sort(l, function(a, b) if a[1] ~= b[1] then return a[1] < b[1] end; return a[2] < b[2] end) end; return index
end
function T.hasJournal() local ok, x = pcall(journal); return ok and x ~= nil end
---------------------------------------------------------------- asking the guild
local got, asked, gave, many, manyAt = {}, {}, {}, 0, 0
function T.askSpot(id) if T.hasJournal() or got[id] or GetTime() - (asked[id] or -9999) < 600 then return end; asked[id] = GetTime(); if C.send("GUILD", "O;=GW?;" .. id) ~= "ok" then asked[id] = GetTime() - 580 end end
function T.whereHeard(who, rest)
  local id = tonumber(rest:match("^=GW%?;(%d+)$"))
  if id then local t = GetTime(); if not T.hasJournal() or InCombatLockdown() or not index[id] or t - (gave[id] or -999) < 30 then return true end; if t - manyAt > 60 then many, manyAt = 0, t end; if many >= 20 then return true end; many = many + 1
    C_Timer.After(0.3 + math.random() * 3, function() if GetTime() - (gave[id] or -999) < 30 then return end; gave[id] = GetTime(); local line = "O;=GW;" .. id .. ";"; local n = 0; for _, x in ipairs(index[id]) do local one = (n > 0 and "|" or "") .. x[1] .. "^" .. x[2] .. "^" .. x[3]; if #line + #one > 240 then break end; line, n = line .. one, n + 1 end; if n > 0 then C.send("GUILD", line) end end)
    return true end
  local i, list = rest:match("^=GW;(%d+);(.+)$"); i = tonumber(i); if not i then return rest:sub(1, 3) == "=GW" end; gave[i] = GetTime(); local o = {}
  for place, boss, how in (list .. "|"):gmatch("([^%^|]+)%^([^%^|]+)%^(%a?)|") do if #o < 12 then o[#o + 1] = {place, boss, how} end end; if #o > 0 then got[i] = o; C.refresh() end; return true
end
---------------------------------------------------------------- one item
-- dungeon and raid bosses, quests: {place, who, how}
function T.dropsFrom(id)
  local o = {}; if T.RAIDTRASH[id] then o[1] = {"Hyjal Summit and Barrow Deeps", "Rare drop from trash", "t"} end; for _, x in ipairs(T.hasJournal() and index[id] or got[id] or {}) do o[#o + 1] = x end
  local e = T.entry(id); if e and e.place[1] ~= "" then local have = false; for _, x in ipairs(o) do have = have or x[1]:find(e.place[1], 1, true) or e.place[1]:find(x[1], 1, true) end; if not have then table.insert(o, 1, {e.place[1], e.place[2] ~= "" and e.place[2] or e.place[1], ""}) end end; return o
end
-- how often it dropped in runs this copy knows, and where last. Never who got it
function T.seenDrops(id)
  local db, n, last, key = C.db(), 0, nil, "item:" .. id .. "%D"; local done = {}
  local function run(r) local function list(l, boss) for _, x in ipairs(l or {}) do if (x.i .. ":"):find(key) then n = n + 1; if not last or r.start > last.at then last = {at = r.start, boss = boss, raid = r.raid} end end end end; for _, b in ipairs(r.bosses) do list(b.loot, b.name) end; list(r.loot) end
  for _, r in ipairs(db.raids) do if r.lockout then done[C.raidKey(r.raid) .. r.lockout] = true end; run(r) end; for _, r in ipairs(db.dungeons) do run(r) end
  for _, l in ipairs({db.site, db.shared}) do for k, x in pairs(l) do if not done[k] then done[k] = true; local ok, r = pcall(C.unpackRaid, x); if ok and r then run(r) end end end end; return n, last
end
-- "Feet, Mail, item level 45, needs level 40" and what a vendor pays
function T.about(id)
  local ok, _, _, q, il, need, kind, sub, _, _, _, sell = pcall(C_Item.GetItemInfo or GetItemInfo, id); if not ok or C.isSecret(q) or not q then pcall(C_Item.RequestLoadItemDataByID, id); T.missing = true; return nil end
  local o, slot = {}, T.slot(id); local gear = slot ~= ""; if gear then o[1] = slot; if type(sub) == "string" and sub ~= "" and sub ~= "Miscellaneous" then o[2] = sub end; if (tonumber(il) or 0) > 1 then o[#o + 1] = "item level " .. il end elseif type(sub) == "string" and sub ~= "" then o[1] = sub elseif type(kind) == "string" then o[1] = kind end
  if (tonumber(need) or 0) > 1 then o[#o + 1] = "needs level " .. need end; return table.concat(o, ", "), tonumber(sell) or 0, q, gear
end
---------------------------------------------------------------- recipes you can find, also when nobody in the guild knows them
-- raid trash: checked on December 30, 2026 against public loot lists for Forever. The names come from the game
T.RAIDTRASH = {}; for id in ("18259 18260 " .. (function() local o = {}; for i in pairs(T.LEARN) do o[#o + 1] = i end; return table.concat(o, " ") end)()):gmatch("%d+") do T.RAIDTRASH[tonumber(id)] = true end
-- sold for Merchant's Favor by the enchanting vendor of the Horde
local SOLD = {{"Enchant Bracer - Greater Spellpower", 240, 274401}, {"Enchant 2H Weapon - Mighty Spell Power", 240}, {"Enchant 2H Weapon - Mighty Healing Power", 240}, {"Enchant 2H Weapon - Spellblasting", 240}, {"Enchant Off Hand - Wisdom", 240}, {"Enchant Cloak - Agility", 240}, {"Enchant Boots - Speed", 180}}
local JOB = {Formula = "Enchanting", Plans = "Blacksmithing", Schematic = "Engineering", Recipe = "Alchemy", Pattern = "Tailoring or Leatherworking"}
local byName                                 -- recipes out of Dungeon Journal while that addon runs: id -> its own English name. Only read, never kept
local function journalRecipes() if byName then return byName end; local ns = _G.ForeverDungeonJournal_NS; if type(ns) ~= "table" or type(ns.DB) ~= "table" then return {} end; byName = {}
  for _, d in pairs(ns.DB) do if type(d) == "table" then for _, b in ipairs(type(d.bosses) == "table" and d.bosses or {}) do if type(b) == "table" then for _, l in ipairs(type(b.loot) == "table" and b.loot or {}) do if type(l) == "table" and type(l[2]) == "string" and JOB[l[2]:match("^(%a+): ") or ""] and tonumber(l[1]) then byName[tonumber(l[1])] = l[2] end end end end end end; return byName end
local function squash(t) return (t:lower():gsub("[%s%p]", "")) end
local function fits(q, n) if T.match(q, n) then return true end; local low, any = squash(n), false; for w in q:lower():gmatch("[^%s%p]+") do any = true; if not low:find(w, 1, true) then return false end end; return any end      -- "spellpower" finds "Spell Power" too
-- {id, n = name, where, job}. exact = only the recipe that teaches this
function T.recipeItems(q, exact)
  if not exact and #q < 3 then return {} end; local o, had = {}, {}; local function add(id, n, where) local what, thing = n:match("^(%a+): (.+)$"); if not what or had[thing] or not (exact and thing == q or not exact and fits(q, n)) then return end; had[thing] = true; o[#o + 1] = {id = id, n = n, thing = thing, where = where, job = id and T.LEARN[id] or JOB[what] or ""} end
  for _, x in ipairs(SOLD) do add(x[3], "Formula: " .. x[1], "Beneris in The Barrens sells it, " .. x[2] .. " Merchant's Favor") end
  for id in pairs(T.RAIDTRASH) do local n = T.name(id); if n then add(id, n, "Rare, from trash in Hyjal Summit and Barrow Deeps") else pcall(C_Item.RequestLoadItemDataByID, id) end end
  if T.hasJournal() then for id, n in pairs(journalRecipes()) do if not had[n:match(": (.+)$")] and (exact and n:sub(-#q) == q or not exact) then local l, p = T.dropsFrom(id), {}; for i, x in ipairs(l) do if i <= 2 then p[i] = x[2] .. ", " .. x[1] end end; if #p > 0 then add(id, n, table.concat(p, " · ") .. (#l > 2 and ", +" .. #l - 2 or "")) end end end end
  table.sort(o, function(a, b) return a.thing < b.thing end); return o
end

---------------------------------------------------------------- ask the search box like a person: "what is my best wrist", "when is the next raid"
-- No AI in here, the addon can't reach the internet. It knows a list of topics with many words each, and it skips the small words in between. P, U = the pages and the window, find = the normal search
local GRAY, WHITE, GOOD, WARN, GOLD, ACCENT = C.GRAY, C.WHITE, C.GOOD, C.WARN, C.GOLD, C.ACCENT
local function set(t) local o = {}; for w in t:gmatch("%S+") do o[w] = true end; return o end
local ASKS = set "what whats when whens where wheres who whos how which why is are am do does did can could should will show tell give find any anyone anybody"
local FIRST = set "best next turn mute my price"
local FILL = set "a an the my me i im ive we us our you your it its to for of in on at from with and or so be been is are am was do does did can could should would will have has had get got need want know tell show give find please hey yuna hi uncapped guild addon what whats when whens where wheres who whos how which why there here this that these those some any anyone anybody everyone somebody one right now currently up much many best good better item items piece pieces gear list something thing go going way by if then just also again about gets"
local SLOTS = {}; for k, v in pairs({Wrist = "wrist wrists bracer bracers", Head = "head helm helmet hat", Neck = "neck necklace", Shoulders = "shoulder shoulders", Back = "back cloak cape", Chest = "chest robe robes", Hands = "hand hands glove gloves", Waist = "waist belt", Legs = "leg legs leggings pants", Feet = "feet foot boots shoes", Ring = "ring rings finger", Trinket = "trinket trinkets",
  ["Main hand|One-hand|Two-hand"] = "weapon weapons", ["Two-hand"] = "twohand twohander staff", ["Main hand|One-hand"] = "mainhand onehand", ["Off hand|Shield"] = "offhand", Shield = "shield", Ranged = "ranged wand bow gun crossbow", Relic = "relic totem idol libram"}) do for w in v:gmatch("%S+") do SLOTS[w] = k end end
local JOBS = {}; for k, v in pairs({Alchemy = "alchemy alchemist alchemists", Blacksmithing = "blacksmithing blacksmith blacksmiths smith", Enchanting = "enchanting enchanter enchanters", Engineering = "engineering engineer engineers", Leatherworking = "leatherworking leatherworker leatherworkers", Tailoring = "tailoring tailor tailors", Cooking = "cooking cook"}) do for w in v:gmatch("%S+") do JOBS[w] = k end end
local PLACE = {hyjal = "Hyjal Summit", barrow = "Barrow Deeps", deeps = "Barrow Deeps", ony = "Onyxia's Lair", onyxia = "Onyxia's Lair", onyxias = "Onyxia's Lair", summit = "Hyjal Summit", lair = "Onyxia's Lair"}
local DAYS = {sunday = 1, monday = 2, tuesday = 3, wednesday = 4, thursday = 5, friday = 6, saturday = 7, sun = 1, mon = 2, tue = 3, tues = 3, wed = 4, thu = 5, thurs = 5, fri = 6, sat = 7}
local WORDS = {      -- topic = its words. All of them count as known, so "raid time" works without a question too
  off = set "off mute disable stop hide settings setting sound sounds popup popups alert alerts reminder reminders quiet volume noise loud annoying", spent = set "spend spent spending consumables consumable consumes used using cost costs",
  price = set "price prices cost costs worth sell sells selling buy expensive cheap auction ah", ench = set "enchant enchants enchantment enchantments", craft = set "make makes craft crafts crafted crafter crafters create creates recipe recipes",
  drop = set "drop drops dropped from get farm source loot boss bosses", sr = set "sr srs softreserve softreserves reserve reserves reserved reserving pick picks lock locks locked deadline", raid = set "raid raids raiding run start starts starting time times tonight tomorrow today next schedule signed signup signups sign invites invite",
  rules = set "rule rules order priority work works system bonus points pity loot first plus20", online = set "online on", need = set "need needs missing upgrade upgrades left still", bis = set "bis", spec = set "spec specs mainspec offspec change switch", bank = set "bank withdraw deposit", week = set "weekly satchel rotation", att = set "attunement attuned attune brooch drakefire key keys",
  parse = set "parse parses logs log percentile", link = set "join discord website site link links curseforge github download", bug = set "bug bugs broken error errors help update updates version", see = set "attendance officers officer see track tracking", past = set "last past yesterday history won win got", pvp = set "pvp honor battleground battlegrounds bg bgs duel duels rank", stat = set "statistics stats", use = set "sims sim"}
local EXAMPLES = {"What is my best trinket?", "When is the next raid?", "Who can make Flask of the Titans?", "How do soft reserves work?"}
local function near(w, k) return #w >= 5 and #k >= 5 and w:byte(1) == k:byte(1) and T.wrong(w, k, 1) <= 1 end
-- every word as we know it: small mistakes are forgiven in a question
local function read(raw)
  local low = raw:lower():gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("’", "'"):gsub("'s%f[%W]", function() return "s" end):gsub("'", ""):gsub("[%?!%.,;:\"%(%)%+/]", " "):gsub("%-", " ")
  low = " " .. low:gsub("%s+", " ") .. " "; for _, x in ipairs({{"off hand", "offhand"}, {"main hand", "mainhand"}, {"one hand", "onehand"}, {"two hand", "twohand"}, {"2 hand", "twohand"}, {"off spec", "offspec"}, {"main spec", "mainspec"}, {"soft reserve", "softreserve"}, {"soft reserves", "softreserves"}, {"soft res", "softreserve"}, {"pop up", "popup"}, {"pop ups", "popups"}, {"sign up", "signup"}, {"sign ups", "signups"}, {"signed up", "signed"}}) do low = low:gsub(" " .. x[1] .. " ", " " .. x[2] .. " ") end
  local words = {}; for w in low:gmatch("%S+") do words[#words + 1] = w end; local question = raw:find("?", 1, true) ~= nil or #words >= 2 and (ASKS[words[1]] or FIRST[words[1]]) == true; return words, question
end
local function known(w, typos)
  if FILL[w] or SLOTS[w] or JOBS[w] or PLACE[w] or DAYS[w] then return w end; for _, l in pairs(WORDS) do if l[w] then return w end end; if not typos or #w < 5 then return end
  for _, l in ipairs({SLOTS, JOBS, PLACE, DAYS}) do for k in pairs(l) do if near(w, k) then return k end end end; for _, l in pairs(WORDS) do for k in pairs(l) do if near(w, k) then return k end end end
end
function T.askGuild(raw)
  if T.outside() then return end; if T.askedAt and GetTime() - T.askedAt < 60 then return C.say("You just asked the guild something. Once a minute is enough.") end
  local t = raw:gsub("[|%c]", " "):gsub("%s+", " "):match("^%s*(.-)%s*$"):sub(1, 200); if #t < 4 then return end
  local write = C_ChatInfo and C_ChatInfo.SendChatMessage or SendChatMessage; if not pcall(write, t, "GUILD") then return C.say(WARN .. "The game didn't let me write in guild chat right now.|r") end; T.askedAt = GetTime(); C.refresh()
end
local function go(name, sub, fn, label) return {name = name, sub = sub, r = ACCENT .. (label or "Open") .. "|r", click = fn, cells = {WHITE .. name .. "|r", GRAY .. (sub or "") .. "|r", ACCENT .. (label or "open") .. "|r"}} end
local function fact(name, sub, r) return {name = name, sub = sub, r = r, plain = true, cells = {WHITE .. name .. "|r", GRAY .. (sub or "") .. "|r", r or ""}} end
local COLS = {{"", w = 250}, {"", w = 388}, {"", w = 120, right = true}}
local function card(title, sub, rows, btn) local o = {{t = "hero", title = title, sub = sub, btn = btn}}; if rows and #rows > 0 then o[2] = {t = "list", cols = COLS, rows = rows} end; return o end
local function askRow(raw, name) local r = go(name or "Ask the guild", "One press writes it in guild chat: \"" .. raw:gsub("|", "") .. "\"", function() T.askGuild(raw) end, "Ask"); r.hand = true; return r end
local function examples(U) local o = {}; for i, e in ipairs(EXAMPLES) do o[i] = go(e, "", function() U.ask(e) end, "Try it"); o[i].hand = true end; return o end
T.EXAMPLES = EXAMPLES
-- which item do they mean? Only items on the BiS list
local function theItem(rest) local best, id; if #rest < 3 then return end; for i in pairs((T.bis() or {items = {}}).items) do local n = T.name(i); local k = n and T.match(rest, n); if k and (not best or k < best or k == best and i < id) then best, id = k, i end end; return id end
local function slotCard(slots, full, mine, word, U, P)
  local is, rows, top = set(slots:gsub(" ", "_"):gsub("|", " ")), {}, nil
  for _, tier in ipairs({"b", "s", "g"}) do for _, x in ipairs(T.bisFor(full, tier)) do if is[(x.slot:gsub(" ", "_"))] and #rows < 9 then
    local n = T.name(x.id); if not n then pcall(C_Item.RequestLoadItemDataByID, x.id) end; local name = n and T.look.item(x.id, n) or GRAY .. "loading|r"; local from = x.place[1] .. (x.place[2] ~= "" and ", " .. x.place[2] or ""); local got = mine and T.haveText(x.id); top = top or {name = name, from = from, got = got, tier = tier}
    local t = (tier == "b" and GOLD or WHITE) .. T.TIER[tier] .. "|r"; rows[#rows + 1] = {icon = T.itemIcon(x.id), name = name, sub = from .. (got and ". " .. GOOD .. "You have it, " .. got .. "|r" or ""), r = t, link = "item:" .. x.id, click = function() U.open(function() return P.item(x.id) end) end, cells = {name, GRAY .. from .. "|r" .. (got and GOOD .. "  " .. got .. "|r" or ""), t}} end end end
  local first = slots:match("^[^|]+"); local en = T.enchFor(full, first) or slots:find("hand") and first ~= "Off hand" and T.enchFor(full, "Weapon"); if en then rows[#rows + 1] = fact("Best enchant there", en, "") end
  local who = (mine and "Your" or T.nick(full) .. ",") .. " best " .. word; if not top then return card(who, "Nothing on the BiS list for that slot, for " .. T.nick(full) .. ".", rows) end
  return card(who .. ": " .. top.name, top.from .. (top.tier ~= "b" and ". No BiS there, this is " .. T.TIER[top.tier] or "") .. (top.got and ". You have it, " .. top.got or ""), rows)
end
local function raids(W, place, day, U, P)
  local all, rows, hit = T.nextRaids(), {}, {}; local now2 = C.now(); local today = date("%Y%m%d", now2)
  for _, r in ipairs(all) do local ok = not place or T.sameRaid(r.raid ~= "" and r.raid or r.title, place); local d = date("%Y%m%d", r.pull); if W.tonight or W.today then ok = ok and d == today elseif W.tomorrow then ok = ok and d == date("%Y%m%d", now2 + 86400) elseif day then ok = ok and tonumber(date("%w", r.pull)) + 1 == day end; if ok then hit[#hit + 1] = r end end
  local none = #hit == 0; for _, r in ipairs(none and all or hit) do if #rows < 6 then local me = T.mySpot(r); local r2 = me and GOOD .. "you: " .. (T.ROLE[me.r] or "in") .. (me.s == "b" and ", bench" or me.s == "l" and ", late" or me.s == "t" and ", maybe" or "") .. "|r" or GRAY .. "not signed up|r"; local sub = T.raidDay(r.pull) .. (r.lead ~= "" and ", led by " .. r.lead or "") .. ", " .. r.n .. (r.size > 0 and " of " .. r.size or "") .. " in"
    rows[#rows + 1] = {name = r.title, sub = sub, r = r2, wide = 150, click = function() U.open(function() return P.raid(r) end) end, cells = {WHITE .. r.title .. "|r", GRAY .. sub .. "|r", r2}} end end
  if #all == 0 then return card("No raid planned right now", "Raids show up here when an officer adds them. Sign-ups are on our Discord.", {go("Our Discord", "Sign-ups are there", function() U.go("link") end)}) end
  if none then return card("Nothing planned for that", "This is what's coming up. Times are on your own clock.", rows) end
  local r = hit[1]; if #hit >= 1 and W.who then return P.raid(r) end; local t = T.inTime(r.pull); return card(r.title .. ": " .. T.raidDay(r.pull), (t == "running" and "It runs right now" or t ~= "" and "Starts " .. t or "Starts in " .. T.wait(r.pull - now2)) .. ". On your own clock.", rows)
end
-- gives back the page, or nil when this isn't a question at all
function T.answer(raw, P, U, find)
  local words, question = read(raw); if #words == 0 then return end; local W, all, rest0 = {}, true, {}
  for i, w in ipairs(words) do local k = known(w, question); if k then words[i] = k; W[k] = true else all = false; rest0[#rest0 + 1] = w end end
  if not question and not all then return end; if not question and #words == 1 and (PLACE[words[1]] or JOBS[words[1]] or FILL[words[1]]) then return end
  local function has(topic) for w in pairs(WORDS[topic]) do if W[w] then return true end end; return false end
  local function rest(...) local skip, o = {...}, {}; for _, w in ipairs(words) do local out = FILL[w]; for _, t in ipairs(skip) do out = out or (WORDS[t] or t)[w] end; if not out then o[#o + 1] = w end end; return table.concat(o, " ") end
  local place, day, slot, slotWord, job; for _, w in ipairs(words) do place = place or PLACE[w]; day = day or DAYS[w]; job = job or JOBS[w]; if SLOTS[w] then slot, slotWord = slot or SLOTS[w], slotWord or w end end
  local me = C.me(); local _, full = T.specOf(me); local function search(t) if #t < 2 then return end; local ok, l = pcall(find, t); if ok and not l.none then return l end end
  local function done(parts) if question and not parts.raw then parts[#parts + 1] = {t = "list", title = "Not what you meant?", cols = COLS, rows = {askRow(raw)}} end; if not question then local more = search(raw); for _, x in ipairs(more or {}) do parts[#parts + 1] = x end end; T.onPage = nil; return parts end
  local function found(parts) local page, l = T.onPage, {}; if question then for _, x in ipairs(parts) do if x.t ~= "note" then l[#l + 1] = x end end; if #l > 0 then parts = l end end; parts = done(parts); if page and page:find("^make") then T.onPage = page end; return parts end
  -- settings first: "turn off the soft reserve reminder" isn't about soft reserves
  if has("off") and not (W.stop and not W.off and has("raid")) then return done(card("You can switch that off in Settings", "Menu sounds and Fun sounds, Raid alerts, pop-ups, and what you share. Each one has its own switch.", {go("Settings", "Every switch is on one page", function() U.go("settings") end), fact("Parts of your Overview", "Shift-click a title there to hide it. Settings brings it back", "")})) end
  if has("att") and not (W.key or W.keys) or (W.key or W.keys) and (place or #words <= 3) then return done(T.attPage()) end
  if has("week") then return done(T.weekInfo()) end
  if (W.spend or W.spent or W.spending or W.consumables or W.consumable or W.consumes) and #rest0 == 0 then return done(card("What you used up so far", "Potions, flasks, food and oils, with what they cost" .. (C.db().useshare and ", and how the guild does." or "."), {go("What I use up", "Tonight, this week and all together", function() U.open(T.usedPage) end)})) end
  if W.change and has("spec") or W.switch and has("spec") then return done(card("Specs are changed on uncapped.win", "Log in with Discord, then My Character. Off-spec right away, a new main spec needs an officer's yes.", {go("uncapped.win/#me", "My Character", function() T.link("uncapped.win/#me") end, "Copy the link"), full and fact("Your main spec now", "from the roster on uncapped.win", WHITE .. T.nick(full) .. "|r") or nil})) end
  if job and not has("price") then return done(P.craft(job)) end
  if has("ench") and not has("price") and not W.who and not has("craft") then
    local l = T.specs(rest("ench", SLOTS, "bis", "need")); local s = l[1] or full; if s then local parts = T.enchPage(s, s == full); local e = slot and T.enchFor(s, slot:match("^[^|]+")) or slot == "Main hand|One-hand|Two-hand" and T.enchFor(s, "Weapon"); if e then table.insert(parts, 1, {t = "hero", title = (s == full and "Your " or T.nick(s) .. ": ") .. slotWord .. " enchant", sub = e}) end; return done(parts) end end
  local boss; if has("drop") or question then for _, r in ipairs(T.RAIDS) do for _, o in ipairs(T.journal(r)) do local low = " " .. o.n:lower():gsub("'", "") .. " "; local hit = not boss and #rest0 > 0; for _, w in ipairs(rest0) do hit = hit and #w >= 4 and low:find(" " .. w .. " ", 1, true) ~= nil end; if hit then boss = {r, o} end end end end
  if boss and not W.who and not W.when then return done(P.boss(boss[1], boss[2])) end
  if has("sr") and not (W.pick and #rest0 > 0) then
    local parts = P.lock(); local lock = T.nextLock(); for _, x in ipairs(T.lockRows()) do if x.left > 0 and x.lock < lock then lock = x.lock end end; table.insert(parts, 1, {t = "hero", title = "Soft reserves", sub = "Pick on uncapped.win, log in with Discord. Next lock: " .. T.raidDay(lock) .. ", on your own clock."}); if W.how or W.work or W.works then table.insert(parts, 2, {t = "list", cols = COLS, rows = {fact("How many", "2 in Hyjal, 2 in Barrow Deeps, 1 in Onyxia's Lair, each raid week", ""), fact("What they do", "You go first within your step: BiS, Strong, Side grade, off-spec", ""), fact("Somebody else got it?", "You get +20 on that item next time, and it adds up", "")}}) end; return done(parts) end
  if W.who and has("craft") or has("craft") and #rest0 > 0 then local r = rest("craft"); local l = search(r); if l then return found(l) end; return done(card("Nobody is known to make that", r == "" and "Type what you want made, like: who can make Flask of the Titans" or "It shows up once a crafter with the addon opens their profession window.", {go("Who can craft", "Everybody, by profession", function() U.go("craft") end)})) end
  if (has("price") or W.how and W.much) and #rest("price", "craft") > 1 then local t = rest("price"); local l = search(t); if l then return found(l) end; local wait = T.askingName(t); return done(card(wait and "Asking the guild for prices..." or "Nobody online has a price for that", wait and "Give it a few seconds, this page fills in by itself." or "Check the name, or ask again later. Auctionator scans of the guild are where prices come from.")) end
  if (has("raid") or place) and not has("drop") and not has("rules") and not has("need") and not has("past") and not has("bis") and (question and not W.why or W.raid or W.raids or W.next or W.tonight or W.tomorrow) and not slot and (#rest0 == 0 or W.when or W.time) then return done(raids(W, place, day, U, P)) end
  if slot and not W.where and (#rest0 == 0 or #T.specs(rest(SLOTS, "bis", "need", "drop", "spec")) > 0) then
    local l = T.specs(rest(SLOTS, "bis", "need", "drop", "spec")); local s = l[1] or W.offspec and T.offOf(me) or full; if not T.bis() then return done(card("No BiS list yet", "It comes from the guild by itself, a minute or two after you log in.")) end
    if not s then return done(card("I don't know your spec yet", "It comes from the roster on uncapped.win. Or ask with a spec: best " .. slotWord .. " for shadow priest", {go("My BiS", "Pick any spec there", function() U.go("mybis") end)})) end
    local parts = slotCard(slot, s, s == full or s == T.offOf(me), slotWord, U, P); for i = 2, math.min(3, #l) do for _, x in ipairs(slotCard(slot, l[i], false, slotWord, U, P)) do parts[#parts + 1] = x end end; return done(parts) end
  if place and (has("drop") or has("need") or has("bis")) then return done(P.bosses(place)) end
  if (has("need") or has("bis")) and #rest0 == 0 and not W.why then if full and T.bis() then local got, n = T.haveOf(full); local rows = {go("My BiS", "The whole list, slot by slot", function() U.go("mybis") end)}; for _, r in ipairs(T.RAIDS) do local a, b = 0, 0; for _, o in ipairs(T.journal(r)) do local x, y = T.countBis(o.ids); a, b = a + x, b + y end; if a > 0 then rows[#rows + 1] = go(r, a - b > 0 and a - b .. " BiS left for you in there" or "You have everything from there", function() U.open(function() return P.bosses(r) end) end) end end; return done(card("You have " .. got .. " of your " .. n .. " BiS items", T.nick(full) .. ". Only you can see that.", rows)) end end
  if has("past") and not W.why and not W.win and #rest0 == 0 then return done(card("Every raid we did is in here", "Bosses, pulls and drops. Click one for everything.", {go("Past raids", "Newest first", function() U.go("raids") end)})) end
  if has("rules") and #rest0 == 0 or W.who and W.first then return done(card("Who gets an item", "The highest step that somebody is on. Same step: a roll, and your soft reserve bonus counts.", {fact("1. BiS", "Reserved it first, then everybody else with it as BiS", ""), fact("2. Strong", "Reserved it first, then the rest", ""), fact("3. Side grade", "Reserved it first, on your list or not. Then the rest", ""), fact("4. Off-spec", "Reserved it first, then the rest", ""), fact("5. Trials, then disenchant", "On nobody's list and not reserved = disenchant", ""), fact("How many wins", "Your 2 soft reserves and 1 open win per raid. Passing saves it", ""), go("All the rules", "uncapped.win/#rules", function() T.link("uncapped.win/#rules") end, "Copy the link")})) end
  if (W.online or W.who and W.on) and #rest0 == 0 then local n = 0; for _, x in pairs(T.roster()) do if x.on then n = n + 1 end end; return done(card(n .. (n == 1 and " guildie is" or " guildies are") .. " online", "Members shows who, where and what they play.", {go("Members", "Online people are on top", function() U.go("guild") end)})) end
  if W.where or has("drop") then local r = rest("drop"); local id = theItem(r); local l = search(r); if id then local x = T.entry(id); local n = T.name(id); local parts = card(T.look.item(id, n), (x.place[2] ~= "" and x.place[2] .. ", " or "") .. x.place[1] .. (T.haveText(id) and ". You have it, " .. T.haveText(id) or ""), {go("Who it's for", "BiS, Strong, and who is in line", function() U.open(function() return P.item(id) end) end)}); for _, y in ipairs(l or {}) do parts[#parts + 1] = y end; return found(parts) end; if l then return found(l) end end
  if has("see") and not W.officer then return done(card("You see what officers see", "Attendance, flasks, parses, raid loot: the page about you is the same one they open.", {go("What officers see about me", "Only you and officers can open it", function() U.open(P.mine) end), go("What it saves and shares", "Everything, in plain words", function() U.open(P.about) end)})) end
  if has("bank") then return done(card("The guild bank is open for everybody", "What went in, what went out and why.", {go("Guild bank", "Every line, newest first", function() U.go("bank") end)})) end
  if has("parse") and #rest0 == 0 then return done(card("Your parses are on your own page", "Only you and officers see your low ones. The orange and pink ones of everybody are there too.", {go("Parses", "Yours, and the best ones of the guild", function() U.open(P.parses) end)})) end
  if has("pvp") and #rest0 == 0 then return done(card("There is a page for PvP", "Ranks, who wants company, duels.", {go("PvP", "Battle room", function() U.redGo("room") end)})) end
  if has("stat") and #rest0 == 0 then return done(card("Statistics", "Completely pointless.", {go("Statistics", "Nothing useful in here", function() U.open(function() return P.fun() end) end)})) end
  if has("link") and #rest0 == 0 then return done(card("All our links are on one page", "Discord, uncapped.win, CurseForge.", {go("Links", "Click one, then Ctrl+C", function() U.go("link") end)})) end
  if has("bug") then return done(card("Something looks wrong?", "Tell Melon what you clicked and what happened. A screenshot helps a lot.", {fact("Your version", C.newer() and C.newer() .. " is out, get it on CurseForge" or "the newest one anybody in the guild has", WHITE .. C.VERSION .. "|r"), go("Links", "CurseForge and Discord", function() U.go("link") end)})) end
  if not question then return end
  -- a person, an item, a boss: the normal search knows, just without the small words
  local r = table.concat(rest0, " "); local l = search(rest()) or r ~= "" and r ~= rest() and search(r); if l then return found(l) end; if #rest0 == 0 and not raw:find("?", 1, true) and #words < 4 then local parts = card("Ask me something", "Like this. Or type an item, a person or a boss.", examples(U)); parts.raw = true; return done(parts) end
  local parts = card("I don't know that one yet", "Somebody in the guild might.", {askRow(raw)}); parts[#parts + 1] = {t = "list", title = "What I do know", cols = COLS, rows = examples(U)}; parts.raw = true; return done(parts)
end
-- three examples under the empty search box, gone as soon as you type
local tips
function T.tips(win, box, on)
  if on and not tips then local L2 = T.look; tips = CreateFrame("Frame", nil, win); tips:SetFrameLevel(win:GetFrameLevel() + 30); tips:SetSize(288, 112); tips:SetPoint("TOPRIGHT", box, "BOTTOMRIGHT", 4, -4); tips:EnableMouse(true); tips.bg = L2.rounded(tips); tips.bg.set(0, 0, 288, 112, 10); tips.bg.color({0.157, 0.125, 0.227})
    local h = L2.text(tips, "Regular", 11); L2.put(h, tips, 14, 9, 260, 14); h:SetText(GRAY .. "Ask me like a person, for example:|r")
    for i = 1, 3 do local b = CreateFrame("Button", nil, tips); b:SetFrameLevel(tips:GetFrameLevel() + 1); L2.put(b, tips, 6, 2 + i * 26, 276, 25); b.bg = L2.rounded(b); b.bg.set(0, 0, 276, 25, 7); b.bg.color({0.235, 0.153, 0.4}); b.bg.show(false); b.t = L2.text(b, "Regular", 12.5); L2.put(b.t, b, 8, 5, 262, 15); b.t:SetText(WHITE .. EXAMPLES[i] .. "|r")
      b:SetScript("OnEnter", function() b.bg.show(true); b.bg.set(0, 0, 276, 25, 7) end); b:SetScript("OnLeave", function() b.bg.show(false) end); b:SetScript("OnClick", function() tips:Hide(); box:ClearFocus(); T.ui.ask(EXAMPLES[i]) end) end end
  if not tips then return end; if on then tips:Show() elseif tips:IsShown() then C_Timer.After(0.25, function() if not (box:HasFocus() and box:GetText() == "") then tips:Hide() end end) end
end
