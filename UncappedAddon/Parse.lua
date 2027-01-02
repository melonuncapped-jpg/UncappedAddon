-- Parses from Warcraft Logs, only our own guild raids. A raider makes the code with the button from uncapped.win and pastes it in the search box, the copies pass it on.
-- One text per raid night:
-- UNP1~made~name,name~start^raid^boss=who.percent.h_who.percent.d|boss=...~checksum     h = healing parse, d = damage parse, t = damage parse of a tank
-- In game (inside O;): =Y!;start.made,start.made = what I have, =Y?;start;made = send it, =Y;start;made;i;total;piece. Only raiders and officers are believed.
local _, T = ...
local C = T.core
local KEEP = 12
local cache = {}
local function read(text)
  if cache[text] then return cache[text] end; local body, sum = text:match("^(UNP1~.*)~(%d+)$"); if not body or C.checksum(body) ~= tonumber(sum) then return end
  local made, ns, start, raid, rest = body:match("^UNP1~(%d+)~([^~]*)~(%d+)%^([^%^~]*)%^([^~]*)$"); if not made then return end; local names, x = {}, {made = tonumber(made), start = tonumber(start), raid = raid, by = {}}
  for n in ns:gmatch("[^,]+") do names[#names + 1] = (n:gsub("|", "")) end
  for boss, who in rest:gmatch("([^=|]+)=([^|]*)") do for k, p, r in who:gmatch("(%d+)%.(%d+)%.([hdt])") do local n = names[tonumber(k)]; p = tonumber(p); if n and p <= 100 then x.by[n] = x.by[n] or {}; table.insert(x.by[n], {boss = boss, p = p, h = r == "h", t = r == "t"}) end end end
  if not next(x.by) or x.start > C.now() + 86400 then return end; cache[text] = x; return x
end
-- the same raid from somebody else's log: a person with the same boss, a few hours apart
local function same(a, b)
  if a.start == b.start then return true end; if not T.sameRaid(a.raid, b.raid) or math.abs(a.start - b.start) > 6 * 3600 then return false end
  for n, l in pairs(a.by) do for _, x in ipairs(b.by[n] or {}) do for _, y in ipairs(l) do if y.boss == x.boss then return true end end end end; return false
end
local function count(x) local n = 0; for _, l in pairs(x.by) do n = n + #l end; return n end
-- keeps a night. true = it is new. With two logs of one night the one with more parses wins, then the newer one
local function keep(text, by)
  local x = read(text); if not x then return end; local db = C.db(); db.parse = db.parse or {}
  for i, o in ipairs(db.parse) do local y = read(o.text); if y and same(x, y) then if o.text == text then return false end; local a, b = count(x), count(y); if a < b or a == b and x.made <= y.made then return false end; db.parse[i] = {text = text, start = x.start, made = x.made, by = by}; return true, x end end
  db.parse[#db.parse + 1] = {text = text, start = x.start, made = x.made, by = by}; table.sort(db.parse, function(a, b) return a.start > b.start end); local fell = false; while #db.parse > KEEP do fell = fell or db.parse[#db.parse].text == text; table.remove(db.parse) end; return not fell, x
end
local loaded
function T.parseNights()
  local db = C.db(); db.parse = db.parse or {}; if not loaded then loaded = true; for one in ((T.shippedParse or "") .. "@@@"):gmatch("(.-)@@@") do if one ~= "" then keep(one, "this version") end end; if T.jeevesParse then for one in (T.jeevesParse() .. "@@@"):gmatch("(.-)@@@") do if one ~= "" then keep(one, "Jeeves") end end end end
  local o = {}; for _, x in ipairs(db.parse) do o[#o + 1] = read(x.text) end; return o
end
local function mayShare(n) if n == C.me() and C.isOfficer(n) then return true end; local x = T.roster()[n]; return x and (x.rank or 99) <= 3 end
local toldAt, asked, parts, handing = -999, {}, {}, false
local function have() T.parseNights(); local o = {}; for _, x in ipairs(C.db().parse) do o[tostring(x.start)] = x end; return o end
local function say() local l = {}; for k, x in pairs(have()) do l[#l + 1] = k .. "." .. x.made end; table.sort(l, function(a, b) return a > b end); while #l > 9 do table.remove(l) end; if #l > 0 then toldAt = GetTime(); C.send("GUILD", "O;=Y!;" .. table.concat(l, ",")) end end
function T.offerParse(min, max) if not mayShare(C.me()) then return end; local from = GetTime(); C_Timer.After(math.random(min, max), function() if toldAt < from then say() end end) end
function T.pasteParse(text)
  text = text:gsub("||", "|")                  -- the game doubles every | that is pasted into a text box
  if not mayShare(C.me()) then return "Only raiders and officers can load parses." end; text = text:match("UNP1~.*~%d+"); if not text or not read(text) then return "Part of the parses is missing. Copy the code again." end; T.parseNights()
  local new, x = keep(text, C.me()); if not new then return "You already have the parses of that raid." end
  toldAt = -999; T.offerParse(1, 2); C.refresh(); return "Parses loaded: " .. x.raid .. " " .. date("%b %d", x.start) .. "."
end
local function hand(key, m, tries)
  local x = have()[key]; if not x or x.made ~= m then return end; if handing then if tries < 20 then C_Timer.After(8, function() hand(key, m, tries + 1) end) end; return end
  local out, i = {}, 0; for k = 1, #x.text, 200 do out[#out + 1] = x.text:sub(k, k + 199) end; if #out > 60 then return end; handing = true
  local function step() i = i + 1; local s = C.send("GUILD", ("O;=Y;%s;%d;%d;%d;%s"):format(key, m, i, #out, out[i])); if s == "busy" then i = i - 1; C_Timer.After(2.5, step); return end; if s ~= "ok" then handing = false; C_Timer.After(90, function() hand(key, m, tries + 1) end); return end
    if i < #out then C_Timer.After(1.5, step) else handing = false end end
  step()
end
function T.parseHeard(who, rest)
  if who == C.me() then return end
  local key, m = rest:match("^=Y%?;(%d+);(%d+)$"); if key then m = tonumber(m); if mayShare(C.me()) then C_Timer.After(math.random(1, 10), function() local p = parts[key]; if not (p and GetTime() - p.at < 12) then hand(key, m, 0) end end) end; return end
  if not mayShare(who) then return end
  local list = rest:match("^=Y!;([%d%.,]+)$"); if list then local mine, theirs, more = have(), {}, false
    for k, v in list:gmatch("(%d+)%.(%d+)") do theirs[k] = tonumber(v); v = tonumber(v); if (not mine[k] or mine[k].made < v) and tonumber(k) > C.now() - 60 * 86400 and GetTime() - (asked[k .. v] or -999) > 600 then
      C_Timer.After(math.random(1, 30), function() local x, p = have()[k], parts[k]; if not (x and x.made >= v) and not (p and GetTime() - p.at < 12) then asked[k .. v] = GetTime(); C.send("GUILD", "O;=Y?;" .. k .. ";" .. v) end end) end end
    for k, x in pairs(mine) do if not theirs[k] or theirs[k] < x.made then more = true end end; if more then if GetTime() - toldAt > 300 then T.offerParse(5, 40) end else toldAt = GetTime() end; return end
  local i, n, piece; key, m, i, n, piece = rest:match("^=Y;(%d+);(%d+);(%d+);(%d+);(.*)$"); m, i, n = tonumber(m), tonumber(i), tonumber(n); if not key or n > 60 or i < 1 or i > n then return end
  local p = parts[key]; if not p or p.m ~= m or p.who ~= who then if p and GetTime() - p.at < 12 then return end; p = {m = m, who = who, got = 0}; parts[key] = p end; p.at = GetTime()
  if not p[i] then p[i] = piece; p.got = p.got + 1 end; if p.got < n then return end; local text = table.concat(p, "", 1, n); parts[key] = nil; if keep(text, who) then C.save("Parses from the guild", "ok", who); C.refresh() end
end
---------------------------------------------------------------- reading them
-- the colors of Warcraft Logs
function T.parseColor(p) return p >= 100 and "|cffe5cc80" or p >= 99 and "|cffe268a8" or p >= 95 and "|cffff8000" or p >= 75 and "|cffa335ee" or p >= 50 and "|cff3d8eff" or p >= 25 and "|cff1eff00" or "|cff9d9d9d" end
-- whose parses this character looks at: its own, or the raider you typed in for an alt
function T.parseWho() local me = C.me(); return C.db().alt and C.db().alt[me] or me end
function T.parsesOf(n) local o = {}; for _, x in ipairs(T.parseNights()) do local l = x.by[n]; if l then local sum, best = 0, nil; for _, y in ipairs(l) do sum = sum + y.p; if not best or y.p > best.p then best = y end end; o[#o + 1] = {raid = x.raid, start = x.start, list = l, avg = math.floor(sum / #l + 0.5), best = best} end end; return o end
-- the best parse per boss of one person, all nights together, best first
function T.parseBest(n)
  local by, o, sum, k = {}, {}, 0, 0; for _, x in ipairs(T.parseNights()) do for _, y in ipairs(x.by[n] or {}) do local b = by[y.boss]; if not b then b = {boss = y.boss, p = -1, times = 0, raid = x.raid}; by[y.boss] = b; o[#o + 1] = b end; b.times = b.times + 1; if y.p > b.p then b.p, b.h, b.t, b.start = y.p, y.h, y.t, x.start end end end
  for _, b in ipairs(o) do sum, k = sum + b.p, k + 1 end; table.sort(o, function(a, b) if a.p ~= b.p then return a.p > b.p end; return a.boss < b.boss end); return o, k > 0 and sum / k or nil
end
-- orange and pink only, the best one per person and boss
function T.parseFame(max)
  local by, o, g = {}, {}, T.roster(); for _, x in ipairs(T.parseNights()) do for n, l in pairs(x.by) do if g[n] then for _, y in ipairs(l) do if y.p >= 95 then local k = n .. "/" .. y.boss; if not by[k] or y.p > by[k].p then by[k] = {n = n, p = y.p, h = y.h, t = y.t, boss = y.boss, start = x.start, raid = x.raid} end end end end end end
  for _, x in pairs(by) do o[#o + 1] = x end; table.sort(o, function(a, b) if a.p ~= b.p then return a.p > b.p end; if a.start ~= b.start then return a.start > b.start end; if a.n ~= b.n then return a.n < b.n end; return a.boss < b.boss end); o.all = #o; while #o > max do table.remove(o) end; return o
end
