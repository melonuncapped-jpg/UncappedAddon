-- Uncapped Addon 0.2.1
-- Tests what an addon can read in WoW Forever: in town, in a dungeon, in a raid, in and out of fights.
-- It only writes down "readable" or "hidden" plus a few harmless numbers (how many items, boss ID).
-- "Record raids" (off until you press it, per character) also saves raid nights on this PC: bosses, pulls, who was in the raid, and who looted what.
-- An officer can then add that raid at uncapped.win. The addon itself sends none of it anywhere.
-- It never saves chat, whispers or gold, and it never clicks, rolls, trades or writes in chat.
-- Two people with this addon can test together: "Find testers" checks if the copies can reach each other,
-- "Share my card" sends the card you see in the window (class, level, gear, professions) to other testers in the guild.
-- A character stays silent, and does not answer other testers, until you press one of those two buttons on it.
-- /uncapped = open the report

local ADDON, VERSION, PREFIX = "UncappedAddon", "0.2.1", "UNCAPPED"
local db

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

---------------------------------------------------------------- recording a raid night
-- db.raids = { {raid, lockout, size, start, by, bosses = { {e, name, ok, t, len, here = { {n, c, r} }, loot = { {i, w, r} } } }, loot = {} } }. Newest last, 12 kept.
local rec, pull = nil, nil      -- the raid we are in, and the pull we are on
local whoami
local now = function() return GetServerTime and GetServerTime() or time() end
local function recording() return whoami and db.record[whoami] or false end
local function lockoutOf(name, difficulty)
  for i = 1, GetNumSavedInstances() or 0 do
    local n, id, _, diff, locked, extended, _, isRaid = GetSavedInstanceInfo(i)
    if all(n, id, diff) == "ok" and n == name and diff == difficulty and isRaid and (locked or extended) and id and id ~= 0 then return id end
  end
