-- Uncapped Addon: auction prices from the guild. Open an item from the search and every copy with Auctionator that is online answers with its own scans.
-- Nothing is copied or stored: one item is asked for at a time, one short line comes back, and it is forgotten when you log out.
-- O;=G?;item = who has a price · O;=G;item;last price;days old;lowest;highest = the scan, and the last 7 days in it · O;=GA;item;how many were up (apart, because versions before 0.45 only know the first one)
local _, T = ...
local C = T.core
local OLD = 1800
local got, asked, gave, lastAsk = {}, {}, {}, -99      -- got[item][name] = {p, d, lo, hi, at}
-- sharing off goes both ways: you give no prices and you see nobody else's, only your own scans
local function alone() return C.db().noah and true or false end
function T.ahAlone() return alone() end
function T.ahShare() local db = C.db(); db.noah = not db.noah or nil; for id in pairs(got) do got[id] = nil end; for id in pairs(asked) do asked[id] = nil end; C.say(db.noah and "Auction prices: your scans stay on your PC, and you only see your own. Settings turns it back on." or "Auction prices: you share with the guild and the guild shares with you.") end
local function book() local ok, db = pcall(function() return Auctionator.Database.db end); return ok and type(db) == "table" and db or nil end
function T.hasAuctionator() return book() ~= nil end
local function mine(id) local p, d = T.scan(id); if not p then return end; local lo, hi = T.scanWeek(id); return {p = p, d = d, lo = lo, hi = hi, up = T.scanUp(id)} end
-- names of what is in your own Auctionator list. The game only knows a name after the item was loaded once, and it drops requests when there are many.
-- So they are asked for in rounds until they are all there, and kept (db.names), so it only happens once per PC
local warm, index, state = false, nil, {n = 0, all = 0}
local function named(id) local names = C.db().names; local n = names[id]; if n then return n end; local ok, x = pcall(C_Item.GetItemNameByID, id); if ok and not C.isSecret(x) and type(x) == "string" and x ~= "" then names[id] = x; return x end end
local function learn()                       -- takes over every name the game knows by now, gives back the ids that are still missing
  local db, o, want = book(), {}, {}; C.db().names = C.db().names or {}; if not db then return want end
  for key in pairs(db) do local id = tonumber(key); if id then local n = named(id); if n then o[#o + 1] = {id = id, n = n, low = n:lower()} else want[#want + 1] = id end end end
  index = o; state.n, state.all = #o, #o + #want; T.ahText = nil; return want
end
function T.ahLearning() return warm and state.all > 0 and state.n < state.all and math.floor(state.n / state.all * 100) or nil end
function T.ahWarm()
  if warm or not book() then return end; warm = true; local round, stuck = 0, 0
  local function go() round = round + 1; local last = state.n; local want = learn(); C.refresh(); stuck = round > 1 and state.n <= last and stuck + 1 or 0; if #want == 0 or stuck > 1 or round > 25 then warm = false; T.ahDone = true; return end; table.sort(want); local i = 0
    local function step() if InCombatLockdown() then C_Timer.After(5, step); return end
      for _ = 1, 25 do i = i + 1; if not want[i] then C_Timer.After(4, go); return end; pcall(C_Item.RequestLoadItemDataByID, want[i]) end; if i % 500 == 0 then learn(); C.refresh() end; C_Timer.After(0.2, step) end; step() end
  if T.ahDone then learn(); warm = false else go() end
end
C_Timer.After(90, function() if C.db() and C.me() and C.active() then T.ahWarm() end end)      -- so the names are there before somebody searches
---------------------------------------------------------------- matching what somebody typed
-- how many letters are wrong, up to max. Two swapped letters count as one
local function wrong(a, b, max)
  if math.abs(#a - #b) > max then return max + 1 end; local p2, p = nil, {}; for j = 0, #b do p[j] = j end
  for i = 1, #a do local c, low = {[0] = i}, i; for j = 1, #b do local same = a:byte(i) == b:byte(j); local v = math.min(p[j] + 1, c[j - 1] + 1, p[j - 1] + (same and 0 or 1)); if p2 and i > 1 and j > 1 and a:byte(i) == b:byte(j - 1) and a:byte(i - 1) == b:byte(j) then v = math.min(v, p2[j - 2] + 1) end; c[j] = v; if v < low then low = v end end; if low > max then return max + 1 end; p2, p = p, c end
  return p[#b]
end
T.wrong = wrong
local lastQ, words = nil, nil
-- how well it fits, 0 is best, nil = not at all. 0 the same, 1 starts with it, 2 has it, 3 all words in any order, 4 the first letters (mmp). Typos (5 and up) only while T.fuzzy is on
function T.match(q, name)
  if not name then return end; q = q:lower(); local low = name:lower(); if low == q then return 0 end; local at = low:find(q, 1, true); if at then return at == 1 and 1 or 2 end
  if q ~= lastQ then lastQ, words = q, {}; for w in q:gmatch("[^%s%p]+") do words[#words + 1] = w end end; if #words == 0 then return end
  local all = true; for _, w in ipairs(words) do if not (" " .. low:gsub("%p", " ")):find(" " .. w, 1, true) then all = false; break end end; if all then return 3 end
  if #q >= 3 and #words == 1 then local first = ""; for w in low:gmatch("%a[%a']*") do if w ~= "of" and w ~= "the" then first = first .. w:sub(1, 1) end end; if first == q then return 4 end end
  if not T.fuzzy then return end; local sum, real = 0, false
  for _, w in ipairs(words) do local best; local max = #w >= 7 and 2 or #w >= 4 and 1 or 0
    for x in low:gmatch("[^%s%p]+") do if x:sub(1, #w) == w then best = 0; break end
      if max > 0 then local d = math.min(wrong(w, x, max), #x > #w and wrong(w, x:sub(1, #w), max) or 9); if d <= max and (not best or d < best) then best = d end end end
    if not best then return end; sum = sum + best; real = real or #w >= 4 end
  return real and 5 + sum or nil
end
local found, foundAt, foundF = {}, 0, nil
function T.ahFind(q, max)
  if #q < 3 then return {} end; q = q:lower(); local none = not book(); if none then T.askName(q); index = {}; for id, n in pairs(C.db().names or {}) do index[#index + 1] = {id = id, n = n, low = n:lower()} end end; if not none and T.ahText == q and foundF == T.fuzzy and GetTime() - foundAt < 10 then return found end; if not index then learn() end; local o = {}
  for _, x in ipairs(index or {}) do local k = T.match(q, x.low); if k then o[#o + 1] = {id = x.id, n = x.n, k = k} end end
  table.sort(o, function(a, b) if a.k ~= b.k then return a.k < b.k end; if #a.n ~= #b.n then return #a.n < #b.n end; if a.n ~= b.n then return a.n < b.n end; return a.id < b.id end)
  o.all = #o; while #o > max do table.remove(o) end; T.ahText, found, foundAt, foundF = q, o, GetTime(), T.fuzzy; return o
end
function T.askPrice(id)
  if alone() then return end; local t = GetTime(); if t - (asked[id] or -999) < 300 then return end
  if t - lastAsk < 1.5 then C_Timer.After(1.6, function() T.askPrice(id) end); return end
  asked[id], lastAsk = t, t; if C.send("GUILD", "O;=G?;" .. id) ~= "ok" then asked[id] = t - 280 else C_Timer.After(7, function() T.pricesIn(id) end) end
  C_Timer.After(7, function() C.refresh() end)
end
-- many items at once, only for the plan. O;=GL?;id.id = who has prices · O;=GL;id.price.days,... = the last scans
local askedList, gaveList, askedOne = -9999, -9999, {}
function T.askPrices(ids)
  if alone() then return end; local now, new = GetTime(), {}; for _, id in ipairs(ids) do if now - (askedOne[id] or -9999) >= (T.newest(id) and 600 or 40) then new[#new + 1] = id end end; if #new == 0 or now - askedList < 8 then return end; ids, askedList = new, now; local line = ""
  local function out() if line ~= "" then C.send("GUILD", "O;=GL?;" .. line); line = "" end end
  for _, id in ipairs(ids) do askedOne[id] = now; if #line + #tostring(id) > 225 then out() end; line = line .. (line == "" and "" or ".") .. id end; out(); C_Timer.After(12, function() C.refresh() end)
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
  for _, x in ipairs(o) do local a, b = x.lo, x.hi; if x.p and (x.d or 99) <= 7 then a, b = math.min(a or x.p, x.p), math.max(b or x.p, x.p) end; if a then lo, hi = math.min(lo or a, a), math.max(hi or b or a, b or a) end end
  table.sort(o, function(a, b) local p, q = a.d or 99, b.d or 99; if p ~= q then return p < q end; if a.p ~= b.p then return a.p < b.p end; return a.n < b.n end); return o, lo, hi
end
local many, manyAt = 0, 0
-- no Auctionator? Then the guild is asked by name. O;=GN?;what was typed · O;=GN;what was typed;id:price:days:name;... = up to 5 items
local typed, askedName, toldName = nil, {}, {}
function T.askName(q)
  if alone() then return end; q = q:gsub("[^%w%s']", ""):sub(1, 40); if #q < 3 or q == typed or GetTime() - (askedName[q] or -999) < 300 then return end; typed = q
  C_Timer.After(1.2, function() if typed ~= q then return end; typed = nil; askedName[q] = GetTime(); if C.send("GUILD", "O;=GN?;" .. q) ~= "ok" then askedName[q] = GetTime() - 290 end; C.refresh(); C_Timer.After(7, function() C.refresh() end) end)
end
function T.askingName(q) q = q:lower():gsub("[^%w%s']", ""):sub(1, 40); return typed == q or GetTime() - (askedName[q] or -999) < 7 end
local function nameHeard(who, rest)
  if alone() then return rest:sub(1, 3) == "=GN" end; local q = rest:match("^=GN%?;([%w%s']+)$")
  if q then if #q < 3 or #q > 40 or C.db().noah or not book() or InCombatLockdown() then return end; local t = GetTime(); if t - manyAt > 60 then many, manyAt = 0, t end; if many >= 20 then return end; many = many + 1
    C_Timer.After(0.3 + math.random() * 4, function() if GetTime() - (toldName[q] or -999) < 10 then return end
      local l = T.ahFind(q, 5); if #l == 0 and #q >= 4 then T.fuzzy = true; local ok, x = pcall(T.ahFind, q, 5); T.fuzzy = nil; l = ok and x or {} end
      local line, n = "O;=GN;" .. q, 0; for _, x in ipairs(l) do local pr, d = T.scan(x.id); local one = pr and (";%d:%d:%s:%s"):format(x.id, pr, d or "", (x.n:gsub("[;:|]", " "))); if one and #line + #one <= 240 then line, n = line .. one, n + 1 end end
      if n > 0 then toldName[q] = GetTime(); C.send("GUILD", line) end end)
    return true end
  local list; q, list = rest:match("^=GN;([%w%s']+);(.+)$"); if not q then return rest:sub(1, 3) == "=GN" end; toldName[q] = GetTime(); if book() then return true end
  C.db().names = C.db().names or {}; for id, pr, d, n in list:gmatch("(%d+):(%d+):(%d*):([^;:|]+)") do id, pr = tonumber(id), tonumber(pr); if pr > 0 and #n < 80 then C.db().names[id] = C.db().names[id] or n; got[id] = got[id] or {}; local old = got[id][who] or {}; got[id][who] = {n = who, p = pr, d = tonumber(d), lo = old.lo, hi = old.hi, up = old.up, at = GetTime()} end end
  T.ahText = nil; C.refresh(); return true
end
function T.ahHeard(who, rest)
  if nameHeard(who, rest) or T.whereHeard(who, rest) then return end
  if alone() then return end
  local ask = rest:match("^=GL%?;([%d%.]+)$"); if ask then if GetTime() - gaveList > 15 then gaveList = GetTime(); C_Timer.After(5, function() gaveList = GetTime() end) elseif GetTime() - gaveList > 5 then return end; giveList(ask); return end
  local list = rest:match("^=GL;([%d%.,]+)$"); if list then for i, p, d in list:gmatch("(%d+)%.(%d+)%.(%d*)") do i, p = tonumber(i), tonumber(p); if p > 0 then got[i] = got[i] or {}; local old = got[i][who] or {}; got[i][who] = {n = who, p = p, d = tonumber(d), lo = old.lo, hi = old.hi, up = old.up, at = GetTime()} end end; C.refresh(); return end
  local id = tonumber(rest:match("^=G%?;(%d+)$"))
  if id then local t = GetTime(); if C.db().noah or not book() or InCombatLockdown() or t - (gave[id] or -999) < 60 then return end; if t - manyAt > 60 then many, manyAt = 0, t end; if many >= 20 then return end; local x = mine(id); if not x then return end
    many = many + 1; gave[id] = t; C_Timer.After(0.3 + math.random() * 4.5, function() C.send("GUILD", ("O;=G;%d;%d;%s;%s;%s"):format(id, x.p, x.d or "", x.lo or "", x.hi or "")); if x.up then C_Timer.After(1.2, function() C.send("GUILD", ("O;=GA;%d;%d"):format(id, x.up)) end) end end); return end
  local ai, an = rest:match("^=GA;(%d+);(%d+)$"); if ai then ai, an = tonumber(ai), tonumber(an); local g = got[ai] and got[ai][who]; if g and an > 0 and an < 1e6 then g.up = an; C.refresh() end; return end
  local i, p, d, lo, hi = rest:match("^=G;(%d+);(%d+);(%d*);(%d*);(%d*)$"); i, p, lo, hi = tonumber(i), tonumber(p), tonumber(lo), tonumber(hi); if not i or not p or p <= 0 or #rest > 90 then return end
  got[i] = got[i] or {}; got[i][who] = {n = who, p = p, d = tonumber(d), lo = lo and hi and lo or nil, hi = lo and hi or nil, at = GetTime(), up = got[i][who] and got[i][who].up}; C.refresh()
end

-- your watchlist: items you farm or want to buy. One list for all your characters, only on this PC
function T.watched(id) for i, x in ipairs(C.db().watch or {}) do if x == id then return i end end end
function T.watch(id) local db = C.db(); db.watch = db.watch or {}; local i = T.watched(id); if i then table.remove(db.watch, i) elseif #db.watch >= 40 then C.say("Your watchlist is full, 40 items.") else table.insert(db.watch, 1, id) end end
