-- Damage and healing of guild raids, shared inside the guild, so an alt or somebody whose meter was off sees them too. Dungeons are never shared.
-- UNM1~key~start~name,name~boss^seconds^who.damage.healing.deaths.kicks.dispels:who...;boss^...~checksum   numbers are written in base 36
-- In game (inside O;): =U!;key;size = what I have, =U?;key;size = send it, =U;key;size;i;total;piece
local _, T = ...
local C = T.core
local DIG = "0123456789abcdefghijklmnopqrstuvwxyz"
local function b36(n) n = math.floor(tonumber(n) or 0); if n <= 0 then return "" end; local o = ""; while n > 0 do local k = n % 36; o = DIG:sub(k + 1, k + 1) .. o; n = (n - k) / 36 end; return o end
local function un36(t) return t ~= "" and tonumber(t, 36) or nil end
local function store() local db = C.db(); db.nums = db.nums or {}; return db.nums end
local function plain(t) return (tostring(t or ""):gsub("[~;%^|\n,%.:]", " ")) end
local KEYS, DAYS = {"d", "h", "k", "i", "x"}, 30 * 86400
local function good(r) return r and r ~= C.rec() and r.lockout and not r.practice and (r.guild or 0) >= 5 and r.start > C.now() - DAYS end
-- how many people's numbers a run has, only of people who were there
local function size(r) local n = 0; for _, b in ipairs(r.bosses) do if b.dm then for _, p in ipairs(b.here or {}) do local x = b.dm[p.n]; if x then n = n + 1 end end end end; return n end
local function pack(r, key)
  local names, at, P = {}, {}, {}
  for _, b in ipairs(r.bosses) do if b.dm then local W = {}
    for _, p in ipairs(b.here or {}) do local x = p.n and b.dm[p.n]; if x then if not at[p.n] then names[#names + 1] = plain(p.n); at[p.n] = #names end
      local v = {b36(at[p.n])}; for i, k in ipairs(KEYS) do v[i + 1] = b36(x[k]) end; W[#W + 1] = (table.concat(v, "."):gsub("%.+$", "")) end end
    if #W > 0 then P[#P + 1] = table.concat({b.e or 0, b.t - r.start, table.concat(W, ":")}, "^") end end end
  local body = table.concat({"UNM1", key, r.start, table.concat(names, ","), table.concat(P, ";")}, "~"); return body .. "~" .. C.checksum(body)
end
local function own(key) for _, r in ipairs(C.db().raids) do if good(r) and C.raidKey(r.raid) .. r.lockout == key then return r end end end
local function bestOf(key) local r = own(key); local n, s = r and size(r) or 0, store()[key]; if s and s.n > n then return s.n, function() return s.text end end; if n > 0 then return n, function() return pack(r, key) end end; return 0 end
local cache = {}
local function unpack2(text)
  if cache[text] then return cache[text] end; local body, sum = text:match("^(UNM1~.*)~(%d+)$"); if not body or C.checksum(body) ~= tonumber(sum) then return end
  local key, start, ns, ps = body:match("^UNM1~(%w+)~(%d+)~([^~]*)~(.*)$"); if not key then return end; start = tonumber(start)
  local names, o = {}, {key = key, start = start, pulls = {}}; for v in ns:gmatch("[^,]+") do names[#names + 1] = v end
  for e, t, w in ps:gmatch("(%d+)%^(%-?%d+)%^([^;]*)") do local dm = {}
    for one in w:gmatch("[^:]+") do local f = {}; for v in (one .. "."):gmatch("([^%.]*)%.") do f[#f + 1] = v end; local n = names[un36(f[1] or "") or 0]
      if n then local x = {}; for i, k in ipairs(KEYS) do x[k] = f[i + 1] and un36(f[i + 1]) or nil end; dm[n] = x end end
    o.pulls[#o.pulls + 1] = {e = tonumber(e), t = start + tonumber(t), dm = dm} end
  cache[text] = o; return o
end
-- puts the guild's numbers on pulls that have none of their own
function T.addNums(r)
  if not r or not r.raid or r == C.rec() then return r end; local lock = r.lockout or r.lock; if not lock then return r end
  local s = store()[C.raidKey(r.raid) .. lock]; local o = s and unpack2(s.text); if not o then return r end
  for _, b in ipairs(r.bosses) do if not b.dm then local best, gap; for _, p in ipairs(o.pulls) do local g = math.abs(p.t - b.t); if p.e == b.e and g <= 90 and (not gap or g < gap) then best, gap = p, g end end; if best then b.dm, b.nm = best.dm, nil end end end
  return r
end
---------------------------------------------------------------- passing them on
local offered, wanted, parts, handing, helloAt = {}, {}, {}, false, -999
function T.offerNums(min, max, again)
  if again then helloAt = GetTime() end
  local keys = {}; for _, r in ipairs(C.db().raids) do if good(r) then keys[C.raidKey(r.raid) .. r.lockout] = true end end
  for k, s in pairs(store()) do if (s.start or 0) < C.now() - DAYS then store()[k] = nil else keys[k] = true end end
  for key in pairs(keys) do C_Timer.After(math.random(min, max), function() local n, o = bestOf(key), offered[key]; if n > 0 and not (o and o[1] >= n and GetTime() - o[2] < 600 and o[2] > helloAt) then offered[key] = {n, GetTime()}; C.send("GUILD", "O;=U!;" .. key .. ";" .. n) end end) end
end
local function hand(key, tries)
  local n, text = bestOf(key); if n == 0 then return end; if handing then if tries < 30 then C_Timer.After(10, function() hand(key, tries + 1) end) end; return end
  text = text(); local out, i = {}, 0; for k = 1, #text, 200 do out[#out + 1] = text:sub(k, k + 199) end; if #out > 90 then return end; handing = true
  local function step() i = i + 1; local state = C.send("GUILD", ("O;=U;%s;%d;%d;%d;%s"):format(key, n, i, #out, out[i])); if state == "busy" then i = i - 1; C_Timer.After(2.5, step); return end; if state ~= "ok" then handing = false; C_Timer.After(90, function() hand(key, tries + 1) end); return end
    if i < #out then C_Timer.After(2, step) else handing = false end end
  step()
end
function T.numsHeard(who, rest)
  if who == C.me() then return end
  local key, n = rest:match("^=U!;(%w+);(%d+)$"); n = tonumber(n)
  if key then local o = offered[key]; if not o or n >= o[1] then offered[key] = {n, GetTime()} end; local mine = bestOf(key)
    if mine < n and (wanted[key] or -999) < GetTime() - 120 then wanted[key] = GetTime(); C_Timer.After(math.random(1, 20), function() local p = parts[key]; if bestOf(key) < n and not (p and GetTime() - p.at < 15) then C.send("GUILD", "O;=U?;" .. key .. ";" .. n) end end) end; return end
  key, n = rest:match("^=U%?;(%w+);(%d+)$"); if key then if bestOf(key) >= tonumber(n) then C_Timer.After(math.random(1, 12), function() local p = parts[key]; if not (p and GetTime() - p.at < 15) then hand(key, 0) end end) end; return end
  local i, total, piece; key, n, i, total, piece = rest:match("^=U;(%w+);(%d+);(%d+);(%d+);(.*)$"); n, i, total = tonumber(n), tonumber(i), tonumber(total); if not i or total > 90 or i < 1 or i > total then return end
  local p = parts[key]; if not p or p.who ~= who or p.n ~= n then if p and GetTime() - p.at < 15 then return end; p = {who = who, n = n, got = 0}; parts[key] = p end; p.at = GetTime()
  if not p[i] then p[i] = piece; p.got = p.got + 1 end; if p.got < total then return end
  parts[key] = nil; local text = table.concat(p, "", 1, total); local o = unpack2(text); if not o or o.key ~= key or bestOf(key) >= n then return end
  store()[key] = {text = text, n = n, start = o.start, via = who, at = C.now()}; C.save("Numbers from the guild", "ok", who); C.refresh()
end
---------------------------------------------------------------- pumpers: only ever the top, never the bottom
function T.pumpers()
  local tank = {}; local function isTank(p) if p.r == "TANK" then return true end; if tank[p.n] == nil then local _, full = T.specOf(p.n); tank[p.n] = full and (full:find("Protection") or full:find("Tank")) and true or false end; return tank[p.n] end
  local db, all, best, last = C.db(), {}, {d = {}, h = {}, t = {}}, nil; local g = T.roster(); local from = C.now() - DAYS
  for _, r in ipairs(db.raids) do if not r.practice and (r.guild or 0) >= 5 then all[#all + 1] = r end end
  for _, l in ipairs({db.site, db.shared}) do for _, x in pairs(l) do local ok, r = pcall(C.unpackRaid, x); if ok and r then all[#all + 1] = r end end end
  for _, r in ipairs(all) do if r.start > from then T.addNums(r); local sum, len = {}, 0
    for _, b in ipairs(r.bosses) do if b.ok and b.dm and (b.len or 0) >= 20 then len = len + b.len
      for _, p in ipairs(b.here or {}) do local x = p.n and g[p.n] and b.dm[p.n]; if x then local s = sum[p.n] or {n = p.n, d = 0, h = 0}; sum[p.n] = s
        for _, k in ipairs({"d", "h"}) do local v = (x[k] or 0) / b.len; s[k] = s[k] + (x[k] or 0); if v > 0 and (not best[k][p.n] or v > best[k][p.n].v) then best[k][p.n] = {n = p.n, c = p.c, v = v, boss = b.name, at = b.t, r = r} end; if k == "d" and v > 0 and isTank(p) and (not best.t[p.n] or v > best.t[p.n].v) then best.t[p.n] = {n = p.n, c = p.c, v = v, boss = b.name, at = b.t, r = r} end end end end end end
    if len > 0 and (not last or r.start > last.r.start) then last = {r = r, sum = sum, len = len} end end end
  local function top(t) local o = {}; for _, x in pairs(t) do o[#o + 1] = x end; table.sort(o, function(a, b) if a.v ~= b.v then return a.v > b.v end; return a.n < b.n end); for i = #o, 1, -1 do if i > 3 or o[i].v < o[1].v / 5 then o[i] = nil end end; return o end
  local o = {d = top(best.d), h = top(best.h), t = top(best.t)}
  if last then o.last = last.r; for _, k in ipairs({"d", "h"}) do local t = {}; for n, s in pairs(last.sum) do if s[k] > 0 then t[n] = {n = n, v = s[k] / last.len, r = last.r} end end; o["l" .. k] = top(t) end end
  return o
end
