-- Uncapped Addon: disenchants in a guild raid. Who does them, what came out, and what that is worth.
-- Prices come from the last Auctionator scan of the person who disenchanted it.
-- Only officers and the raid leader see the page. Messages: O;=E;when;name,name = who disenchants · O;=V;item;mat.count,...;mat.copper.days,... = what came out and the scan
-- O;=H? = who has scans of the last 7 days · O;=H;mat.low.high,... = lowest and highest price in them
local _, T = ...
local C = T.core
local now, isSecret = C.now, C.isSecret
-- a guild raid, or a practice run (T.on is only the practice run)
local function inRun() local r, dungeon = C.rec(); return r ~= nil and (not dungeon or T.on()) end
local EPICMAT = 20725                        -- an epic gives a Nexus Crystal
local MATS = {20725, 274030, 14344, 14343, 16204, 16203, 16202}
local function whole(n) return type(n) == "number" and not isSecret(n) and n or nil end
-- the last scan of this copy: copper, days old
function T.scan(id)
  local a = Auctionator and Auctionator.API and Auctionator.API.v1; if not a or not a.GetAuctionPriceByItemID then return end
  local ok, p = pcall(a.GetAuctionPriceByItemID, "UncappedAddon", id); p = ok and whole(p); if not p or p <= 0 then return end
  local ok2, d = pcall(function() return a.GetAuctionAgeByItemID("UncappedAddon", id) end); return math.floor(p), ok2 and whole(d) and math.floor(d) or nil
