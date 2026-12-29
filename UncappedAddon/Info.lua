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
function T.askWhere(id) if T.hasJournal() or got[id] or GetTime() - (asked[id] or -9999) < 600 then return end; asked[id] = GetTime(); if C.send("GUILD", "O;=GW?;" .. id) ~= "ok" then asked[id] = GetTime() - 580 end end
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
  local o = {}; for _, x in ipairs(T.hasJournal() and index[id] or got[id] or {}) do o[#o + 1] = x end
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
