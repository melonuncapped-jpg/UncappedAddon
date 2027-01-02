-- Uncapped Addon 0.84.0 (test version)
-- The guild addon of <Uncapped>. Works by itself, there is nothing to press.
-- * In a raid it writes down bosses, pulls, who was there, drops, and who the loot was handed to. Dungeons are saved the same way, but only on this PC: they are never shared or sent.
-- * Damage, healing and deaths per boss come from the game's own meter. Guild raids are shared with the guild (Nums.lua), dungeons stay on this PC.
-- * It shares your card (class, level, gear, enchants, professions, raid lockouts, dungeon and raid boss kills, the weekly dungeon quest and what came out of your weekly satchels) with guild members who have this addon.
-- * In a raid it looks between fights who has a flask, elixirs and food. Officers see everybody, others see themselves. It stays on this PC.
-- * Parses of our guild raids come from Warcraft Logs, pasted by a raider. You see your own, and the orange and pink ones of everybody.
-- * Practice run: a dungeon with a practice list from uncapped.win and only guild members in the group. It is recorded like a raid, and officers can open rolls.
-- * It shares which recipes you know and what they need (read when you open a profession window), so the guild can search who makes what. Crafting cooldowns stay on this PC.
-- * It never reads whispers or gold, never saves chat, and never clicks, trades or writes in chat for you. It rolls only when you press the Roll button.
-- Always on for every character in <Uncapped>, unless it is turned off in the Me tab. Outside <Uncapped> the addon is closed.
-- /uncapped = open the window. The new window is in Window.lua, recipes and the BiS list are in Book.lua. /uncapped old = the window from 0.15

local ADDON, VERSION, PREFIX, GUILD = "UncappedAddon", "0.84.0", "UNCAPPED3", "Uncapped"
local db, whoami
local _, T = ...; T = T or {}   -- shared with Book.lua and Window.lua: practice runs, rolls, kill counters, weekly quest. T.on() = we are in a practice run right now
local say = function(t) t = "|cffd7b8ff[Uncapped Addon]|r " .. t; local ok, f = pcall(function() return T.chatTab and T.chatTab() end); if ok and f then f:AddMessage(t) else print(t) end end

---------------------------------------------------------------- helpers
local isSecret = issecretvalue or function() return false end
-- Is a value readable? Ask about "secret" first: even comparing a secret value can throw an error.
local function look(v)
  if isSecret(v) then return "hidden" end
  if v == nil then return "empty" end
  if type(v) == "table" and issecrettable and issecrettable(v) then return "hidden" end
  return "ok"
end
local function clean(text)   -- error text, without file paths
  if isSecret(text) then return "secret error" end
  text = tostring(text):gsub("^.-:%d+: ", "")
  return text:sub(1, 90)
end
local function where()
  local inside, kind = IsInInstance()
  local place = "open world"
  if isSecret(kind) then place = "somewhere hidden" elseif inside then place = ({party = "dungeon", raid = "raid", pvp = "battleground"})[kind] or tostring(kind) end
  return place .. (InCombatLockdown() and ", in a fight" or "")
end
local function save(test, state, note, place)
  place = place or where()
  local p = db.places[place]; if not p then p = {}; db.places[place] = p end
  local t = p[test]; if not t then t = {}; p[test] = t end
  t[state] = (t[state] or 0) + 1
  if note ~= nil and not isSecret(note) then t.note = tostring(note):sub(1, 90) end
end
-- several values at once: hidden if any is hidden
local function all(...)
  local out = "empty"
  for i = 1, select("#", ...) do
    local s = look((select(i, ...)))
    if s == "hidden" then return "hidden" elseif s == "ok" then out = "ok" end
  end
  return out
end

