-- Uncapped Addon: things only you can see. Do you already have an item (worn, bags, bank), and the people you ran dungeons with.
-- NOTHING in this file is ever sent: not to the guild, not to officers, not to the website. There is no send in here on purpose.
local ADDON, T = ...
local C = T.core
local GRAY, WHITE, GOOD, WARN, GOLD = C.GRAY, C.WHITE, C.GOOD, C.WARN, C.GOLD
local isSecret, now, short = C.isSecret, C.now, C.short
local function call(fn, ...) if not fn then return end; local ok, a, b = pcall(fn, ...); if ok and not isSecret(a) then return a, b end end

---------------------------------------------------------------- do I already have it?
-- db.have["Name"] = {at = last bank visit, ids = {[item] = true}}: rare and better items in your bank. The game may only show the bank while it is open, so the last visit is kept
local function mybank() local db, me = C.db(), C.me(); return db and me and (db.have or {})[me] or nil end
local function count(id, bank) local n = call(C_Item and C_Item.GetItemCount or GetItemCount, id, bank); return type(n) == "number" and n or 0 end
-- "worn", "bags", "bank" or nil. A page with every drop asks this hundreds of times at once, so what the game said is kept until the next picture on the screen
local seen, worn, seenAt = {}, {}, nil
function T.have(id)
  local t = GetTime(); if t ~= seenAt then seenAt, seen, worn = t, {}, {}; for slot = 1, 19 do local x = call(GetInventoryItemID, "player", slot); if x then worn[x] = true end end end
  if seen[id] ~= nil then return seen[id] or nil end; local where = worn[id] and "worn" or nil
  if not where then local here = count(id, false); local b = mybank(); where = here > 0 and "bags" or (count(id, true) > here or b and b.ids[id]) and "bank" or nil end
  seen[id] = where or false; return where