end
function T.matCount() local o, get = {}, C_Item and C_Item.GetItemCount or GetItemCount; for _, id in ipairs(MATS) do local ok, n = pcall(get, id); o[id] = ok and whole(n) or 0 end; return o end
local function myScan() local o = {}; for _, id in ipairs(MATS) do local p, d = T.scan(id); if p then o[#o + 1] = id .. "." .. p .. "." .. (d or "") end end; return table.concat(o, ",") end
local function readScan(t) local o = {}; for id, p, d in (t or ""):gmatch("(%d+)%.(%d+)%.(%d*)") do o[tonumber(id)] = {p = tonumber(p), d = tonumber(d)} end; return o end
local function readMats(t) local o = {}; for id, n in (t or ""):gmatch("(%d+)%.(%d+)") do id, n = tonumber(id), tonumber(n); if T.isMat("item:" .. id .. ":") and n > 0 and n <= 20 then o[#o + 1] = {id, n} end end; return o end

-- the last 7 days in this copy's scans: Auctionator keeps the lowest and the highest cheapest offer of every day. Only the few mats are read, never the whole list
local WEEK = 7
function T.scanWeek(id)
  local a = Auctionator; local db, zero = a and a.Database, a and a.Constants and a.Constants.SCAN_DAY_0; if not db or not db.GetPriceHistory or not zero then return end
  local ok, days = pcall(db.GetPriceHistory, db, tostring(id)); if not ok or type(days) ~= "table" then return end; local from, lo, hi = math.floor((time() - zero) / 86400) - WEEK + 1, nil, nil
  for _, d in ipairs(days) do local l, h, day = whole(d.minSeen), whole(d.maxSeen), whole(d.rawDay); if l and h and day and day >= from and l > 0 then lo, hi = math.min(lo or l, l), math.max(hi or h, h) end end
  return lo and math.floor(lo), hi and math.floor(hi)
end
-- every day this copy scanned it, oldest first, for the little chart. Auctionator keeps 21 days. Read when somebody opens the page, never sent
function T.scanDays(id)
  local a = Auctionator; local db, zero = a and a.Database, a and a.Constants and a.Constants.SCAN_DAY_0; if not db or not db.GetPriceHistory or not zero then return {} end
  local ok, days = pcall(db.GetPriceHistory, db, tostring(id)); if not ok or type(days) ~= "table" then return {} end; local o, from = {}, math.floor((time() - zero) / 86400) - 20
  for _, d in ipairs(days) do local l, h, day = whole(d.minSeen), whole(d.maxSeen), whole(d.rawDay); if l and h and day and l > 0 and day >= from then o[#o + 1] = {day = day, at = day * 86400 + zero, lo = l, hi = math.max(l, h)} end end
  table.sort(o, function(x, y) return x.day < y.day end); return o
end
-- how many were up on the day of the last scan: the most Auctionator saw that day
function T.scanUp(id)
  local db = Auctionator and Auctionator.Database; if not db or not db.GetPriceHistory then return end; local ok, days = pcall(db.GetPriceHistory, db, tostring(id)); local d = ok and type(days) == "table" and days[1]; local n = type(d) == "table" and whole(d.available); return n and n > 0 and math.floor(n) or nil
end
local function myWeek() local o = {}; for _, id in ipairs(MATS) do local lo, hi = T.scanWeek(id); if lo then o[#o + 1] = id .. "." .. lo .. "." .. hi end end; return table.concat(o, ",") end
local weeks, askedWeek, toldWeek = {}, -9999, -9999      -- person -> {at, text}
function T.askWeek() if C.db().noah or GetTime() - askedWeek < 600 then return end; askedWeek = GetTime(); C.send("GUILD", "O;=H?") end
-- one mat: lowest, highest, how many people's scans
function T.week7(id)
  local lo, hi, n = nil, nil, 0; local function add(t) for i, l, h in t:gmatch("(%d+)%.(%d+)%.(%d+)") do if tonumber(i) == id then l, h = tonumber(l), tonumber(h); lo, hi, n = math.min(lo or l, l), math.max(hi or h, h), n + 1 end end end
  add(myWeek()); for who, w in pairs(C.db().noah and {} or weeks) do if GetTime() - w.at < 43200 then add(w.t) else weeks[who] = nil end end; return lo, hi, n
end
T.MATLIST = MATS

-- what came out goes to the disenchant it belongs to
local prices = {}                            -- person -> scan text, for a price before the first disenchant
local function keep(who, id, mats, scan, again)
  if scan ~= "" then prices[who] = scan end
  local r = C.rec(); if not r then return end; if scan ~= "" then r.px = r.px or {}; r.px[who] = scan end; if id == 0 then C.refresh(); return end
  for i = #(r.trail or {}), 1, -1 do local x = r.trail[i]; if x.de and x.i == id and x.f == who and not x.m then x.m = mats ~= "" and mats or nil; C.refresh(); return end end
  if not again then C_Timer.After(15, function() keep(who, id, mats, scan, true) end) end      -- the disenchant itself can arrive a moment later
end
local function say(id, mats) local to = T.runChannel(); if not to then return end; local text, tries = "O;=V;" .. id .. ";" .. mats .. ";" .. myScan(), 0
  local function go() tries = tries + 1; if C.send(to, text) ~= "ok" and tries < 6 then C_Timer.After(20, go) end end; go() end
function T.deDone(id, was)                   -- this copy just disenchanted a raid drop
  if not inRun() then return end; local is, o = T.matCount(), {}; for _, m in ipairs(MATS) do local n = is[m] - (was[m] or 0); if n > 0 then o[#o + 1] = m .. "." .. n end end
  local mats = table.concat(o, ","); keep(C.me(), id, mats, myScan()); say(id, mats)
end

-- who disenchants: picked by an officer or the raid leader, the newest pick wins
local function leads(who) for i = 1, IsInRaid() and GetNumGroupMembers() or 0 do local n, rank = GetRaidRosterInfo(i); if not isSecret(n) and not isSecret(rank) and rank == 2 and C.short(n) == who then return true end end; return false end
T.leads = leads
-- officers of our guild, and whoever leads a guild raid while it is running. Making a raid group somewhere is not enough
function T.deSee() local me = C.me(); if me == nil or C.member() ~= true then return false end; if C.isOfficer(me) then return true end; local run, dungeon = C.rec(); return run ~= nil and not dungeon and leads(me) and true or false end
function T.deers() local d = C.db().deers; return d and d.names or {} end
local function isPicked(n) for _, x in ipairs(T.deers()) do if x == n then return true end end; return false end
local function tellPicks() local d = C.db().deers; if d then C.send("GUILD", "O;=E;" .. d.at .. ";" .. table.concat(d.names, ",")) end end
function T.pickDE(n)
  if not T.deSee() then return end; local o, on = {}, false; for _, x in ipairs(T.deers()) do if x == n then on = true else o[#o + 1] = x end end; if not on and #o < 6 then o[#o + 1] = n end; table.sort(o)
  C.db().deers = {at = now(), names = o}; tellPicks(); C.refresh(); if n == C.me() then keep(n, 0, "", myScan()) end
end
function T.deHeard(who, rest)
  if rest == "=H?" then if GetTime() - toldWeek > 300 and not C.db().noah then toldWeek = GetTime(); C_Timer.After(math.random(1, 15), function() local t = myWeek(); if t ~= "" then C.send("GUILD", "O;=H;" .. t) end end) end; return true end
  local wk = rest:match("^=H;([%d%.,]+)$"); if wk then if C.db().noah then return true end; weeks[who] = {at = GetTime(), t = wk}; C.refresh(); return true end
  local at, names = rest:match("^=E;(%d+);(.*)$"); at = tonumber(at)
  if at then if not (C.isOfficer(who) or leads(who)) or at > now() + 600 or #names > 200 then return true end; local d = C.db().deers; if d and d.at >= at then return true end
    local o = {}; for n in names:gmatch("[^,]+") do if #o < 6 then o[#o + 1] = (n:gsub("|", "")) end end; C.db().deers = {at = at, names = o}; if isPicked(C.me()) and inRun() then C_Timer.After(math.random(1, 5), function() say(0, "") end) end; C.refresh(); return true end
  local id, mats, scan = rest:match("^=V;(%d+);([%d%.,]*);([%d%.,]*)$"); if id then if inRun() and T.member(who) then keep(who, tonumber(id), mats, scan) end; return true end
end
-- a raid starts: officers' copies tell the picks once more, the picked people tell their price
local told
local function tick() C_Timer.After(30, tick); pcall(function() local r = C.rec(); if not r or not inRun() or told == r then return end; told = r; if C.isOfficer(C.me()) then C_Timer.After(math.random(1, 20), tellPicks) end; if isPicked(C.me()) then keep(C.me(), 0, "", myScan()); say(0, "") end end) end; C_Timer.After(40, tick)
-- whose turn: the one in the group with the fewest so far
function T.nextDE()
  local r = C.rec(); local many, best = {}, nil; for _, x in ipairs(r and r.trail or {}) do if x.de then many[x.f] = (many[x.f] or 0) + 1 end end
  for _, n in ipairs(T.deers()) do if (n == C.me() or T.member(n)) and (not best or (many[n] or 0) < (many[best] or 0)) then best = n end end; return best
end
function T.deText() local n = inRun() and T.nextDE(); return n and "Goes to " .. n .. " to disenchant." or "It can be disenchanted." end

-- the price of one mat: the scan of the person who disenchanted, else your own
function T.matPrice(r, who, id) local s = who and readScan(r and r.px and r.px[who] or prices[who])[id]; if s then return s.p, s.d, who end; local p, d = T.scan(id); return p, d, p and C.me() or nil end
-- everything disenchanted in one raid: rows {id, by, mats, copper, guess, own}, and the sum
function T.pot(r)
  local o, have = {rows = {}, sum = 0, open = 0, guess = 0, own = 0}, {}
  local function add(id, by, m) local mats, guess = readMats(m), false; if #mats == 0 then local ok, q = pcall(C_Item.GetItemQualityByID, id); if ok and q == 4 then mats, guess = {{EPICMAT, 1}}, true end end
    local sum, own = #mats > 0 and 0 or nil, false; for _, x in ipairs(mats) do local p, _, whose = T.matPrice(r, by, x[1]); if p and sum then sum = sum + p * x[2]; own = own or whose ~= by else sum = nil end end
    if sum then o.sum = o.sum + sum; if own then o.own = o.own + 1 end else o.open = o.open + 1 end; if guess then o.guess = o.guess + 1 end; o.rows[#o.rows + 1] = {id = id, by = by, mats = mats, sum = sum, guess = guess} end
  for _, x in ipairs(r.trail or {}) do if x.de then have[x.i] = (have[x.i] or 0) + 1; add(x.i, x.f, x.m) end end
  local used = {}; local function loot(l) for _, x in ipairs(l or {}) do if not T.isMat(x.i) then local who, _, de = C.whereNow(r, x, used); local id = tonumber(x.i:match("item:(%d+)")); if de and id then if (have[id] or 0) > 0 then have[id] = have[id] - 1 else add(id, who) end end end end end
  for _, b in ipairs(r.bosses or {}) do loot(b.loot) end; loot(r.loot); return o
end
-- lowest item level worn, of the people in that raid
function T.lowest(r, max)
  local o = {}; for _, p in ipairs(C.people(r)) do local c = p.n == C.me() and C.unpackCard(C.myCard()) or C.db().mates[p.n]; local il = c and tonumber(c.il); if il and il > 0 then o[#o + 1] = {n = p.n, il = il, c = p.c or c.c} end end
  table.sort(o, function(a, b) if a.il ~= b.il then return a.il < b.il end; return a.n < b.n end); while #o > max do table.remove(o) end; return o, #C.people(r)
end
-- money with the game's own coin pictures. T.goldText is the same in letters, for text that gets copied out of the game
local COIN = {g = "|TInterface\\MoneyFrame\\UI-GoldIcon:12:12:1:0|t", s = "|TInterface\\MoneyFrame\\UI-SilverIcon:12:12:1:0|t", c = "|TInterface\\MoneyFrame\\UI-CopperIcon:12:12:1:0|t"}
T.COIN = COIN.g
function T.coins(t) return (t:gsub("(%d)([gsc])%f[%A]", function(n, k) return n .. COIN[k] end)) end
function T.gold(c) return T.coins(T.goldText(c)) end
function T.goldText(c) c = math.floor(c or 0); if c > 0 and c < 100 then return c .. "c" end; local g, s = math.floor(c / 10000), math.floor(c / 100) % 100; return g >= 100 and g .. "g" or g > 0 and g .. "g" .. (s > 0 and " " .. s .. "s" or "") or s .. "s" end