local now = function() return GetServerTime and GetServerTime() or time() end
-- One spelling for every name: "First Surname". Forever hands the surname back as a second value, or joined with a space or a hyphen, sometimes with the realm behind it.
local function short(name, second)
  if isSecret(name) or isSecret(second) or type(name) ~= "string" or name == "" then return nil end
  local words = {}; for w in (name .. " " .. (type(second) == "string" and second or "")):gmatch("[^%s%-]+") do words[#words + 1] = w end
  if words[2] and GetRealmName and words[2] == (GetRealmName() or ""):gsub("[%s%-]", "") then return words[1] end
  return words[2] and words[1] .. " " .. words[2] or words[1]
end
---------------------------------------------------------------- when may it work?
-- true = in the guild, false = not, nil = the game hasn't told us yet
local function member()
  local inGuild = IsInGuild(); if isSecret(inGuild) then return nil end; if not inGuild then return false end
  local g = GetGuildInfo("player"); if isSecret(g) or not g then return nil end
  return g == GUILD
end
local function active() return whoami and db.on[whoami] and member() and true or false end

---------------------------------------------------------------- things an addon can ask for
-- each returns: state, note
local tests = {}
local function test(name, fn) tests[#tests + 1] = {name = name, fn = fn} end

test("Addon limits switched on right now", function()
  local on = {}
  if C_RestrictedActions and C_RestrictedActions.IsAddOnRestrictionActive then
    for i, n in ipairs({[1] = "combat", [2] = "boss", [3] = "key", [4] = "pvp", [5] = "map", [6] = "chat"}) do
      local ok, v = pcall(C_RestrictedActions.IsAddOnRestrictionActive, i - 1)
      if ok and not isSecret(v) and v then on[#on + 1] = n end
    end
  end
  if C_ChatInfo and C_ChatInfo.InChatMessagingLockdown then
    local v = C_ChatInfo.InChatMessagingLockdown(); if not isSecret(v) and v then on[#on + 1] = "chat lockdown" end
  end
  return "ok", #on > 0 and table.concat(on, ", ") or "none"
end)
test("Which instance I'm in", function()
  local name, _, difficulty, _, size, _, _, id = GetInstanceInfo()
  local s = all(name, difficulty, id); return s, s == "ok" and ("id " .. tostring(id) .. ", difficulty " .. tostring(difficulty) .. ", size " .. tostring(size)) or nil
end)
test("My name, class and level", function() return all(UnitName("player"), (select(2, UnitClass("player"))), UnitLevel("player")) end)
test("My gear", function()
  local n, hid = 0, 0
  for slot = 1, 19 do local s = look(GetInventoryItemLink("player", slot)); if s == "ok" then n = n + 1 elseif s == "hidden" then hid = hid + 1 end end
  return hid > 0 and "hidden" or n > 0 and "ok" or "empty", n .. " items"
end)
test("My enchants", function()
  local n = 0
  for slot = 1, 19 do local link = GetInventoryItemLink("player", slot); if isSecret(link) then return "hidden" end; if link and link:match("item:%d+:(%d+)") then n = n + 1 end end
  return "ok", n .. " enchanted"
end)
test("My item level", function() local a, b = GetAverageItemLevel(); local s = all(a, b); return s, s == "ok" and ("%.1f"):format(b) or nil end)
test("My durability", function()
  local low; for slot = 1, 19 do local cur, max = GetInventoryItemDurability(slot); if isSecret(cur) then return "hidden" end; if cur and max and max > 0 then low = math.min(low or 100, cur / max * 100) end end
  return low and "ok" or "empty", low and ("lowest " .. math.floor(low) .. "%") or nil
end)
test("My talents", function()
  local id = C_ClassTalents.GetActiveConfigID(); if look(id) ~= "ok" then return look(id) end
  local n = 0
  for _, tree in ipairs(C_Traits.GetConfigInfo(id).treeIDs) do
    for _, node in ipairs(C_Traits.GetTreeNodes(tree)) do
      local r = C_Traits.GetNodeInfo(id, node).ranksPurchased; if isSecret(r) then return "hidden" end; n = n + (r or 0)
    end
  end
  return "ok", n .. " points"
end)
test("My professions", function()
  local n, hid = 0, false
  for i = 1, select("#", GetProfessions()) do local idx = select(i, GetProfessions()); if idx then local name, _, rank = GetProfessionInfo(idx); if all(name, rank) == "hidden" then hid = true else n = n + 1 end end end
  return hid and "hidden" or n > 0 and "ok" or "empty", n .. " found"
end)
test("My buffs (flasks, food, elixirs)", function()
  local n, hid = 0, 0
  for i = 1, 40 do local a = C_UnitAuras.GetAuraDataByIndex("player", i, "HELPFUL"); if not isSecret(a) and a == nil then break end
    if look(a) == "hidden" or look(a.spellId) == "hidden" then hid = hid + 1 else n = n + 1 end end
  return hid > 0 and "hidden" or n > 0 and "ok" or "empty", n .. " readable, " .. hid .. " hidden"
end)
test("What's in my bags", function()
  local n, hid = 0, false
  for bag = 0, 4 do for slot = 1, C_Container.GetContainerNumSlots(bag) do local s = look(C_Container.GetContainerItemID(bag, slot)); if s == "ok" then n = n + 1 elseif s == "hidden" then hid = true end end end
  return hid and "hidden" or "ok", n .. " stacks"
end)
test("My raid lockouts", function()
  local n = GetNumSavedInstances(); if isSecret(n) then return "hidden" end
  if n == 0 then return "empty", "no lockouts to look at" end
  local name, id, reset = GetSavedInstanceInfo(1); return all(name, id, reset), n .. " saved"
end)
test("My reputations", function() local n = C_Reputation.GetNumFactions(); return look(n), look(n) == "ok" and n .. " lines" or nil end)
test("Quests I finished", function() local v = C_QuestLog.IsQuestFlaggedCompleted(788); return look(v) end)
test("Who is in my group", function()
  local n = GetNumGroupMembers(); if isSecret(n) then return "hidden" end
  if n < 2 then return "empty", "not in a group" end
  local unit = IsInRaid() and "raid1" or "party1"
  return all(UnitName(unit), (select(2, UnitClass(unit))), UnitGUID(unit)), n .. " people"
end)
test("Raid list (group, class, online)", function()
  if not IsInRaid() then return "empty", "not in a raid group" end
  local name, _, sub, level, _, class, _, online = GetRaidRosterInfo(1); return all(name, sub, level, class, online)
end)
test("Other people's buffs", function()
  if GetNumGroupMembers() < 2 then return "empty", "not in a group" end
  local unit, n, hid = IsInRaid() and "raid1" or "party1", 0, 0
  if IsInRaid() and UnitIsUnit("raid1", "player") then unit = "raid2" end
  for i = 1, 40 do local a = C_UnitAuras.GetAuraDataByIndex(unit, i, "HELPFUL"); if not isSecret(a) and a == nil then break end
    if look(a) == "hidden" or look(a.spellId) == "hidden" then hid = hid + 1 else n = n + 1 end end
  return hid > 0 and "hidden" or n > 0 and "ok" or "empty", n .. " readable, " .. hid .. " hidden"
end)
test("Guild list (rank, level, last online)", function()
  if not IsInGuild() then return "empty", "not in a guild" end
  local n = GetNumGuildMembers(); if isSecret(n) then return "hidden" end; if n == 0 then return "empty", "list not loaded yet" end
  local name, rank, _, level, _, _, _, _, online = GetGuildRosterInfo(1)
  return all(name, rank, level, online, (GetGuildRosterLastOnline(1))), n .. " members"
end)
-- Does the game's own guild list show everyone's professions? Only counts, no names or levels are kept.
test("Guild members' professions", function()
  if not IsInGuild() then return "empty", "not in a guild" end
  if not (C_Club and C_Club.GetGuildClubId) then return "empty", "this game doesn't have it" end
  local club = C_Club.GetGuildClubId(); if look(club) ~= "ok" then return look(club) end
  local ids = C_Club.GetClubMembers(club); if look(ids) ~= "ok" then return look(ids) end
  local n, hid = 0, 0
  for _, id in ipairs(ids) do
    local m = C_Club.GetMemberInfo(club, id)
    if isSecret(m) then hid = hid + 1 elseif m then local s = all(m.profession1ID, m.profession1Rank); if s == "ok" then n = n + 1 elseif s == "hidden" then hid = hid + 1 end end
  end
  return hid > 0 and "hidden" or n > 0 and "ok" or "empty", n .. " of " .. #ids .. " members"
end)
test("Loot roll history (who won)", function()
  local list = C_LootHistory.GetAllEncounterInfos(); if look(list) ~= "ok" then return look(list) end
  if #list == 0 then return "empty", "no rolls yet" end
  local drops = C_LootHistory.GetSortedDropsForEncounter(list[1].encounterID); if not drops or not drops[1] then return "empty" end
  local d = drops[1]; if look(d.winner) == "ok" then return all(d.itemHyperlink, d.winner.playerName), #drops .. " drops" end
  return all(d.itemHyperlink, d.winner), #drops .. " drops"
end)

-- extra checks for this test version: what else could we use?
test("Built-in damage meter", function()
  if not C_DamageMeter then return "empty", "this game doesn't have it" end
  local ok, v = pcall(C_DamageMeter.IsDamageMeterAvailable); if not ok then return "error", "no answer" end; return look(v), tostring(not isSecret(v) and v)
end)
test("Statistics page (boss kills)", function()
  if not GetStatisticsCategoryList then return "empty", "this game doesn't have it" end
  local n, hid = 0, 0
  for _, cat in ipairs(GetStatisticsCategoryList()) do for i = 1, GetCategoryNumAchievements(cat) do
    local id, name = GetAchievementInfo(cat, i); if id and not isSecret(name) and type(name) == "string" and name:lower():find("%f[%a]kills?%f[%A]") then local v = GetStatistic(id); if isSecret(v) then hid = hid + 1 elseif v and v ~= "--" and v ~= "0" then n = n + 1 end end
  end end
  local k = T.kills(); return hid > 0 and "hidden" or n > 0 and "ok" or "empty", n .. " counters, " .. #k .. " bosses" .. (k[1] and ", " .. k[1][2] .. " " .. k[1][3] or "")
end)
test("Weekly dungeon quest", function() local w = T.weekly(); return w and "ok" or "empty", w or "not in the quest log" end)
test("Loot method", function() local m = T.method(); return m == "hidden" and "hidden" or m == "unknown" and "error" or "ok", m .. (GiveMasterLoot and ", GiveMasterLoot is there" or ", no GiveMasterLoot") end)
test("Who in my group is in the guild", function()
  local n, g = GetNumGroupMembers(), 0; if isSecret(n) then return "hidden" end; if n < 2 then return "empty", "not in a group" end
  for i = 1, n do local v = UnitIsInMyGuild((IsInRaid() and "raid" or "party") .. i); if isSecret(v) then return "hidden" end; if v then g = g + 1 end end
  return "ok", g .. " guild members"
end)

---------------------------------------------------------------- someone else's gear (inspect)
local inspecting
local function tryInspect()
  if InCombatLockdown() or GetNumGroupMembers() < 2 then return end
  for i = 1, 4 do
    local unit = (IsInRaid() and "raid" or "party") .. i
    local ok, me = pcall(UnitIsUnit, unit, "player"); local ok2, can = pcall(CanInspect, unit)
    if ok and not isSecret(me) and not me and ok2 and not isSecret(can) and can then inspecting = unit; save("Asked to inspect a group member", "ok"); pcall(NotifyInspect, unit); return end
  end
  save("Asked to inspect a group member", "empty", "nobody close enough")
end

---------------------------------------------------------------- recording raids and dungeons
-- db.raids = { {raid, lockout, size, start, bosses = { {e, name, ok, t, len, here = { {n, c, r} }, loot = { {i, w, r} } } }, loot = {}, trail = {} } }. Newest last, 20 kept.
-- db.dungeons = the same without names of other people, 40 kept, older ones as one short line in db.hist. trail = who handed an item to whom, or disenchanted it.
local refresh = function() end
local GRAY, WHITE, GOOD, WARN, ACCENT, GOLD = "|cff9c95b3", "|cffece8f5", "|cff9be7a8", "|cffff9a8a", "|cffd7b8ff", "|cfff0c75e"
local rec, pull = nil, nil      -- the raid we are in, and the pull we are on
local dungeon = false
-- everybody in the group but you, also in a raid group (Upper Blackrock Spire has 10 people)
function T.others() local o, n = {}, GetNumGroupMembers(); if isSecret(n) then return o end; if IsInRaid() then for i = 1, n do local ok, me = pcall(UnitIsUnit, "raid" .. i, "player"); if not (ok and not isSecret(me) and me) then o[#o + 1] = "raid" .. i end end else for i = 1, n - 1 do o[i] = "party" .. i end end; return o end
-- where a message for this run goes. A dungeon that is not a practice run is never shared
function T.runChannel() if not rec or (dungeon and not T.on()) then return end; return IsInRaid() and "RAID" or dungeon and "PARTY" or nil end
-- is this person in the guild? The game doesn't always know it for somebody far away, the guild list does
function T.inGuild(u) local g = UnitIsInMyGuild(u); if not isSecret(g) and g then return true end; local n = short(UnitName(u)); return n ~= nil and T.rankOf ~= nil and T.rankOf(n) ~= nil end
function T.on()
  if not rec or not dungeon or not T.list then return false end
  local l = T.list(); if not l then return false end
  local n = GetNumGroupMembers(); if isSecret(n) or n < 2 or n > 10 then return false end
  for _, u in ipairs(T.others()) do if not T.inGuild(u) then return false end end     -- somebody from outside: record it like any other dungeon
  if not rec.practice then rec.practice = l.id; rec.v = VERSION; rec.who = whoami; say("practice run. This dungeon is recorded like a raid: drops, rolls, trades and who was there. Everybody in the group is in the guild.")
    local m = T.method(); if T.officer(whoami) and (m == "group" or m == "needbeforegreed" or m == "freeforall" or m == "roundrobin") then say(WARN .. "Loot is not on Master Looter yet. Set it before the first pull, a boss keeps the loot rule from its fight.|r") end end
  return true
end
local function private() return dungeon and not T.on() end
local function lockoutOf(name, difficulty)
  for i = 1, GetNumSavedInstances() or 0 do
    local n, id, _, diff, locked, extended, _, isRaid = GetSavedInstanceInfo(i)
    if all(n, id, diff) == "ok" and n == name and diff == difficulty and isRaid and (locked or extended) and id and id ~= 0 then return id end
  end
end
-- the game only gives a raid its lockout ID after the first kill, and a second night has the same ID: put both nights in one record
local function learnLockout()
  if not rec or dungeon or rec.lockout then return end
  local ok, id = pcall(lockoutOf, rec.raid, rec.diff); if not ok or not id then return end
  for i = #db.raids, 1, -1 do
    local old = db.raids[i]
    if old ~= rec and old.lockout == id and old.raid == rec.raid then
      for _, b in ipairs(rec.bosses) do old.bosses[#old.bosses + 1] = b end; for _, l in ipairs(rec.loot) do old.loot[#old.loot + 1] = l end
      for _, k in ipairs({"small", "typed", "window"}) do for _, x in ipairs(rec[k] or {}) do old[k] = old[k] or {}; table.insert(old[k], x) end end; old.trail = old.trail or {}; for _, l in ipairs(rec.trail or {}) do old.trail[#old.trail + 1] = l end; old.lists = old.lists or {}; for _, l in ipairs(rec.lists or {}) do old.lists[#old.lists + 1] = l end
      for k = #db.raids, 1, -1 do if db.raids[k] == rec then table.remove(db.raids, k) end end
      rec = old; return
    end
  end
  rec.lockout = id
end
local afterRaid
-- the short version of a run, kept for good when the full one makes room for a new one
function T.keepShort(r, raid)
  if #r.bosses == 0 then return end; local s = {raid = r.raid, start = r.start, size = r.size, down = 0, wipes = 0, drops = #r.loot, deaths = r.deaths, me = r.me, isRaid = raid or nil}; local seen = {}
  for _, b in ipairs(r.bosses) do s.drops = s.drops + #b.loot; if not b.ok then s.wipes = s.wipes + 1 elseif not seen[b.e] then seen[b.e] = true; s.down = s.down + 1 end end
  s.len = r.bosses[#r.bosses].t - r.start; db.hist[#db.hist + 1] = s; while #db.hist > 2000 do table.remove(db.hist, 1) end
end
-- leaving: throw away empty records, and raids that were not with the guild
local function leave()
  if rec and not dungeon and (#rec.bosses == 0 or (rec.guild or 0) < 5) then for k = #db.raids, 1, -1 do if db.raids[k] == rec then table.remove(db.raids, k) end end end
  if rec and dungeon and #rec.bosses == 0 then for k = #db.dungeons, 1, -1 do if db.dungeons[k] == rec then table.remove(db.dungeons, k) end end end
  if rec then rec.stop = now() end
  local done = rec and not dungeon and rec.lockout; rec, pull = nil, nil; if done and afterRaid then afterRaid() end
end
local function enterRaid()
  local inside, kind = IsInInstance(); if isSecret(kind) or isSecret(inside) then return end
  if not inside or (kind ~= "raid" and kind ~= "party") or not active() then leave(); return end
  local name, _, diff, _, size = GetInstanceInfo(); if all(name, diff, size) ~= "ok" then return end
  if rec and rec.raid == name and rec.diff == diff then return end
  leave(); dungeon = kind == "party" or name:lower():find("blackrock spire", 1, true) ~= nil
  if dungeon then
    local last = db.dungeons[#db.dungeons]; if last and last.raid == name and now() - last.last < 1800 then rec = last else rec = {raid = name, diff = diff, size = size, start = now(), bosses = {}, loot = {}, trail = {}, me = whoami}; db.dungeons[#db.dungeons + 1] = rec; C_Timer.After(4, function() pcall(T.visit, name) end); say("is recording " .. name .. (T.on() and "." or " for you. Dungeons stay on your PC.")); while #db.dungeons > 40 do T.keepShort(table.remove(db.dungeons, 1)) end end
    rec.last = now(); return
  end
  local last = db.raids[#db.raids]   -- after a /reload before the first kill
  if last and last.raid == name and last.diff == diff and not last.lockout and now() - last.start < 6 * 3600 then rec = last end
  if not rec then rec = {raid = name, diff = diff, size = size, start = now(), bosses = {}, loot = {}, trail = {}, me = whoami}; db.raids[#db.raids + 1] = rec; C_Timer.After(4, function() pcall(T.visit, name) end); say("is recording " .. name .. "."); while #db.raids > 20 do T.keepShort(table.remove(db.raids, 1), true) end end
  learnLockout(); if RequestRaidInfo then pcall(RequestRaidInfo) end
end
local function whoIsHere(boss, tries)
  boss.x = private() or nil
  local here, hid, guild = {}, false, 0
  if dungeon then
    local all = T.others(); table.insert(all, 1, "player"); for _, u in ipairs(all) do local n, c, role = short(UnitName(u)), select(2, UnitClass(u)), UnitGroupRolesAssigned and UnitGroupRolesAssigned(u); if n then here[#here + 1] = {n = n, c = not isSecret(c) and c or nil, r = not isSecret(role) and role or nil} end end
    boss.here = here; return
  end
  for i = 1, GetNumGroupMembers() do
    local n, _, _, _, _, class, _, _, _, _, _, role = GetRaidRosterInfo(i)
    local g = UnitIsInMyGuild("raid" .. i); if not isSecret(g) and g then guild = guild + 1 end
    if isSecret(n) then hid = true elseif n then here[#here + 1] = {n = short(n), c = not isSecret(class) and class or nil, r = not isSecret(role) and role or nil} end
  end
  boss.here = here; if rec then rec.guild = math.max(rec.guild or 0, guild) end; if (hid or #here == 0) and tries < 5 then C_Timer.After(3, function() pcall(whoIsHere, boss, tries + 1) end) end
end
-- The same item can be reported by the roll window, the boss loot event and the chat line. Per item and person: keep the highest count of any one source.
local counts = setmetatable({}, {__mode = "k"})
-- Need, Greed ... of a Blizzard roll
-- What comes out of a disenchanted item. It is kept in your file as a clue, but never shown as something a person has:
-- crystals can come from anywhere (other runs, the auction house, own old gear)
local MATS = {[20725] = true, [14344] = true, [14343] = true, [274030] = true, [16204] = true, [16203] = true, [16202] = true}
function T.isMat(link) return MATS[tonumber(tostring(link):match("item:(%d+)")) or 0] or tostring(link):find("%[Nexus Crystal%]") ~= nil or tostring(link):find("%[Malleable Essence of Nature%]") ~= nil end
local function dropsIn(list) local n = 0; for _, l in ipairs(list) do if not T.isMat(l.i) then n = n + 1 end end; return n end
T.dropsIn = dropsIn
local KIND = {NeedMainSpec = "Need", NeedOffSpec = "Need", Transmog = "Greed", Greed = "Greed", Disenchant = "DE"}
function T.kind(v) if isSecret(v) or not v then return end; for k, x in pairs(Enum and Enum.EncounterLootDropRollState or {}) do if x == v then return KIND[k] end end end
local function addLoot(place, source, link, who, roll, kind)
  if isSecret(link) then rec.hidden = (rec.hidden or 0) + 1; return end
  local id = type(link) == "string" and link:match("item:(%d+)"); if not id then return end
  local ok, quality = pcall(C_Item and C_Item.GetItemQualityByID or function() end, tonumber(id))
  if ok and source == "chat" and not dungeon and not isSecret(quality) and (quality == 2 or quality == 3) then rec.small = rec.small or {}; if #rec.small < 500 then rec.small[#rec.small + 1] = {i = link, w = short(who), q = quality, t = now()} end end      -- raids: greens and blues, in your file only
  if ok and not isSecret(quality) and quality and quality < (T.on() and 2 or (source == "chat" and not dungeon) and 4 or 3) then return end
  who = short(who);
  local c = counts[place]; if not c then c = {}; counts[place] = c end
  local key = id .. "|" .. (who or "?"); local k = c[key]; if not k then k = {rows = 0}; c[key] = k end
  k[source] = (k[source] or 0) + 1
  if k[source] > k.rows then k.rows = k.rows + 1; place.loot[#place.loot + 1] = {i = link, w = who, r = roll, k = kind}
  elseif roll then for _, l in ipairs(place.loot) do if l.i:match("item:(%d+)") == id and l.w == who and not l.r then l.r = roll; l.k = kind; break end end end
end
local function lastKill(boss) for i = #rec.bosses, 1, -1 do local b = rec.bosses[i]; if b.ok and (not boss or b.e == boss) then return b end end end
-- Damage, healing, interrupts, dispels and deaths of one boss fight, read once after the fight from the game's own meter. Everybody in a raid, only yourself in a dungeon.
local KINDS = {d = "DamageDone", h = "HealingDone", i = "Interrupts", x = "Dispels", k = "Deaths"}
-- Which fight in the game's meter is ours: the ones that changed while the pull was running. Only by length (before Dec 29) it could take an older fight, or none at all
do local fight = {ids = {}, last = nil}
function T.newestFight() local dm = C_DamageMeter; if not dm or not dm.GetAvailableCombatSessions then return end; local ok, l = pcall(dm.GetAvailableCombatSessions); if not ok or look(l) ~= "ok" then return end; local top = 0; for _, x in ipairs(l) do if look(x.sessionID) == "ok" and x.sessionID > top then top = x.sessionID end end; return top end
function T.fightStart() fight = {ids = {}, last = T.newestFight()} end
local seenMeter = CreateFrame("Frame"); pcall(seenMeter.RegisterEvent, seenMeter, "DAMAGE_METER_COMBAT_SESSION_UPDATED"); seenMeter:SetScript("OnEvent", function(_, _, _, id) if T.pulling and T.pulling() and not isSecret(id) and type(id) == "number" then fight.ids[id] = true end end)
-- with 5 people or more, two fights never have the same numbers, so the same numbers mean an old fight. Alone it happens: it is the health of the boss
local function sign(dm) local a, n = 0, 0; for _, x in pairs(dm) do a = a + (x.d or 0) * 3 + (x.h or 0); n = n + 1 end; return a > 0 and n >= 5 and a .. ":" .. n or nil end
function T.meterSigns(skip) local o = {}; for _, l in ipairs({db.raids or {}, db.dungeons or {}}) do for _, r in ipairs(l) do for _, b in ipairs(r.bosses or {}) do if b.dm and b ~= skip then local k = sign(b.dm); if k then o[k] = true end end end end end; if rec then for _, b in ipairs(rec.bosses) do if b.dm and b ~= skip then local k = sign(b.dm); if k then o[k] = true end end end end; return o end
function T.fightNow() return fight end
function T.cleanMeters()                     -- once: a later fight with exactly the numbers of an earlier one had the wrong ones
  if db.metersClean then return end; db.metersClean = now(); local all, have = {}, {}; for _, l in ipairs({db.raids or {}, db.dungeons or {}}) do for _, r in ipairs(l) do for _, b in ipairs(r.bosses or {}) do if b.dm then all[#all + 1] = b end end end end
  table.sort(all, function(a, b) return (a.t or 0) < (b.t or 0) end); local n = 0; for _, b in ipairs(all) do local k = sign(b.dm); if k and have[k] then b.dm, b.nm, n = nil, "wrong", n + 1 elseif k then have[k] = true end end; return n
end
T.meterSign = sign end
local function meter(boss, tries, mine)
  local dm, types = C_DamageMeter, Enum and Enum.DamageMeterType; if not dm or not types or not dm.GetAvailableCombatSessions or not dm.GetCombatSessionFromID then boss.nm = "off"; return end
  local again = function(why) boss.nm = why; if tries < 70 then C_Timer.After(tries < 6 and 5 or 10, function() pcall(meter, boss, tries + 1, mine) end) else save("Numbers of a pull", "empty", tostring(boss.name) .. ": " .. why) end end      -- up to 11 minutes: after a wipe the rest may still be fighting, and then the numbers are hidden
  if InCombatLockdown() then return again("hidden") end
  local list = dm.GetAvailableCombatSessions(); if look(list) ~= "ok" or #list == 0 then return again("none") end
  local id, gap; for _, x in ipairs(list) do if look(x.sessionID) == "ok" and (mine.ids[x.sessionID] or mine.last and x.sessionID > mine.last and not (mine.stop and x.sessionID > mine.stop)) then
    if isSecret(x.durationSeconds) then return again("hidden") end; local g = math.abs((x.durationSeconds or 0) - boss.len); if not gap or g < gap then id, gap = x.sessionID, g end end end
  if not id then return again("none") end
  local out = {}
  for key, kind in pairs(KINDS) do
    local s = types[kind] and dm.GetCombatSessionFromID(id, types[kind]); if isSecret(s) or s and isSecret(s.combatSources) then return again("hidden") end; local src = s and s.combatSources
    if src then for _, x in ipairs(src) do
      if isSecret(x.totalAmount) or isSecret(x.name) then return again("hidden") end
      local me = not isSecret(x.isLocalPlayer) and x.isLocalPlayer; local n = me and whoami or T.member(x.name) or short(x.name)
      if n and type(x.totalAmount) == "number" and x.totalAmount > 0 then local o = out[n]; if not o then o = {}; out[n] = o end; o[key] = (o[key] or 0) + math.floor(x.totalAmount) end
    end end
  end
  if not next(out) then return again("none") end; local k = T.meterSign(out); if k and T.meterSigns(boss)[k] then return again("old") end
  boss.dm, boss.nm = out, nil; save("Numbers of a pull", "ok", tostring(boss.name)); refresh()
end
-- "Name receives loot: [item]." in the language of the game. "Name has selected Need" and "Name won" also hold an item link, so they must not count.
local lines
local function chatLoot(text)
  if not lines then
    lines = {}
    for _, g in ipairs({"LOOT_ITEM_MULTIPLE", "LOOT_ITEM", "LOOT_ITEM_SELF_MULTIPLE", "LOOT_ITEM_SELF"}) do
      local t = _G[g]; if type(t) == "string" then t = t:gsub("[%^%$%(%)%.%[%]%*%+%-%?]", "%%%0"):gsub("%%s", "(.-)"):gsub("%%d", "%%d+"); lines[#lines + 1] = {"^" .. t .. "$", g:find("SELF") ~= nil} end
    end
  end
  for _, l in ipairs(lines) do
    local a, b = text:match(l[1]); if a then if l[2] then return a, whoami end; return b, a end
  end
end
T.chatLoot = chatLoot
local drops = {}
local usedList
local record = {}
function T.pulling() return pull ~= nil end
function record.PLAYER_DEAD() rec.deaths = (rec.deaths or 0) + 1 end
function record.ENCOUNTER_START(id, name) if all(id, name) == "ok" then pull = {e = id, at = now()}; T.fightStart() end; T.pullStart() end
function record.ENCOUNTER_END(id, name, _, size, success)
  if not private() and usedList then local l = usedList(); if l then rec.lists = rec.lists or {}; local have; for _, x in ipairs(rec.lists) do if x.made == l.made and x.sum == tonumber(l.sum) then have = true end end; if not have then rec.lists[#rec.lists + 1] = {id = l.id, made = l.made, sum = tonumber(l.sum), by = l.by} end end end
  if all(id, name, success) ~= "ok" then rec.hidden = (rec.hidden or 0) + 1; return end
  local b = {e = id, name = name, ok = success == 1, t = now(), len = pull and pull.e == id and now() - pull.at or 0, here = {}, loot = {}}; pull = nil; if dungeon then rec.last = now(); if T.on() then b.m = T.method(); C_Timer.After(10, T.snap) end else b.m = T.method(); rec.who, rec.v = whoami, VERSION; C_Timer.After(10, T.snap) end
  if not isSecret(size) and size and size > 0 then rec.size = size end
  rec.bosses[#rec.bosses + 1] = b; T.pullEnd(b); if not dungeon and not private() then local k = 0; for _, x in ipairs(rec.bosses) do if x.e == id then k = k + 1 end end; pcall(T.usePull, b, k) end; if b.ok and not dungeon and not private() then pcall(T.heaven, name, "") end
  local mine = T.fightNow(); mine.stop = T.newestFight(); C_Timer.After(4, function() pcall(meter, b, 0, mine) end)
  if not dungeon then local run = rec; C_Timer.After(b.ok and T.killDelay() or math.random(3, 12), function() pcall(T.tellProgress, run, b, 0) end); C_Timer.After(math.random(15, 45), function() pcall(T.askAway) end) end
  if b.ok and not dungeon then local run = rec; C_Timer.After(math.random(35, 60), function() pcall(T.tellNews, run, b, 0) end); C_Timer.After(120, function() if rec == run then pcall(T.offerOne, run) end end) end
  if b.ok then drops = {}; whoIsHere(b, 0); if RequestRaidInfo then C_Timer.After(3, function() pcall(RequestRaidInfo) end) end; C_Timer.After(20, function() pcall(learnLockout) end) end
end
function record.LOOT_HISTORY_UPDATE_DROP(boss, key)
  if all(boss, key) ~= "ok" or drops[boss .. ":" .. key] then return end
  local d = C_LootHistory.GetSortedInfoForDrop(boss, key); if look(d) ~= "ok" or look(d.winner) ~= "ok" then return end
  local b = lastKill(boss); if not b then return end
  drops[boss .. ":" .. key] = true
  local roll, all, kind = d.winner.roll, {}, nil
  if not isSecret(d.rollInfos) and type(d.rollInfos) == "table" then for _, x in ipairs(d.rollInfos) do local n = short(x.playerName); if n and not isSecret(x.roll) and x.roll then all[#all + 1] = n .. " " .. x.roll; if n == short(d.winner.playerName) then kind = T.kind(x.state) end end end end
  if #all > 0 and not isSecret(d.itemHyperlink) then b.rolls = b.rolls or {}; b.rolls[#b.rolls + 1] = {i = d.itemHyperlink, r = table.concat(all, ", ")} end
  addLoot(b, "roll", d.itemHyperlink, d.winner.playerName, not isSecret(roll) and type(roll) == "number" and roll or nil, kind)
end
function record.ENCOUNTER_LOOT_RECEIVED(boss, _, link, _, who)
  local b = not isSecret(boss) and lastKill(boss); if b then addLoot(b, "boss", link, who) end
end
function record.CHAT_MSG_LOOT(text)
  if isSecret(text) then rec.hidden = (rec.hidden or 0) + 1; return end
  local link, who = chatLoot(text); if not link then return end; if who then T.handedOut(tonumber(link:match("item:(%d+)")), who) end
  local b = lastKill(); addLoot(b and now() - b.t < 900 and b or rec, "chat", link, who)
end
---------------------------------------------------------------- the loot trail: who handed what to whom
local send                                   -- filled in below
-- giver and receiver both report a trade. g = the giver's addon said so, r = the receiver's
local function addTrail(id, name, from, to, side)
  if not rec then return end; rec.trail = rec.trail or {}
  if side ~= "de" then for i = #rec.trail, 1, -1 do local x = rec.trail[i]; if x.i == id and x.f == from and x.w == to and not x[side] and now() - x.t < 120 then x[side] = true; refresh(); return end end end
  local x = {t = now(), i = id, n = name, f = from, w = to}; x[side] = true; rec.trail[#rec.trail + 1] = x; while #rec.trail > 200 do table.remove(rec.trail, 1) end; refresh()
end
local function tell(kind, id, name, other)
  local to = T.runChannel(); if not to then return end
  local text, tries = kind .. ";" .. id .. ";" .. (other or "") .. ";" .. name:sub(1, 60), 0
  local function go() tries = tries + 1; if send(to, text) ~= "ok" and tries < 6 then C_Timer.After(20, go) end end
  go()
end
local function good(link) if isSecret(link) or type(link) ~= "string" then return end; local id, name = link:match("item:(%d+).-%[(.-)%]"); if not id then return end
  local ok, q = pcall(C_Item.GetItemQualityByID, tonumber(id)); if ok and q and not isSecret(q) and q < (T.on() and 2 or 3) then return end; return tonumber(id), name end
T.good = good
-- your own old gear is your business: only an item that dropped in this raid counts
local function droppedHere(id)
  local function has(list) for _, l in ipairs(list) do if tonumber((l.i:match("item:(%d+)"))) == id then return true end end end
  if not rec then return false end; if has(rec.loot) or has(rec.small or {}) then return true end; for _, b in ipairs(rec.bosses) do if has(b.loot) then return true end end; return false
end
local trade
local function onTrade(event, a, b)
  if event == "TRADE_SHOW" then local g = UnitIsInMyGuild("NPC"); trade = {guild = not isSecret(g) and g, who = short(UnitName("NPC")), mine = {}, theirs = {}}
  elseif event == "TRADE_ACCEPT_UPDATE" and trade then
    trade.mine, trade.theirs = {}, {}
    for i = 1, 6 do local id, n = good(GetTradePlayerItemLink(i)); if id then trade.mine[#trade.mine + 1] = {id, n} end; id, n = good(GetTradeTargetItemLink(i)); if id then trade.theirs[#trade.theirs + 1] = {id, n} end end
  elseif event == "UI_INFO_MESSAGE" and trade and not isSecret(b) and b == ERR_TRADE_COMPLETE then
    local t = trade; trade = nil; if not t.who or not rec or (dungeon and not t.guild) then return end
    for _, x in ipairs(t.mine) do if droppedHere(x[1]) then addTrail(x[1], x[2], whoami, t.who, "g"); tell("G", x[1], x[2], t.who) end end
    for _, x in ipairs(t.theirs) do if droppedHere(x[1]) then addTrail(x[1], x[2], t.who, whoami, "r"); tell("R", x[1], x[2], t.who) end end
  end
end
-- own disenchants: which good item left the bags right after the cast
local DE, bags = 13262, nil
local function goodBags() local o = {}; for bag = 0, 4 do for slot = 1, C_Container.GetContainerNumSlots(bag) do local id, n = good(C_Container.GetContainerItemLink(bag, slot)); if id then local x = o[id] or {0, n}; x[1] = x[1] + 1; o[id] = x end end end; return o end
local function onCast(event, unit, _, spell)
  if not rec or private() or isSecret(spell) or spell ~= DE or unit ~= "player" then return end
  if event == "UNIT_SPELLCAST_START" then bags = goodBags(); T.matsWas = T.matCount and T.matCount()
  elseif bags then local was, mats = bags, T.matsWas; bags = nil; C_Timer.After(3, function() local is = goodBags(); for id, x in pairs(was) do if x[1] > (is[id] and is[id][1] or 0) and droppedHere(id) then addTrail(id, x[2], whoami, nil, "de"); tell("D", id, x[2]); if mats and T.deDone then pcall(T.deDone, id, mats) end; break end end end) end
end

---------------------------------------------------------------- sharing with the guild
-- H = hello (version) · C = a piece of a card · G / R / D = gave, received, disenchanted. Only over the guild's and the raid's hidden addon channel.
-- The game takes about one message a second per addon, with a small reserve. Everything the addon sends shares this budget, so nothing gets lost.
local tokens, tokensAt = 8, 0
function T.room() local t = GetTime(); tokens = math.min(8, tokens + (t - tokensAt) * 0.9); tokensAt = t; return tokens >= 1 end
function send(channel, text, to)
  if not active() then return "off" end
  if channel == "GUILD" and #text > 150 and not T.room() then return "busy" end      -- long pieces wait their turn, short messages may go first
  local ok, result = pcall(C_ChatInfo.SendAddonMessage, PREFIX, text, channel, to)
  if not ok then return "blocked", clean(result) end
  if isSecret(result) then return "hidden" end
  if result == nil or result == true or result == 0 then T.room(); tokens = tokens - 1; return "ok" end
  local word; if type(result) == "number" and Enum and Enum.SendAddonMessageResult then for k, v in pairs(Enum.SendAddonMessageResult) do if v == result then word = k end end end
  if word and word:find("Throttle") or result == 3 or result == 8 then tokens = math.min(tokens, -2); return "busy", word end
  return "blocked", word or tostring(result)
end
-- boss kills from your own Statistics page. Only dungeon and raid bosses
local kills, killsAt = {}, -999
function T.kills()
  if GetTime() - killsAt < 300 or not GetStatisticsCategoryList then return kills end; killsAt = GetTime(); local o = {}
  for _, cat in ipairs(GetStatisticsCategoryList()) do for i = 1, GetCategoryNumAchievements(cat) or 0 do
    local id, name = GetAchievementInfo(cat, i)
    if id and not isSecret(name) and type(name) == "string" then local low = name:lower()
      if low:find("%f[%a]kills?%f[%A]") and not (low:find("honorable") or low:find("player") or low:find("arena") or low:find("battleg") or low:find("total") or low:find("creature") or low:find("duel")) then
        local v = GetStatistic(id); local n = not isSecret(v) and tonumber((tostring(v or ""):gsub("%D", ""))); if n and n > 0 then o[#o + 1] = {id, name, n} end end end
  end end
  table.sort(o, function(a, b) if a[3] ~= b[3] then return a[3] > b[3] end; return a[1] < b[1] end); kills = o; return o
end
-- the weekly dungeon quest ("In Demand: ..."). Only this one quest is looked at. "2/3", "done", or nothing when it isn't picked up
function T.reset() local s = C_DateAndTime and C_DateAndTime.GetSecondsUntilWeeklyReset and C_DateAndTime.GetSecondsUntilWeeklyReset(); if s and not isSecret(s) then return math.floor((now() + s) / 600 + 0.5) * 600 end end
function T.weekly()
  if (db.week[whoami] or 0) > now() then return "done" end
  for i = 1, C_QuestLog.GetNumQuestLogEntries() or 0 do
    local q = C_QuestLog.GetInfo(i); local title = q and q.title
    if title and not isSecret(title) and not q.isHeader and title:find("^In Demand") then
      db.weekids[q.questID] = title; local have, all3 = 0, 0; for _, x in ipairs(C_QuestLog.GetQuestObjectives(q.questID) or {}) do all3 = all3 + 1; if x.finished then have = have + 1 end end
      return have .. "/" .. all3
    end
  end
  for id in pairs(db.weekids) do local v = C_QuestLog.IsQuestFlaggedCompleted(id); if not isSecret(v) and v then return "done" end end
end
function T.turnedIn(id) if not isSecret(id) and db.weekids[id] then db.week[whoami] = T.reset() or now() + 86400 end end
local function weekText(c) if not c or not c.w or (c.wu and tonumber(c.wu) and tonumber(c.wu) <= now()) then return end; return c.w end
local ENCHANT = {1, 2, 5, 7, 8, 9, 10, 15, 16, 17}      -- slots that can have an enchant in Forever. Head and legs = Arcanums, neck and off hand are new. Shoulders have none yet
-- which of them have no enchant, from the gear on somebody's card
function T.bare(c) local NAME, on, o = {[1] = "Head", [2] = "Neck", [7] = "Legs", [17] = "Off hand", [5] = "Chest", [8] = "Boots", [9] = "Bracers", [10] = "Gloves", [15] = "Cloak", [16] = "Weapon"}, {}, {}; for s, _, e in (c and c.ge or ""):gmatch("(%d+):(%d+):?(%d*)") do on[tonumber(s)] = e == "" and "" or e end; for _, s in ipairs(ENCHANT) do if on[s] and (on[s] == "" or on[s] == "0") then o[#o + 1] = NAME[s] end end; return o end
-- how many are missing, counted here: a card from an older version doesn't know every slot
function T.bareN(c) if not c then return nil end; if (tonumber(c.l) or 60) < 60 or not c.ge then return tonumber(c.me) end; return #T.bare(c) end
-- AUTO = true: everybody hears about a new version as soon as somebody has it.
-- false: it stays quiet until an officer sends it out in the settings. Until then the card says the last version that went out (v), and the real one in tv.
local AUTO = true
local BASE = "0.17.0"                         -- the last version everybody was told about before this existed
function T.verNum(v) local a, b, c = tostring(v):match("(%d+)%.(%d+)%.(%d+)"); return a and a * 10000 + b * 100 + c or 0 end
function T.pushed() if AUTO then return VERSION end; local p = BASE; if db.pushed and T.verNum(db.pushed) > T.verNum(p) then p = db.pushed end; return T.verNum(p) < T.verNum(VERSION) and p or VERSION end
function T.quiet() return T.pushed() ~= VERSION end
local function myCard()
  local card = {"v=" .. T.pushed(), T.quiet() and "tv=" .. VERSION or nil}
  local function add(key, fn) local ok, v = pcall(fn); if ok and not isSecret(v) and v ~= nil then card[#card + 1] = key .. "=" .. tostring(v) end end
  add("c", function() return (select(2, UnitClass("player"))) end)
  add("l", function() return UnitLevel("player") end)
  add("il", function() return ("%.1f"):format((select(2, GetAverageItemLevel()))) end)
  add("j", function() local o = {}; for i = 1, 2 do local x = select(i, GetProfessions()); if x then local n, _, r = GetProfessionInfo(x); o[#o + 1] = n .. ":" .. r end end; return #o > 0 and table.concat(o, ",") or nil end)
  add("sp", function() local s = T.myTalents and T.myTalents(); return s and s:gsub("[;=]", "") or nil end); add("tp", function() return T.myTalents and select(2, T.myTalents()) or nil end)
  add("me", function() local n = 0; for _, s in ipairs(ENCHANT) do local link = GetInventoryItemLink("player", s); if link and not link:match("item:%d+:%d") then n = n + 1 end end; return n end)
  add("du", function() local low = 100; for s = 1, 18 do local cur, max = GetInventoryItemDurability(s); if cur and max and max > 0 then low = math.min(low, cur / max * 100) end end; return math.floor(low / 10) * 10 end)
  add("lo", function() local o = {}; for i = 1, GetNumSavedInstances() do local n, id, reset, _, locked, _, _, isRaid, _, _, bosses, done = GetSavedInstanceInfo(i); if isRaid and locked and reset > 0 then o[#o + 1] = n:gsub("[;,=]", "") .. ":" .. (done or 0) .. "/" .. (bosses or 0) end end; return #o > 0 and table.concat(o, ",") or nil end)
  add("ge", function() local o = {}; for slot = 1, 18 do local link = GetInventoryItemLink("player", slot); if link then local id, ench = link:match("item:(%d+):(%d*)"); if id then o[#o + 1] = slot .. ":" .. id .. (ench ~= "" and ":" .. ench or "") end end end; return #o > 0 and table.concat(o, ",") or nil end)
  add("ib", function() local il = select(2, GetAverageItemLevel()); if isSecret(il) or not il then return end; db.best[whoami] = math.max(db.best[whoami] or 0, math.floor(il * 10 + 0.5) / 10); return db.best[whoami] end)
  add("pr", function() return T.pvpCard and T.pvpCard() end)
  add("pt", function() return T.pvpSince and T.pvpSince() end); add("lt", function() return T.sixtySince and T.sixtySince() end)
  add("ke", function() return T.attCard and T.attCard() end)
  add("sk", function() return T.lockCard and T.lockCard() end)
  add("mn", function() return db.alt and db.alt[whoami] end)
  add("w", T.weekly); add("wu", T.reset); for _, k in ipairs({"wq", "wt", "wh"}) do add(k, function() return T.wkCard(k) end) end; for _, k in ipairs({"wf", "wg"}) do add(k, function() return T.wkDone(k) end) end; for _, k in ipairs({"bc", "bh", "bw", "bb"}) do add(k, function() return T.boxCard(k) end) end
  add("k", function() local o, size = {}, 0; for _, x in ipairs(T.kills()) do local t = x[1] .. ":" .. x[3]; size = size + #t + 1; if size > 800 then break end; o[#o + 1] = t end; return #o > 0 and table.concat(o, ",") or nil end)
  return table.concat(card, ";")
end
local function unpackCard(text) local o = {}; for k, v in text:gmatch("(%l+)=([^;]*)") do o[k] = v end; return o end
local sending, sentAt, sentText, planned = false, 0, "", false
local function shareCard()
  if sending or not active() then return end
  local text = myCard(); local parts, id, i = {}, math.random(1000, 9999), 0; for k = 1, #text, 220 do parts[#parts + 1] = text:sub(k, k + 219) end
  sending = true
  local function step()
    i = i + 1; local state, note = send("GUILD", ("C;%d;%d;%d;%s"):format(id, i, #parts, parts[i]))
    if state == "busy" then i = i - 1; C_Timer.After(3, step); return end
    if state ~= "ok" then sending = false; save("Share my card", state, note); C_Timer.After(90, shareCard); return end      -- blocked for now (boss fight): later
    if i < #parts then C_Timer.After(1.5, step) else sending = false; sentAt, sentText = GetTime(), text; save("Share my card", "ok", #text .. " letters in " .. #parts .. " messages") end
  end
  step()
end
local function plan(min, max) if planned then return end; planned = true; C_Timer.After(math.random(min, max), function() planned = false; shareCard() end) end
local function core(t) return (t:gsub(";k=[^;]*", "")) end         -- a new boss kill alone is not worth a message
-- too soon after the last card? Then look again when two minutes are over, so nothing gets lost
local function changed()
  if not active() then return end; local left = 121 - (GetTime() - sentAt)
  if left > 0 then if not T.waiting then T.waiting = true; C_Timer.After(left, function() T.waiting = nil; T.changed() end) end; return end
  if core(myCard()) ~= core(sentText) then plan(5, 20) end
end
T.changed = changed

local pieces, newer, toasts = {}, nil, {}
local function verNum(v) local a, b, c = tostring(v):match("(%d+)%.(%d+)%.(%d+)"); return a and a * 10000 + b * 100 + c or 0 end
---------------------------------------------------------------- old versions: a newer copy in the guild is enough to notice, and officers can ask everybody at once
local URL = "github.com/melonuncapped-jpg/UncappedAddon/releases"
function T.oldVersion(who)                   -- one line in your chat, never a pop-up (Luna, Dec 31). Once a day for each version, also after a /reload, unless an officer asks
  pcall(T.mini); local k = db.toldNew; if not who and k and k.v == newer and now() - k.t < 86400 then return end; db.toldNew = {v = newer, t = now()}
  say(WARN .. "version " .. newer .. " is out, you have " .. VERSION .. ".|r Get it at " .. ACCENT .. URL .. "|r" .. (who and ". Asked by " .. who or "") .. ". " .. GRAY .. "We are still building and testing, so updates come often.|r")
end
function T.askedToUpdate(who, v) if not v:find("^%d+%.%d+%.%d+$") or not T.officer(who) then return end
  if verNum(v) > verNum(db.pushed) then db.pushed = v; if v == VERSION then plan(3, 20); refresh() end end; if verNum(v) <= verNum(VERSION) then return end if verNum(v) > verNum(newer or VERSION) then newer = v end; T.oldVersion(who) end
function T.behind() local n = 0; if T.quiet() then return 0 end; for _, c in pairs(db.mates) do if now() - (c.at or 0) < 14 * 86400 and verNum(c.v) < verNum(VERSION) then n = n + 1 end end; return n end
-- the officer's button: from now on this version counts for everybody
function T.push() if not T.officer(whoami) or newer or not T.quiet() then return end
  local state = send("GUILD", "U;" .. VERSION); if state ~= "ok" then say("the game didn't let me send that right now. Try again in a minute."); return end
  db.pushed = VERSION; T.asked = GetTime(); say(VERSION .. " is out for everyone now. People with an older version get a message, the others when they log in."); plan(2, 5) end
function T.remind() if not T.officer(whoami) or newer or T.quiet() then return end; if GetTime() - (T.asked or -9999) < 600 then say("already asked in the last 10 minutes."); return end; if send("GUILD", "U;" .. VERSION) == "ok" then T.asked = GetTime(); say("asked everyone with an old version to update to " .. VERSION .. ".") end; plan(2, 5) end
function T.link(to, say2)                          -- a box to copy the address from, an addon can't open a browser
  local f = T.linker; if not f then
    f = CreateFrame("Frame", "UncappedAddonLink", UIParent, "BackdropTemplate"); T.linker = f; f:SetSize(430, 74); f:SetPoint("CENTER", 0, 120); f:SetFrameStrata("DIALOG"); T.flat(f, 0.078, 0.071, 0.11, 0.98); tinsert(UISpecialFrames, "UncappedAddonLink")
    local t = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); t:SetPoint("TOPLEFT", 12, -12); f.t = t
    local e = CreateFrame("EditBox", nil, f, "BackdropTemplate"); e:SetSize(406, 26); e:SetPoint("BOTTOM", 0, 12); T.flat(e, 0.169, 0.129, 0.251, 1); e:SetFontObject("GameFontHighlightSmall"); e:SetTextInsets(8, 8, 0, 0); e:SetAutoFocus(false); e:SetMaxLetters(0); e:SetScript("OnEscapePressed", function() f:Hide() end); f.e = e
  end
  f:SetWidth(type(say2) == "string" and 560 or 430); f.e:SetWidth(type(say2) == "string" and 536 or 406); f.t:SetText(WHITE .. (type(say2) == "string" and say2 or "Press Ctrl+C, then paste it in your browser. Esc closes this.") .. "|r"); f.e:SetText(type(say2) == "string" and to or "https://" .. (type(to) == "string" and to or URL)); f:Show(); f.e:SetFocus(); f.e:HighlightText()
end
-- one text from uncapped.win can hold the raids, the BiS list and soft reserve lists
function T.paste(text)
  local out = {}; text = text:gsub("[\r\n`]", "")
  for part in (text .. "@@@"):gmatch("(.-)@@@") do
    local ok, m
    if part:find("UNW1@", 1, true) then ok, m = pcall(T.pasteSite, part) elseif part:find("UNB1~", 1, true) then ok, m = pcall(T.pasteBis, part) elseif part:find("UNN1~", 1, true) then ok, m = pcall(T.pasteNext, part) elseif part:find("UNP1~", 1, true) then ok, m = pcall(T.pasteParse, part) elseif part:find("UNC1~", 1, true) then ok, m = pcall(T.pasteList, part) elseif part:find("UNS1~", 1, true) then ok, m = pcall(T.pasteMine, part) end
    if ok ~= nil then m = ok and m or "that didn't work: " .. clean(m); if m and not (m:find("^You already") and #out > 0) then local seen; for _, x in ipairs(out) do seen = seen or x == m end; if not seen then out[#out + 1] = m end end end
  end
  local list, first = {}, nil; for i = #out, 1, -1 do local one = out[i]:match("^Parses loaded: (.+)%.$"); if one then table.insert(list, 1, one); first = i; table.remove(out, i) end end      -- one line for all the nights
  if first then table.insert(out, math.min(first, #out + 1), "Parses loaded, " .. #list .. (#list == 1 and " raid: " or " raids: ") .. table.concat(list, ", ") .. ". Passing them on to the guild.") end
  return #out > 0 and table.concat(out, " ") or "That is not a text from uncapped.win."
end
---------------------------------------------------------------- the small pop-up: boss kills with their drops and so on. It never says who won something
-- one at a time, never during a fight
function T.addToast(x, first) if x.key then for i = #toasts, 1, -1 do if toasts[i].key == x.key then table.remove(toasts, i) end end; if T.toasting and T.shown and T.shown.key == x.key then T.toasting = false end end; if first then table.insert(toasts, 1, x) else toasts[#toasts + 1] = x end; T.toast() end
function T.dropKillPops() for i = #toasts, 1, -1 do if toasts[i].mute then table.remove(toasts, i) end end end
function T.toast()
  if T.toasting or #toasts == 0 then return end; if InCombatLockdown() then C_Timer.After(5, T.toast); return end
  local x = table.remove(toasts, 1); T.toasting = true; T.shown = x; local f = T.toaster
  if not f then
    f = CreateFrame("Frame", "UncappedAddonPop", UIParent); T.toaster = f; f:SetSize(340, 60); if db.pop then f:SetPoint("TOP", UIParent, "BOTTOMLEFT", db.pop.x, db.pop.y) else f:SetPoint("TOP", 0, -190) end; f:SetMovable(true); f:SetClampedToScreen(true); f:RegisterForDrag("LeftButton"); f:SetFrameStrata("HIGH"); f:EnableMouse(true); local K = T.look; f.card = K.card(f)
    f.icon = f:CreateTexture(nil, "ARTWORK"); f.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92); K.put(f.icon, f, 14, 14, 36, 36); f.a, f.b = K.text(f, "SemiBold", 13.5), K.text(f, "Regular", 12); K.put(f.a, f, 62, 13, 246, 17); f.b:SetPoint("TOPLEFT", 62, -32); f.b:SetWidth(264); f.b:SetWordWrap(true); f.b:SetSpacing(3)
    f:SetScript("OnDragStart", function(self) self.moved = true; self:StartMoving() end)
    f:SetScript("OnDragStop", function(self) self:StopMovingOrSizing(); local x, y = self:GetCenter(), self:GetTop(); if x and y and not isSecret(x) then db.pop = {x = x, y = y}; self:ClearAllPoints(); self:SetPoint("TOP", UIParent, "BOTTOMLEFT", x, y) end; C_Timer.After(0.1, function() self.moved = nil end) end)
    f:SetScript("OnMouseUp", function(self) if self.moved then return end; self:Hide(); if self.click then self.click() end end)
  end
  if not f.x then      -- a small x on every pop-up, and Escape closes it too. Neither opens anything
    local b = CreateFrame("Button", nil, f); f.x = b; b:SetSize(24, 24); b:SetPoint("TOPRIGHT", -4, -4); b:SetFrameLevel(f:GetFrameLevel() + 6); b.t = T.look.text(b, "SemiBold", 14); b.t:SetPoint("CENTER"); b.t:SetText(GRAY .. "×|r")
    b:SetScript("OnEnter", function(self) self.t:SetText(WARN .. "×|r") end); b:SetScript("OnLeave", function(self) self.t:SetText(GRAY .. "×|r") end); b:SetScript("OnClick", function() f:Hide() end); if UISpecialFrames then table.insert(UISpecialFrames, "UncappedAddonPop") end
  end
  if not f.m1 then f.m1, f.m2 = T.look.button(f, 11), T.look.button(f, 11); f.m1:SetScript("OnClick", function() T.killMute(6) end); f.m2:SetScript("OnClick", function() T.killMute() end); f.m1:ClearAllPoints(); f.m1:SetPoint("BOTTOMLEFT", 62, 10); f.m2:ClearAllPoints(); f.m2:SetPoint("BOTTOMLEFT", 192, 10) end
  f.m1:SetShown(x.mute and true or false); f.m2:SetShown(x.mute and true or false); if x.mute then local dark, light = {0.2, 0.18, 0.28}, {0.78, 0.74, 0.88}; f.m1.label("Mute for 6 hours", 122, dark, light); f.m2.label("Mute for good", 122, dark, light) end
  f.click = x.click; f.icon:SetTexture(x.icon or T.look.logo); f.a:SetText(x.title); f.b:SetText(x.text); local h = math.max(64, 46 + 16 * (x.lines or 1)) + (x.mute and 34 or 0); f:SetHeight(h); f.card(340, h); f:Show(); if x.snd then T.snd(x.snd) end
  local held = 0; local function over() local ok, on = pcall(f.IsMouseOver, f); return x.mute and held < 30 and f:IsShown() and ok and on == true end      -- it stays while you point at it
  local function fade() if T.shown ~= x then return end; if over() then held = held + 1; C_Timer.After(1, fade); return end; f:Hide(); C_Timer.After(0.6, function() if T.shown == x then T.toasting = false; T.toast() end end) end; C_Timer.After(x.time or 8, fade)
end
---------------------------------------------------------------- boss news: a guild raid killed a boss, everybody else gets one line with the drops
-- B;boss ID;fight seconds;pull;size;leader;boss name;item.item. One copy in the raid sends it, about a minute after the kill, so the loot is known
local told = {}
function T.epics(run, b)
  local o, seen = {}, {}; local function add(l) local id = tonumber(l.i:match("item:(%d+)")); local ok, q = pcall(C_Item.GetItemQualityByID, id); if id and ok and not isSecret(q) and (q or 0) >= 4 then o[#o + 1] = id; seen[id] = true end end
  for _, l in ipairs(b.loot) do if not T.isMat(l.i) then add(l) end end
  if run == rec and run.bosses[#run.bosses] == b then for _, l in ipairs(T.window or {}) do if not seen[tonumber(l.i:match("item:(%d+)"))] then add(l) end end end
  return o
end
function T.tellNews(run, b, tries)
  if told[b] or (run.guild or 0) < 5 then return end
  local again = function() if tries < 45 then C_Timer.After(20, function() pcall(T.tellNews, run, b, tries + 1) end) end end
  local ids = T.epics(run, b); if #ids == 0 and tries < 3 then return again() end               -- nobody looted yet
  local pull, leader = 0, ""; for _, x in ipairs(run.bosses) do if x.e == b.e and x.t <= b.t then pull = pull + 1 end end
  if IsInRaid() then for i = 1, GetNumGroupMembers() do local n, rank = GetRaidRosterInfo(i); if not isSecret(rank) and rank == 2 then leader = short(n) or "" end end end
  while #ids > 12 do table.remove(ids) end
  if send("GUILD", ("O;=B;%d;%d;%d;%d;%s;%s;%s"):format(b.e, b.len or 0, pull, run.size or 0, leader, b.name:gsub("[;\n]", " "):sub(1, 50), table.concat(ids, "."))) == "ok" then told[b] = true; T.woahIn(table.concat(ids, "."), b.name, leader) else again() end
end
function T.news(who, rest)
  local e, len, pull, size, leader, name, ids = rest:match("^(%d+);(%d+);(%d+);(%d+);([^;]*);([^;]*);([%d%.]*)$"); if not e then return end; e, len = tonumber(e), tonumber(len); T.woahIn(ids, name, leader)
  if rec and not dungeon and T.member(who) then for i = #rec.bosses, 1, -1 do local b = rec.bosses[i]; if b.e == e and b.ok then told[b] = true; break end end; return end      -- same raid: somebody already told the guild
  pcall(T.awayKill, who, leader, tonumber(size), name, len, tonumber(pull), ids)
  if not T.killSaid(name) then T.heaven(name, leader) end; if db.nokills then return end
  local early = T.killSaid(name); local line = early and GOOD .. name .. "|r" or T.killLine(name, leader, tonumber(size), len, tonumber(pull))
  if db.nonews then if not early then say(line) end; return end     -- the kill, the drops and the pop-up are on for everybody (Melon, Dec 28). Both can be turned off in Settings
  local list = {}; for id in ids:gmatch("%d+") do list[#list + 1] = tonumber(id); if C_Item.RequestLoadItemDataByID then pcall(C_Item.RequestLoadItemDataByID, tonumber(id)) end end
  local function show(tries)
    local out, wait = {}, false; for i, id in ipairs(list) do local get = C_Item.GetItemInfo or GetItemInfo; local _, link = get(id); if not link then wait = true end; out[i] = link or "item " .. id end
    if wait and tries < 6 then C_Timer.After(1, function() show(tries + 1) end); return end
    local lines = {}; for i, link in ipairs(out) do if i <= 6 then local ok, icon = pcall(function() return C_Item.GetItemIconByID(list[i]) end); lines[i] = "|T" .. (ok and icon or 134400) .. ":13:13:0:0:64:64:5:59:5:59|t " .. link:gsub("|h%[(.-)%]|h", "|h%1|h") end end; if #out > 6 then lines[7] = GRAY .. "and " .. #out - 6 .. " more|r" end
    if not T.killQuiet() and #toasts < 6 then toasts[#toasts + 1] = {mute = true, time = 10, title = GOOD .. name .. " is down!|r", text = #lines > 0 and table.concat(lines, "\n") or GRAY .. "No epics seen|r", lines = math.max(1, #lines), icon = list[1] and select(2, pcall(function() return C_Item.GetItemIconByID(list[1]) end)) or nil} end; T.toast()
    if early then if #out > 0 then say(line .. GRAY .. " dropped:|r " .. table.concat(out, " ")) end else say(line .. (#out > 0 and GRAY .. ". Dropped:|r " .. table.concat(out, " ") or "")) end
  end
  show(0)
end
local onList, onRaid, offerRaids
local helloAt = -999                           -- somebody logged in: everything is worth offering once more
local function onMessage(text, channel, sender)
  if not active() then return end
  if isSecret(text) then save("Messages from other copies", "hidden"); return end
  local who = short(sender); if not who or who == whoami then return end
  local kind, rest = text:match("^(%u);(.*)$"); if not kind then return end
  save("Messages from other copies", "ok", channel)
  if kind == "Y" or kind == "Z" or kind == "X" then return onRaid(kind, who, rest) end
  if kind == "S" or kind == "Q" or kind == "L" then return onList(kind, who, rest) end
  if kind == "V" then return T.heard(who, rest) end
  if kind == "O" then if rest:find("^=T[DJRU]%f[;%?]") and T.duHeard then return T.duHeard(who, rest) end; if rest:sub(1, 3) == "=B;" then return T.news(who, rest:sub(4)) end; if rest:sub(1, 3) == "=D;" then return T.dropHeard(who, rest:sub(4)) end; if rest:sub(1, 3) == "=L;" then return T.lootFirst(who, rest:sub(4)) end; if rest == "=Q" then return T.progressAgain() end; if rest:sub(1, 3) == "=I;" then return T.markHeard(who, rest) end; if rest:sub(1, 2) == "=W" then return T.fateHeard(who, rest) end; if rest:sub(1, 2) == "=X" then return T.excuseHeard(who, rest) end; if rest:sub(1, 3) == "=J!" then return T.wkSaid(who, rest) end; if rest:sub(1, 3) == "=J;" then return T.wkHeard(who, rest) end; if rest:sub(1, 3) == "=M;" then return T.gaveHeard(who, rest) end; if rest:sub(1, 2) == "=Y" and T.parseHeard then return T.parseHeard(who, rest) end; if rest:sub(1, 2) == "=U" and T.numsHeard then return T.numsHeard(who, rest) end; if rest:sub(1, 2) == "=F" and T.funHeard then return T.funHeard(who, rest) end; if rest:sub(1, 2) == "=T" and T.bankHeard then return T.bankHeard(who, rest) end; if rest:sub(1, 2) == "=C" and T.matsHeard then return T.matsHeard(who, rest) end; if rest:sub(1, 2) == "=G" and T.ahHeard then return T.ahHeard(who, rest) end; if (rest:sub(1, 3) == "=E;" or rest:sub(1, 3) == "=V;" or rest:sub(1, 2) == "=H") and T.deHeard then return T.deHeard(who, rest) end; if rest:sub(1, 3) == "=K;" then return T.killsHeard(who, rest) end; if rest:sub(1, 3) == "=S;" then return T.tryHeard(who, rest) end; if rest:sub(1, 2) == "=R" then return T.awayHeard(who, rest) end; if rest:sub(1, 1) == "=" then return T.onNext(who, rest) end; return T.batchHeard(who, rest) end
  if kind == "F" then return T.passHeard(who, rest) end
  if kind == "B" then return T.news(who, rest) end
  if kind == "E" then return T.heardUse(who, rest) end
  if kind == "W" or kind == "N" or kind == "J" or kind == "M" then return T.onSite(kind, who, rest) end
  if kind == "K" or kind == "I" or kind == "A" or kind == "P" then if T.onBook then T.onBook(kind, who, rest) end; return end
  if kind == "U" then return T.askedToUpdate(who, rest) end
  if kind == "H" then helloAt = GetTime(); pcall(T.progressAgain); offerRaids(20, 120); for _, l in pairs(db.lists) do if l.pull > now() - 43200 then C_Timer.After(math.random(5, 40), function() T.announce(l) end) end end; if GetTime() - sentAt > 60 then plan(5, 60) end
  elseif kind == "C" then
    local id, n, total, piece = rest:match("^(%d+);(%d+);(%d+);(.*)$"); n, total = tonumber(n), tonumber(total); if not n or not total or total > 8 or n < 1 or n > total then return end
    local p = pieces[who]; if not p or p.id ~= id then p = {id = id, got = 0}; pieces[who] = p end
    if not p[n] then p[n] = piece; p.got = p.got + 1 end
    if p.got == total then
      pieces[who] = nil; local c = unpackCard(table.concat(p, "", 1, total)); c.at = now(); db.mates[who] = c; save("Cards from guild members", "ok"); if c.v == VERSION and T.quiet() then db.pushed = VERSION; plan(3, 20) end
      if verNum(c.v) > verNum(newer or VERSION) then local first = not newer; newer = c.v; if first then T.oldVersion() end end
      refresh()
    end
  elseif kind == "G" or kind == "R" or kind == "D" then
    local id, other, name = rest:match("^(%d+);([^;]*);(.*)$"); id = tonumber(id); if not id then return end
    if kind == "G" then addTrail(id, name, who, other, "g") elseif kind == "R" then addTrail(id, name, other, who, "r") else addTrail(id, name, who, nil, "de") end
  end
end

---------------------------------------------------------------- the soft reserve list
-- An officer pastes the text from uncapped.win (or Discord). The newest one for a raid wins. Officers' copies pass it on, and everybody announces which one they have.
-- UNC1~raid id~raid~title~pull~made~names~who:item.item;~item:who.who (BiS);~checksum
local OFFICER = 2                            -- guild ranks 0 to 2
local ranks, ranksAt = {}, -999
function T.rankOf(name)
  if member() ~= true then return nil end                  -- ranks of another guild mean nothing here
  if GetTime() - ranksAt > 300 or (not ranks[name] and GetTime() - ranksAt > 15) then ranksAt = GetTime(); ranks = {}; for i = 1, GetNumGuildMembers() or 0 do local n, _, rank = GetGuildRosterInfo(i); n = short(n); if n and not isSecret(rank) then ranks[n] = rank end end end
  return ranks[name]
end
local function isOfficer(name)
  -- without a guild the game says rank 0, the same as a guild master, and another guild has officers too: first it has to be our guild
  if name == whoami then if member() ~= true then return false end; local _, _, i = GetGuildInfo("player"); return not isSecret(i) and i ~= nil and i <= OFFICER end
  return (T.rankOf(name) or 99) <= OFFICER
end
T.officer = isOfficer
local function checksum(t) local x = 7; for i = 1, #t do x = (x * 31 + t:byte(i)) % 1000003 end; return x end
local function readList(text)
  text = text:gsub("[\r\n`]", ""):match("UNC1~.*%d") ; if not text then return nil, "That is not a list from uncapped.win." end
  local body, sum = text:match("^(.*)~(%d+)$"); if not body or checksum(body) ~= tonumber(sum) then return nil, "Part of the list is missing. Copy it again." end
  local f = {}; for x in (body .. "~"):gmatch("([^~]*)~") do f[#f + 1] = x end; if #f < 9 or #f > 11 then return nil, "This list is from another version." end
  local l, names = {id = f[2], raid = f[3], title = f[4], pull = tonumber(f[5]) or 0, made = tonumber(f[6]) or 0, sum = sum, text = text, sr = {}, bis = {}, open = f[10] == "open" or nil}, {}      -- 10th part: open, or test = real raids, only for officers
  for n in f[7]:gmatch("[^,]+") do names[#names + 1] = n end
  for who, items in f[8]:gmatch("(%d+):([%d%.]+)") do local n = names[who + 1]; for i in items:gmatch("%d+") do i = tonumber(i); l.sr[i] = l.sr[i] or {}; table.insert(l.sr[i], n) end end
  if l.id:sub(1, 1) == "t" then            -- practice list: item:who.points instead of BiS. Item 0 = what a lost roll is worth
    l.pts, l.step = {}, 3
    for i, w, p in f[9]:gmatch("(%d+):(%d+)%.(%d+)") do i, w, p = tonumber(i), names[w + 1], tonumber(p); if i == 0 then l.step = p elseif w then l.pts[i] = l.pts[i] or {}; l.pts[i][w] = p end end
    return l
  end
  for i, who in f[9]:gmatch("(%d+):([%d%.]+)") do local o = {}; for w in who:gmatch("%d+") do o[#o + 1] = names[w + 1] end; l.bis[tonumber(i)] = o end
  if f[11] then l.plus = {}; for i, w, p in f[11]:gmatch("(%d+):(%d+)%.(%d+)") do i, w = tonumber(i), names[w + 1]; if w then l.plus[i] = l.plus[i] or {}; l.plus[i][w] = tonumber(p) end end end      -- 11th part: +20 for every time they reserved it and somebody else got it
  return l
end
local same, asked, warned = {}, {}, {}                   -- same[raid id][name] = which list that person has
local function announce(l) if not l then return end; local test = T.srIsTest(l); if test and not isOfficer(whoami) then return end; send(test and "OFFICER" or "GUILD", "S;" .. l.id .. ";" .. l.made .. ";" .. l.sum .. (test and ";t" or "")) end
T.announce = announce
-- everybody in the guild gets the list, the chat line is only for people on it or in the group
function T.concerns(l)
  if not next(l.sr) then return false end
  local on = {}; for _, who in pairs(l.sr) do for _, n in ipairs(who) do on[n] = true end end; if on[whoami] or (rec and T.sameRaid(rec.raid, l.raid)) then return true end
  for _, u in ipairs(T.others()) do local n = short(UnitName(u)); if n and on[n] then return true end end; return false
end
local function keepList(l, by)
  if T.srIsTest(l) and not isOfficer(whoami) then return false end
  local old = db.lists[l.id]; if old and old.made >= l.made then return false end
  l.by, l.got = by, now(); db.lists[l.id] = l; refresh()
  if old then                                     -- everybody sees what is different, so nothing changes quietly
    local diff, seen = {}, {}
    local function walk(a, b, sign) for i, who in pairs(a) do for _, n in ipairs(who) do local found = false; for _, m in ipairs(b[i] or {}) do if m == n then found = true end end; if not found then diff[#diff + 1] = sign .. n .. " (" .. (C_Item.GetItemNameByID and C_Item.GetItemNameByID(i) or "item " .. i) .. ")" end end end end
    walk(l.sr, old.sr, "+"); walk(old.sr, l.sr, "-"); if #diff > 0 then say("changed soft reserves: " .. table.concat(diff, ", ", 1, math.min(#diff, 8)) .. (#diff > 8 and " and " .. #diff - 8 .. " more" or "")) end
  end
  if by == whoami or T.concerns(l) then say((T.srIsTest(l) and "TEST, only officers see it: " or "") .. "soft reserves for " .. l.raid .. (l.title ~= "" and " (" .. l.title .. ")" or "") .. " loaded by " .. by .. ", from " .. date("%a %H:%M", l.made) .. ". Check code " .. l.sum .. ".") end
  C_Timer.After(5, function() pcall(T.noteReserve) end); C_Timer.After(math.random(2, 20), function() announce(db.lists[l.id]) end); return true
end
local giving = false
local function giveList(l)
  if giving or not l or not isOfficer(whoami) then return end; giving = true
  local parts, i = {}, 0; for k = 1, #l.text, 215 do parts[#parts + 1] = l.text:sub(k, k + 214) end
  local function step() i = i + 1; local state = send(T.srIsTest(l) and "OFFICER" or "GUILD", ("L;%s;%d;%d;%d;%s"):format(l.id, l.made, i, #parts, parts[i])); if state == "busy" then i = i - 1; C_Timer.After(2.5, step); return end; if state ~= "ok" then giving = false; C_Timer.After(60, function() giveList(l) end); return end
    if i < #parts then C_Timer.After(1.5, step) else giving = false end end
  step()
end
local function pasteList(text)
  if not isOfficer(whoami) then return "Only officers can load a list." end
  local l, why = readList(text); if not l then return why end
  local old = db.lists[l.id]; if old and old.made >= l.made then return "You already have this one or a newer one." end
  keepList(l, whoami); giveList(l); return T.srIsTest(l) and "Soft reserve test loaded, only for officers. It changes nobody's place in line. See Command center, Loot." or "Loaded. Sending it to the guild."
end
T.pasteList = pasteList
local function raidKey(n) n = (n or ""):lower(); return n:find("hyjal") and "h" or n:find("barrow") and "b" or n:find("onyxia") and "o" or n:find("blackrock spire") and "spire" or n:find("stratholme") and "strat" or n:gsub("%W", "") end
function T.sameRaid(a, b) return raidKey(a) == raidKey(b) end
---------------------------------------------------------------- sharing finished raids
-- A raid you were not in reaches you from someone who was, so one file on the website can hold everybody's raids. Damage and healing travel separately (Nums.lua).
-- UNR1~raid~lockout~size~start~by~names~e^boss^killed^seconds^length^who.who;~boss^item^name^who^roll;~seconds^item^name^from^to^flags;~sr lists;~checksum
local function plain(t) return (tostring(t or ""):gsub("[~;%^|\n]", " ")) end
-- the lists field also carries one letter per name for the class and one for the group role (t, h, d): =c^wpd.^td.h, older versions skip it
T.CLS = {WARRIOR = "w", PALADIN = "p", HUNTER = "h", ROGUE = "r", PRIEST = "i", SHAMAN = "s", MAGE = "m", WARLOCK = "l", DRUID = "d"}; T.CLSBACK = {}; for k, v in pairs(T.CLS) do T.CLSBACK[v] = k end
local function packRaid(d)
  local X = T; local names, at = {}, {}; local function n(x) if not x then return "" end; if not at[x] then names[#names + 1] = plain(x):gsub(",", " "); at[x] = #names end; return at[x] end
  local B, L, T, S = {}, {}, {}, {}
  local function loot(k, list) for _, l in ipairs(list) do local id, name = l.i:match("item:(%d+).-%[(.-)%]"); if id then L[#L + 1] = table.concat({k, id, plain(name), n(l.w), l.r or "", l.k == "DE" and "d" or nil}, "^") end end end
  for k, b in ipairs(d.bosses) do local here = {}; for _, p in ipairs(b.here or {}) do here[#here + 1] = n(p.n) end; B[#B + 1] = table.concat({b.e, plain(b.name), b.ok and 1 or 0, b.t - d.start, b.len, table.concat(here, ".")}, "^"); loot(k, b.loot) end
  loot(0, d.loot)
  for _, x in ipairs(d.trail or {}) do T[#T + 1] = table.concat({x.t - d.start, x.i, plain(x.n), n(x.f), n(x.w), (x.g and "g" or "") .. (x.r and "r" or "") .. (x.de and "d" or "")}, "^") end
  for _, l in ipairs(d.lists or {}) do S[#S + 1] = table.concat({l.id, l.made, l.sum, plain(l.by)}, "^") end
  local cls, rol, any, role = {}, {}, false, {}; for _, b in ipairs(d.bosses) do for _, p in ipairs(b.here or {}) do if p.n and p.r then role[p.n] = p.r end end end
  for x, i in pairs(at) do rol[i] = ({TANK = "t", HEALER = "h", DAMAGER = "d"})[role[x] or ""] or "."; local c = X.CLS[X.core.classOf(x, d) or ""]; cls[i] = c or "."; any = any or c ~= nil end; if any then S[#S + 1] = "=c^" .. table.concat(cls) .. "^" .. table.concat(rol) end
  local body = table.concat({"UNR1", plain(d.raid), d.lockout, d.size, d.start, plain(whoami), table.concat(names, ","), table.concat(B, ";"), table.concat(L, ";"), table.concat(T, ";"), table.concat(S, ";")}, "~")
  return body .. "~" .. checksum(body)
end
T.packRaid = packRaid
local function raidSize(d) local n = #d.loot + #(d.trail or {}); for _, b in ipairs(d.bosses) do n = n + 1 + #b.loot end; return n end
local offered, wanted, parts4, handing = {}, {}, {}, false          -- offered[key] = {biggest copy somebody announced, when}
-- a running raid counts too, a minute and a half after its last boss
function T.shareNow(d) if d ~= rec then return true end; local b = d.bosses[#d.bosses]; return b ~= nil and now() - b.t > 90 end
local function ownRaid(key) for _, d in ipairs(db.raids) do if T.shareNow(d) and d.lockout and (d.guild or 0) >= 5 and raidKey(d.raid) .. d.lockout == key then return d, raidSize(d) end end end
local function bestCopy(key) local d, n = ownRaid(key); local s = db.shared[key]; if d and (not s or n >= s.n) then return n, function() return packRaid(d) end, whoami end; if s then return s.n, function() return s.text end, s.from end end
-- after every boss of a guild raid: the newest copy for everybody who isn't there. One of the raid offers it, the leader first
function T.offerOne(d)
  if not d.lockout or (d.guild or 0) < 5 then return end; local key = raidKey(d.raid) .. d.lockout
  C_Timer.After(T.killDelay() * 5, function() if rec ~= d or InCombatLockdown() then return end; local n, _, from = bestCopy(key); local o = offered[key]; if n and not (o and o[1] >= n) then offered[key] = {n, GetTime()}; send("GUILD", "Y;" .. key .. ";" .. n .. ";" .. from) end end)
end
function offerRaids(min, max)
  if T.offerParse then T.offerParse(min, max) end
  if T.offerNums then T.offerNums(min, max + 30, helloAt > GetTime() - 1) end
  local keys = {}; for _, d in ipairs(db.raids) do if d.lockout then keys[raidKey(d.raid) .. d.lockout] = true end end; for k in pairs(db.shared) do keys[k] = true end
  for key in pairs(keys) do C_Timer.After(math.random(min, max), function() local n, _, from = bestCopy(key); local o = offered[key]; if n and not (o and o[1] >= n and GetTime() - o[2] < 600 and o[2] > helloAt) then offered[key] = {n, GetTime()}; send("GUILD", "Y;" .. key .. ";" .. n .. ";" .. from) end end) end
end
local function handRaid(key)
  local n, text, from = bestCopy(key); if not n or handing then return end; handing = true; text = text()
  local out, i = {}, 0; for k = 1, #text, 200 do out[#out + 1] = text:sub(k, k + 199) end; if #out > 90 then handing = false; return end
  local function step() i = i + 1; local state = send("GUILD", ("X;%s;%d;%s;%d;%d;%s"):format(key, n, from, i, #out, out[i])); if state == "busy" then i = i - 1; C_Timer.After(2.5, step); return end; if state ~= "ok" then handing = false; C_Timer.After(90, function() handRaid(key) end); return end
    if i < #out then C_Timer.After(2, step) else handing = false end end
  step()
end
function onRaid(kind, who, rest)
  if kind == "Y" then
    local key, n = rest:match("^(%w+);(%d+);"); n = tonumber(n); if not key then return end
    local o = offered[key]; if not o or n >= o[1] then offered[key] = {n, GetTime()} end
    local mine = bestCopy(key) or 0
    if mine < n and not (rec and rec.lockout and raidKey(rec.raid) .. rec.lockout == key) and (wanted[key] or -999) < GetTime() - 120 then wanted[key] = GetTime(); C_Timer.After(math.random(1, 15), function() local p = parts4[key]; if (bestCopy(key) or 0) < n and not (p and GetTime() - p.at < 15) then send("GUILD", "Z;" .. key .. ";" .. n) end end)
    elseif mine > n then C_Timer.After(math.random(3, 30), function() local x = offered[key]; if x and x[1] < mine then offered[key] = nil; offerRaids(1, 3) end end) end
  elseif kind == "Z" then
    local key, n = rest:match("^(%w+);(%d+)"); if key and (bestCopy(key) or 0) >= tonumber(n) then C_Timer.After(math.random(1, 12), function() local p = parts4[key]; if not (p and GetTime() - p.at < 15) then handRaid(key) end end) end
  elseif kind == "X" then
    local key, n, from, i, total, piece = rest:match("^(%w+);(%d+);([^;]*);(%d+);(%d+);(.*)$"); n, i, total = tonumber(n), tonumber(i), tonumber(total); if not i or not total or total > 90 or i < 1 or i > total then return end
    local p = parts4[key]; if not p or p.who ~= who or p.n ~= n then if p and GetTime() - p.at < 15 then return end; p = {who = who, n = n, got = 0}; parts4[key] = p end; p.at = GetTime()
    if not p[i] then p[i] = piece; p.got = p.got + 1 end
    if p.got == total then
      parts4[key] = nil; local text = table.concat(p, "", 1, total); local body, sum = text:match("^(UNR1~.*)~(%d+)$"); if not body or checksum(body) ~= tonumber(sum) or (bestCopy(key) or 0) >= n then return end
      local raid, start = body:match("^UNR1~([^~]*)~[^~]*~[^~]*~(%d+)~"); if not raid then return end
      db.shared[key] = {text = text, n = n, from = from, via = who, raid = raid, start = tonumber(start), at = now()}; refresh()
    end
  end
end
---------------------------------------------------------------- raids from the website
-- The checked version of a raid, the way officers published it on uncapped.win. An officer pastes all of them at once, officers' copies pass them on. Only officers are believed.
-- UNW1@made@rev!UNR1~...@rev!UNR1~...@END<how many>. In game: W = what an officer has, N = what's new?, J = send me this one, M = a piece of it
local siteParts, siteAsked, siteHand, siteTold = {}, {}, false, -999
local function siteRaid(text)
  local body, sum = text:match("^(UNR1~.*)~(%d+)$"); if not body or checksum(body) ~= tonumber(sum) then return nil end
  local raid, lock, start = body:match("^UNR1~([^~]*)~(%d+)~[^~]*~(%d+)~"); if not raid then return nil end
  return raidKey(raid) .. lock, {text = text, raid = raid, start = tonumber(start), from = "uncapped.win"}
end
function T.siteHas()                          -- "key.rev,key.rev" in messages that fit
  local keys, out = {}, {""}; for k in pairs(db.site) do keys[#keys + 1] = k end; table.sort(keys)
  for _, k in ipairs(keys) do local v = k .. "." .. db.site[k].rev; if #out[#out] + #v > 200 then out[#out + 1] = "" end; out[#out] = out[#out] .. (out[#out] == "" and "" or ",") .. v end
  return out
end
function T.tellSite()
  if not isOfficer(whoami) or not next(db.site) then return end; siteTold = GetTime()
  local out = T.siteHas(); for i, v in ipairs(out) do C_Timer.After((i - 1) * 1.5, function() send("GUILD", ("W;%d;%d;%d;%s"):format(db.siteMade or 0, i, #out, v)) end) end
end
function T.pasteSite(text)
  if not isOfficer(whoami) then return "Only officers can load raids from the website." end
  text = text:gsub("[\r\n`]", ""):match("UNW1@.*@END%d+"); if not text then return "Part of it is missing. Copy it again on uncapped.win." end
  local made, rest, n = text:match("^UNW1@(%d+)@(.*)@END(%d+)$"); made = tonumber(made); if not made then return "This is from another version." end
  if made < (db.siteMade or 0) then return "You already have a newer copy." end
  local new, count, fresh = {}, 0, 0
  for rev, t in (rest .. "@"):gmatch("(%d+)!([^@]*)@") do local key, x = siteRaid(t); if not key then return "Part of it is missing. Copy it again on uncapped.win." end; x.rev = tonumber(rev); if not db.site[key] or db.site[key].rev ~= x.rev then fresh = fresh + 1 end; new[key] = x; count = count + 1 end
  if count ~= tonumber(n) then return "Part of it is missing. Copy it again on uncapped.win." end
  db.site, db.siteMade = new, made; T.tellSite(); refresh()
  return count .. " raids from the website, " .. (fresh > 0 and fresh .. " new or changed" or "nothing new") .. ". Passing them on to the guild."
end
local function handSite(key)
  local x = db.site[key]; if siteHand or not x or not isOfficer(whoami) then return end; siteHand = true
  local out, i = {}, 0; for k = 1, #x.text, 200 do out[#out + 1] = x.text:sub(k, k + 199) end; if #out > 90 then siteHand = false; return end
  local function step() i = i + 1; local state = send("GUILD", ("M;%s;%d;%d;%d;%s"):format(key, x.rev, i, #out, out[i])); if state == "busy" then i = i - 1; C_Timer.After(2.5, step); return end; if state ~= "ok" then siteHand = false; C_Timer.After(90, function() handSite(key) end); return end
    if i < #out then C_Timer.After(1.5, step) else siteHand = false end end
  step()
end
local gather = {}
function T.onSite(kind, who, rest)
  if kind == "N" then
    local made = tonumber(rest); if made and isOfficer(whoami) and (db.siteMade or 0) > made then local asked = GetTime(); C_Timer.After(math.random(2, 15), function() if siteTold < asked then T.tellSite() end end) end; return
  elseif kind == "J" then
    local key, rev = rest:match("^(%w+);(%d+)$"); local x = key and db.site[key]; if not x or x.rev ~= tonumber(rev) then return end
    local function try(n) C_Timer.After(math.random(1, 6), function() local p = siteParts[key]; if p and GetTime() - p.at < 15 then return end; if siteHand then if n < 40 then C_Timer.After(5, function() try(n + 1) end) end; return end; handSite(key) end) end
    return try(0)
  end
  if not isOfficer(who) then return end
  if kind == "W" then
    local made, i, n, v = rest:match("^(%d+);(%d+);(%d+);(.*)$"); made, i, n = tonumber(made), tonumber(i), tonumber(n); if not made or n > 20 or i < 1 or i > n then return end
    if made >= (db.siteMade or 0) then siteTold = GetTime() elseif isOfficer(whoami) then T.onSite("N", who, tostring(made)); return else return end
    if gather.made ~= made or gather.who ~= who then gather = {made = made, who = who, got = 0} end; if not gather[i] then gather[i] = v; gather.got = gather.got + 1 end; if gather.got < n then return end
    local have, k = {}, 0; for key, rev in (table.concat(gather, ",", 1, n) .. ","):gmatch("(%w+)%.(%d+),") do have[key] = tonumber(rev) end; gather = {}
    for key in pairs(db.site) do if not have[key] then db.site[key] = nil end end                 -- taken off the website
    db.siteMade, db.siteHave = made, have; T.askSite()
  elseif kind == "M" then
    local key, rev, i, total, piece = rest:match("^(%w+);(%d+);(%d+);(%d+);(.*)$"); rev, i, total = tonumber(rev), tonumber(i), tonumber(total); if not i or total > 90 or i < 1 or i > total then return end
    if db.siteHave and db.siteHave[key] ~= rev then return end
    local p = siteParts[key]; if not p or p.who ~= who or p.rev ~= rev then if p and GetTime() - p.at < 15 then return end; p = {who = who, rev = rev, got = 0}; siteParts[key] = p end; p.at = GetTime()
    if not p[i] then p[i] = piece; p.got = p.got + 1 end
    if p.got == total then siteParts[key] = nil; local k, x = siteRaid(table.concat(p, "", 1, total)); if k ~= key then return end; x.rev = rev; db.site[key] = x; refresh() end
  end
end
function T.askSite()                          -- one after the other, newest list wins. Stops when everything is here
  if T.asking then return end; T.asking = true
  local function step()
    local key, rev; for k, r in pairs(db.siteHave or {}) do local x, p, a = db.site[k], siteParts[k], siteAsked[k]; if (not x or x.rev ~= r) and not (p and GetTime() - p.at < 15) and not (a and GetTime() - a < 180) then key, rev = k, r; break end end
    if not key then T.asking = false; return end
    C_Timer.After(math.random(1, 10), function() local x, p = db.site[key], siteParts[key]; if not (x and x.rev == rev) and not (p and GetTime() - p.at < 15) then siteAsked[key] = GetTime(); send("GUILD", "J;" .. key .. ";" .. rev) end; C_Timer.After(5, step) end)
  end
  step()
end

-- the list for the raid we are in, else the next one
-- the practice list for the dungeon we are in: made on the Testing page, not older than a day
function T.list()
  local best; if not rec or not dungeon then return end
  for _, l in pairs(db.lists) do if l.id:sub(1, 1) == "t" and raidKey(l.raid) == raidKey(rec.raid) and math.abs(l.pull - now()) < 86400 and (not best or l.made > best.made) then best = l end end; return best
end
local function currentList()
  if T.list() then return T.list() end
  local best, gap; for _, l in pairs(db.lists) do if not T.srIsTest(l) and (not (rec and not dungeon) or raidKey(rec.raid) == raidKey(l.raid)) then local g = math.abs(l.pull - now()); if not gap or g < gap then best, gap = l, g end end end
  return best
end
---------------------------------------------------------------- the roll window (practice runs only)
-- An officer clicks a drop, everybody gets a small window with Roll and Pass. Rolls are the game's own /roll, so nobody can make one up, and people without the addon can type it.
-- Everybody's copy counts the same rolls by itself. SR goes first, then everybody else. The loot master hands the item over by hand.
local METHOD = {[0] = "freeforall", "roundrobin", "master", "group", "needbeforegreed"}
function T.method()
  local ok, m = pcall(function() if GetLootMethod then return (GetLootMethod()) end; return (C_PartyInfo.GetLootMethod()) end)
  if not ok or isSecret(m) then return ok and "hidden" or "unknown" end; return type(m) == "number" and (METHOD[m] or tostring(m)) or tostring(m)
end
-- true, false, or nil when the game doesn't say
function T.lootMaster()
  local ok, m, p, r = pcall(function() if GetLootMethod then return GetLootMethod() end; return C_PartyInfo.GetLootMethod() end); if not ok or isSecret(p) or isSecret(r) then return end
  if type(r) == "number" and r > 0 and IsInRaid() then local ok2, me = pcall(UnitIsUnit, "raid" .. r, "player"); if ok2 and not isSecret(me) then return me and true or false end end
  if type(p) == "number" then return p == 0 end
end
function T.snap()                            -- what this copy knows about its own player and the group
  if not rec or (dungeon and not rec.practice) then return end
  rec.me = myCard(); rec.kills = {}; for i, x in ipairs(T.kills()) do if i <= 80 then rec.kills[i] = {n = x[2], c = x[3]} end end
  local have = 0; for _, u in ipairs(T.others()) do local n = short(UnitName(u)); if n and db.mates[n] then have = have + 1 end end; rec.cards = math.max(rec.cards or 0, have)
end
-- the last 80 things the roll part did, in your own file, to find out why something didn't happen
function T.step(t) if not rec then return end; rec.steps = rec.steps or {}; rec.steps[#rec.steps + 1] = date("%H:%M:%S ") .. t; if #rec.steps > 80 then table.remove(rec.steps, 1) end end
function T.loot()                            -- LOOT_OPENED: does the item wait in the window, and may the loot master hand it out from there?
  if not rec then return end
  if private() then if rec.practice and isOfficer(whoami) and T.lootMaster() ~= false and (GetNumLootItems() or 0) > 0 then local why = T.whyNot(); T.step("loot open, no rolls: " .. why); if T.toldWhy ~= why then T.toldWhy = why; say(WARN .. "No rolls right now: " .. why .. ". Open the loot again when that is fixed.|r") end end; return end
  T.toldWhy = nil; T.window = {}; local cand
  for i = 1, GetNumLootItems() do local link = GetLootSlotLink(i); local id = good(link); if id then local ok3, from = pcall(function() return (GetLootSourceInfo(i)) end); T.window[#T.window + 1] = {i = link, from = ok3 and not isSecret(from) and type(from) == "string" and from or nil}; if GetMasterLootCandidate then local ok, c = pcall(GetMasterLootCandidate, i, 1); cand = cand or (ok and look(c) or "error") end end end
  local names = {}; for i, l in ipairs(T.window) do names[i] = l.i:match("%[(.-)%]") or "?" end; T.step("loot: " .. (GetNumLootItems() or 0) .. " slots, " .. #T.window .. " to look at: " .. table.concat(names, ", "))
  T.bodies = T.bodies or {}; for _, l in ipairs(T.window) do if l.from then T.bodies[l.from] = true end end; T.tellFirst()
  if #T.window > 0 then rec.window = rec.window or {}; if #rec.window < 60 then rec.window[#rec.window + 1] = {t = now(), m = T.method(), n = #T.window, c = cand or "no function"} end; refresh(); if not T.auto(cand) then T.remindRoll() end end
end
-- practice runs: rolls start when the LOOT MASTER opens the body. Somebody else saw the drops first: tell the loot master. O;=L;body;how many;first item
function T.tellFirst()
  if not T.on() or T.lootMaster() ~= false then return end; local n, from, name = 0
  for _, l in ipairs(T.window) do local id = tonumber(l.i:match("item:(%d+)")); local ok, q = pcall(C_Item.GetItemQualityByID, id); if l.from and (#T.reserved(id) > 0 or ok and not isSecret(q) and q and q >= 3) then n = n + 1; from, name = from or l.from, name or l.i:match("%[(.-)%]") end end
  T.said1 = T.said1 or {}; if n == 0 or T.said1[from] then return end; T.said1[from] = true; local tries = 0
  local function go() tries = tries + 1; if T.on() and send(T.runChannel() or "PARTY", ("O;=L;%s;%d;%s"):format(from, n, (name or "?"):gsub("[;|]", ""):sub(1, 60))) ~= "ok" and tries < 40 then C_Timer.After(3, go) end end; go()
end
function T.lootFirst(who, rest)
  local from, n, name = rest:match("^([^;]+);(%d+);(.*)$"); n = tonumber(n); if not n or not T.on() or not T.member(who) or T.lootMaster() ~= true or not isOfficer(whoami) or db.map.noauto then return end
  T.bodies = T.bodies or {}; C_Timer.After(12, function() if T.bodies[from] then return end; T.bodies[from] = true; T.step(who .. " saw " .. name .. " first")
    say(GOLD .. who .. " sees " .. name .. (n > 1 and " and " .. n - 1 .. " more" or "") .. ".|r Open that body, then the rolls start.")
    T.addToast({title = GOLD .. "Loot you haven't opened yet|r", text = GRAY .. name .. (n > 1 and " and " .. n - 1 .. " more" or "") .. "\nOpen that body, then the rolls start.|r", lines = 2, time = 12}) end)
end
-- the game lets no addon message through during a boss fight
function T.bossFight() local ok, v = pcall(function() return IsEncounterInProgress and IsEncounterInProgress() end); if ok and not isSecret(v) and v then return true end; ok, v = pcall(function() return C_ChatInfo.InChatMessagingLockdown and C_ChatInfo.InChatMessagingLockdown() end); return ok and not isSecret(v) and v and true or false end
-- an officer opened the loot of a practice run: one click to the page where the rolls start
T.reminded = -999
function T.remindRoll()
  local m = T.method(); if m == "group" or m == "needbeforegreed" or m == "freeforall" or m == "roundrobin" or m == "personalloot" then return end
  if not T.on() or not isOfficer(whoami) or T.lootMaster() == false or GetTime() - T.reminded < 60 then return end; T.reminded = GetTime()
  local n = #T.window; say(GOOD .. n .. (n == 1 and " drop|r" or " drops|r") .. " to roll for. Open /uncapped, press Testing and click a drop, then everybody gets the roll window.")
  toasts[#toasts + 1] = {title = GOOD .. n .. (n == 1 and " drop" or " drops") .. " to roll for|r", text = GRAY .. "Click here, then click a drop.\nThat opens the roll for everybody.|r", lines = 2, time = 15, click = function() if not T.openTesting then T.toggle() end; if T.openTesting then T.openTesting() end end}; T.toast()
end
function T.member(name)                      -- the name in a /roll line can be short
  if not name or isSecret(name) then return end; name = short(name); local hit, many
  if IsInRaid() then for i = 1, GetNumGroupMembers() do local n = short((GetRaidRosterInfo(i))); if n == name then return n end; if n and n:match("^%S+") == name then many = hit ~= nil; hit = n end end; return not many and hit or nil end
  for i = 0, GetNumGroupMembers() - 1 do local n = i == 0 and whoami or short(UnitName("party" .. i)); if n == name then return n end; if n and n:match("^%S+") == name then many = hit ~= nil; hit = n end end
  return not many and hit or nil
end
---------------------------------------------------------------- consumables
-- Raids and practice runs only: who had a flask, elixirs and food on right before each pull. The game hides buffs during a fight, so this looks between fights, a few people per second.
-- Potions and weapon oils can only be seen by the player's own copy. It tells the raid after the fight: E;boss;oil on the weapon;what was used.
-- Officers see everybody, everyone else sees only their own line. It stays on this PC, the website doesn't get it.
local EAT = {}
for id in ("17626 17627 17628 17629 1293740 1293741 1293742 1293743"):gmatch("%d+") do EAT[tonumber(id)] = "f" end
for id in ("3593 10667 10668 10669 10692 10693 11328 11334 11348 11349 11371 11390 11396 11405 11474 16323 16325 16326 16327 16329 17038 17535 17537 17538 17539 21920 22790 24361 24363 25722 25804 1250918 1250920 1250925 1250926 1250928 1250931 1250932 1250940 1250941 1250948 1250972 1250978 1250979 1250981 1250984 1250985 1250986 1250989 1310077"):gmatch("%d+") do EAT[tonumber(id)] = "e" end
T.BUFF = {["Power Word: Fortitude"] = "Fortitude", ["Prayer of Fortitude"] = "Fortitude", ["Mark of the Wild"] = "Mark of the Wild", ["Gift of the Wild"] = "Mark of the Wild", ["Arcane Intellect"] = "Intellect", ["Arcane Brilliance"] = "Intellect", ["Divine Spirit"] = "Spirit", ["Prayer of Spirit"] = "Spirit"}
T.BLESS = {Kings = true, Might = true, Wisdom = true, Sanctuary = true, Light = true}
T.ate = {}
function T.watching() return rec ~= nil and (not dungeon or T.on()) end
function T.buffs(unit)                       -- nil = can't tell. Never guess: somebody far away or dead must not look like somebody without food
  local seen, dead = UnitIsVisible(unit), UnitIsDeadOrGhost(unit); if isSecret(seen) or not seen or isSecret(dead) or dead then return end
  local o = {t = GetTime(), e = {}}
  for i = 1, 60 do
    local a = C_UnitAuras.GetAuraDataByIndex(unit, i, "HELPFUL"); if isSecret(a) then return end; if a == nil then break end
    if look(a) == "hidden" or isSecret(a.spellId) or isSecret(a.name) then return end
    local kind, name = EAT[a.spellId], tostring(a.name)
    if kind == "f" or not kind and name:find("^Flask of") then o.f = name elseif kind == "e" or not kind and name:find("Elixir") then o.e[#o.e + 1] = name elseif name:find("^Well Fed") and not name:find("XP") then o.d = true end
    o.b = o.b or {}; local buff, bless = T.BUFF[name], name:match("^Blessing of (%a+)") or name:match("^Greater Blessing of (%a+)"); if buff then o.b[buff] = true elseif bless and T.BLESS[bless] then o.b["+" .. bless] = true end
    if unit == "player" and rec then rec.mybuffs = rec.mybuffs or {}; rec.mybuffs[name] = a.spellId end
  end
  table.sort(o.e); return o
end
function T.oil() local ok, on = pcall(GetWeaponEnchantInfo); if ok and not isSecret(on) then return on and true or false end end
function T.lookAt(i)
  local unit, n; if IsInRaid() then unit = "raid" .. i; n = short((GetRaidRosterInfo(i))) else unit = i == GetNumGroupMembers() and "player" or "party" .. i; n = unit == "player" and whoami or short(UnitName(unit)) end
  if not n then return end; if n == whoami then unit = "player" end
  local ok, o = pcall(T.buffs, unit); if n == whoami and ok and o then o.w = T.oil() end; T.ate[n] = ok and o or nil
end
local spot = 0
function T.round()                           -- five people per second, so forty take eight seconds
  if not T.watching() then T.going = nil; return end; C_Timer.After(1, T.round)
  local n = GetNumGroupMembers(); if InCombatLockdown() or isSecret(n) or n < 1 then return end
  for _ = 1, math.min(5, n) do spot = spot % n + 1; T.lookAt(spot) end
  if spot <= 5 then refresh() end
end
function T.startLooking() if not T.going and T.watching() then T.going = true; T.ate = {}; T.round() end end
-- your own potions, runes, healthstones: what is gone from your bags after the fight
local function usables()
  local o = {}
  for bag = 0, 4 do for slot = 1, C_Container.GetContainerNumSlots(bag) do
    local x = C_Container.GetContainerItemInfo(bag, slot)
    if x and not isSecret(x) and look(x.itemID) == "ok" and look(x.stackCount) == "ok" then
      local _, _, _, _, _, class, sub = C_Item.GetItemInfoInstant(x.itemID)
      if class == 0 and sub ~= 5 then local name = type(x.hyperlink) == "string" and x.hyperlink:match("%[(.-)%]") or "item " .. x.itemID; name = name:gsub("[:;,]", ""); o[name] = (o[name] or 0) + x.stackCount end
    end
  end end
  return o
end
function T.pullStart()
  if not T.watching() then T.before = nil; return end
  T.before = {}; for n, x in pairs(T.ate) do if GetTime() - x.t <= 120 then T.before[n] = {f = x.f, e = #x.e > 0 and table.concat(x.e, ", ") or nil, n = #x.e, d = x.d, w = x.w} end end
  local ok, u = pcall(usables); T.had = ok and u or nil
end
function T.pullEnd(b)
  if not T.before or not T.watching() then return end
  b.con = T.before; T.before = nil; local had, tries = T.had, 0; T.had = nil
  C_Timer.After(2, function()
    local ok, is = pcall(usables); if not had or not ok then return end
    local used = {}; for name, n in pairs(had) do local gone = n - (is[name] or 0); if gone > 0 and gone < 20 then used[#used + 1] = name .. ":" .. gone end end; table.sort(used)
    local text, me = table.concat(used, ","):sub(1, 200), b.con[whoami] or {n = 0, no = true}; b.con[whoami] = me; me.p = text; refresh()
    local function go() tries = tries + 1; local to = T.runChannel(); if to and send(to, "E;" .. b.e .. ";" .. (me.w and 1 or 0) .. ";" .. text) ~= "ok" and tries < 6 then C_Timer.After(20, go) end end
    C_Timer.After(math.random(1, 6), go)
  end)
end
function T.heardUse(who, rest)
  if not T.watching() or not T.member(who) then return end; local e, w, p = rest:match("^(%d+);(%d);(.*)$"); e = tonumber(e); if not e then return end
  for i = #rec.bosses, math.max(1, #rec.bosses - 2), -1 do local b = rec.bosses[i]; if b.e == e and now() - b.t < 200 then b.con = b.con or {}; local x = b.con[who] or {n = 0, no = true}; b.con[who] = x; x.w, x.p = w == "1", p:sub(1, 200); refresh(); return end end
end
-- one run, added up: how often somebody was ready before a pull
function T.consumed(r)
  local sum, order = {}, {}
  for _, b in ipairs(r.bosses) do for n, x in pairs(b.con or {}) do
    local s = sum[n]; if not s then s = {n = n, k = 0, f = 0, d = 0, e = 0, any = 0, p = 0, own = 0, items = {}}; sum[n] = s; order[#order + 1] = s end
    if not x.no then s.k = s.k + 1; if x.f then s.f = s.f + 1 end; if x.d then s.d = s.d + 1 end; s.e = s.e + (x.n or 0); if x.f or (x.n or 0) > 0 then s.any = s.any + 1 end end
    if x.p then s.own = s.own + 1; for name, c in x.p:gmatch("([^,]+):(%d+)") do s.p = s.p + tonumber(c); s.items[name] = (s.items[name] or 0) + tonumber(c) end end
  end end
  local function part(s) return s.k > 0 and (s.any + s.d) / s.k or 9 end
  table.sort(order, function(a, b) local x, y = part(a), part(b); if x ~= y then return x < y end; return a.n < b.n end); return order
end
function T.sees(n) return n == whoami or T.officer(whoami) end
-- after a ready check: one line in an officer's own chat
function T.ready()
  if not T.watching() or not T.officer(whoami) or InCombatLockdown() then return end
  local none, food, far = {}, {}, 0
  for i = 1, GetNumGroupMembers() do T.lookAt(i); local n = IsInRaid() and short((GetRaidRosterInfo(i))) or i == GetNumGroupMembers() and whoami or short(UnitName("party" .. i)); local x = n and T.ate[n]
    if n and not x then far = far + 1 elseif x then if not x.f and #x.e == 0 then none[#none + 1] = n end; if not x.d then food[#food + 1] = n end end end
  table.sort(none); table.sort(food); refresh()
  local buff, order = {}, {}; if T.buffCheck then for _, p in ipairs((T.buffCheck())) do for _, w in ipairs(p.no) do if w ~= "Food" and w ~= "Flask" then if not buff[w] then buff[w] = {}; order[#order + 1] = w end; table.insert(buff[w], p.n:match("^%S+") or p.n) end end end end
  if #order > 0 then for i, w in ipairs(order) do table.sort(buff[w]); order[i] = w .. ": " .. (#buff[w] > 6 and #buff[w] .. " people" or table.concat(buff[w], ", ")) end; say("missing buffs (only you see this). " .. table.concat(order, ". ") .. ". To tell the raid: Current raid, Raid buffs.") end
  if #none + #food == 0 then return say("ready check: everybody " .. (far > 0 and "in sight " or "") .. "has food and a flask or elixir." .. (far > 0 and " " .. far .. " too far away or dead." or "")) end
  say("ready check (only you see this)." .. (#none > 0 and " No flask or elixir: " .. table.concat(none, ", ") .. "." or "") .. (#food > 0 and " No food: " .. table.concat(food, ", ") .. "." or "") .. (far > 0 and " Too far away or dead: " .. far .. "." or ""))
end
local rollLine
function T.rolled(text)
  local v = T.open; if isSecret(text) then if v then v.hidden = (v.hidden or 0) + 1 elseif rec and not dungeon then rec.hiddenRolls = (rec.hiddenRolls or 0) + 1 end; return end; if not v and (not rec or dungeon) then return end
  rollLine = rollLine or "^" .. (RANDOM_ROLL_RESULT or "%s rolls %d (%d-%d)"):gsub("[%^%$%(%)%.%[%]%*%+%-%?]", "%%%0"):gsub("%%s", "(.-)"):gsub("%%d", "(%%d+)") .. "$"
  local who, n, low, high = text:match(rollLine); who = T.member(who)
  if who and rec and not dungeon then rec.typed = rec.typed or {}; if #rec.typed < 600 then rec.typed[#rec.typed + 1] = {t = now(), n = who, r = tonumber(n), a = tonumber(low), b = tonumber(high)} end end      -- raids: every /roll, in your file only
  if not who or not v then return end; local plain = low == "1" and high == "100"; n = tonumber(n)
  if v.lo and v.lo > 0 then                      -- several items at once: every item has its own hundred, so a roll always belongs to one item
    if plain then if who == whoami then say(WARN .. "Several items are up, so a /roll by hand doesn't count. Use the Roll buttons.|r") end; return end
    v = nil; for _, x in ipairs(T.live) do if low == tostring(x.lo + 1) and high == tostring(x.lo + 100) then v = x end end; if not v then return end; n = n - v.lo
  elseif not plain then return end
  if v.got[who] then return end                  -- the first roll counts
  if not T.may(v, who) then v.out = v.out or {}; v.out[who] = v.out[who] or n; return end      -- not on the list: written down, doesn't count
  v.got[who] = n; T.paint(); T.early(v)
end
-- everybody who may roll has rolled or passed: no need to wait. Only when all copies here know this rule
function T.early(v)
  if v.early or v.done or not T.fast(v.k and "0.20.0" or "0.19.1") or (v.all and not v.k) then return end
  local any, open, names = false, false, {whoami}; for _, u in ipairs(T.others()) do names[#names + 1] = short(UnitName(u)) end
  if not v.k and #T.reserved(v.id) == 0 then return end
  for _, x in ipairs(names) do if T.may(v, x) then any = true; if not v.got[x] and not (v.passes and v.passes[x]) then open = true end end end
  if any and not open then v.early = true; C_Timer.After(1.5, function() T.finish(v) end) end
end
function T.reserved(id) local l = T.list(); return l and l.sr[id] or {} end
function T.fast(least) for _, u in ipairs(T.others()) do local n = short(UnitName(u)); local c = n and db.mates[n]; if not c or verNum(c.tv or c.v) < verNum(least) then return false end end; return true end
function T.may(v, who) if v.only then return v.only[who] == true end; if v.all then return true end; local sr = T.reserved(v.id); if #sr == 0 then return true end; for _, n in ipairs(sr) do if n == who then return true end end; return false end
-- points from earlier practice runs. They come with the list from uncapped.win and are added to the roll
function T.points(id, name, l) l = l or T.list(); return l and l.pts and l.pts[id] and l.pts[id][name] or 0 end
local function total(x) return x.r + (x.p or 0) end
function T.total(v) for _, x in ipairs(v.res) do if x.n == v.w then return total(x) end end; return "?" end
local function rollText(x) return x.r .. ((x.p or 0) > 0 and " +" .. x.p .. " = " .. total(x) or "") end
T.rollText = rollText
-- what everybody who reserved it starts the next run with: won = back to 0, rolled and lost = more, didn't drop or didn't roll = the same
function T.after(r, id, name, l)
  local p, seen = T.points(id, name, l), nil
  for _, v in ipairs(r and r.open or {}) do if v.i == id and not v.tie then for _, x in ipairs(v.res) do if x.n == name then
    if v.w == name then p, seen = 0, "won" elseif x.sr and not seen then p, seen = p + (l and l.step or 3), "lost" end end end end end
  return p, seen
end
function T.order(v)
  local sr, o = {}, {}; if not v.all then for _, n in ipairs(T.reserved(v.id)) do sr[n] = true end end      -- open for everybody: no reserve and no points, the highest roll wins
  for n, x in pairs(v.got) do local p = sr[n] and T.points(v.id, n) or 0; o[#o + 1] = {n = n, r = x, sr = sr[n], p = p > 0 and p or nil} end
  table.sort(o, function(a, b) if (a.sr or false) ~= (b.sr or false) then return a.sr and true or false end; if total(a) ~= total(b) then return total(a) > total(b) end; return a.n < b.n end); return o
end
function T.finish(v)
  if v.done or (not v.k and T.open ~= v) then return end; v.done = true; T.open = nil; T.mine = nil
  for i = #T.live, 1, -1 do if T.live[i] == v then table.remove(T.live, i) end end; if v.k then T.open = T.live[1] end
  local o = T.order(v); local tie = o[2] and total(o[1]) == total(o[2]) and o[1].sr == o[2].sr
  if tie then v.tied = {}; for _, x in ipairs(o) do if total(x) == total(o[1]) and x.sr == o[1].sr then v.tied[x.n] = true end end; T.ties[v.id] = {who = v.tied, t = now()} end
  v.res, v.won = o, not tie and o[1] and o[1].n or nil; if rec then rec.open = rec.open or {}; rec.open[#rec.open + 1] = {t = v.t, i = v.id, n = v.name, by = v.by, res = o, w = v.won, tie = tie or nil, hidden = v.hidden, all = v.all, out = v.out} end
  T.note = tie and WARN .. "Tie: " .. o[1].n .. " and " .. o[2].n .. " (" .. total(o[1]) .. "). Roll again.|r" or v.won and GOOD .. v.won .. " wins|r " .. GRAY .. "with " .. rollText(o[1]) .. (o[1].sr and " (reserved it)" or "") .. "|r" or GRAY .. (not v.all and #T.reserved(v.id) > 0 and "Nobody who reserved it rolled. The loot master decides." or "Nobody rolled. " .. (T.deText and T.deText() or "It can be disenchanted.")) .. "|r"
  say(v.name .. ": " .. T.note); T.last = v
  if not tie then for _, x in ipairs(o) do if x.n == whoami and x.sr then local p, how = T.after(rec, v.id, whoami, T.list()); T.mine = how == "won" and GRAY .. "You got it, so your points on it go back to 0.|r" or GOLD .. "You have +" .. p .. " on it for the next run.|r"; say(v.name .. ": " .. T.mine) end end end
  v.note, v.mine = T.note, T.mine; T.step("done: " .. v.name .. ", " .. (v.won or v.tied and "tie" or "nobody")); T.award(v)
  T.paint(); C_Timer.After(8, function() if T.pop and not T.open and T.last == v then T.pop:Hide() end end); refresh()
end
T.live, T.ties = {}, {}
function T.tieFor(v) local t = T.ties[v.id]; if t and now() - t.t < 120 then v.only = t.who end; T.ties[v.id] = nil end
-- all drops at once (0.20.0). O;roll;number;how many;seconds;a or s;item ID;item name. a = everybody may roll, s = the people who reserved it
function T.addRoll(rid, k, total, secs, all, id, name, by)
  if not T.on() then return end; local b = T.batch
  if not b or b.rid ~= rid then while T.live[1] do T.finish(T.live[1]) end; if T.open then T.finish(T.open) end; b = {rid = rid, list = {}, ends = GetTime() + secs, secs = secs, many = total > 1}; T.batch = b; T.pass, T.note, T.mine = nil, nil, nil end
  if b.list[k] then return b.list[k] end
  local v = {rid = rid, k = k, lo = b.many and k * 100 or 0, many = b.many, id = id, name = name, by = by, t = now(), ends = b.ends, secs = b.secs, got = {}, passes = {}, all = all or nil}; T.tieFor(v)
  b.list[k] = v; T.live[#T.live + 1] = v; T.open = T.live[1]; T.paint(); C_Timer.After(math.max(1, b.ends - GetTime()) + 2, function() T.finish(v) end); refresh(); return v
end
function T.batchHeard(who, rest)
  local rid, k, total, secs, all, id, name = rest:match("^(%d+);(%d+);(%d+);(%d+);([as]);(%d+);(.*)$"); k, total, secs = tonumber(k), tonumber(total), tonumber(secs)
  if not rid or k < 1 or k > 10 or total > 10 or secs > 120 or not isOfficer(who) or not T.member(who) then return end
  if not T.on() then local why = T.whyNot(); save("Roll window", "closed", why); say(WARN .. who .. " opened a roll for " .. name .. ", but it can't open here: " .. why .. ".|r"); return end
  T.addRoll(rid, k, total, secs, all == "a", tonumber(id), name, who)
end
function T.passHeard(who, rest) local rid, k = rest:match("^(%d+);(%d+)$"); if not T.member(who) then return end; for _, v in ipairs(T.live) do if v.rid == rid and v.k == tonumber(k) then v.passes[who] = true; T.paint(); T.early(v); return end end end
function T.passOn(v) if not v or v.done or v.got[whoami] then return end; T.pass = v; v.passed = true; if v.k then v.passes[whoami] = true; send(T.runChannel() or "PARTY", "F;" .. v.rid .. ";" .. v.k); T.paint(); T.early(v) end end
function T.press(v) if v and not v.done and not v.got[whoami] and not v.pressed and T.may(v, whoami) then v.pressed = true; T.pressed = v; T.paint(); RandomRoll((v.lo or 0) + 1, (v.lo or 0) + 100) end end
---------------------------------------------------------------- the winner gets the item
-- Practice runs, only in the copy of the loot master (an officer), only items that were rolled for and only to the winner of that roll.
T.owed = {}
function T.award(v)
  if not v.won or db.map.nogive or not isOfficer(whoami) or T.lootMaster() ~= true or not T.on() then return end
  local from; for _, l in ipairs(T.window or {}) do if l.i:match("item:(%d+)") == tostring(v.id) then from = from or l.from end end
  T.owed[#T.owed + 1] = {id = v.id, name = v.name, who = v.won, t = now(), tries = 0, from = v.from or from}; T.hand()
end
function T.stuck(x, why)
  T.step("not handed over: " .. x.name .. ", " .. why); if x.told == why then return end; x.told = why; say(WARN .. x.name .. " goes to " .. x.who .. ", but " .. why .. "|r")
  toasts[#toasts + 1] = {title = GOLD .. x.name .. " for " .. x.who .. "|r", text = GRAY .. "It didn't go through yet.\nClick here to try again.|r", lines = 2, time = 15, click = function() x.tries, x.told = 0, nil; T.hand() end}; T.toast()
end
function T.hand()
  if T.giving or not GiveMasterLoot or not GetMasterLootCandidate then return end
  for i = #T.owed, 1, -1 do if now() - T.owed[i].t > 1800 then table.remove(T.owed, i) end end
  for _, x in ipairs(T.owed) do if x.tries < 3 then
    local slot; for i = 1, GetNumLootItems() or 0 do local link = GetLootSlotLink(i); local ok, g = pcall(function() return (GetLootSourceInfo(i)) end); local same = not x.from or not ok or isSecret(g) or type(g) ~= "string" or g == x.from      -- the same body, not the same item from a later one
      if not slot and same and not isSecret(link) and type(link) == "string" and link:match("item:(%d+)") == tostring(x.id) then slot = i end end
    if slot then
      local to, some; for i = 1, 40 do local ok, a, b = pcall(GetMasterLootCandidate, slot, i); local n = ok and short(a, b); if n then some = true; if n == x.who or T.member(n) == x.who then to = i; break end end end
      if to then
        x.tries = x.tries + 1; T.giving = {x = x, slot = slot}; T.gave = T.gave or {}; T.gave[x.id] = GetTime(); local mine = T.giving; local ok, err = pcall(GiveMasterLoot, slot, to); save("Give to the winner", ok and "ok" or "blocked", clean(err))
        C_Timer.After(4, function() if T.giving == mine then T.giving = nil; if x.tries >= 2 then x.tries = 3; T.stuck(x, "the game didn't let it through. Full bags, too far away, or they already have it.") end; T.hand() end end); return
      elseif some then T.stuck(x, "they are too far away or can't get loot from this one.")
      elseif not x.list then x.list = true; if LootSlot then pcall(LootSlot, slot) end; C_Timer.After(0.7, function() if MasterLooterFrame and MasterLooterFrame.Hide then pcall(MasterLooterFrame.Hide, MasterLooterFrame) end; T.hand() end); return      -- the game fills the list of names when it is opened once
      else x.list = nil; T.stuck(x, "the game doesn't show who can get it. Give it by hand.") end
    elseif not x.wait then x.wait = true; say(GOLD .. x.name .. " goes to " .. x.who .. ".|r Open the loot again and it is handed over. If you already have it, trade it.") end
  end end
end
function T.given(slot)                       -- LOOT_SLOT_CLEARED: it arrived
  local g = T.giving; if not g or g.slot ~= slot then return end; T.giving = nil
  for i, x in ipairs(T.owed) do if x == g.x then table.remove(T.owed, i); break end end; say(GOOD .. g.x.name .. " handed to " .. g.x.who .. ".|r"); C_Timer.After(0.3, T.hand)
end
function T.begin(rid, id, secs, name, by)
  if T.open or not T.on() then return end
  local v = {rid = rid, id = id, name = name, by = by, t = now(), ends = GetTime() + secs, secs = secs, got = {}, all = secs == 25 or nil}; 
  T.tieFor(v)      -- a tie: only those people roll again
  T.manual(id); T.open, T.pass, T.note, T.mine = v, nil, nil, nil
  T.paint(); C_Timer.After(secs + 2, function() T.finish(v) end); refresh()          -- 2 extra seconds for slow connections
end
function T.heard(who, rest) local rid, id, secs, name = rest:match("^(%d+);(%d+);(%d+);(.*)$"); secs = tonumber(secs); if not rid or secs > 120 or not isOfficer(who) or not T.member(who) then return end
  if not T.on() then local why = T.whyNot(); save("Roll window", "closed", why); say(WARN .. who .. " opened a roll for " .. name .. ", but it can't open here: " .. why .. ".|r"); return end
  if T.open and T.open.rid ~= rid and T.open.by == who then T.finish(T.open) end      -- the officer is already at the next one
  T.begin(rid, tonumber(id), secs, name, who) end
-- never stay silent: say what is missing
function T.whyNot()
  if not rec or not dungeon then return "you are not inside the dungeon" end; if not T.list() then return "the soft reserve list isn't here yet" end
  for _, u in ipairs(T.others()) do if not T.inGuild(u) then return (short(UnitName(u)) or "somebody") .. " is not in the guild" end end; return "the group is too big or too small"
end
-- the loot master (an officer) opened the loot: the rolls start by themselves, all items at once when everybody here has 0.20.0, else one after the other.
-- First only the people who reserved it. Nobody rolled = open for everybody. The winner gets it from the loot master's copy (T.hand).
do local queue, started, running, driving = {}, {}, false, false
function T.manual(id) T.dropChoice(id); if driving then return end; for i, x in ipairs(queue) do if x.id == id and not x.asked and not x.v then table.remove(queue, i); return end end end
-- somebody got it already (handed out by hand): no roll for it
function T.handedOut(id, who)
  if not (T.gave and T.gave[id] and GetTime() - T.gave[id] < 20) then T.dropChoice(id) end
  if who == whoami or (T.gave and T.gave[id] and GetTime() - T.gave[id] < 20) then return end
  for i, x in ipairs(queue) do if x.id == id and not x.asked and not x.v then table.remove(queue, i); T.step("no roll, " .. who .. " has it: " .. x.name); say(GRAY .. "No roll for " .. x.name .. ", it was handed out already.|r"); return end end
end
local function here(id) for _, n in ipairs(T.reserved(id)) do if T.member(n) then return true end end; return false end
-- nobody here reserved it, so no reserve decides: the loot master does, or lets everybody roll (Give.lua)
local function toChoice(y, why) y.v, y.asked, y.all, y.ml, y.tries = nil, nil, nil, nil, nil; if not y.on then y.on = true; started[y.key] = (started[y.key] or 0) + 1 end; T.step("loot master decides: " .. y.name); T.addChoice(y, why) end
local step
function T.rollForAll(y) y.all, y.ml = true, true; queue[#queue + 1] = y; if not running then running = true; C_Timer.After(0.5, step) end end
function step()
  if db.map.noauto then queue, running = {}, false; return end
  if not T.on() then                             -- somebody is reloading or far away for a moment: wait, don't forget the drops
    T.off = (T.off or 0) + 1; if T.off == 1 then T.step("waiting: " .. T.whyNot()) end
    if T.off > 45 then T.off = nil; queue, running = {}, false; T.step("gave up"); say(WARN .. "The rolls stopped: " .. T.whyNot() .. ". Open the loot again to start them.|r"); return end; C_Timer.After(2, step); return end; T.off = nil
  if T.open then C_Timer.After(1, step); return end
  for i = #queue, 1, -1 do local y = queue[i]; if not y.v and not y.asked and not y.ml and not here(y.id) then table.remove(queue, i); toChoice(y, #T.reserved(y.id) > 0 and "Reserved, but by nobody who is here." or "Nobody reserved this.") end end
  local x = queue[1]; if not x then running = false; return end
  if not x.v and not x.asked and T.bossFight() then if not T.held then T.held = true; T.step("waiting: boss fight"); say(GOLD .. #queue .. (#queue == 1 and " roll waits" or " rolls wait") .. " until the boss fight is over.|r") end; C_Timer.After(3, step); return end; T.held = nil
  if x.v or (not x.asked and T.fast("0.20.0")) then          -- all at once
    if x.v then local rest = {}
      for _, y in ipairs(queue) do local v = y.v; y.v = nil
        if not v then rest[#rest + 1] = y elseif v.tied and (y.ties or 0) < 3 then y.ties = (y.ties or 0) + 1; rest[#rest + 1] = y elseif not v.won and not v.tied and (not v.all or y.ml) then toChoice(y, v.all and "Nobody rolled." or "Nobody who reserved it rolled.") end end
      queue = rest; C_Timer.After(5, step); return end
    local n, rid = math.min(6, #queue), tostring(math.random(100000, 999999)); local secs = 15 + 3 * (n - 1)
    for k = 1, n do local y = queue[k]; if #T.reserved(y.id) > 0 and not here(y.id) then y.all = true end
      local state, note = send(T.runChannel() or "PARTY", ("O;%s;%d;%d;%d;%s;%d;%s"):format(rid, k, n, secs, y.all and "a" or "s", y.id, y.name:sub(1, 60))); save("Open a roll", state, note)
      if state ~= "ok" then T.step("not sent: " .. y.name .. ", " .. state); break end; y.v = T.addRoll(rid, k, n, secs, y.all, y.id, y.name, whoami); if y.v then y.v.from = y.from; if not y.on then y.on = true; started[y.key] = (started[y.key] or 0) + 1 end end; T.step((y.v and "roll: " or "roll failed: ") .. y.name .. (y.all and " for everybody" or "")) end
    if queue[1] and not queue[1].v then x.tries = (x.tries or 0) + 1; if x.tries > 12 then queue, running = {}, false; say("couldn't start the rolls. Press Testing and click a drop."); return end end
    C_Timer.After(queue[1].v and 2 or 5, step); return
  end
  if x.asked then
    local v = T.last; x.asked = nil; x.ties = x.ties or 0
    if v and v.id == x.id and v.tied and x.ties < 3 then x.ties = x.ties + 1
    elseif v and v.id == x.id and not v.won and not v.tied and (not x.all or x.ml) then table.remove(queue, 1); toChoice(x, v.all and "Nobody rolled." or "Nobody who reserved it rolled.")
    else table.remove(queue, 1) end
    C_Timer.After(4, step); return
  end
  if #T.reserved(x.id) > 0 and not here(x.id) then x.all = true end      -- nobody who reserved it is in the group
  driving = true; local ok = T.ask(x.id, x.name, x.all, true); driving = false
  if ok then x.asked = true; T.step("roll: " .. x.name); if not x.on then x.on = true; started[x.key] = (started[x.key] or 0) + 1 end; if T.open then T.open.from = x.from end; C_Timer.After(2, step) else x.tries = (x.tries or 0) + 1; if x.tries > 12 then table.remove(queue, 1); say("couldn't start the roll for " .. x.name .. ". Press Testing and click it.") end; C_Timer.After(5, step) end
end
function T.auto(cand)
  if db.map.noauto or not T.on() or not isOfficer(whoami) then return false end
  local mine = T.lootMaster(); local m = T.method(); if mine == false or (mine == nil and cand ~= "ok") or not (m == "master" or m == "masterlooter") then return false end
  local count, new = {}, 0
  for _, l in ipairs(T.window) do local id, name = l.i:match("item:(%d+).-%[(.-)%]"); id = tonumber(id); local ok, q = pcall(C_Item.GetItemQualityByID, id)
    if id and (#T.reserved(id) > 0 or not ok or isSecret(q) or not q or q >= 3) then
      local key = (l.from or "b" .. #rec.bosses) .. ":" .. id; count[key] = (count[key] or 0) + 1
      local have = started[key] or 0; for _, y in ipairs(queue) do if y.key == key and not y.on then have = have + 1 end end
      if count[key] > have then queue[#queue + 1] = {id = id, name = name, from = l.from, key = key}; new = new + 1; T.step("next: " .. name) end
    end end
  if new > 0 then say(GOOD .. new .. (new == 1 and " drop|r" or " drops|r") .. ". Reserved ones are rolled for by themselves, the rest comes to you." .. (db.map.nogive and " You hand out the items." or " Keep the loot open, the winners get their items by themselves.")) end
  T.choiceBack(); if #queue > 0 and not running then running = true; C_Timer.After(2, step) end; return true
end end
function T.ask(id, name, all, auto)                -- an officer clicked a drop. all = everybody may roll, also without a reserve
  if T.open or not isOfficer(whoami) or not T.on() then return end
  local rid = tostring(math.random(100000, 999999)); local new = T.fast("0.20.0"); local state, note
  if new then state, note = send(T.runChannel() or "PARTY", ("O;%s;1;1;15;%s;%d;%s"):format(rid, all and "a" or "s", id, name:sub(1, 60)))
  else state, note = send(T.runChannel() or "PARTY", ("V;%s;%d;%d;%s"):format(rid, id, all and 25 or 15, name:sub(1, 60))) end
  save("Open a roll", state, note); if state ~= "ok" then if not auto then say("the game blocks addon messages right now. Try again after the fight.") end; return end
  if new then T.manual(id); T.addRoll(rid, 1, 1, 15, all, id, name, whoami) else T.begin(rid, id, all and 25 or 15, name, whoami) end; return T.open ~= nil
end

T.current = currentList
-- the list is locked and you are not on it
function T.locked(l) return l.id:sub(1, 1) == "t" or now() >= T.lockTime(l.pull) end
function T.noReserve(l) if not l or not next(l.sr) then return end;      -- nobody reserved anything: nothing to warn about
  for _, who in pairs(l.sr) do for _, n in ipairs(who) do if n == whoami then return end end end
  if l.id:sub(1, 1) ~= "t" then return T.locked(l) and "Soft reserves are locked and you have none. You can still roll, after the reserves in your step." or "You have no soft reserve yet. Pick yours on uncapped.win before they lock." end
  return T.locked(l) and "Soft reserves are locked. You have no SR for this run, so rolls may not be available to you." or "You have no SR yet. Pick yours on uncapped.win before they lock." end
local noted = {}
function T.noteReserve()
  local l = currentList(); if not l or not rec or raidKey(rec.raid) ~= raidKey(l.raid) or math.abs(l.pull - now()) > 43200 or noted[l.id] or not T.locked(l) then return end; local t = T.noReserve(l); if not t then return end
  noted[l.id] = true; say(WARN .. t .. "|r"); toasts[#toasts + 1] = {title = WARN .. "No soft reserve|r", text = GRAY .. "They are locked for " .. l.raid .. ". " .. (l.id:sub(1, 1) == "t" and "Rolls\nmay not be available to you.|r" or "You can\nstill roll, after the reserves.|r"), lines = 2, time = 12, click = T.toggle}; T.toast()
end
 usedList = currentList; afterRaid = function() offerRaids(5, 60) end
local incoming = {}
function onList(kind, who, rest)
  if kind == "S" then
    local id, made, sum, test = rest:match("^(%w+);(%d+);(%d+)(;?t?)$"); made = tonumber(made); if not id or test == ";t" and not (isOfficer(whoami) and isOfficer(who)) then return end
    same[id] = same[id] or {}; same[id][who] = made .. ":" .. sum; refresh()
    local mine = db.lists[id]
    if mine and mine.made == made and mine.sum ~= sum and not warned[who .. id] then warned[who .. id] = true; say("|cffff4040WARNING:|r " .. who .. " has a soft reserve list that was changed. Theirs: " .. sum .. ", yours: " .. mine.sum .. ". Compare with uncapped.win.") end
    if (not mine or mine.made < made) and (asked[id] or -999) < GetTime() - 60 then
      asked[id] = GetTime(); C_Timer.After(math.random(1, 8), function() local m, p = db.lists[id], incoming[id]; if (not m or m.made < made) and not (p and GetTime() - p.at < 10) then send(test == ";t" and "OFFICER" or "GUILD", "Q;" .. id .. ";" .. made) end end)
    elseif mine and mine.made > made then C_Timer.After(math.random(2, 15), function() announce(db.lists[id]) end) end
  elseif kind == "Q" then
    local id = rest:match("^(%w+);"); local l = db.lists[id or ""]
    if l and isOfficer(whoami) then C_Timer.After(math.random(1, 8), function() local p = incoming[id]; if not (p and GetTime() - p.at < 10) then giveList(l) end end) end
  elseif kind == "L" then
    local id, made, n, total, piece = rest:match("^(%w+);(%d+);(%d+);(%d+);(.*)$"); n, total = tonumber(n), tonumber(total); if not n or not total or total > 90 or n < 1 or n > total or not isOfficer(who) then return end      -- only officers can hand out a list
    local p = incoming[id]; if not p or p.made ~= made then p = {made = made, got = 0}; incoming[id] = p end; p.at = GetTime()
    if not p[n] then p[n] = piece; p.got = p.got + 1 end
    if p.got == total then incoming[id] = nil; local l = readList(table.concat(p, "", 1, total)); if l and l.id == id then keepList(l, who) end end
  end
end

-- everybody's professions from the game's own guild list, also without this addon. Read only when the window opens.
local JOB = {[171] = "Alchemy", [164] = "Blacksmithing", [333] = "Enchanting", [202] = "Engineering", [182] = "Herbalism", [165] = "Leatherworking", [186] = "Mining", [393] = "Skinning", [197] = "Tailoring"}
local function guildList()
  local out = {}; if not (C_Club and C_Club.GetGuildClubId) then return out end
  local club = C_Club.GetGuildClubId(); if look(club) ~= "ok" then return out end
  for _, id in ipairs(C_Club.GetClubMembers(club) or {}) do
    local m = C_Club.GetMemberInfo(club, id); local n = m and not isSecret(m) and short(m.name, m.surname)
    if n and not isSecret(m.level) and (m.level or 0) == 60 then
      local class = m.classID and not isSecret(m.classID) and select(2, GetClassInfo(m.classID)) or nil
      out[n] = {c = class, a = not isSecret(m.profession1ID) and JOB[m.profession1ID] or nil, b = not isSecret(m.profession2ID) and JOB[m.profession2ID] or nil}
    end
  end
  return out
end

---------------------------------------------------------------- things the game tells an addon by itself
local EVENTS = {
  ENCOUNTER_START = {"boss ID", "boss name", "difficulty", "size"},
  ENCOUNTER_END = {"boss ID", "boss name", "difficulty", "size", "killed or wiped"},
  BOSS_KILL = {"boss ID", "boss name"},
  CHAT_MSG_LOOT = {"loot text", "who"},
  CHAT_MSG_SYSTEM = {"system text (rolls)"},
  ENCOUNTER_LOOT_RECEIVED = {"boss ID", "item ID", "item link", "amount", "who", "class"},
  LOOT_OPENED = {}, LOOT_READY = {}, LOOT_SLOT_CLEARED = {"slot"}, START_LOOT_ROLL = {"roll ID", "time"}, LOOT_HISTORY_UPDATE_DROP = {"boss ID", "drop ID"}, LOOT_HISTORY_UPDATE_ENCOUNTER = {"boss ID"},
  GROUP_ROSTER_UPDATE = {}, READY_CHECK = {"who asked", "time"}, READY_CHECK_CONFIRM = {"unit", "ready"},
  PLAYER_DEAD = {}, TRADE_SHOW = {}, TRADE_ACCEPT_UPDATE = {"me", "them"}, INSPECT_READY = {"unit"}, CHAT_MSG_ADDON = {"prefix", "data", "channel", "who"},
}
local after = {}
function after.ENCOUNTER_END(id, _, _, _, success) if all(id, success) == "ok" then save("Boss kill or wipe, with boss ID", "ok", "boss " .. tostring(id) .. (success == 1 and " killed" or " wipe")) else save("Boss kill or wipe, with boss ID", "hidden") end end
function after.CHAT_MSG_LOOT(text)
  if isSecret(text) then save("Which item someone looted", "hidden"); return end
  save("Which item someone looted", text:find("|Hitem:") and "ok" or "empty")
end
function after.CHAT_MSG_SYSTEM(text)
  T.rolled(text)
  if isSecret(text) then save("/roll results", "hidden") elseif text:find("%(%d+%-%d+%)") then save("/roll results", "ok") end
end
function after.LOOT_SLOT_CLEARED(slot) if not isSecret(slot) then T.given(slot) end end
function after.LOOT_OPENED()
  for _, sec in ipairs({0, 0.7, 2}) do C_Timer.After(sec, function() pcall(T.dropSeen) end) end      -- twice more: a new item can have no name at first
  -- an item this PC has never seen has no name in the first moment: look again a little later
  if T.on() then local mine = {}; T.look3 = mine; for _, sec in ipairs({0.7, 2, 4}) do C_Timer.After(sec, function() if T.look3 == mine and (GetNumLootItems() or 0) > #(T.window or {}) then T.loot() end end) end end
  if T.on() then C_Timer.After(0.5, T.hand) end
  T.loot()
  local n = GetNumLootItems(); if isSecret(n) then save("Items in the loot window", "hidden"); return end
  if n == 0 then return end
  local s = "empty"; for i = 1, n do local x = look(GetLootSlotLink(i)); if x == "hidden" then s = x break elseif x == "ok" then s = x end end
  save("Items in the loot window", s, n .. " slots")
end
function after.LOOT_HISTORY_UPDATE_DROP(boss, drop)
  local ok, d = pcall(C_LootHistory.GetSortedInfoForDrop, boss, drop); if not ok or look(d) ~= "ok" then save("Loot roll: item", ok and look(d) or "blocked"); return end
  save("Loot roll: item", look(d.itemHyperlink)); if look(d.winner) == "ok" then save("Loot roll: winner", look(d.winner.playerName)) elseif isSecret(d.winner) then save("Loot roll: winner", "hidden") end
end
function after.INSPECT_READY()
  if not inspecting then return end
  local unit, n, hid = inspecting, 0, false; inspecting = nil
  for slot = 1, 19 do local s = look(GetInventoryItemLink(unit, slot)); if s == "ok" then n = n + 1 elseif s == "hidden" then hid = true end end
  save("Someone else's gear (inspect)", hid and "hidden" or n > 0 and "ok" or "empty", n .. " items")
end
function after.CHAT_MSG_ADDON(_, text, channel, who) onMessage(text, channel, who) end
function after.TRADE_SHOW() onTrade("TRADE_SHOW") end
function after.TRADE_ACCEPT_UPDATE() onTrade("TRADE_ACCEPT_UPDATE") end

---------------------------------------------------------------- run
local running
local function run(reason)
  if running then return end; running = true
  local place = where()
  for _, t in ipairs(tests) do
    local ok, state, note = pcall(t.fn)
    if ok then save(t.name, state or "empty", note, place) else save(t.name, "error", clean(state), place) end
  end
  pcall(tryInspect)
  db.runs = (db.runs or 0) + 1; db.last = date("%Y-%m-%d %H:%M"); running = false
end
local last = {}
local function later(seconds) local _, kind = IsInInstance(); if isSecret(kind) or kind ~= "raid" then return end; C_Timer.After(seconds, function() local p = where(); if last[p] and GetTime() - last[p] < 45 then return end; last[p] = GetTime(); run() end) end

local function report()
  local out = {"UNCAPPED ADDON " .. VERSION, "Game " .. tostring((GetBuildInfo())) .. " (" .. tostring((select(2, GetBuildInfo()))) .. "), interface " .. tostring((select(4, GetBuildInfo()))) .. ", project " .. tostring(WOW_PROJECT_ID),
    "Memory: " .. (UpdateAddOnMemoryUsage and (function() UpdateAddOnMemoryUsage(); return math.floor(GetAddOnMemoryUsage(ADDON)) .. " KB" end)() or "?") .. ", dungeons " .. #db.dungeons .. ", raids " .. #db.raids,
    "Tests run: " .. (db.runs or 0) .. ", last " .. (db.last or "never"), ""}
  local places = {}; for p in pairs(db.places) do places[#places + 1] = p end; table.sort(places)
  for _, p in ipairs(places) do
    out[#out + 1] = "== " .. p:upper() .. " =="
    local names = {}; for n in pairs(db.places[p]) do names[#names + 1] = n end; table.sort(names)
    for _, n in ipairs(names) do
      local t, bits = db.places[p][n], {}
      for _, s in ipairs({"ok", "hidden", "blocked", "error", "empty"}) do if t[s] then bits[#bits + 1] = ({ok = "READABLE", hidden = "HIDDEN", blocked = "BLOCKED", error = "ERROR", empty = "nothing to read"})[s] .. " x" .. t[s] end end
      out[#out + 1] = n .. ": " .. table.concat(bits, ", ") .. (t.note and " (" .. t.note .. ")" or "")
    end
    out[#out + 1] = ""
  end
  out[#out + 1] = "== MY CARD (what the guild gets) =="; out[#out + 1] = (myCard():gsub(";", " | ")); out[#out + 1] = ""
  if next(db.missing) then local m = {}; for e in pairs(db.missing) do m[#m + 1] = e end; table.sort(m); out[#out + 1] = "Events this game doesn't have: " .. table.concat(m, ", ") end
  return table.concat(out, "\n")
end

---------------------------------------------------------------- the window: dark, flat, one list
local ICON = {Alchemy = "Trade_Alchemy", Blacksmithing = "Trade_BlackSmithing", Enchanting = "Trade_Engraving", Engineering = "Trade_Engineering", Herbalism = "Spell_Nature_NatureTouchGrow", Leatherworking = "INV_Misc_ArmorKit_17", Mining = "Trade_Mining", Skinning = "INV_Misc_Pelt_Wolf_01", Tailoring = "Trade_Tailoring"}
local function jobIcon(name, rank) return ICON[name] and ("|TInterface\\Icons\\" .. ICON[name] .. ":14:14:0:0:64:64:5:59:5:59|t" .. (rank and " " .. rank or "")) or name end
local function classed(name, class) local c = class and RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]; return c and c.colorStr and ("|c" .. c.colorStr .. name .. "|r") or WHITE .. name .. "|r" end
local win, tab, rows, top, list = nil, "raid", {}, 0, {}
local ROWS, H = 17, 22
local TABS = {{"raid", "Runs"}, {"sr", "SR"}, {"roll", "Rolls"}, {"eat", "Consumes"}, {"guild", "Guild"}, {"me", "Me"}, {"test", "Test"}}
local COLS = {raid = {14, 128, 342, 388, 456, 508, 652}, sr = {14, 290, 520}, roll = {14, 290, 520}, find = {14, 290, 430, 560}, eat = {14, 190, 370, 440}, guild = {14, 210, 270, 420}, me = {14, 210}, test = {14}}

-- where an item is now: the last person in the trail, and how we know
local function whereNow(r, l, used)
  if l.gone then return nil, "disenchanted", true end; if l.k == "DE" then return l.w, WARN .. "disenchanted, won with a Disenchant roll|r", true end
  local who, how = l.w, l.r and "won the roll (" .. l.r .. ")" or "looted it"; local id = tonumber((l.i:match("item:(%d+)"))); local moved = true
  while moved do moved = false
    for k, x in ipairs(r.trail or {}) do if not used[k] and x.i == id and x.f == who then used[k] = true; moved = true
      if x.de then return who, WARN .. "disenchanted by " .. x.f, true end
      who = x.w; how = GOOD .. "from " .. x.f .. (x.g and x.r and ", both confirmed" or x.g and ", giver says so" or ", receiver says so"); break end end
  end
  return who, how
end
local BUILD = {}
local function num(v) return v >= 10000 and ("%.1fk"):format(v / 1000) or tostring(math.floor(v + 0.5)) end
-- the runs, newest first: raids, dungeons, and guild raids others shared
local filter, seenRuns = "all", {}
local classes, classesAt = {}, -999
local function classOf(n, r)
  for _, b in ipairs(r and r.bosses or {}) do for _, p in ipairs(b.here or {}) do if p.n == n and p.c then return p.c end end end
  if n == whoami then return (select(2, UnitClass("player"))) end; if db.mates[n] and db.mates[n].c then return db.mates[n].c end
  if T.roster and T.roster()[n] and T.roster()[n].c then return T.roster()[n].c end
  if GetTime() - classesAt > 300 then classesAt = GetTime(); local ok, g = pcall(guildList); classes = ok and g or {} end; return classes[n] and classes[n].c
end
local function named(n, r) return n and classed(n, classOf(n, r)) or GRAY .. "someone|r" end
local function classIcon(c) local t = c and CLASS_ICON_TCOORDS and CLASS_ICON_TCOORDS[c]; if not t then return "" end
  return ("|TInterface\\GLUES\\CHARACTERCREATE\\UI-CharacterCreate-Classes:15:15:0:0:256:256:%d:%d:%d:%d|t"):format(t[1] * 256 + 6, t[2] * 256 - 6, t[3] * 256 + 6, t[4] * 256 - 6) end
local function clock(sec) sec = math.max(0, math.floor(sec)); local h = math.floor(sec / 3600); return h > 0 and ("%d:%02d:%02d"):format(h, math.floor(sec / 60) % 60, sec % 60) or ("%d:%02d"):format(math.floor(sec / 60), sec % 60) end
local function unpackRaid(x)                  -- a raid somebody shared, in the same shape as our own
  if seenRuns[x.text] then return seenRuns[x.text] end
  local f = {}; for v in (x.text .. "~"):gmatch("([^~]*)~") do f[#f + 1] = v end; local names = {}; for v in (f[7] or ""):gmatch("[^,]+") do names[#names + 1] = v end
  local start = tonumber(f[5]) or x.start; local r = {raid = f[2] or x.raid, size = tonumber(f[4]), start = start, bosses = {}, loot = {}, trail = {}, from = x.from, lock = f[3]}; local nm = function(k) return names[tonumber(k) or 0] end; local cls, rol = (f[11] or ""):match("=c%^([%a%.]+)%^?([%a%.]*)"); cls, rol = cls or "", rol or ""
  for v in (f[8] or ""):gmatch("[^;]+") do local e, name, ok, t, len, here = v:match("^([^%^]*)%^([^%^]*)%^(%d)%^(%-?%d+)%^(%d+)%^(.*)$"); if e then local b = {e = tonumber(e), name = name, ok = ok == "1", t = start + tonumber(t), len = tonumber(len), here = {}, loot = {}}; for k in here:gmatch("%d+") do b.here[#b.here + 1] = {n = nm(k), c = T.CLSBACK[cls:sub(tonumber(k), tonumber(k))], r = ({t = "TANK", h = "HEALER", d = "DAMAGER"})[rol:sub(tonumber(k), tonumber(k))]} end; r.bosses[#r.bosses + 1] = b end end
  for v in (f[9] or ""):gmatch("[^;]+") do local k, id, name, w, roll, more = v:match("^(%d+)%^(%d+)%^([^%^]*)%^(%d*)%^(%d*)%^?(.*)$"); if k then local place = r.bosses[tonumber(k)] and r.bosses[tonumber(k)].loot or r.loot; place[#place + 1] = {i = "|cffa335ee|Hitem:" .. id .. "|h[" .. name .. "]|h|r", w = nm(w), r = tonumber(roll), gone = more == "d" or nil, sold = more:match("^s(.+)$")} end end
  for v in (f[10] or ""):gmatch("[^;]+") do local t, id, name, a, b, how = v:match("^(%-?%d+)%^(%d+)%^([^%^]*)%^(%d*)%^(%d*)%^(%a*)"); if id then r.trail[#r.trail + 1] = {t = start + tonumber(t), i = tonumber(id), n = name, f = nm(a), w = nm(b), g = how:find("g") and true, r = how:find("r") and true, de = how:find("d") and true} end end
  seenRuns[x.text] = r; return r
end
local function people(r) local o, at = {}, {}; for _, b in ipairs(r.bosses) do for _, p in ipairs(b.here or {}) do if p.n then if not at[p.n] then at[p.n] = {n = p.n, c = p.c, r = p.r, k = 0}; o[#o + 1] = at[p.n] end; if b.ok then at[p.n].k = at[p.n].k + 1 end end end end; return o end
local function downOf(r) local n, seen = 0, {}; for _, b in ipairs(r.bosses) do if b.ok and not seen[b.e or b.name] then seen[b.e or b.name] = true; n = n + 1 end end; return n end
local function lengthOf(r) local last = r.bosses[#r.bosses]; local e = last and last.t or r.stop or r.start; return e - r.start end
local function pretty(link) return (link:gsub("|h%[(.-)%]|h", "|h%1|h")) end
local function icon(link) local id = tonumber(link:match("item:(%d+)")); local ok, t = pcall(function() return C_Item.GetItemIconByID(id) end); return "|T" .. (ok and t or 134400) .. ":16:16:0:0:64:64:5:59:5:59|t " end
-- search: an item, a boss, a raid or a raider, in every run this copy knows
function T.find(q)
  q = q:lower(); local all, out, hits = {}, {{head = true, ACCENT .. "Found|r", GRAY .. "Who has it|r", GRAY .. "Boss|r", GRAY .. "Run|r"}}, 0; local function has(t) return t and t:lower():find(q, 1, true) ~= nil end
  for key, x in pairs(db.site) do all[#all + 1] = unpackRaid(x) end; for key, x in pairs(db.shared) do if not db.site[key] and not ownRaid(key) and not T.sameNight(x) then all[#all + 1] = unpackRaid(x) end end
  for _, r in ipairs(db.raids) do if not (r.lockout and db.site[raidKey(r.raid) .. r.lockout]) then all[#all + 1] = r end end; for _, r in ipairs(db.dungeons) do all[#all + 1] = r end
  table.sort(all, function(a, b) return a.start > b.start end)
  for _, r in ipairs(all) do
    local used, run, inRaid = {}, ACCENT .. r.raid .. "|r  " .. GRAY .. date("%b %d", r.start) .. "|r", has(r.raid); local function go(k) return function() T.show(r, k) end end
    local function add(a, b, c, k, link) hits = hits + 1; if hits <= 300 then out[#out + 1] = {a, b, c, run, click = go(k), link = link} end end
    for _, p in ipairs(people(r)) do if has(p.n) then add(classed(p.n, p.c or classOf(p.n, r)), GRAY .. "was there|r", WHITE .. p.k .. (p.k == 1 and " kill|r" or " kills|r")) end end
    if inRaid then add(WHITE .. r.raid .. "|r", GRAY .. #people(r) .. " players|r", GOOD .. downOf(r) .. " down|r") end
    local function items(list, name, k, whole) for _, l in ipairs(list) do if not T.isMat(l.i) then local who, _, de = whereNow(r, l, used); if whole or has(l.i:match("%[(.-)%]")) or has(who) then add(icon(l.i) .. pretty(l.i), de and GRAY .. "disenchanted|r" or l.sold and GOLD .. "sold for " .. l.sold .. "|r" or named(who, r), GRAY .. name .. "|r", k, l.i) end end end end
    for k, b in ipairs(r.bosses) do local whole = has(b.name); if whole then add((b.ok and WHITE or WARN) .. b.name .. "|r", b.ok and GOOD .. "down in " .. clock(b.len or 0) .. "|r" or WARN .. "wipe|r", GRAY .. (b.t - r.start < 43200 and "at " .. clock(b.t - r.start) or date("%a %H:%M", b.t)) .. "|r", k) end; items(b.loot, b.name, k, whole) end
    items(r.loot, "not from a boss", nil, false)
  end
  if hits == 0 then out[2] = {GRAY .. "Nothing found in " .. #all .. (#all == 1 and " run.|r" or " runs.|r")} elseif hits > 300 then out[#out + 1] = {GRAY .. "and " .. hits - 300 .. " more. Type a bit more.|r"} end
  return out
end
function BUILD.raid()
  if T.q then return T.find(T.q) end
  local all, out = {}, {{head = true, GRAY .. "Result|r", GRAY .. "Where|r", GRAY .. "Size|r", GRAY .. "Time|r", GRAY .. "Deaths|r", GRAY .. "Group|r", GRAY .. "Date|r"}}
  if filter ~= "dungeon" then for _, r in ipairs(db.raids) do all[#all + 1] = {r, true} end; for key, x in pairs(db.site) do if not ownRaid(key) then all[#all + 1] = {unpackRaid(x), true} end end; for key, x in pairs(db.shared) do if not ownRaid(key) and not db.site[key] then all[#all + 1] = {unpackRaid(x), true} end end end
  if filter ~= "raid" then for _, r in ipairs(db.dungeons) do all[#all + 1] = {r, false} end end
  table.sort(all, function(a, b) return a[1].start > b[1].start end)
  for _, p in ipairs(all) do
    local r, raid = p[1], p[2]; local n, who, group = downOf(r), people(r), {}
    if raid or #who > 5 then group[1] = GRAY .. (#who > 0 and #who .. " players" or "") .. (r.from and ", from " .. r.from:match("^%S+") or "") .. "|r" else for _, x in ipairs(who) do group[#group + 1] = classIcon(x.c or classOf(x.n)) end end
    local wipes = 0; for _, b in ipairs(r.bosses) do if not b.ok then wipes = wipes + 1 end end
    out[#out + 1] = {GOOD .. n .. " down|r" .. (wipes > 0 and WARN .. "  " .. wipes .. (wipes == 1 and " wipe|r" or " wipes|r") or ""), (raid and ACCENT or WHITE) .. r.raid .. "|r" .. (r == rec and GOLD .. "  now|r" or r.practice and GOLD .. "  practice|r" or ""), WHITE .. (r.size or "") .. "|r", WHITE .. (#r.bosses > 0 and clock(lengthOf(r)) or "-") .. "|r", ((r.deaths or 0) > 0 and WARN or WHITE) .. (r.from and "" or r.deaths or 0) .. "|r", table.concat(group, " "), WHITE .. date("%m/%d", r.start) .. "|r  " .. GRAY .. date("%H:%M", r.start) .. "|r", click = function() T.show(r) end}
  end
  if #out == 1 then out[2] = {"", GRAY .. "Nothing yet. Enter a dungeon or raid and it starts by itself.|r"} end
  return out
end

---------------------------------------------------------------- one run in its own window: click a boss to fold it open, point at an item or name, shift-click links it
local pane, view, folds, ptop, plist, PROWS = nil, nil, {}, 0, {}, 24
local function best(b, key) local n, v; local was = {}; for _, p in ipairs(b.here or {}) do was[p.n or ""] = true end; for name, x in pairs(b.dm or {}) do if (was[name] or name == whoami or not next(was)) and (x[key] or 0) > (v or 0) then n, v = name, x[key] end end; return n, v end
-- a meter: everybody with a bar in the color of the class, 10 at first and always you. The game's meter also lists helpers from the fight, they are left out
local function meterRows(out, r, by, key, len, fold)
  local t, sum, was = {}, 0, {}; for _, p in ipairs(people(r)) do was[p.n] = p.c or true end; for n, x in pairs(by) do local v = x[key] or 0; if v > 0 and (was[n] or n == whoami) then t[#t + 1] = {n, v}; sum = sum + v end end; if #t == 0 then return 0 end
  table.sort(t, function(a, c) if a[2] ~= c[2] then return a[2] > c[2] end; return a[1] < c[1] end); len = math.max(1, len or 1); local few = not folds[fold] and #t > 11
  for i, x in ipairs(t) do if not few or i <= 10 or x[1] == whoami then local c = classOf(x[1], r) or was[x[1]]; local rgb = type(c) == "string" and RAID_CLASS_COLORS and RAID_CLASS_COLORS[c]; local share = x[2] / sum * 100
    out[#out + 1] = {" " .. GRAY .. i .. "|r  " .. classIcon(type(c) == "string" and c or nil) .. " " .. named(x[1], r), right = GRAY .. (share < 1 and "<1" or ("%.0f"):format(share)) .. "%     |r" .. WHITE .. num(x[2] / len) .. "|r" .. GRAY .. "/s     |r" .. WHITE .. num(x[2]) .. "|r", rank = GRAY .. i .. "|r", nm = classIcon(type(c) == "string" and c or nil) .. " " .. named(x[1], r), tri = {GRAY .. (share < 1 and "<1" or ("%.0f"):format(share)) .. "%|r", WHITE .. num(x[2] / len) .. "|r" .. GRAY .. "/s|r", WHITE .. num(x[2]) .. "|r"}, who = x[1], bar = {x[2] / t[1][2], rgb and rgb.r or .5, rgb and rgb.g or .5, rgb and rgb.b or .5, me = x[1] == whoami}} end end
  if #t > 11 then out[#out + 1] = {ACCENT .. "   " .. (few and "Show all " .. #t or "Show 10") .. "|r", click = function() folds[fold] = few or nil; T.draw() end} end; return sum
end
local function meterPart(out, r, b, k, key, label, unit)
  local at = #out + 1; out[at] = {ACCENT .. label .. "|r"}; local sum = meterRows(out, r, b.dm, key, b.len, "all" .. k .. key); if sum == 0 then table.remove(out, at) else out[at].right = GRAY .. num(sum / math.max(1, b.len or 1)) .. " " .. unit .. "     |r" .. WHITE .. num(sum) .. "|r"; out[at].tri = {"", GRAY .. num(sum / math.max(1, b.len or 1)) .. " " .. unit .. "|r", WHITE .. num(sum) .. "|r"} end
end
local function detail(r)
  if T.addNums then T.addNums(r) end; local out, used, votes = {}, {}, {}; for _, v in ipairs(r.open or {}) do votes[v.i] = votes[v.i] or {}; local d = votes[v.i]; if d[#d] and d[#d].tie then d[#d] = v else d[#d + 1] = v end end
  local sum = {}; for _, b in ipairs(r.bosses) do for n, x in pairs(b.dm or {}) do local t = sum[n] or {d = 0, h = 0, k = 0, i = 0, x = 0}; sum[n] = t; for k in pairs(t) do t[k] = t[k] + (x[k] or 0) end end end
  local fight = 0; for _, b in ipairs(r.bosses) do if b.dm then fight = fight + (b.len or 0) end end
  local me, last = whoami and sum[whoami], r.bosses[#r.bosses]
  local function pair4(a, b, c, d) out[#out + 1] = {GRAY .. a .. "|r", WHITE .. b .. "|r", c and GRAY .. c .. "|r" or "", d and WHITE .. d .. "|r" or "", stat = true} end
  pair4("Bosses down", downOf(r), "Pulls", #r.bosses); pair4("Time", last and clock(lengthOf(r)) or "-", "Your deaths", r.from and (me and me.k or "?") or r.deaths or 0)
  if me then pair4("Your damage", num(me.d), "Your healing", num(me.h)); if fight > 0 then pair4("Your DPS", num(me.d / fight), "Your HPS", num(me.h / fight)) end end
  local checked = not r.from and r.lockout and db.site[raidKey(r.raid) .. r.lockout]; if checked then out[#out + 1] = {GOLD .. "Checked by the officers|r", right = ACCENT .. "open the website version|r", click = function() T.show(unpackRaid(checked)) end} end
  out[#out + 1] = {head = true, ACCENT .. "Bosses|r", right = GRAY .. (folds.all and "Fold all|r" or "Open all|r"), click = function() folds = {all = not folds.all}; T.draw() end}
  local function items(list, open)
    for _, l in ipairs(list) do if not T.isMat(l.i) then
      local id = tonumber(l.i:match("item:(%d+)")); local who, how, de = whereNow(r, l, used); local moved = de or who ~= l.w; local v = votes[id] and table.remove(votes[id], 1)
      out[#out + 1] = {"   " .. icon(l.i) .. pretty(l.i), link = l.i, right = (v and v.w and GOLD .. "Roll " .. T.total(v) .. "|r  " or l.r and GRAY .. (l.k or "Roll") .. " " .. l.r .. "|r  " or "") .. (de and GRAY .. "disenchanted|r" or l.fd and ACCENT .. "for disenchant|r" .. GRAY .. ", with |r" .. named(who, r) or l.sold and GOLD .. "sold for " .. l.sold .. "|r" or named(who, r) .. (moved and GRAY .. " (traded)|r" or "")), who = not de and who or nil}
      if open then
        if v then local t = {}; for _, x in ipairs(v.res) do t[#t + 1] = named(x.n, r) .. " " .. WHITE .. T.rollText(x) .. "|r" .. (x.sr and GOOD .. " SR|r" or "") end; out[#out + 1] = {GRAY .. "        Our rolls: |r" .. (#t > 0 and table.concat(t, GRAY .. ", |r") or GRAY .. "nobody|r")} end
        for _, x in ipairs(list.rolls or {}) do if x.i == l.i and not x.shown then local t = {}; for part in x.r:gmatch("[^,]+") do local n, roll = part:match("^%s*(.-) (%d+)$"); if n then t[#t + 1] = named(n, r) .. " " .. WHITE .. roll .. "|r" end end; out[#out + 1] = {GRAY .. "        Rolls: |r" .. table.concat(t, GRAY .. ", |r")}; break end end
        if moved then out[#out + 1] = {GRAY .. "        Looted by |r" .. named(l.w, r) .. GRAY .. (de and ", then |r" or ", traded to |r") .. (de and how or named(who, r) .. GRAY .. ", " .. how:gsub("^.-, ", "") .. "|r") .. "|r"} end
      end
    end end
  end
  for k, b in ipairs(r.bosses) do
    local open = folds.all; if folds[k] ~= nil then open = folds[k] end
    out[#out + 1] = {boss = true, (open and "-  " or "+  ") .. (b.ok and WHITE or WARN) .. b.name .. "|r" .. (b.ok and "" or GRAY .. "  wipe|r"), right = GRAY .. (b.t - r.start < 43200 and "at " .. clock(b.t - r.start) or date("%a %H:%M", b.t)) .. "  (" .. clock(b.len or 0) .. " fight)|r", click = function() folds[k] = not open; T.draw() end}
    b.loot.rolls = b.rolls; items(b.loot, open); b.loot.rolls = nil
    if open and b.con then
      local seen, ok, fl, el, fed, none, food = 0, 0, 0, 0, 0, {}, {}; for n, x in pairs(b.con) do if not x.no then seen = seen + 1; if x.f then fl = fl + 1 end; if (x.n or 0) > 0 then el = el + 1 end; if x.f or (x.n or 0) > 0 then ok = ok + 1 else none[#none + 1] = n end; if x.d then fed = fed + 1 else food[#food + 1] = n end end end
      if T.officer(whoami) then table.sort(none); table.sort(food); for q, n in ipairs(none) do none[q] = named(n, r) end; for q, n in ipairs(food) do food[q] = named(n, r) end
        out[#out + 1] = {GRAY .. "        Before the pull: |r" .. WHITE .. fl .. "|r" .. GRAY .. " flask, |r" .. WHITE .. el .. "|r" .. GRAY .. " elixirs, |r" .. (ok < seen and WARN or WHITE) .. seen - ok .. "|r" .. GRAY .. " neither, |r" .. WHITE .. fed .. "|r" .. GRAY .. " food, of " .. seen .. "|r"}
        if #none > 0 then out[#out + 1] = {GRAY .. "        Neither flask nor elixir: |r" .. table.concat(none, GRAY .. ", |r")} end; if #food > 0 then out[#out + 1] = {GRAY .. "        No food: |r" .. table.concat(food, GRAY .. ", |r")} end end
    end
    if open and not b.dm and r.start > now() - 30 * 86400 then out[#out + 1] = {GRAY .. "        No numbers for this pull yet. They come from guildmates who are online and were there.|r"} end
    if b.dm then
      if open then meterPart(out, r, b, k, "d", "Damage", "DPS"); meterPart(out, r, b, k, "h", "Healing", "HPS") end
      local d, dv = best(b, "d"); local h, hv = best(b, "h"); if not open and (d or h) then out[#out + 1] = {"   " .. (d and classIcon(classOf(d, r)) .. " " .. named(d, r) .. " " .. WHITE .. num(dv) .. "|r" .. GRAY .. " damage|r     " or "") .. (h and classIcon(classOf(h, r)) .. " " .. named(h, r) .. " " .. WHITE .. num(hv) .. "|r" .. GRAY .. " healing|r" or "")} end
      if open then local function who(key, label) local t = {}; for n, x in pairs(b.dm) do if (x[key] or 0) > 0 then t[#t + 1] = {n, x[key]} end end; table.sort(t, function(a, c) if a[2] ~= c[2] then return a[2] > c[2] end; return a[1] < c[1] end); for q, x in ipairs(t) do t[q] = q <= 5 and named(x[1], r) .. " " .. WHITE .. x[2] .. "|r" or nil end; if #t > 0 then out[#out + 1] = {GRAY .. "        " .. label .. ": |r" .. table.concat(t, GRAY .. ", |r")} end end; who("k", "Died"); who("i", "Interrupts"); who("x", "Dispels") end
    end
  end
  if dropsIn(r.loot) > 0 then out[#out + 1] = {head = true, ACCENT .. "Trash|r"}; items(r.loot) end
  if r.small then local c, order = {}, {}; for _, x in ipairs(r.small) do local n = x.w or "?"; if not c[n] then c[n] = {0, 0}; order[#order + 1] = n end; c[n][x.q - 1] = c[n][x.q - 1] + 1 end; table.sort(order, function(a, b) return c[a][1] + c[a][2] > c[b][1] + c[b][2] end)
    out[#out + 1] = {head = true, ACCENT .. "Greens and blues|r", right = GRAY .. #r.small .. " picked up|r"}; for _, n in ipairs(order) do out[#out + 1] = {"   " .. named(n, r), right = "|cff1eff00" .. c[n][1] .. " green|r   |cff0070dd" .. c[n][2] .. " blue|r", who = n}
      for q = 3, 2, -1 do for _, x in ipairs(r.small) do if (x.w or "?") == n and x.q == q then out[#out + 1] = {"        " .. icon(x.i) .. pretty(x.i), link = x.i} end end end end end
  local group = people(r); if #group > 0 then
    local ROLE = {TANK = 1, HEALER = 2, DAMAGER = 3}; table.sort(group, function(a, b) local x, y = ROLE[a.r] or 4, ROLE[b.r] or 4; if x ~= y then return x < y end; return a.n < b.n end)
    local down = 0; for _, b in ipairs(r.bosses) do if b.ok then down = down + 1 end end
    out[#out + 1] = {head = true, ACCENT .. "Group|r", right = GRAY .. #group .. (#group == 1 and " player|r" or " players|r")}
    for _, x in ipairs(group) do local c = db.mates[x.n]; out[#out + 1] = {"   " .. classIcon(x.c or classOf(x.n, r)) .. " " .. named(x.n, r) .. GRAY .. (x.r == "TANK" and "  Tank" or x.r == "HEALER" and "  Healer" or "") .. "|r", right = (c and c.il and GOLD .. c.il .. "|r" .. GRAY .. " ilvl   |r" or "") .. GRAY .. x.k .. " of " .. down .. " kills|r", who = x.n} end
  end
  local con, shown = T.consumed(r), false
  for _, s in ipairs(con) do if T.sees(s.n) then
    if not shown then shown = true; out[#out + 1] = {head = true, ACCENT .. "Consumables|r", right = GRAY .. "ready before a pull|r"} end
    local x = T.eatRow(s, r); out[#out + 1] = {"   " .. classIcon(classOf(s.n, r)) .. " " .. named(s.n, r), right = GRAY .. "flask |r" .. x[2] .. GRAY .. "  food |r" .. x[3] .. GRAY .. "  elixirs |r" .. x.avg .. GRAY .. "  used |r" .. x.used, who = s.n}
  end end
  for _, m in ipairs({{"d", "Damage on bosses"}, {"h", "Healing on bosses"}}) do
    local at = #out + 1; out[at] = {head = true, ACCENT .. m[2] .. "|r", right = GRAY .. "all pulls|r"}; if meterRows(out, r, sum, m[1], fight, "sum" .. m[1]) == 0 then table.remove(out, at) end
  end
  return out
end
function T.eatRow(s, r)
  local function part(n, bad) return s.k == 0 and GRAY .. "?|r" or (n == s.k and GOOD or bad and WARN or WHITE) .. n .. "/" .. s.k .. "|r" end
  local items = {}; for name, c in pairs(s.items) do items[#items + 1] = c .. " " .. name end; table.sort(items)
  local avg = s.k == 0 and GRAY .. "?|r" or WHITE .. (("%.1f"):format(s.e / s.k):gsub("%.0$", "")) .. "|r"
  return {named(s.n, r), part(s.f, s.any < s.k), part(s.d, true), avg .. GRAY .. "   " .. (s.own == 0 and "no addon, potions unknown" or #items > 0 and table.concat(items, ", ") or "nothing used") .. "|r", avg = avg, used = s.own == 0 and GRAY .. "?|r" or WHITE .. s.p .. "|r"}
end
function T.draw()
  if T.ui and T.ui.redraw then T.ui.redraw() end; if not pane or not view then return end
  local ok, l = pcall(detail, view); plist = ok and l or {{WARN .. clean(l) .. "|r"}}; if not ok then save("Window: one run", "error", clean(l)) end
  pane.title:SetText(ACCENT .. view.raid .. "|r"); pane.sub:SetText(GRAY .. date("%b %d, %H:%M", view.start) .. (view.from and "  from " .. view.from or view.who and "  " .. view.who or "") .. "|r"); T.paneRows()
end
function T.paneRows()
  ptop = math.max(0, math.min(ptop, #plist - PROWS))
  for i, row in ipairs(pane.rows) do
    local d = plist[ptop + i]
    if d then
      row.link, row.who, row.click = d.link, d.who, d.click
      if d.head then row.bg:SetColorTexture(0.173, 0.114, 0.267, 1) elseif d.boss then row.bg:SetColorTexture(0.169, 0.129, 0.251, 0.75) else row.bg:SetColorTexture(0.118, 0.102, 0.169, i % 2 == 0 and 0.9 or 0.45) end
      row.a:ClearAllPoints(); row.a:SetPoint("LEFT", 10, 0); row.a:SetWidth(d.stat and 110 or d.right and 270 or 480); row.a:SetText(d[1])
      row.b:SetShown(d.stat and true or false); row.c:SetShown(d.stat and true or false); if d.stat then row.b:SetText(d[2]); row.c:SetText(d[3]) end
      row.right:SetText(d.stat and d[4] or d.right or ""); row:Show()
    else row:Hide() end
  end
  pane.foot:SetText(GRAY .. (#plist > PROWS and "Scroll for more.  " or "") .. "Click a boss to open it. Shift-click an item to link it.|r")
end
function T.setView(r, boss) if view ~= r or boss then folds, ptop = boss and {[boss] = true} or {}, 0 end; view = r end
function T.lines() return view and detail(view) or {} end
function T.show(r, boss)
  if member() ~= true then return end
  if T.ui and T.ui.run and T.ui.run(r, boss) then return end
  if not pane then
    pane = CreateFrame("Frame", "UncappedAddonRun", UIParent, "BackdropTemplate"); pane:SetSize(504, 74 + PROWS * 22); pane:SetFrameStrata("DIALOG"); pane:SetMovable(true); pane:SetClampedToScreen(true); pane:EnableMouse(true); pane:RegisterForDrag("LeftButton"); pane:SetScript("OnDragStart", pane.StartMoving); pane:SetScript("OnDragStop", pane.StopMovingOrSizing); tinsert(UISpecialFrames, "UncappedAddonRun"); T.flat(pane, 0.078, 0.071, 0.11, 0.98); pane:SetPoint("CENTER", 90, 0)
    pane.title = pane:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge"); pane.title:SetPoint("TOPLEFT", 14, -13); pane.sub = pane:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); pane.sub:SetPoint("TOPRIGHT", -40, -16)
    local x = CreateFrame("Button", nil, pane); x:SetSize(26, 26); x:SetPoint("TOPRIGHT", -8, -8); local xt = x:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge"); xt:SetPoint("CENTER"); xt:SetText(GRAY .. "x|r"); x:SetScript("OnClick", function() pane:Hide() end)
    pane.foot = pane:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall"); pane.foot:SetPoint("BOTTOMLEFT", 14, 10); pane.rows = {}
    for i = 1, PROWS do
      local row = CreateFrame("Frame", nil, pane); row:SetSize(488, 22); row:SetPoint("TOPLEFT", 8, -40 - (i - 1) * 22); row.bg = row:CreateTexture(nil, "BACKGROUND"); row.bg:SetAllPoints(); row.pane = true
      local function text(key, side, at, w) local f = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); f:SetPoint(side, at, 0); f:SetWidth(w); f:SetJustifyH(side); f:SetWordWrap(false); row[key] = f end
      text("a", "LEFT", 10, 270); text("b", "LEFT", 122, 100); text("c", "LEFT", 256, 110); text("right", "RIGHT", -10, 250)
      row:EnableMouse(true)
      row:SetScript("OnMouseUp", function(self) if self.link and IsShiftKeyDown() then local full = self.link; if HandleModifiedItemClick and HandleModifiedItemClick(full) then return end; if ChatEdit_InsertLink then ChatEdit_InsertLink(full) end elseif self.click then self.click() end end)
      row:SetScript("OnEnter", function(self) local c = self.who and (self.who == whoami and unpackCard(myCard()) or db.mates[self.who]); if self.link then GameTooltip:SetOwner(self, "ANCHOR_RIGHT"); GameTooltip:SetHyperlink(self.link:match("item:[%-%d:]+")); GameTooltip:Show() elseif c then GameTooltip:SetOwner(self, "ANCHOR_RIGHT"); GameTooltip:ClearLines(); for _, t in ipairs(T.tip(self.who, c)) do T.tipLine(t) end; GameTooltip:Show() end end)
      row:SetScript("OnLeave", function() GameTooltip:Hide() end); pane.rows[i] = row
    end
    pane:EnableMouseWheel(true); pane:SetScript("OnMouseWheel", function(_, d) ptop = ptop - d * 3; T.paneRows() end)
  end
  if view ~= r or boss then folds, ptop = boss and {[boss] = true} or {}, 0 end; view = r; pane:Show(); T.draw()
end
local function itemName(id) local n = C_Item.GetItemNameByID and C_Item.GetItemNameByID(id); if not n then if C_Item.RequestLoadItemDataByID then C_Item.RequestLoadItemDataByID(id) end; refresh() end; local ok, q = pcall(C_Item.GetItemQualityByID, id); return n and (ok and not isSecret(q) and ({[1] = "|cffffffff", [2] = "|cff1eff00", [3] = "|cff0070dd", [5] = "|cffff8000"})[q] or "|cffa335ee") .. n .. "|r" or GRAY .. "item " .. id .. "|r" end
function BUILD.sr()
  local l, out = currentList(), {}
  if not l then return {{GRAY .. "No soft reserve list yet. An officer copies it from uncapped.win and pastes it below.|r"}} end
  local have, other = 1, 0; for _, v in pairs(same[l.id] or {}) do if v == l.made .. ":" .. l.sum then have = have + 1 else other = other + 1 end end
  out[1] = {head = true, ACCENT .. l.raid .. "|r  " .. GRAY .. l.title .. "|r", GRAY .. date("%a %b %d, %H:%M", l.pull) .. "|r", GRAY .. "from " .. date("%a %H:%M", l.made) .. ", by " .. l.by .. "|r"}
  out[2] = {GOLD .. have .. "|r" .. GRAY .. (have == 1 and " copy" or " copies") .. " match, check code |r" .. GOLD .. l.sum .. "|r" .. (other > 0 and "  " .. WARN .. other .. " different|r" or ""), "", l.id:sub(1, 1) ~= "t" and l.made < l.pull - 3600 and WARN .. "made before the lock, load the final one|r" or GOOD .. "final list|r"}
  local ids = {}; for i in pairs(l.sr) do ids[#ids + 1] = i end; table.sort(ids)
  if l.id:sub(1, 1) == "t" then              -- practice: everybody's reserves with their points, and what they have for the next run
    local run = rec and rec.practice == l.id and rec; if not run then for i = #db.dungeons, 1, -1 do if db.dungeons[i].practice == l.id then run = db.dungeons[i]; break end end end
    out[#out + 1] = {GRAY .. "Item|r", GRAY .. "Reserved by|r", GRAY .. "After this run|r"}
    for _, i in ipairs(ids) do local a, b = {}, {}; for _, n in ipairs(l.sr[i]) do local p = T.points(i, n, l); a[#a + 1] = GOOD .. n .. "|r" .. (p > 0 and GOLD .. " +" .. p .. "|r" or ""); local x, how = T.after(run, i, n, l); if how then b[#b + 1] = WHITE .. n .. (how == "won" and "|r" .. GRAY .. " won, 0|r" or "|r" .. GOLD .. " +" .. x .. "|r") end end
      out[#out + 1] = {itemName(i), link = "item:" .. i, table.concat(a, ", "), table.concat(b, ", ")} end
    return out
  end
  for _, i in ipairs(ids) do out[#out + 1] = {itemName(i), link = "item:" .. i, l.id:sub(1, 1) == "t" and "" or l.bis[i] and ACCENT .. "BiS first: |r" .. WHITE .. table.concat(l.bis[i], ", ") .. "|r" or GRAY .. "nobody's BiS|r", GOLD .. "SR: |r" .. GOOD .. table.concat(l.sr[i], ", ") .. "|r"} end
  if #ids == 0 then out[3] = {GRAY .. "Nobody reserved anything.|r"} end
  return out
end
function BUILD.roll()
  local r = rec and rec.practice and rec; if not r then for i = #db.dungeons, 1, -1 do if db.dungeons[i].practice then r = db.dungeons[i]; break end end end
  if not r then return {{GRAY .. "Only for practice runs right now. Make one on uncapped.win, Testing page.|r"}} end
  local on, officer, out, done = T.on(), isOfficer(whoami), {}, {}
  out[1] = {head = true, ACCENT .. r.raid .. "|r  " .. GRAY .. "practice run|r", GRAY .. "Soft reserves|r", GRAY .. (on and "loot: " .. T.method() or date("%a %b %d, %H:%M", r.start)) .. "|r"}
  for _, v in ipairs(r.open or {}) do local d = done[v.i] or {}; done[v.i] = d; if d[#d] and (d[#d].tie or not d[#d].w) then d[#d] = v else d[#d + 1] = v end end      -- a new roll replaces a tie, or one where nobody rolled
  local seen = {}
  local function add(l, from)
    local id, name = l.i:match("item:(%d+).-%[(.-)%]"); id = tonumber(id); if not id then return end; seen[id] = true
    local sr, v = {}, done[id] and table.remove(done[id], 1); local how = {}; for _, n in ipairs(on and T.reserved(id) or {}) do local p = T.points(id, n); sr[#sr + 1] = n .. (p > 0 and " +" .. p or "") end
    if v and v.ml then how[1] = GOOD .. "loot master gave it to " .. v.w .. "|r" end; if v then for i, x in ipairs(v.res) do if i <= 4 then how[#how + 1] = (x.n == v.w and GOOD or GRAY) .. x.n .. " " .. T.rollText(x) .. "|r" end end end
    local free = v and not v.tie and not v.w and not v.all and #T.reserved(id) > 0; local pickMe = on and officer and T.choiceOf(id); local go = pickMe or on and officer and (not v or v.tie or free) and not T.open
    out[#out + 1] = {l.i, link = l.i, #sr > 0 and GOOD .. table.concat(sr, ", ") .. "|r" or GRAY .. "nobody|r", pickMe and GOLD .. "click and decide who gets it|r" or v and (#how > 0 and (v.tie and WARN .. (go and "tie, click to roll again: |r" or "tie: |r") or "") .. table.concat(how, "  ") or free and go and WARN .. "nobody who reserved it rolled, click to open it for everybody|r" or GRAY .. "nobody rolled|r") .. (function() local o = {}; for n, r in pairs(v.out or {}) do o[#o + 1] = n .. " " .. r end; table.sort(o); return #o > 0 and "  " .. WARN .. "not on the list: " .. table.concat(o, ", ") .. "|r" or "" end)() or go and GOLD .. "click to open the roll|r" or GRAY .. (from or l.w and "with " .. l.w or "") .. "|r", click = go and function() if T.choiceOf(id) then T.choose(id) else T.ask(id, name, free) end end or nil}
  end
  for i = #r.bosses, 1, -1 do for _, l in ipairs(r.bosses[i].loot) do add(l) end end; for _, l in ipairs(r.loot) do add(l) end
  for _, l in ipairs(on and T.window or {}) do local id = tonumber(l.i:match("item:(%d+)")); if not seen[id] then add(l, "still on the boss") end end
  if #out == 1 then out[2] = {GRAY .. "No drops yet. Green items and better show up here.|r"} end
  return out
end
-- the small window everybody gets when a roll is open
function T.paint()
  local v = T.open or T.last; if not v then return end; local p = T.pop
  if v.many then if p then p:Hide() end; return T.paintAll() elseif T.multi then T.multi:Hide() end
  if not p then
    p = CreateFrame("Frame", "UncappedAddonRoll", UIParent); T.pop = p; p:SetSize(360, 150); p:SetPoint("TOP", 0, -140); p:SetFrameStrata("HIGH"); p:SetMovable(true); p:SetClampedToScreen(true); p:EnableMouse(true); p:RegisterForDrag("LeftButton"); p:SetScript("OnDragStart", p.StartMoving); p:SetScript("OnDragStop", p.StopMovingOrSizing)
    local K = T.look; p.card = K.card(p); p.icon = p:CreateTexture(nil, "ARTWORK"); p.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92); K.put(p.icon, p, 16, 16, 44, 44)
    p.name, p.line, p.more, p.left = K.text(p, "Bold", 15), K.text(p, "Regular", 12), K.text(p, "Regular", 12), K.text(p, "SemiBold", 12, "RIGHT")
    K.put(p.name, p, 72, 16, 234, 19); K.put(p.left, p, 306, 18, 38, 15); p.line:SetPoint("TOPLEFT", 72, -38); p.line:SetWidth(272); p.line:SetWordWrap(true); p.line:SetSpacing(2); K.put(p.more, p, 72, 56, 272, 16)
    p.track, p.bar = K.rounded(p, "ARTWORK"), K.rounded(p, "OVERLAY"); p.track.color({0.2, 0.18, 0.28}); p.bar.color({0.639, 0.208, 0.933})
    p.roll = K.big(p, "Roll", {0.557, 0.243, 0.898}, {1, 1, 1}, function() T.press(T.open) end)
    p.no = K.big(p, "Pass", {0.2, 0.18, 0.28}, {0.85, 0.82, 0.93}, function() local v = T.open; if v then T.pass = v; T.passOn(v); T.pop:Hide() end end)
    p:SetScript("OnEnter", function(self) local id = (T.open or T.last or {}).id; if id then GameTooltip:SetOwner(self, "ANCHOR_CURSOR"); GameTooltip:SetHyperlink("item:" .. id); GameTooltip:Show() end end); p:SetScript("OnLeave", function() GameTooltip:Hide() end)
    p:SetScript("OnUpdate", function(self) local o = T.open; if o then local t = math.max(0, o.ends - GetTime()); self.bar.set(16, 78, math.max(4, 328 * t / o.secs), 4, 2); self.left:SetText((t < 5.5 and WARN or GRAY) .. math.ceil(t - 0.05) .. " s|r") end end)
  end
  if T.pressed and T.pressed ~= v then T.pressed = nil end
  local ok, icon = pcall(function() return C_Item.GetItemIconByID(v.id) end); p.icon:SetTexture(ok and icon or 134400)
  p.name:SetText(T.look.item(v.id, v.name)); local first = {}; for i, n in ipairs(T.reserved(v.id)) do first[i] = i <= 4 and n:match("^%S+") or nil end; local names = table.concat(first, ", ") .. (#T.reserved(v.id) > 4 and " and " .. #T.reserved(v.id) - 4 .. " more" or "")
  local o, sr, mine = T.order(v), T.reserved(v.id), false; for _, n in ipairs(sr) do mine = mine or n == whoami end
  p.line:SetText(T.open and v.only and not v.got[whoami] and (v.only[whoami] and GOOD .. "Tie! Roll again.|r" or GRAY .. "Tie, they roll again.|r") or T.open and (v.got[whoami] and GOLD .. "You rolled " .. T.rollText({r = v.got[whoami], p = mine and not v.all and T.points(v.id, whoami) or 0}) .. "|r" .. GRAY .. ".  Best: " .. o[1].n .. " " .. T.rollText(o[1]) .. "|r" or mine and not v.all and GOOD .. "You reserved this." .. (T.points(v.id, whoami) > 0 and " +" .. T.points(v.id, whoami) .. " on your roll." or "") .. "|r" or #sr > 0 and (v.all and GRAY .. "Open for everybody now.|r" or GRAY .. "Reserved by " .. names .. ". Only they can roll.|r") or GRAY .. "Nobody reserved this. Everybody can roll.|r") or T.note or ""); p.more:SetText(not T.open and T.mine or "")
  local can = T.open ~= nil and not v.got[whoami] and T.pressed ~= v and T.may(v, whoami); p.roll:SetShown(can); p.no:SetShown(can); local on = T.open ~= nil; p.left:SetShown(on); p.track.show(on); p.bar.show(on)
  if on then p.track.set(16, 78, 328, 4, 2); p.bar.set(16, 78, math.max(4, 328 * math.max(0, v.ends - GetTime()) / v.secs), 4, 2); p.left:SetText(GRAY .. math.ceil(math.max(0, v.ends - GetTime() - 0.05)) .. " s|r") end
  local h = can and 144 or on and 98 or 82; p:SetHeight(h); p.card(360, h)
  if T.pass ~= v or not T.open then p:Show() end
end
-- several drops at once: one line per drop, yours on top
function T.paintAll()
  local b, f, K = T.batch, T.multi, T.look; if not b then return end
  if not f then
    f = CreateFrame("Frame", "UncappedAddonRolls", UIParent); T.multi = f; f:SetSize(430, 200); f:SetPoint("TOP", 0, -120); f:SetFrameStrata("HIGH"); f:SetMovable(true); f:SetClampedToScreen(true); f:EnableMouse(true); f:RegisterForDrag("LeftButton"); f:SetScript("OnDragStart", f.StartMoving); f:SetScript("OnDragStop", f.StopMovingOrSizing)
    f.card = K.card(f); f.title, f.left = K.text(f, "Bold", 16), K.text(f, "SemiBold", 12, "RIGHT"); K.put(f.title, f, 18, 14, 250, 20); K.put(f.left, f, 310, 17, 72, 15); f.track, f.bar = K.rounded(f, "ARTWORK"), K.rounded(f, "OVERLAY"); f.track.color({0.2, 0.18, 0.28}); f.bar.color({0.639, 0.208, 0.933})
    f.x = CreateFrame("Button", nil, f); f.x:SetSize(22, 22); f.x:SetPoint("TOPLEFT", 394, -12); f.x.t = K.text(f.x, "Regular", 17, "CENTER"); f.x.t:SetPoint("CENTER"); f.x.t:SetText(GRAY .. "×|r"); f.x:SetScript("OnClick", function() f.gone = T.batch; f:Hide() end)
    f:SetScript("OnUpdate", function(self) local o = T.batch; if o and T.live[1] then local t = math.max(0, o.ends - GetTime()); self.bar.set(18, 42, math.max(4, 394 * t / o.secs), 4, 2); self.left:SetText((t < 5.5 and WARN or GRAY) .. math.ceil(t - 0.05) .. " s|r") end end); f.rows = {}
  end
  local list = {}; for k = 1, 10 do if b.list[k] then list[#list + 1] = b.list[k] end end; for _, v in ipairs(list) do v.can = T.may(v, whoami) end; table.sort(list, function(x, y) if x.can ~= y.can then return x.can end; return x.k < y.k end)
  local open = 0; for _, v in ipairs(list) do if not v.done then open = open + 1 end end
  f.title:SetText(#list .. (#list == 1 and " drop" or " drops")); f.left:SetText(open > 0 and GRAY .. math.ceil(math.max(0, b.ends - GetTime() - 0.05)) .. " s|r" or GOOD .. "done|r"); f.track.show(open > 0); f.bar.show(open > 0); if open > 0 then f.track.set(18, 42, 394, 4, 2); f.bar.set(18, 42, math.max(4, 394 * math.max(0, b.ends - GetTime()) / b.secs), 4, 2) end
  for i = 1, math.max(#list, #f.rows) do local v, w = list[i], f.rows[i]
    if v and not w then
      w = CreateFrame("Frame", nil, f); f.rows[i] = w; w:SetSize(394, 50); w:SetPoint("TOPLEFT", 18, -(56 + (i - 1) * 56)); w:EnableMouse(true); w.bg = K.rounded(w); w.bg.set(0, 0, 394, 50, 10); w.bg.color({0.118, 0.102, 0.169})
      w.icon = w:CreateTexture(nil, "ARTWORK"); w.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92); K.put(w.icon, w, 9, 9, 32, 32); w.name, w.sub, w.res = K.text(w, "SemiBold", 13), K.text(w, "Regular", 11), K.text(w, "Bold", 14, "RIGHT")
      w.roll, w.no = K.button(w, 12.5, function() T.press(w.v) end), K.button(w, 12, function() T.passOn(w.v) end); w.roll.fn, w.no.fn = function() T.press(w.v) end, function() T.passOn(w.v) end; w.roll.label("Roll", 62, {0.557, 0.243, 0.898}, {1, 1, 1}); w.no.label("Pass", 52, {0.2, 0.18, 0.28}, {0.85, 0.82, 0.93}); w.roll:SetPoint("TOPLEFT", 264, -12); w.no:SetPoint("TOPLEFT", 332, -12)
      w:SetScript("OnEnter", function(self) if self.v then GameTooltip:SetOwner(self, "ANCHOR_CURSOR"); GameTooltip:SetHyperlink("item:" .. self.v.id); GameTooltip:Show() end end); w:SetScript("OnLeave", function() GameTooltip:Hide() end)
    end
    if w then w:SetShown(v ~= nil); w.v = v end
    if v then
      local ok, icon = pcall(function() return C_Item.GetItemIconByID(v.id) end); w.icon:SetTexture(ok and icon or 134400); w.name:SetText(K.item(v.id, v.name))
      local o, sr, first, mine = T.order(v), T.reserved(v.id), {}, false; for j, n in ipairs(sr) do mine = mine or n == whoami; if j <= 3 then first[j] = n:match("^%S+") end end; local names = table.concat(first, ", ") .. (#sr > 3 and " +" .. #sr - 3 or ""); local pts = mine and T.points(v.id, whoami) or 0
      local btn = not v.done and v.can and not v.got[whoami] and not v.pressed and not v.passed; w.roll:SetShown(btn); w.no:SetShown(btn); w.res:SetShown(not btn); K.put(w.name, w, 51, 9, btn and 205 or 235, 16); K.put(w.sub, w, 51, 27, btn and 205 or 235, 14); K.put(w.res, w, 290, 16, 92, 18)
      w.res:SetText(v.done and (v.won == whoami and GOOD .. "You won|r" or v.won and WHITE .. v.won:match("^%S+") .. "|r" or v.tied and WARN .. "Tie|r" or GRAY .. "nobody|r") or v.got[whoami] and GOLD .. T.rollText({r = v.got[whoami]}) .. "|r" or v.passed and GRAY .. "passed|r" or "")
      w.sub:SetText(v.done and (v.won and GRAY .. "with " .. T.rollText(o[1]) .. "|r" .. (v.mine and v.won ~= whoami and "  " .. GOLD .. "+" .. T.after(rec, v.id, whoami, T.list()) .. " for you next run|r" or "") or v.tied and GRAY .. "They roll again.|r" or GRAY .. (not v.all and #sr > 0 and "The loot master decides." or "Nobody rolled.") .. "|r")
        or v.got[whoami] and GRAY .. "Best: " .. o[1].n .. " " .. T.rollText(o[1]) .. "|r" or v.only and (v.can and GOOD .. "Tie! Roll again.|r" or GRAY .. "Tie, they roll again.|r") or not v.can and GRAY .. "Reserved by " .. names .. "|r" or mine and not v.all and GOOD .. "You reserved this" .. (pts > 0 and ", +" .. pts or "") .. "|r" or GRAY .. (v.all and #sr > 0 and "Open for everybody now" or "Nobody reserved this") .. "|r")
    end
  end
  local h = 56 + #list * 56 + 10; f:SetHeight(h); f.card(430, h); if f.gone ~= b then f:Show() end
  if open == 0 then C_Timer.After(12, function() if T.batch == b and not T.live[1] then f:Hide() end end) end
end
function BUILD.eat()
  local out, all = {}, isOfficer(whoami)
  local function no(t) return WARN .. (t or "no") .. "|r" end
  if T.watching() then
    out[1] = {head = true, ACCENT .. "Right now|r", GRAY .. "Flask|r", GRAY .. "Food|r", GRAY .. "Elixirs|r"}; local rowsHere = {}
    for i = 1, GetNumGroupMembers() do local n, c; if IsInRaid() then local a, _, _, _, _, cl = GetRaidRosterInfo(i); n, c = short(a), cl else local u = i == GetNumGroupMembers() and "player" or "party" .. i; n, c = u == "player" and whoami or short(UnitName(u)), select(2, UnitClass(u)) end
      if n and T.sees(n) then local x = T.ate[n]; rowsHere[#rowsHere + 1] = {x and ((x.f or #x.e > 0) and 1 or 0) + (x.d and 1 or 0) or 3, n, {classed(n, not isSecret(c) and c or nil), not x and GRAY .. "too far away or dead|r" or x.f and GOOD .. x.f:gsub("^Flask of ", ""):gsub("^the ", "") .. "|r" or (#x.e > 0 and GRAY or WARN) .. "none|r", x and (x.d and GOOD .. "yes|r" or no()) or "", x and (#x.e > 0 and WHITE .. table.concat(x.e, ", ") .. "|r" or (x.f and GRAY or WARN) .. "none|r") .. (n == whoami and x.w ~= nil and GRAY .. (x.w and "   weapon buff on" or "   no weapon buff") .. "|r" or "") or ""}} end end
    table.sort(rowsHere, function(a, b) if a[1] ~= b[1] then return a[1] < b[1] end; return a[2] < b[2] end); for _, x in ipairs(rowsHere) do out[#out + 1] = x[3] end
  else
    local r; for _, list in ipairs({db.raids, db.dungeons}) do for _, x in ipairs(list) do local has; for _, b in ipairs(x.bosses) do has = has or b.con end; if has and (not r or x.start > r.start) then r = x end end end
    if not r then return {{GRAY .. "Shows who has a flask, elixirs and food on, in guild raids and practice runs.|r"}, {GRAY .. "Nothing recorded yet.|r"}} end
    out[1] = {head = true, ACCENT .. r.raid .. "|r  " .. GRAY .. date("%b %d", r.start) .. "|r", GRAY .. "Flask|r", GRAY .. "Food|r", GRAY .. "Elixirs per pull, used in fights|r"}
    for _, s in ipairs(T.consumed(r)) do if T.sees(s.n) then out[#out + 1] = T.eatRow(s, r) end end
  end
  if not all then out[#out + 1] = {GRAY .. "You see yourself. Officers see the raid.|r"} end
  return out
end
function BUILD.guild()
  local g, names, out = guildList(), {}, {}; for n in pairs(g) do names[n] = true end; for n in pairs(db.mates) do names[n] = true end
  local mine = unpackCard(myCard()); if whoami then names[whoami] = true end
  local order = {}; for n in pairs(names) do order[#order + 1] = n end
  local card = function(n) return n == whoami and mine or db.mates[n] end
  table.sort(order, function(a, b) local x, y = card(a) and 1 or 0, card(b) and 1 or 0; if x ~= y then return x > y end; return a < b end)
  local have = 0; for _, n in ipairs(order) do if card(n) then have = have + 1 end end
  out[1] = {head = true, ACCENT .. "Raider|r", GRAY .. "ilvl|r", GRAY .. "Professions|r", GOLD .. have .. "|r" .. GRAY .. " have the addon|r"}
  for _, n in ipairs(order) do
    local c, m, jobs, ench = card(n), g[n] or {}, {}, false
    if c and c.j then for j, r in c.j:gmatch("([^:,]+):(%d+)") do jobs[#jobs + 1] = jobIcon(j, r); ench = ench or j == "Enchanting" end else for _, j in ipairs({m.a or false, m.b or false}) do if j then jobs[#jobs + 1] = jobIcon(j); ench = ench or j == "Enchanting" end end end
    local note = {}; if ench then note[#note + 1] = ACCENT .. "Enchanter|r" end
    if c then if tonumber(c.me or 0) > 0 then note[#note + 1] = WARN .. c.me .. " enchants missing|r" end; if c.lo then note[#note + 1] = GRAY .. "saved: " .. c.lo:gsub(",", ", "):gsub(":", " ") .. "|r" end; local w = weekText(c); if w then note[#note + 1] = w == "done" and GOOD .. "weekly done|r" or GOLD .. "weekly " .. w .. "|r" end; if verNum(c.v) < verNum(VERSION) then note[#note + 1] = WARN .. "old version " .. tostring(c.v) .. "|r" elseif c.v ~= VERSION then note[#note + 1] = GRAY .. "v" .. tostring(c.v) .. "|r" end end
    out[#out + 1] = {classed(n, c and c.c or m.c), c and GOLD .. (c.il or "") .. "|r" or "", table.concat(jobs, "  "), table.concat(note, "  "), tip = c and T.tip(n, c) or nil}
  end
  return out
end
-- who somebody's raider is. Only ever typed in by that person, on that character
function T.altOf(t)
  t = (t or ""):gsub("[|;=,%c]", ""); if t == "" then if db.alt then db.alt[whoami] = nil end; changed(); return true end
  local low = t:lower(); for n in pairs(T.roster()) do if n:lower() == low then if n == whoami then return nil, "That is this character." end; db.alt = db.alt or {}; db.alt[whoami] = n; changed(); return true end end
  return nil, "Nobody in the guild is called " .. t .. ". Type the full name."
end
function T.raiderOf(n, c) local m = c and c.mn; if m and m ~= n and T.roster()[m] then return m end end
-- boss kills per person in guild raids. The game's Statistics page only counts Onyxia, not Hyjal or Barrow. Every raid night counts once, from the fullest copy
local withUs, withUsAt, weekOf, full = {}, -999, {}, {}
function T.withUs(n)
  if GetTime() - withUsAt > 30 then withUsAt = GetTime(); withUs, weekOf, full = {}, {}, {}; local by = {}; local from = T.reset(); from = from and from - 7 * 86400
    local function add(key, x) local k = 0; for _, b in ipairs(x.bosses) do if b.ok then k = k + 1 end end; if k > 0 and (not by[key] or k > by[key][2]) then by[key] = {x, k} end end
    for i, x in ipairs(db.raids) do if not x.practice and (x.guild or 0) >= 5 then add(x.lockout and raidKey(x.raid) .. x.lockout or "own" .. i, x) end end
    for _, l in ipairs({db.site, db.shared}) do for key, x in pairs(l) do local ok, y = pcall(unpackRaid, x); if ok and y then add(key, y) end end end
    for _, v in pairs(by) do local key = raidKey(v[1].raid); for _, b in ipairs(v[1].bosses) do if b.ok then for _, q in ipairs(b.here or {}) do if q.n then local o = withUs[q.n] or {}; withUs[q.n] = o; o[key] = (o[key] or 0) + 1
      if from and b.t >= from then local w = weekOf[q.n] or {}; weekOf[q.n] = w; w[key] = w[key] or {n = 0, raid = v[1].raid, seen = {}}; w = w[key]; if not w.seen[b.e or b.name] then w.seen[b.e or b.name] = true; w.n = w.n + 1 end end end end end end end end
  return withUs[n] or {}
end
-- which raids somebody is saved to: from their own addon, or without it from the guild raids of this week they were in. nil = nobody knows
local function bossesIn(raid)
  local key = raidKey(raid); if full[key] then return full[key] end; local m = T.bossCount(raid); for _, c in pairs(db.mates) do for name, b in (c.lo or ""):gmatch("([^:,]+):%d+/(%d+)") do if raidKey(name) == key then m = math.max(m, tonumber(b)) end end end; full[key] = m; return m
end
function T.lockOf(n, c)
  if c and c.v then local from = T.reset(); if n ~= whoami and c.lo and from and c.at and c.at < from - 7 * 86400 then return end; if c.lo then return c.lo end; if n == whoami then return end end
  T.withUs(n); local o = {}; for _, raid in ipairs(T.RAIDS) do local w = (weekOf[n] or {})[raidKey(raid)]; if w then o[#o + 1] = raid .. ":" .. w.n .. "/" .. math.max(w.n, bossesIn(raid)) end end
  return #o > 0 and table.concat(o, ",") or nil
end
-- Simple stays short: item level and raids. Terminal shows everything the card has, two bosses per line
function T.tip(n, c)
  local o, all, seen, rest = {ACCENT .. n .. "|r"}, {}, {}, 0
  if c.ib then o[2] = GRAY .. "Item level |r" .. GOLD .. (c.il or "?") .. "|r" .. GRAY .. ", highest |r" .. GOLD .. c.ib .. "|r" end
  local main = T.raiderOf(n, c); if main then local mc = main == whoami and unpackCard(myCard()) or db.mates[main] or {}; o[#o + 1] = GRAY .. "Alt of |r" .. classed(main, mc.c or (T.roster()[main] or {}).c) .. (mc.il and GRAY .. ", item level |r" .. GOLD .. mc.il .. "|r" or "") end
  for id, x in (c.k or ""):gmatch("(%d+):(%d+)") do local name = select(2, GetAchievementInfo(tonumber(id)))
    if name and not isSecret(name) and name:lower():find("%f[%a]kills?%f[%A]") then all[#all + 1] = {x, (name:gsub(" [kK]ills?", ""))}
      for _, raid in ipairs(T.RAIDS) do if raidKey(name) == raidKey(raid) then local r = seen[raid] or {0, 0}; seen[raid] = r; r[1], r[2] = r[1] + 1, r[2] + tonumber(x) end end end end
  if not db.map.egg then
    local us, week = T.withUs(n), {}; local lo = T.lockOf(n, c); for name, a, b in (lo or ""):gmatch("([^:,]+):(%d+)/(%d+)") do week[raidKey(name)] = a .. " of " .. b .. " this week" end
    for _, raid in ipairs(T.RAIDS) do local key, all2 = raidKey(raid), seen[raid]; local k = all2 and all2[2] or 0; local w = us[key] or 0; local mine2 = {week[key]}
      if k > 0 and k >= w then mine2[#mine2 + 1] = k .. (k == 1 and " kill" or " kills") elseif w > 0 then mine2[#mine2 + 1] = w .. (w == 1 and " kill" or " kills") .. " with us" end
      if #mine2 > 0 then o[#o + 1] = WHITE .. raid .. "|r  " .. GRAY .. table.concat(mine2, ", ") .. "|r" end end
    pcall(T.wkTip, n, c, o); return o
  end
  local function add(k, v) if v and v ~= "" then o[#o + 1] = {GRAY .. k .. "|r", WHITE .. v .. "|r"} end end
  add("saved", c.lo and c.lo:gsub(",", ", "):gsub(":", " ")); add("professions", c.j and c.j:gsub(",", ", "):gsub(":", " ")); add("enchants missing", c.me and tostring(c.me)); add("addon", c.v and tostring(c.v))
  local function boss(x) return x and GOLD .. x[1] .. "|r " .. WHITE .. x[2] .. "|r" or " " end
  local us = T.withUs(n); for _, raid in ipairs(T.RAIDS) do local w = us[raidKey(raid)]; if w then add(raid, w .. (w == 1 and " kill" or " kills") .. " with us") end end
  if #all > 0 then o[#o + 1] = GRAY .. #all .. " bosses killed|r" end
  for i = 1, math.min(#all, 60), 2 do o[#o + 1] = {boss(all[i]), boss(all[i + 1])} end; rest = #all - 60
  if rest > 0 then o[#o + 1] = GRAY .. "and " .. rest .. " more|r" end; pcall(T.wkTip, n, c, o); return o
end
function T.tipLine(t) if type(t) == "table" then GameTooltip:AddDoubleLine(t[1], t[2]) else GameTooltip:AddLine(t) end end
function BUILD.me()
  local c, out = unpackCard(myCard()), {}
  local function add(a, b) out[#out + 1] = {GRAY .. a .. "|r", b} end
  add("Status", active() and GOOD .. "On. Nothing to press.|r" or member() == false and WARN .. "Closed. This addon is for members of <" .. GUILD .. ">.|r" or db.off[whoami] and WARN .. "Off for this character|r" or GRAY .. "Starting|r")
  add("Item level", WHITE .. (c.il or "?") .. "|r"); add("Enchants missing", (tonumber(c.me or 0) > 0 and WARN or GOOD) .. (c.me or "?") .. "|r"); add("Lowest durability", WHITE .. (c.du or "?") .. "%|r")
  add("Raid lockouts", WHITE .. (c.lo and c.lo:gsub(",", ", "):gsub(":", " ") or "none") .. "|r")
  local jobs = {}; for j, r in (c.j or ""):gmatch("([^:,]+):(%d+)") do jobs[#jobs + 1] = jobIcon(j, r) end; add("Professions", table.concat(jobs, "   "))
  add("Weekly dungeon quest", weekText(c) == "done" and GOOD .. "done|r" or WHITE .. (weekText(c) or "not picked up") .. "|r")
  local top3 = {}; for i, x in ipairs(T.kills()) do if i <= 4 then top3[i] = GOLD .. x[3] .. "|r " .. WHITE .. x[2]:gsub(" [kK]ills?", "") .. "|r" end end; add("Most killed bosses", #top3 > 0 and table.concat(top3, GRAY .. ", |r") or GRAY .. "none yet|r")
  add("", ""); add("The guild gets", WHITE .. "class, spec, level, gear, enchants, professions, recipes, durability, lockouts, boss kills, weekly quest and weekly box, raid kills with the drops, finished guild raids with damage, healing and deaths|r"); add("Your raid gets", WHITE .. "potions and runes you used on a boss, and if your weapon had an oil or stone|r"); add("Saved on this PC", WHITE .. "runs: bosses, pulls, loot, rolls, the group, damage and healing, flasks and food before a pull|r"); add("Only on this PC", WHITE .. "dungeons, with their damage and healing, and cooldowns. They are never sent|r"); add("Never", WHITE .. "whispers, gold, chat|r")
  if newer then add("Update", WARN .. "version " .. newer .. " is out|r" .. GRAY .. "   " .. URL .. "|r") end
  return out
end
function BUILD.test() return {} end

local function draw()
  if not win or not win:IsShown() then return end
  if tab == "test" then win.scroll:Show(); win.box:SetText(report()) else win.scroll:Hide() end
  for _, b in ipairs(win.tabs) do local on = b.key == tab; b.text:SetText((on and "|cffffffff" or WHITE) .. b.label .. "|r"); if on then b:SetBackdropColor(0.639, 0.208, 0.933, 1) else b:SetBackdropColor(0.118, 0.102, 0.169, 1) end end
  win.paste:SetShown(tab == "sr" and isOfficer(whoami)); win.find:SetShown(tab == "raid")
  local old = T.behind(); win.ask:SetShown(tab == "guild" and old > 0 and not newer and isOfficer(whoami)); win.ask.text:SetText(WHITE .. "Ask " .. old .. (old == 1 and " person" or " people") .. " to update|r")
  for _, b in ipairs(win.filters) do local on = b.key == filter; b:SetShown(tab == "raid"); b.text:SetText((on and "|cffffffff" or GRAY) .. b.label .. "|r"); if on then b:SetBackdropColor(0.639, 0.208, 0.933, 1) else b:SetBackdropColor(0.169, 0.129, 0.251, 1) end end
  for _, b in ipairs(win.buttons) do b:SetShown((tab == "test" and not b.news) or (tab == "me" and b.me) or false) end
  top = math.max(0, math.min(top, #list - ROWS))
  for i, row in ipairs(rows) do
    local d = tab ~= "test" and list[top + i]
    if d then
      row.link, row.tip, row.click = d.link, d.tip, d.click; if d.head then row.bg:SetColorTexture(0.173, 0.114, 0.267, 1) else row.bg:SetColorTexture(0.118, 0.102, 0.169, i % 2 == 0 and 0.9 or 0.45) end
      local cols = COLS[tab == "raid" and T.q and "find" or tab]; for k = 1, 7 do local x, f = cols[k], row[k]; if x and d[k] then f:ClearAllPoints(); f:SetPoint("LEFT", x, 0); f:SetWidth((cols[k + 1] or 744) - x - 8); f:SetText(d[k]); f:Show() else f:Hide() end end
      row:Show()
    else row:Hide() end
  end
  win.foot:SetText(GRAY .. (#list > ROWS and tab ~= "test" and "Scroll for more   " or "") .. (tab == "raid" and (T.q and "Click a line to open that run" or "Click a run to see all of it") or tab == "eat" and "Looked at between fights, the game hides buffs in a fight" or tab == "roll" and "Practice: only people who reserved it can roll. Nobody reserved it = everybody can" or tab == "sr" and (T.list() and "Practice: only reserves can roll. Lose the roll = points for the next run, win it = back to 0" or "BiS goes first, then SR") or tab == "test" and "Test version. Click the text, Ctrl+A, Ctrl+C to copy" or "uncapped.win") .. "|r")
end
local function open(t) tab = t or tab; top = 0; local ok, l = pcall(BUILD[tab]); list = ok and l or {{WARN .. clean(l) .. "|r"}}; if not ok then save("Window: " .. tab, "error", clean(l)) end; draw() end
local waiting
refresh = function() if T.ui and T.ui.refresh then T.ui.refresh() end; if pane and pane:IsShown() and view == rec and not T.later then T.later = true; C_Timer.After(2, function() T.later = false; if pane:IsShown() then T.draw() end end) end; if win and win:IsShown() and tab ~= "test" and not waiting then waiting = true; C_Timer.After(1, function() waiting = false; local t = top; open(); top = t; draw() end) end end

local function flat(f, r, g, b, a) f:SetBackdrop({bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1}); f:SetBackdropColor(r, g, b, a); f:SetBackdropBorderColor(0.184, 0.161, 0.259, 1) end
T.flat = flat
local function show()
  if member() ~= true then say("this only works in <" .. GUILD .. ">."); return end
  if win then win:SetShown(not win:IsShown()); if win:IsShown() then open() end; return end
  win = CreateFrame("Frame", "UncappedAddonFrame", UIParent, "BackdropTemplate"); win:SetSize(760, 480); win:SetPoint("CENTER"); win:SetFrameStrata("HIGH"); win:SetMovable(true); win:SetClampedToScreen(true); win:EnableMouse(true); win:RegisterForDrag("LeftButton")
  win:SetScript("OnDragStart", win.StartMoving); win:SetScript("OnDragStop", win.StopMovingOrSizing); tinsert(UISpecialFrames, "UncappedAddonFrame"); flat(win, 0.078, 0.071, 0.11, 0.98)
  local title = win:CreateFontString(nil, "OVERLAY", "GameFontNormal"); title:SetPoint("TOPLEFT", 14, -14); title:SetText(ACCENT .. "UNCAPPED|r  " .. GRAY .. VERSION .. "|r")
  local x = CreateFrame("Button", nil, win); x:SetSize(26, 26); x:SetPoint("TOPRIGHT", -8, -8); local xt = x:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge"); xt:SetPoint("CENTER"); xt:SetText(GRAY .. "x|r"); x:SetScript("OnClick", function() win:Hide() end)
  win.tabs = {}
  for i, t in ipairs(TABS) do local b = CreateFrame("Button", nil, win, "BackdropTemplate"); b:SetSize(72, 24); b:SetPoint("TOPLEFT", 170 + (i - 1) * 78, -10); b.key, b.label = t[1], t[2]; b.text = b:CreateFontString(nil, "OVERLAY", "GameFontNormal"); b.text:SetPoint("CENTER"); flat(b, 0.118, 0.102, 0.169, 1); b:SetScript("OnClick", function() open(t[1]) end); win.tabs[i] = b end
  for i = 1, ROWS do
    local row = CreateFrame("Frame", nil, win); row:SetSize(744, H); row:SetPoint("TOPLEFT", 8, -46 - (i - 1) * H); row.bg = row:CreateTexture(nil, "BACKGROUND"); row.bg:SetAllPoints()
    for k = 1, 7 do local f = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); f:SetJustifyH("LEFT"); f:SetWordWrap(false); row[k] = f end
    row:EnableMouse(true); row:SetScript("OnMouseUp", function(self) if self.click then self.click() end end); row:SetScript("OnEnter", function(self) if self.tip then GameTooltip:SetOwner(self, "ANCHOR_CURSOR"); GameTooltip:ClearLines(); for _, t in ipairs(self.tip) do GameTooltip:AddLine(t) end; GameTooltip:Show() elseif self.link then GameTooltip:SetOwner(self, "ANCHOR_CURSOR"); GameTooltip:SetHyperlink(self.link); GameTooltip:Show() end end); row:SetScript("OnLeave", function() GameTooltip:Hide() end); rows[i] = row
  end
  win:EnableMouseWheel(true); win:SetScript("OnMouseWheel", function(_, d) top = top - d * 3; draw() end)
  win.foot = win:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall"); win.foot:SetPoint("BOTTOMLEFT", 14, 14)
  win.scroll = CreateFrame("ScrollFrame", "UncappedAddonScroll", win, "UIPanelScrollFrameTemplate"); win.scroll:SetPoint("TOPLEFT", 14, -46); win.scroll:SetPoint("BOTTOMRIGHT", -34, 48)
  local box = CreateFrame("EditBox", nil, win.scroll); box:SetMultiLine(true); box:SetAutoFocus(false); box:SetFontObject("ChatFontNormal"); box:SetWidth(700); box:SetScript("OnEscapePressed", function() win:Hide() end); win.scroll:SetScrollChild(box); win.box = box
  local e = CreateFrame("EditBox", nil, win, "BackdropTemplate"); e:SetSize(420, 24); e:SetPoint("BOTTOMRIGHT", -12, 10); flat(e, 0.169, 0.129, 0.251, 1); e:SetAutoFocus(false); e:SetFontObject("GameFontHighlightSmall"); e:SetTextInsets(8, 8, 0, 0); e:SetMaxLetters(0); win.paste = e
  local hint = e:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); hint:SetPoint("LEFT", 8, 0); hint:SetText(GRAY .. "Officers: click here and press Ctrl+V|r")
  e:SetScript("OnEditFocusGained", function() hint:Hide() end); e:SetScript("OnEditFocusLost", function(self) if self:GetText() == "" then hint:Show() end end); e:SetScript("OnEscapePressed", function(self) self:SetText(""); self:ClearFocus() end)
  e:SetScript("OnTextChanged", function(self, typed) local t = self:GetText(); if not typed or #t < 20 or self.busy then return end; self.busy = true; C_Timer.After(0.3, function() self.busy = false; local x = self:GetText(); local ok, m = pcall(x:find("UNW1@", 1, true) and T.pasteSite or pasteList, x); say(ok and m or "that didn't work: " .. clean(m)); self:SetText(""); self:ClearFocus(); open() end) end)
  local ask = CreateFrame("Button", nil, win, "BackdropTemplate"); ask:SetSize(210, 24); ask:SetPoint("BOTTOMRIGHT", -12, 10); flat(ask, 0.169, 0.129, 0.251, 1); ask.text = ask:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); ask.text:SetPoint("CENTER"); ask.asker = true; ask:SetScript("OnClick", T.remind); win.ask = ask
  local q = CreateFrame("EditBox", nil, win, "BackdropTemplate"); q:SetSize(200, 24); q:SetPoint("BOTTOMRIGHT", -274, 10); flat(q, 0.169, 0.129, 0.251, 1); q:SetAutoFocus(false); q:SetFontObject("GameFontHighlightSmall"); q:SetTextInsets(8, 8, 0, 0); q:SetMaxLetters(0); win.find = q; q.finder = true
  local qh = q:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); qh:SetPoint("LEFT", 8, 0); qh:SetText(GRAY .. "Search item, boss, raider|r")
  q:SetScript("OnEditFocusGained", function() qh:Hide() end); q:SetScript("OnEditFocusLost", function(self) if self:GetText() == "" then qh:Show() end end); q:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
  q:SetScript("OnEscapePressed", function(self) self:SetText(""); self:ClearFocus(); T.q = nil; open() end)
  q:SetScript("OnTextChanged", function(self, typed) if not typed or self.busy then return end; self.busy = true; C_Timer.After(0.3, function() self.busy = false; local t = self:GetText() or ""
    if t:find("^%s*UN[CW]1") then local ok, m = pcall(t:find("UNW1@", 1, true) and T.pasteSite or pasteList, t); say(ok and m or "that didn't work: " .. clean(m)); self:SetText(""); self:ClearFocus(); T.q = nil
    else t = t:match("^%s*(.-)%s*$"); T.q = #t >= 2 and t or nil end; open() end) end)
  win.filters = {}
  for i, t in ipairs({{"dungeon", "Dungeons"}, {"raid", "Raids"}, {"all", "All"}}) do local b = CreateFrame("Button", nil, win, "BackdropTemplate"); b:SetSize(80, 24); b:SetPoint("BOTTOMRIGHT", -12 - (i - 1) * 86, 10); b.key, b.label = t[1], t[2]; flat(b, 0.169, 0.129, 0.251, 1); b.text = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); b.text:SetPoint("CENTER"); b:SetScript("OnClick", function() filter = t[1]; open() end); win.filters[i] = b end
  win.buttons = {}
  local function button(label, i, me, fn) local b = CreateFrame("Button", nil, win, "BackdropTemplate"); b:SetSize(104, 24); b:SetPoint("BOTTOMRIGHT", -12 - (i - 1) * 110, 10); flat(b, 0.169, 0.129, 0.251, 1); b.text = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); b.text:SetPoint("CENTER"); b.text:SetText(label); b.me = me; b:SetScript("OnClick", fn); win.buttons[#win.buttons + 1] = b; return b end
  button("Save (reload)", 1, false, function() ReloadUI() end)
  button("Test again", 2, false, function() run(); C_Timer.After(2, draw) end)
  local news; news = button(db.news and "Boss news: on" or "Boss news: off", 2, true, function() db.news = not db.news or nil; news.text:SetText(db.news and "Boss news: on" or "Boss news: off") end); news.news = true
  local mapb; mapb = button(db.map.off and "Map icon: off" or "Map icon: on", 1, true, function() db.map.off = not db.map.off or nil; mapb.text:SetText(db.map.off and "Map icon: off" or "Map icon: on"); T.mini() end); mapb.news = true
  local off; off = button(whoami and db.on[whoami] and "Turn off" or "Turn on", 3, true, function() if db.on[whoami] then db.off[whoami] = true; db.on[whoami] = nil; off.text:SetText("Turn on") else db.off[whoami] = nil; db.on[whoami] = true; off.text:SetText("Turn off"); pcall(T.wake) end; pcall(enterRaid); open() end)
  win:Show(); open()
end
SLASH_UNCAPPEDADDON1 = "/uncapped"
T.oldWindow = show
function T.toggle() local ok = T.ui and T.ui.toggle and pcall(T.ui.toggle); if not ok then if T.ui then save("New window", "error", "fell back to the old one") end; show() end end      -- if the new window breaks, the old one opens
SlashCmdList.UNCAPPEDADDON = function(msg) if not db then return end; if type(msg) == "string" and msg:lower():find("old") then show() else T.toggle() end end
-- the round button at the minimap. Members only, can be moved and hidden
function T.mini()
  if not Minimap or not db then return end; local m, b = db.map, T.map
  if not member() or m.off then if b then b:Hide() end; return end
  if not b then
    b = CreateFrame("Button", "UncappedAddonMapButton", Minimap); T.map = b; b:SetSize(28, 28); b:SetFrameStrata("MEDIUM"); b:SetFrameLevel(8); b:RegisterForClicks("LeftButtonUp", "RightButtonUp"); b:RegisterForDrag("LeftButton")
    local i = b:CreateTexture(nil, "ARTWORK"); i:SetAllPoints(); i:SetTexture("Interface\\AddOns\\" .. ADDON .. "\\icon.tga")
    local h = b:CreateTexture(nil, "HIGHLIGHT"); h:SetAllPoints(); h:SetTexture("Interface\\AddOns\\" .. ADDON .. "\\icon.tga"); h:SetBlendMode("ADD"); h:SetAlpha(0.35)
    b.dot = b:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge"); b.dot:SetPoint("TOPRIGHT", 3, 4); b.dot:SetText(WARN .. "!|r")
    function b.place()
      local a, r = math.rad(db.map.a or 200), Minimap:GetWidth() / 2 + 6; local x, y = math.cos(a), math.sin(a)
      if GetMinimapShape and GetMinimapShape() == "SQUARE" then local k = 1 / math.max(math.abs(x), math.abs(y)); x, y = x * k, y * k end
      b:ClearAllPoints(); b:SetPoint("CENTER", Minimap, "CENTER", x * r, y * r)
    end
    b:SetScript("OnClick", function(_, key) if key == "RightButton" and T.mapRed and pcall(T.mapRed) then return end; T.toggle() end)
    b:SetScript("OnDragStart", function() GameTooltip:Hide(); b:SetScript("OnUpdate", function() local x, y = GetCursorPosition(); local k, cx, cy = Minimap:GetEffectiveScale(), Minimap:GetCenter(); if cx then db.map.a = math.floor(math.deg(math.atan2(y / k - cy, x / k - cx)) + 0.5); b.place() end end) end)
    b:SetScript("OnDragStop", function() b:SetScript("OnUpdate", nil) end)
    b:SetScript("OnEnter", function() GameTooltip:SetOwner(b, "ANCHOR_LEFT"); GameTooltip:ClearLines(); GameTooltip:AddLine(ACCENT .. "Uncapped|r  " .. GRAY .. VERSION .. "|r")
      GameTooltip:AddLine(rec and GOOD .. "Recording this run|r" or active() and WHITE .. "On|r" or GRAY .. (db.off[whoami] and "Off for this character|r" or "Starting|r")); if newer then GameTooltip:AddLine(WARN .. "Version " .. newer .. " is out|r") end
      for _, x in ipairs(T.cooldowns and T.cooldowns() or {}) do if x.ready then GameTooltip:AddLine(GOOD .. x.name .. " is ready|r" .. (x.other and GRAY .. "  " .. x.who .. "|r" or "")) end end
      GameTooltip:AddLine(GRAY .. "Click to open, drag to move|r"); GameTooltip:Show() end)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
  end
  b.place(); b.dot:SetShown(newer ~= nil); b:Show()
end

---------------------------------------------------------------- what Book.lua and Window.lua may use
T.sameList = function(id) return same[id] or {} end; T.oldTest = function() if not win or not win:IsShown() then show() end; open("test") end
T.core = {ADDON = ADDON, VERSION = VERSION, GRAY = GRAY, WHITE = WHITE, GOOD = GOOD, WARN = WARN, ACCENT = ACCENT, GOLD = GOLD, say = say, save = save, clean = clean, isSecret = isSecret, look = look, now = now, short = short, member = member, active = active, changed = function() changed() end, checksum = checksum, isOfficer = isOfficer, unpackCard = unpackCard, myCard = myCard,
  guildList = guildList, jobIcon = jobIcon, classed = classed, classOf = classOf, named = named, clock = clock, num = num, people = people, downOf = downOf, lengthOf = lengthOf, pretty = pretty, icon = icon, whereNow = whereNow, raidKey = raidKey, ownRaid = ownRaid, unpackRaid = unpackRaid, weekText = weekText, itemName = itemName, build = BUILD, report = report, URL = URL,
  db = function() return db end, me = function() return whoami end, rec = function() return rec, dungeon end, newer = function() return newer end, send = function(...) return send(...) end, refresh = function() refresh() end}

---------------------------------------------------------------- start
-- on by itself for every member of the guild, at any level. Characters outside the guild: closed
local hello, greeted
local function greet()                       -- one line in your own chat at login
  if greeted or not whoami then return end; local m = member(); if m == nil or (not m and not T.again) then return end; greeted = true
  if not m then say(VERSION .. " is closed. It only works in <" .. GUILD .. ">.")
  elseif db.off[whoami] then say(VERSION .. " is turned off for this character.")
  else say(VERSION .. (T.quiet() and " (test version, not sent to the guild yet)" or "") .. " is running. Type |cffffff00/uncapped|r to open it.") end
end
local wake
function wake()
  if not whoami then return end; local m = member()
  if m and not db.on[whoami] and not db.off[whoami] then db.on[whoami] = true; greeted = true; say(VERSION .. " is on for this character. It records raids and dungeons and shares your gear, professions and recipes with the guild. Everything it saves and shares: |cffffff00/uncapped|r, Settings, What it saves and shares.") end
  greet(); pcall(T.mini)
  if not m and not T.again then C_Timer.After(20, function() T.again = true; pcall(wake) end) end                              -- the game is sometimes slow to say which guild you are in
  if m == false and T.again and db.on[whoami] then db.on[whoami] = nil; db.mates = {}; db.lists = {}; db.shared = {}; db.nums = {}; db.site = {}; db.siteMade, db.siteHave = nil, nil; db.recipes, db.bis, db.next, db.away = {}, nil, nil, nil end      -- this character left the guild: forget what the others shared. Characters that were never in it don't touch anything
  refresh(); if not (active()) then return end
  pcall(T.unpackShipped); enterRaid(); T.startLooking(); if rec then C_Timer.After(15, function() pcall(T.noteReserve) end) end
  if not hello then hello = true; C_Timer.After(math.random(8, 15), function() if send("GUILD", "H;" .. VERSION) == "ok" then plan(5, 25); T.askNext(); for _, l in pairs(db.lists) do announce(l) end; offerRaids(20, 90); C_Timer.After(math.random(5, 40), function() send("GUILD", "N;" .. (db.siteMade or 0)); T.askSite(); if T.bookHello then T.bookHello() end end) end end)
    local function again() plan(5, 60); C_Timer.After(1200, again) end; C_Timer.After(1200, again) end
end
T.wake = wake
local quiet = {READY_CHECK_FINISHED = true, QUEST_TURNED_IN = true, UPDATE_INSTANCE_INFO = true, UI_INFO_MESSAGE = true, UNIT_SPELLCAST_START = true, UNIT_SPELLCAST_SUCCEEDED = true, PLAYER_GUILD_UPDATE = true, PLAYER_EQUIPMENT_CHANGED = true, SKILL_LINES_CHANGED = true}
local f = CreateFrame("Frame")
f:RegisterEvent("ADDON_LOADED"); f:RegisterEvent("PLAYER_ENTERING_WORLD"); f:RegisterEvent("PLAYER_REGEN_DISABLED"); f:RegisterEvent("PLAYER_REGEN_ENABLED")
f:SetScript("OnEvent", function(_, event, ...)
  if event == "ADDON_LOADED" then
    if ... ~= ADDON then return end
    UncappedAddonDB = type(UncappedAddonDB) == "table" and UncappedAddonDB or {}; db = UncappedAddonDB
    if db.version ~= VERSION then db.places = {}; db.runs = 0 end                                  -- new version, new test results. Raids are kept
    for _, k in ipairs({"places", "raids", "dungeons", "mates", "on", "off", "lists", "shared", "best", "week", "weekids", "map", "site", "hist", "recipes", "cd"}) do db[k] = db[k] or {} end; db.cards, db.record, db.talk = nil, nil, nil
    whoami = short(UnitName("player")); db.missing = {}; db.version = VERSION
    for n, c in pairs(db.mates) do if now() - (c.at or 0) > 30 * 86400 then db.mates[n] = nil end end
    for i, l in pairs(db.lists) do if (l.pull or 0) < now() - 3 * 86400 then db.lists[i] = nil end end
    for i, x in pairs(db.shared) do if (x.start or 0) < now() - 14 * 86400 then db.shared[i] = nil end end
    for e in pairs(EVENTS) do
      local valid = not (C_EventUtils and C_EventUtils.IsEventValid) or C_EventUtils.IsEventValid(e)
      if not valid or not pcall(f.RegisterEvent, f, e) then db.missing[e] = true end
    end
    for e in pairs(quiet) do if e:find("^UNIT_") then pcall(f.RegisterUnitEvent, f, e, "player") else pcall(f.RegisterEvent, f, e) end end
    if C_ChatInfo and C_ChatInfo.RegisterAddonMessagePrefix then pcall(C_ChatInfo.RegisterAddonMessagePrefix, PREFIX) end
    return
  end
  if not db then return end
  if event == "PLAYER_ENTERING_WORLD" then
    C_Timer.After(3, function() local ok, err = pcall(wake); if not ok then save("Start", "error", clean(err)) end end); later(8)
  elseif event == "PLAYER_REGEN_DISABLED" then later(3)
  elseif event == "PLAYER_REGEN_ENABLED" then later(2); pcall(T.startLooking)
  elseif quiet[event] then
    local ok, err = pcall(function(...)
      if event == "UPDATE_INSTANCE_INFO" then if rec then learnLockout() end; changed()
      elseif event == "UI_INFO_MESSAGE" then onTrade(event, ...)
      elseif event == "QUEST_TURNED_IN" then T.turnedIn((...)); C_Timer.After(5, changed)
      elseif event == "READY_CHECK_FINISHED" then C_Timer.After(1, function() local ok, err = pcall(T.ready); if not ok then save("Ready check", "error", clean(err)) end end)
      elseif event == "PLAYER_GUILD_UPDATE" then wake()
      elseif event:find("^UNIT_") then onCast(event, ...)
      else changed() end
    end, ...); if not ok then save("Event " .. event, "error", clean(err)) end
  else
    if rec and record[event] then local ok, err = pcall(record[event], ...); if not ok then save("Recording: " .. event, "error", clean(err)) end; refresh() end
    local names = EVENTS[event]; if not names then return end
    if event == "CHAT_MSG_ADDON" then local p = ...; if isSecret(p) then save("Addon messages from others", "hidden"); return elseif p ~= PREFIX then return end end      -- ignore every other addon's messages
    if event ~= "CHAT_MSG_SYSTEM" and event ~= "CHAT_MSG_ADDON" then                                                                          -- system text is only checked for /roll
      save("Event " .. event, "ok")
      for i, label in ipairs(names) do save("Event " .. event .. ": " .. label, look((select(i, ...)))) end
    end
    if after[event] then local ok, err = pcall(after[event], ...); if not ok then save("Event " .. event, "error", clean(err)) end end
    if event == "ENCOUNTER_START" then later(5) elseif event == "ENCOUNTER_END" then later(4) end
  end
end)