end
local SAY = {worn = "you wear it", bags = "in your bags", bank = "in your bank"}
function T.haveText(id) return SAY[T.have(id) or ""] end
function T.haveOf(spec) local n, all = 0, T.bisFor(spec, "b"); for _, x in ipairs(all) do if T.have(x.id) then n = n + 1 end end; return n, #all end
local bags
local function bankBags()
  if bags then return bags end; bags = {}
  for k, v in pairs(Enum and Enum.BagIndex or {}) do local l = tostring(k):lower(); if type(v) == "number" and (l == "bank" or l:find("^bankbag") or l:find("^characterbanktab")) then bags[#bags + 1] = v end end
  if #bags == 0 then bags = {-1, 5, 6, 7, 8, 9, 10, 11} end; return bags
end
local open = false
local function readBank()
  local db, me = C.db(), C.me(); if not open or not db or not me or not C_Container then return end; local ids, n, slots = {}, 0, 0
  for _, bag in ipairs(bankBags()) do local size = call(C_Container.GetContainerNumSlots, bag) or 0; slots = slots + size
    for slot = 1, size do local id = call(C_Container.GetContainerItemID, bag, slot); local q = id and call(C_Item.GetItemQualityByID, id); if id and (q or 0) >= 3 and not ids[id] then ids[id] = true; n = n + 1 end end end
  if slots == 0 then C.save("Bank check", "empty", "bank is open but shows no slots"); return end
  db.have = db.have or {}; db.have[me] = {at = now(), ids = ids}; C.save("Bank check", "ok", slots .. " slots, " .. n .. " rare or better"); C.refresh()
end
-- does the game also answer when the bank is closed? Only for the test page
local function afar() local b = mybank(); if not b then return end; local all, yes = 0, 0; for id in pairs(b.ids) do all = all + 1; if count(id, true) > count(id, false) then yes = yes + 1 end end; if all > 0 then C.save("Bank check with the bank closed", yes > 0 and "ok" or "empty", yes .. " of " .. all .. " found") end end

---------------------------------------------------------------- people you ran dungeons with
-- db.met["Name"] = {c = class, g = in the guild, k = runs, at = last time, w = last dungeon, run = start of that run, mark = "good", "bad" or "ninja", note = your words}
local KEEP = 1000
local told = {}
local function units() local o, n = {}, call(GetNumGroupMembers) or 0; if call(IsInRaid) then for i = 1, n do o[i] = "raid" .. i end else for i = 1, n - 1 do o[i] = "party" .. i end end; return o end
local function nameOf(u) local n = short(UnitName(u)); if n and n ~= UNKNOWNOBJECT and n ~= "Unknown" and n ~= C.me() then return n end end
function T.met() local db = C.db(); db.met = db.met or {}; return db.met end
function T.metWord(m) return m.mark == "good" and GOOD .. "cool|r" or m.mark == "bad" and WARN .. "avoid|r" or m.mark == "ninja" and WARN .. "ninja looter|r" or "" end
local function look()
  if not C.db() or not C.me() or not C.active() then return end; local met, here = T.met(), {}; local run, dungeon = C.rec()
  for _, u in ipairs(units()) do local n = nameOf(u)
    if n then
      here[n] = true; local m = met[n]
      if m and (m.mark or m.note) and not told[n] then told[n] = true; C.say(n .. ": " .. (m.mark and T.metWord(m) or "your note") .. (m.note and (m.mark and ", " or " ") .. "\"" .. m.note .. "\"" or "") .. GRAY .. " (last run: " .. (m.w or "?") .. ", " .. date("%b %d", m.at) .. ". Only you see this.)|r")
        if m.mark == "ninja" then local id = "Interface\\Icons\\Ability_Stealth"; T.addToast({title = WARN .. "Ninja looter in your group|r", text = WHITE .. n .. "|r" .. GRAY .. (m.note and ": " .. m.note or ", " .. (m.w or "?") .. ", " .. date("%b %d", m.at)) .. "\nOnly you see this.|r", icon = id, lines = math.ceil((#n + #(m.note or "") + 2) / 40) + 1, time = 20, click = function() if T.metShow then T.metShow(n) end end}, true); pcall(PlaySound, SOUNDKIT and SOUNDKIT.RAID_WARNING or 8959, "Master") end end
      if run and dungeon then
        if not m then m = {k = 0}; met[n] = m end; local _, c = UnitClass(u); if c and not isSecret(c) then m.c = c end; local g = call(UnitIsInMyGuild, u); m.g = g and true or nil
        if m.run ~= run.start then m.run = run.start; m.k = m.k + 1 end; m.at, m.w = now(), run.raid
      end
    end
  end
  for n in pairs(told) do if not here[n] then told[n] = nil end end
  local all = {}; for n, m in pairs(met) do if not m.mark and not m.note then all[#all + 1] = n end end
  if #all > KEEP then table.sort(all, function(a, b) return met[a].at < met[b].at end); for i = 1, #all - KEEP do met[all[i]] = nil end end
end
T.lookAround = look
-- marked people first, then the newest. q = part of a name or of your note
function T.metList(q)
  local o = {}; q = q and q:lower(); for n, m in pairs(T.met()) do if not q or n:lower():find(q, 1, true) or m.note and m.note:lower():find(q, 1, true) then o[#o + 1] = {n = n, m = m} end end
  table.sort(o, function(a, b) if a.m.at ~= b.m.at then return a.m.at > b.m.at end; return a.n < b.n end); return o
end

---------------------------------------------------------------- crafters whose recipes nobody has seen yet
function T.silent(only)                     -- only = one profession letter
  local o, g, db = {}, T.roster(), C.db()
  for n, x in pairs(g) do for _, j in ipairs(T.jobsOf(n)) do local p; for k, v in pairs(T.LETTER) do if v == j[1] and k ~= "M" and k ~= "C" then p = k end end
    if p and (not only or p == only) and not db.recipes[n .. "/" .. p] then local a, b = ((db.mates[n] or {}).tv or (db.mates[n] or {}).v or ""):match("^(%d+)%.(%d+)"); o[#o + 1] = {n = n, raw = x.raw, c = x.c, on = x.on or n == C.me(), job = j[1], why = n == C.me() and "open your window once" or not a and "no addon seen" or tonumber(a) == 0 and tonumber(b) < 16 and "old version " .. db.mates[n].v or "hasn't opened the window yet"} end end end
  table.sort(o, function(a, b) if a.on ~= b.on then return a.on end; if a.job ~= b.job then return a.job < b.job end; return a.n < b.n end); return o
end

local f, soon = CreateFrame("Frame"), false
for _, e in ipairs({"BANKFRAME_OPENED", "BANKFRAME_CLOSED", "PLAYERBANKSLOTS_CHANGED", "BAG_UPDATE_DELAYED", "GROUP_ROSTER_UPDATE", "PLAYER_ENTERING_WORLD", "ENCOUNTER_END"}) do if not (C_EventUtils and C_EventUtils.IsEventValid) or C_EventUtils.IsEventValid(e) then pcall(f.RegisterEvent, f, e) end end
local function try(name, fn) local ok, err = pcall(fn); if not ok then C.save(name, "error", C.clean(err)) end end
f:SetScript("OnEvent", function(_, event)
  if not C.db() then return end
  if event == "BANKFRAME_OPENED" then open = true; C_Timer.After(1, function() try("Bank check", readBank) end)
  elseif event == "BANKFRAME_CLOSED" then open = false; C_Timer.After(2, function() if not open then try("Bank check with the bank closed", afar) end end)
  elseif event == "PLAYERBANKSLOTS_CHANGED" or event == "BAG_UPDATE_DELAYED" then if open and not soon then soon = true; C_Timer.After(1, function() soon = false; try("Bank check", readBank) end) end
  else C_Timer.After(event == "PLAYER_ENTERING_WORLD" and 6 or 2, function() try("People you ran with", look) end) end
end)

---------------------------------------------------------------- does the game tell an addon what killed you? Only a line on the Testing page, on this PC
local dead = CreateFrame("Frame"); pcall(dead.RegisterEvent, dead, "PLAYER_DEAD")
dead:SetScript("OnEvent", function() C_Timer.After(1, function()
  local name = "What killed me"; local get = C_DeathRecap and C_DeathRecap.GetRecapEvents or DeathRecap_GetEvents; if not get then C.save(name, "empty", "this game doesn't have it"); return end
  local ok, l = pcall(get); if not ok then C.save(name, "error", "no answer"); return end; if isSecret(l) then C.save(name, "hidden", "all of it"); return end
  local x = type(l) == "table" and l[1]; if isSecret(x) then C.save(name, "hidden", "the last hit"); return end; if type(x) ~= "table" then C.save(name, "empty", "no hits listed"); return end
  local spell, who = x.spellName, x.sourceName; if isSecret(spell) or isSecret(who) then C.save(name, "hidden", "spell or name"); return end
  C.save(name, (spell or who or x.event) and "ok" or "empty", tostring(spell or "a hit") .. " from " .. tostring(who or "nobody known"))
end) end)
