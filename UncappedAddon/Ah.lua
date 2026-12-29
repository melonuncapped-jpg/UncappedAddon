-- Uncapped Addon: auction prices from the guild. Open an item from the search and every copy with Auctionator that is online answers with its own scans.
-- Nothing is copied or stored: one item is asked for at a time, one short line comes back, and it is forgotten when you log out.
-- O;=G?;item = who has a price · O;=G;item;last price;days old;lowest;highest = the scan, and the last 7 days in it
local _, T = ...
local C = T.core
local OLD = 1800
local got, asked, gave, lastAsk = {}, {}, {}, -99      -- got[item][name] = {p, d, lo, hi, at}
local function book() local ok, db = pcall(function() return Auctionator.Database.db end); return ok and type(db) == "table" and db or nil end
function T.hasAuctionator() return book() ~= nil end
local function mine(id) local p, d = T.scan(id); if not p then return end; local lo, hi = T.scanWeek(id); return {p = p, d = d, lo = lo, hi = hi} end
-- names of what is in your own Auctionator list. The game only knows a name after the item was loaded once, so the first search warms them up, a few at a time
local warm
function T.ahWarm()
  local db = book(); if warm or not db then return end; warm = true; local want = {}
  for key in pairs(db) do local id = tonumber(key); if id and not T.name(id) then want[#want + 1] = id end end
  local i = 0; local function step() if InCombatLockdown() then C_Timer.After(5, step); return end
    for _ = 1, 40 do i = i + 1; if not want[i] then T.ahText = nil; C.refresh(); return end; pcall(C_Item.RequestLoadItemDataByID, want[i]) end; C_Timer.After(0.25, step) end; step()
end
local found, foundAt = {}, 0
function T.ahFind(q, max)
  local db = book(); if not db or #q < 3 then return {} end; q = q:lower(); if T.ahText == q and GetTime() - foundAt < 10 then return found end; local o = {}
  for key in pairs(db) do local id = tonumber(key); local n = id and T.name(id); if n then local low = n:lower(); local at = low:find(q, 1, true); if at then o[#o + 1] = {id = id, n = n, k = low == q and 0 or at == 1 and 1 or 2} end end end
  table.sort(o, function(a, b) if a.k ~= b.k then return a.k < b.k end; if #a.n ~= #b.n then return #a.n < #b.n end; if a.n ~= b.n then return a.n < b.n end; return a.id < b.id end)
  o.all = #o; while #o > max do table.remove(o) end; T.ahText, found, foundAt = q, o, GetTime(); return o
end
function T.askPrice(id)
  local t = GetTime(); if t - (asked[id] or -999) < 300 then return end
  if t - lastAsk < 1.5 then C_Timer.After(1.6, function() T.askPrice(id) end); return end
  asked[id], lastAsk = t, t; if C.send("GUILD", "O;=G?;" .. id) ~= "ok" then asked[id] = t - 280 end
  C_Timer.After(7, function() C.refresh() end)
end
-- many items at once, only for the plan. O;=GL?;id.id = who has prices · O;=GL;id.price.days,... = the last scans
local askedList, gaveList = -9999, -9999
function T.askPrices(ids)
  if GetTime() - askedList < 600 then return end; askedList = GetTime(); local line = ""
  local function out() if line ~= "" then C.send("GUILD", "O;=GL?;" .. line); line = "" end end
  for _, id in ipairs(ids) do if #line + #tostring(id) > 225 then out() end; line = line .. (line == "" and "" or ".") .. id end; out(); C_Timer.After(12, function() C.refresh() end)
end
function T.askingList() return GetTime() - askedList < 12 end
-- the newest price anybody told us: copper, days, who
function T.newest(id) local x = T.prices(id)[1]; if x then return x.p, x.d, x.n end end
local function giveList(rest)
  if C.db().noah or not book() or InCombatLockdown() then return end; local out, line = {}, ""
  for id in rest:gmatch("%d+") do local p, d = T.scan(tonumber(id)); if p then local x = id .. "." .. p .. "." .. (d or ""); if #line + #x > 235 then out[#out + 1] = line; line = "" end; line = line .. (line == "" and "" or ",") .. x end end; if line ~= "" then out[#out + 1] = line end
  for i, l in ipairs(out) do if i <= 3 then C_Timer.After(math.random(1, 6) + i * 1.5, function() C.send("GUILD", "O;=GL;" .. l) end) end end
end
function T.heardPrices() local n = 0; for _, l in pairs(got) do for _ in pairs(l) do n = n + 1 end end; return n end
function T.asking(id) return GetTime() - (asked[id] or -999) < 7 end
-- everybody's price for one item, the newest scan first. Then lowest, highest
function T.prices(id)
  local o, lo, hi = {}, nil, nil; local me = mine(id); if me then me.n = C.me(); o[1] = me end
  for n, x in pairs(got[id] or {}) do if GetTime() - x.at < OLD then o[#o + 1] = x else got[id][n] = nil end end
  for _, x in ipairs(o) do if x.lo then lo, hi = math.min(lo or x.lo, x.lo), math.max(hi or x.hi, x.hi) end end
  table.sort(o, function(a, b) local p, q = a.d or 99, b.d or 99; if p ~= q then return p < q end; if a.p ~= b.p then return a.p < b.p end; return a.n < b.n end); return o, lo, hi
end
local many, manyAt = 0, 0
function T.ahHeard(who, rest)
  local ask = rest:match("^=GL%?;([%d%.]+)$"); if ask then if GetTime() - gaveList > 60 then gaveList = GetTime(); C_Timer.After(5, function() gaveList = GetTime() end) elseif GetTime() - gaveList > 5 then return end; giveList(ask); return end
  local list = rest:match("^=GL;([%d%.,]+)$"); if list then for i, p, d in list:gmatch("(%d+)%.(%d+)%.(%d*)") do i, p = tonumber(i), tonumber(p); if p > 0 then got[i] = got[i] or {}; local old = got[i][who] or {}; got[i][who] = {n = who, p = p, d = tonumber(d), lo = old.lo, hi = old.hi, at = GetTime()} end end; C.refresh(); return end
  local id = tonumber(rest:match("^=G%?;(%d+)$"))
  if id then local t = GetTime(); if C.db().noah or not book() or InCombatLockdown() or t - (gave[id] or -999) < 60 then return end; if t - manyAt > 60 then many, manyAt = 0, t end; if many >= 20 then return end; local x = mine(id); if not x then return end
    many = many + 1; gave[id] = t; C_Timer.After(0.3 + math.random() * 4.5, function() C.send("GUILD", ("O;=G;%d;%d;%s;%s;%s"):format(id, x.p, x.d or "", x.lo or "", x.hi or "")) end); return end
  local i, p, d, lo, hi = rest:match("^=G;(%d+);(%d+);(%d*);(%d*);(%d*)$"); i, p, lo, hi = tonumber(i), tonumber(p), tonumber(lo), tonumber(hi); if not i or not p or p <= 0 or #rest > 90 then return end
  got[i] = got[i] or {}; got[i][who] = {n = who, p = p, d = tonumber(d), lo = lo and hi and lo or nil, hi = lo and hi or nil, at = GetTime()}; C.refresh()
end