end
-- the game only gives a raid its lockout ID after the first kill, and a second night has the same ID: put both nights in one record
local function learnLockout()
  if not rec or rec.lockout then return end
  local ok, id = pcall(lockoutOf, rec.raid, rec.diff); if not ok or not id then return end
  for i = #db.raids, 1, -1 do
    local old = db.raids[i]
    if old ~= rec and old.lockout == id and old.raid == rec.raid then
      for _, b in ipairs(rec.bosses) do old.bosses[#old.bosses + 1] = b end; for _, l in ipairs(rec.loot) do old.loot[#old.loot + 1] = l end
      for k = #db.raids, 1, -1 do if db.raids[k] == rec then table.remove(db.raids, k) end end
      rec = old; return
    end
  end
  rec.lockout = id
end
local function enterRaid()
  local inside, kind = IsInInstance(); if isSecret(kind) or isSecret(inside) then return end
  if not inside or kind ~= "raid" or not recording() then rec, pull = nil, nil; return end
  local name, _, diff, _, size = GetInstanceInfo(); if all(name, diff, size) ~= "ok" then return end
  if rec and rec.raid == name and rec.diff == diff then return end
  rec = nil
  local last = db.raids[#db.raids]   -- after a /reload before the first kill
  if last and last.raid == name and last.diff == diff and not last.lockout and now() - last.start < 6 * 3600 then rec = last end
  if not rec then rec = {raid = name, diff = diff, size = size, start = now(), bosses = {}, loot = {}}; db.raids[#db.raids + 1] = rec; while #db.raids > 12 do table.remove(db.raids, 1) end end
  learnLockout(); if RequestRaidInfo then pcall(RequestRaidInfo) end
  print("|cffd7b8ffUncapped Addon|r is recording this raid. Type |cffffff00/uncapped|r to see it or turn it off.")
end
local function whoIsHere(boss, tries)
  local here, hid = {}, false
  for i = 1, GetNumGroupMembers() do
    local n, _, _, _, _, class, _, _, _, _, _, role = GetRaidRosterInfo(i)
    if isSecret(n) then hid = true elseif n then here[#here + 1] = {n = n, c = not isSecret(class) and class or nil, r = not isSecret(role) and role or nil} end
  end
  boss.here = here; if (hid or #here == 0) and tries < 5 then C_Timer.After(3, function() pcall(whoIsHere, boss, tries + 1) end) end
end
-- The same item can be reported by the roll window, the boss loot event and the chat line. Per item and person: keep the highest count of any one source.
local counts = setmetatable({}, {__mode = "k"})
local function addLoot(place, source, link, who, roll)
  if isSecret(link) then rec.hidden = (rec.hidden or 0) + 1; return end
  local id = type(link) == "string" and link:match("item:(%d+)"); if not id then return end
  local ok, quality = pcall(C_Item and C_Item.GetItemQualityByID or function() end, tonumber(id)); if ok and not isSecret(quality) and quality and quality < (source == "chat" and 4 or 3) then return end
  who = not isSecret(who) and who and who ~= "" and who:match("^[^%-]+") or nil
  local c = counts[place]; if not c then c = {}; counts[place] = c end
  local key = id .. "|" .. (who or "?"); local k = c[key]; if not k then k = {rows = 0}; c[key] = k end
  k[source] = (k[source] or 0) + 1
  if k[source] > k.rows then k.rows = k.rows + 1; place.loot[#place.loot + 1] = {i = link, w = who, r = roll}
  elseif roll then for _, l in ipairs(place.loot) do if l.i:match("item:(%d+)") == id and l.w == who and not l.r then l.r = roll; break end end end
end
local function lastKill(boss) for i = #rec.bosses, 1, -1 do local b = rec.bosses[i]; if b.ok and (not boss or b.e == boss) then return b end end end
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
local drops = {}
local record = {}
function record.ENCOUNTER_START(id, name) if all(id, name) == "ok" then pull = {e = id, at = now()} end end
function record.ENCOUNTER_END(id, name, _, size, success)
  if all(id, name, success) ~= "ok" then rec.hidden = (rec.hidden or 0) + 1; return end
  local b = {e = id, name = name, ok = success == 1, t = now(), len = pull and pull.e == id and now() - pull.at or 0, here = {}, loot = {}}; pull = nil
  if not isSecret(size) and size and size > 0 then rec.size = size end
  rec.bosses[#rec.bosses + 1] = b
  if b.ok then drops = {}; whoIsHere(b, 0); if RequestRaidInfo then C_Timer.After(3, function() pcall(RequestRaidInfo) end) end; C_Timer.After(20, function() pcall(learnLockout) end) end
end
function record.UPDATE_INSTANCE_INFO() learnLockout() end
function record.LOOT_HISTORY_UPDATE_DROP(boss, key)
  if all(boss, key) ~= "ok" or drops[boss .. ":" .. key] then return end
  local d = C_LootHistory.GetSortedInfoForDrop(boss, key); if look(d) ~= "ok" or look(d.winner) ~= "ok" then return end
  local b = lastKill(boss); if not b then return end
  drops[boss .. ":" .. key] = true
  local roll = d.winner.roll; addLoot(b, "roll", d.itemHyperlink, d.winner.playerName, not isSecret(roll) and type(roll) == "number" and roll or nil)
end
function record.ENCOUNTER_LOOT_RECEIVED(boss, _, link, _, who)
  local b = not isSecret(boss) and lastKill(boss); if b then addLoot(b, "boss", link, who) end
end
function record.CHAT_MSG_LOOT(text)
  if isSecret(text) then rec.hidden = (rec.hidden or 0) + 1; return end
  local link, who = chatLoot(text); if not link then return end
  local b = lastKill(); addLoot(b and now() - b.t < 900 and b or rec, "chat", link, who)
end
local function recordReport(out)
  out[#out + 1] = "== RAID NIGHTS ON THIS PC =="
  out[#out + 1] = recording() and "Recording is ON for this character." or "Recording is OFF for this character. Press Record raids to turn it on."
  for i = #db.raids, 1, -1 do
    local r, kills, loot = db.raids[i], 0, 0; loot = #r.loot; for _, b in ipairs(r.bosses) do if b.ok then kills = kills + 1 end; loot = loot + #b.loot end
    out[#out + 1] = ("%s, %s: %d down, %d pulls, %d items%s%s"):format(r.raid, date("%b %d %H:%M", r.start), kills, #r.bosses, loot, r.lockout and "" or " (no lockout yet)", r.hidden and (", " .. r.hidden .. " hidden by the game") or "")
  end
  out[#out + 1] = ""
end

---------------------------------------------------------------- can two copies of the addon talk to each other?
-- P = are you there? · O = yes, I am · C = a piece of a data card. ME is a random number, so we can ignore our own messages.
local ME = tostring(math.random(100000, 999999))
local pings, testers, incoming, lastReply = {}, {}, {}, {}
local function send(channel, text, target)
  local ok, result = pcall(C_ChatInfo.SendAddonMessage, PREFIX, text, channel, target)
  if not ok then return "blocked", clean(result) end
  if isSecret(result) then return "hidden" end
  if result == nil or result == true or result == 0 then return "ok" end
  local word; if type(result) == "number" and Enum and Enum.SendAddonMessageResult then for k, v in pairs(Enum.SendAddonMessageResult) do if v == result then word = k end end end
  return "blocked", word or tostring(result)
end
local function ping(channel, target)
  local token = tostring(math.random(100000, 999999)); pings[token] = {at = GetTime(), channel = channel, place = where()}
  local state, note = send(channel, "P;" .. ME .. ";" .. token .. ";" .. channel, target)
  save("Send to other testers: " .. channel, state, note)
end
local function pingAll()
  if IsInGuild() then ping("GUILD") else save("Send to other testers: GUILD", "empty", "not in a guild") end
  if IsInRaid() then ping("RAID") elseif GetNumGroupMembers() > 1 then ping("PARTY") end
  for _, t in pairs(testers) do if t.name then ping("WHISPER", t.name) end end
end
local autoPing = {}
local function talking(on) if on and whoami then db.talk[whoami] = true end; return whoami and db.talk[whoami] or false end
local function tryPing() if not talking() then return end; local p = where(); if autoPing[p] and GetTime() - autoPing[p] < 300 then return end; autoPing[p] = GetTime(); pingAll() end

-- the card: only what is in this list. The window shows it before you send it.
local function myCard()
  local card = {}
  local function add(key, fn) local ok, v = pcall(fn); if ok and not isSecret(v) and v ~= nil then card[#card + 1] = key .. "=" .. tostring(v) end end
  add("class", function() return (select(2, UnitClass("player"))) end)
  add("level", function() return UnitLevel("player") end)
  add("ilvl", function() return ("%.1f"):format((select(2, GetAverageItemLevel()))) end)
  add("jobs", function() local o = {}; for i = 1, select("#", GetProfessions()) do local x = select(i, GetProfessions()); if x then local n, _, r = GetProfessionInfo(x); o[#o + 1] = n .. " " .. r end end; return #o > 0 and table.concat(o, "/") or nil end)
  add("gear", function() local o = {}; for slot = 1, 19 do local link = GetInventoryItemLink("player", slot); if link then local id, ench = link:match("item:(%d+):(%d*)"); if id then o[#o + 1] = slot .. ":" .. id .. (ench ~= "" and ":" .. ench or "") end end end; return #o > 0 and table.concat(o, ",") or nil end)
  return table.concat(card, ";")
end
local sharing
local function share(done)
  if sharing then return end
  if not IsInGuild() then done("You're not in a guild, so there is nobody to send it to."); return end
  local text, parts = myCard(), {}; for i = 1, #text, 200 do parts[#parts + 1] = text:sub(i, i + 199) end
  local id, i = tostring(math.random(1000, 9999)), 0; sharing = true
  local function step()
    i = i + 1; local state, note = send("GUILD", ("C;%s;%s;%d;%d;%s"):format(ME, id, i, #parts, parts[i]))
    if state ~= "ok" then sharing = nil; save("Send my card", state, note); done("The game blocked it: " .. (note or state)); return end
    if i < #parts then C_Timer.After(1.1, step) else sharing = nil; save("Send my card", "ok", #text .. " letters in " .. #parts .. " pieces"); done("Sent. Ask the other tester if it arrived.") end   -- the game allows about one message a second
  end
  step()
end

local refresh = function() end
local function onMessage(text, channel, who)
  if not talking() then return end
  if isSecret(text) then save("Receive from another tester", "hidden"); return end
  local kind, from, a, b, rest = text:match("^(%u);(%d+);(%d+);([%w]+);?(.*)$"); if not kind or from == ME then return end
  local name = not isSecret(who) and who or nil
  if not testers[from] then testers[from] = {name = name}; print("|cffd7b8ffUncapped Addon:|r found another tester" .. (name and ": " .. name or "") .. ".") end
  if kind == "P" then
    save("Receive from another tester: " .. b, "ok"); if lastReply[from .. b] and GetTime() - lastReply[from .. b] < 1 then return end; lastReply[from .. b] = GetTime()
    if b == "WHISPER" then if name then send("WHISPER", "O;" .. ME .. ";" .. a .. ";WHISPER", name) end else send(b, "O;" .. ME .. ";" .. a .. ";" .. b) end
  elseif kind == "O" then
    local p = pings[a]; if p then p.replies = (p.replies or 0) + 1; save("Round trip with another tester: " .. p.channel, "ok", ("%.1f seconds"):format(GetTime() - p.at), p.place) end
  elseif kind == "C" then
    local total, piece = rest:match("^(%d+);(.*)$"); total = tonumber(total); local n = tonumber(b); if not total or not n or total > 20 or n < 1 or n > total then return end
    local key = from .. a; local c = incoming[key]; if not c then c = {got = 0}; incoming[key] = c end
    if not c[n] then c[n] = piece; c.got = c.got + 1 end
    if c.got == total then incoming[key] = nil; db.cards[name or ("tester " .. from)] = {at = date("%Y-%m-%d %H:%M"), card = table.concat(c, "", 1, total)}; save("Receive a card from another tester", "ok", total .. " pieces"); print("|cffd7b8ffUncapped Addon:|r a test card arrived" .. (name and " from " .. name or "") .. ".") end
  end
  refresh()
end

---------------------------------------------------------------- things the game tells an addon by itself
local EVENTS = {
  ENCOUNTER_START = {"boss ID", "boss name", "difficulty", "size"},
  ENCOUNTER_END = {"boss ID", "boss name", "difficulty", "size", "killed or wiped"},
  BOSS_KILL = {"boss ID", "boss name"},
  CHAT_MSG_LOOT = {"loot text", "who"},
  CHAT_MSG_SYSTEM = {"system text (rolls)"},
  ENCOUNTER_LOOT_RECEIVED = {"boss ID", "item ID", "item link", "amount", "who", "class"},
  LOOT_OPENED = {}, LOOT_READY = {}, START_LOOT_ROLL = {"roll ID", "time"}, LOOT_HISTORY_UPDATE_DROP = {"boss ID", "drop ID"}, LOOT_HISTORY_UPDATE_ENCOUNTER = {"boss ID"},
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
  if isSecret(text) then save("/roll results", "hidden") elseif text:find("%(%d+%-%d+%)") then save("/roll results", "ok") end
end
function after.LOOT_OPENED()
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

---------------------------------------------------------------- run
local running
local function run(reason)
  if running then return end; running = true
  local place = where()
  for _, t in ipairs(tests) do
    local ok, state, note = pcall(t.fn)
    if ok then save(t.name, state or "empty", note, place) else save(t.name, "error", clean(state), place) end
  end
  pcall(tryInspect); pcall(tryPing)
  db.runs = (db.runs or 0) + 1; db.last = date("%Y-%m-%d %H:%M"); running = false
end
local last = {}
local function later(seconds) C_Timer.After(seconds, function() local p = where(); if last[p] and GetTime() - last[p] < 45 then return end; last[p] = GetTime(); run() end) end

local function report()
  local out = {"UNCAPPED ADDON " .. VERSION, "Game " .. tostring((GetBuildInfo())) .. " (" .. tostring((select(2, GetBuildInfo()))) .. "), interface " .. tostring((select(4, GetBuildInfo()))) .. ", project " .. tostring(WOW_PROJECT_ID),
    "Tests run: " .. (db.runs or 0) .. ", last " .. (db.last or "never"), ""}
  recordReport(out)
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
  if next(db.cards) then
    out[#out + 1] = "== CARDS FROM OTHER TESTERS =="
    for name, c in pairs(db.cards) do out[#out + 1] = name .. " (" .. c.at .. "): " .. c.card:gsub(";", " | ") end
    out[#out + 1] = ""
  end
  out[#out + 1] = "== MY CARD (only sent when you press Share my card) =="; out[#out + 1] = (myCard():gsub(";", " | ")); out[#out + 1] = ""
  if next(db.missing) then local m = {}; for e in pairs(db.missing) do m[#m + 1] = e end; table.sort(m); out[#out + 1] = "Events this game doesn't have: " .. table.concat(m, ", ") end
  return table.concat(out, "\n")
end

---------------------------------------------------------------- window
local win
local function show()
  if not win then
    win = CreateFrame("Frame", "UncappedAddonFrame", UIParent, "BasicFrameTemplateWithInset")
    win:SetSize(684, 530); win:SetPoint("CENTER"); win:SetFrameStrata("DIALOG"); win:SetMovable(true); win:EnableMouse(true); win:RegisterForDrag("LeftButton")
    win:SetScript("OnDragStart", win.StartMoving); win:SetScript("OnDragStop", win.StopMovingOrSizing); tinsert(UISpecialFrames, "UncappedAddonFrame")
    local title = win:CreateFontString(nil, "OVERLAY", "GameFontHighlight"); title:SetPoint("TOP", 0, -6); title:SetText("Uncapped Addon: click the text, Ctrl+A, Ctrl+C")
    local scroll = CreateFrame("ScrollFrame", "UncappedAddonScroll", win, "UIPanelScrollFrameTemplate"); scroll:SetPoint("TOPLEFT", 14, -32); scroll:SetPoint("BOTTOMRIGHT", -34, 92)
    local box = CreateFrame("EditBox", nil, scroll); box:SetMultiLine(true); box:SetAutoFocus(false); box:SetFontObject("ChatFontNormal"); box:SetWidth(620)
    box:SetScript("OnEscapePressed", function() win:Hide() end); scroll:SetScrollChild(box); win.box = box
    local say = win:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall"); say:SetPoint("BOTTOMLEFT", 160, 50); win.say = say
    local function button(label, i, fn) local b = CreateFrame("Button", nil, win, "UIPanelButtonTemplate"); b:SetSize(128, 24); b:SetPoint("BOTTOMLEFT", 14 + ((i - 1) % 5) * 132, i > 5 and 44 or 14); b:SetText(label); b:SetScript("OnClick", fn); return b end
    refresh = function() if win:IsShown() then win.box:SetText(report()) end end
    button("Test again now", 1, function() run(); say:SetText("Testing..."); C_Timer.After(2, function() say:SetText("Done."); refresh() end) end)
    button("Find testers", 2, function()
      talking(true); say:SetText("Looking for other testers..."); pingAll()
      C_Timer.After(3, function() local n = 0; for _ in pairs(testers) do n = n + 1 end; if n > 0 then pingAll() end; say:SetText(n == 0 and "Nobody answered. The other person has to press Find testers too." or n .. (n == 1 and " tester" or " testers") .. " found."); refresh() end)
    end)
    button("Share my card", 3, function() talking(true); say:SetText("Sending..."); share(function(m) say:SetText(m); refresh() end) end)
    button("Save (reload)", 4, function() ReloadUI() end)
    local rb; local function label() rb:SetText(recording() and "Recording: ON" or "Record raids") end
    rb = button("Record raids", 6, function()
      if not whoami then return end; db.record[whoami] = not recording() or nil; label(); pcall(enterRaid)
      say:SetText(recording() and "On. It saves bosses, who is in the raid and loot, on this PC only." or "Off. Nothing new is recorded."); refresh()
    end)
    label()
    button("Start over", 5, function() db.places = {}; db.cards = {}; db.runs = 0; say:SetText("Test results cleared. Raid nights are kept."); refresh() end)
  end
  win.box:SetText(report()); win:Show()
end
SLASH_UNCAPPEDADDON1 = "/uncapped"
SlashCmdList.UNCAPPEDADDON = function() if db then show() end end

---------------------------------------------------------------- start
local f = CreateFrame("Frame")
f:RegisterEvent("ADDON_LOADED"); f:RegisterEvent("PLAYER_ENTERING_WORLD"); f:RegisterEvent("PLAYER_REGEN_DISABLED"); f:RegisterEvent("PLAYER_REGEN_ENABLED")
f:SetScript("OnEvent", function(_, event, ...)
  if event == "ADDON_LOADED" then
    if ... ~= ADDON then return end
    UncappedAddonDB = type(UncappedAddonDB) == "table" and UncappedAddonDB or {}; db = UncappedAddonDB; db.places = db.places or {}; db.cards = db.cards or {}; db.talk = db.talk or {}; db.record = db.record or {}; db.raids = db.raids or {}; whoami = UnitName("player"); if isSecret(whoami) then whoami = nil end; db.missing = {}; db.version = VERSION
    for e in pairs(EVENTS) do
      local valid = not (C_EventUtils and C_EventUtils.IsEventValid) or C_EventUtils.IsEventValid(e)
      if not valid or not pcall(f.RegisterEvent, f, e) then db.missing[e] = true end
    end
    pcall(f.RegisterEvent, f, "UPDATE_INSTANCE_INFO")
    if C_ChatInfo and C_ChatInfo.RegisterAddonMessagePrefix then pcall(C_ChatInfo.RegisterAddonMessagePrefix, PREFIX) end
    return
  end
  if not db then return end
  if event == "PLAYER_ENTERING_WORLD" then
    C_Timer.After(2, function() local ok, err = pcall(enterRaid); if not ok then save("Recording", "error", clean(err)) end end)
    later(8); if not f.hello then f.hello = true; C_Timer.After(9, function() print("|cffd7b8ffUncapped Addon|r is testing quietly. Type |cffffff00/uncapped|r to see the report.") end) end
  elseif event == "PLAYER_REGEN_DISABLED" then later(3)
  elseif event == "PLAYER_REGEN_ENABLED" then later(2)
  else
    if rec and recording() and record[event] then local ok, err = pcall(record[event], ...); if not ok then save("Recording: " .. event, "error", clean(err)) end end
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
