-- The Command center for officers and raid leaders, and "My raid loot" for everybody: the same record, your own part of it.
-- Openly said in Settings: we track where raid loot and raid materials go. Only items that dropped in our own guild raids (their raid ID). What you win in a pug is your business and never counts.
-- WHY: raid is a team sport, not a personal farming device. When you win an item, somebody else didn't. If it is handed to a friend, sold to a vendor or
-- disenchanted for your own pocket, the person who would have worn it went home without it. So officers can see that and ask. Officers' loot is looked at the same way.
-- This is written down for everybody: in game under Settings, What it saves and shares, and in README.md.
-- After the raid the winner's own copy notices when such an item is sold to a vendor, disenchanted or traded away. It never looks at anything else.
-- In game (inside O;): =W;item;kind;when;to;raid start = whisper from the winner's copy to an officer's, =W!;who;... = officer to officers (officer channel), =W? = an officer's copy asks. kind: v sold to a vendor, d disenchanted, t traded
local _, T = ...
local C = T.core
local now, isSecret = C.now, C.isSecret
-- Loot rules agreed Dec 29: every win without a reserve counts the same, BiS, Strong or Side grade (tier tokens too). One per raid, then the others in the same spot go first.
-- Spots: BiS, Strong, Side grade (main spec only), off-spec, Trial, disenchant. Reserved but not on your list = Side grade. On nobody's list and not reserved = disenchant. The whole order is in Line.lua
local OPEN = 1
local function idOf(l) return tonumber(tostring(l.i):match("item:(%d+)")) end
local function srMax(raid) return C.raidKey(raid) == "o" and 1 or 2 end
---------------------------------------------------------------- the guild's raids, every raid ID once
local cache, cacheAt = nil, -99
function T.guildRuns()
  if cache and GetTime() - cacheAt < 3 then return cache end; local o, db = {}, C.db()
  for _, x in ipairs(T.runs(true)) do local r = x.r
    if r and not r.practice and #r.bosses > 0 and (x.site or r.from ~= nil or r.lock or (r.guild or 0) >= 5) then
      local key = C.raidKey(r.raid) .. (r.lockout or r.lock or r.start); o[#o + 1] = {key = key, raid = r.raid, start = r.start, r = r, loot = x.site or r, live = r == C.rec()} end end
  cache, cacheAt = o, GetTime(); return o
end
local function quality(l) local id = idOf(l); local ok, q = pcall(C_Item.GetItemQualityByID, id); if ok and not isSecret(q) and q then return q end; return tostring(l.i):find("a335ee") and 4 or nil end
-- BiS for that person? "b", "s", "g" or nil
function T.tierFor(n, id) local _, full = T.specOf(n); local x = full and T.entry(id); local t = x and x.s[full]; return t ~= "p" and t or nil end
local function reserved(g, id, who)
  for _, x in ipairs(g.r.lists or {}) do local l = C.db().lists[x.id]; if l then for _, n in ipairs(l.sr[id] or {}) do if n == who then return true end end end end
  local l = g.live and T.current and T.current(); if l and T.sameRaid(l.raid, g.raid) then for _, n in ipairs(l.sr[id] or {}) do if n == who then return true end end end; return false
end
-- every drop of one raid: {id, name, link, boss, won = who looted or won it, now = who has it, de, how, tier, sr, mat, q}
function T.lootRows(g)
  if g.rows then return g.rows end; local o, used = {}, {}
  local function add(l, boss, t) local id = idOf(l); if not id then return end; local who, how, de = C.whereNow(g.loot, l, used); local x = {id = id, link = l.i, name = tostring(l.i):match("%[(.-)%]") or "item " .. id, boss = boss, t = t or g.start, won = l.w, now = who, how = how, de = de, roll = l.r, sold = l.sold, mat = T.isMat(l.i) and true or nil, q = quality(l), l = l, fd = not de and l.fd or nil, kept = not de and l.kp and l.kp[1] == who and l.kp[2] or nil}
    if who and not de and not x.mat then x.tier = T.tierFor(who, id); if l.sr or reserved(g, id, who) then l.sr = true; x.sr = true end end; o[#o + 1] = x end
  for _, b in ipairs(g.loot.bosses) do for _, l in ipairs(b.loot) do add(l, b.name, b.t) end end; for _, l in ipairs(g.loot.loot) do add(l, "Trash", nil) end; g.rows = o; return o
end
---------------------------------------------------------------- what happened to it later
local function store() local db = C.db(); db.fate = db.fate or {}; return db.fate end
local KIND = {v = true, d = true, t = true}
local function keep(who, id, kind, t, to, start)
  local s = store(); s[who] = s[who] or {}; local k = id .. ":" .. kind .. ":" .. t; if s[who][k] then return false end; local n = 0; for _ in pairs(s[who]) do n = n + 1 end; if n >= 200 then return false end
  s[who][k] = {i = id, k = kind, t = t, to = to ~= "" and to or nil, r = start}; return true
end
-- the newest thing known about a drop after the raid
function T.fateOf(who, id, start) local best; for _, x in pairs(store()[who] or {}) do if x.i == id and x.r == start and (not best or x.t > best.t) then best = x end end; return best end
function T.wears(n, id) local c = n == C.me() and C.unpackCard(C.myCard()) or C.db().mates[n]; for i in ((c and c.ge) or ""):gmatch("%d+:(%d+):?%d*") do if tonumber(i) == id then return true end end; return false end
-- everything one person won in our raids, newest first
function T.wonBy(n)
  local o = {}; for _, g in ipairs(T.guildRuns()) do for _, x in ipairs(T.lootRows(g)) do if not x.mat and not x.fd and (x.now == n or x.de and x.won == n and x.now == n) then o[#o + 1] = {x = x, g = g, fate = T.fateOf(n, x.id, g.start)} end end end
  table.sort(o, function(a, b) return a.x.t > b.x.t end); return o
end
-- one word for where it is: text, "good" | "warn" | nil
function T.stateOf(n, w)
  if w.x.de then return "disenchanted in the raid" end; local f = w.fate
  if f then local d = date("%b %d", f.t); if f.k == "v" then return "sold to a vendor, " .. d, "warn" elseif f.k == "d" then return "disenchanted, " .. d, "warn" else return "traded" .. (f.to and " to " .. f.to or "") .. ", " .. d end end
  if w.x.sold then return "sold for the guild" end; if T.wears(n, w.x.id) then return "wears it", "good" end
  if n == C.me() and T.have then local h = T.have(w.x.id); if h then return h == "worn" and "wears it" or "in your " .. h, "good" end end; return "won"
end
---------------------------------------------------------------- marked for disenchant
-- The loot master holds drops nobody wants until somebody disenchants them. Marked = not a win for whoever holds it. Officers and the raid leader mark, everybody in the raid sees it.
-- O;=I;item;who holds it;1 or 0 in raid chat's addon channel. l.fd = who marked it
-- 2 instead of 1 = confirmed, that person keeps it. l.kp = {who keeps it, who confirmed}. After a trade to somebody else it no longer counts
-- the guild raid that runs, else the last one of today, so marking still works after everybody left
function T.lastRaid()
  local run, dungeon = C.rec(); if run and not dungeon then return run, true end; local l = C.db().raids or {}
  for i = #l, 1, -1 do local r = l[i]; if not r.practice and not r.from and (r.guild or 0) >= 5 and #r.bosses > 0 then return r.start > C.now() - 24 * 3600 and r or nil, false end end
end
local function setMark(id, who, on, by)
  local run, live = T.lastRaid(); if not run then return false end
  for _, x in ipairs(T.lootRows({loot = run, r = run, raid = run.raid, start = run.start, live = live})) do if x.id == id and x.now == who and not x.de and (on == 2 and not x.kept or on == 1 and not x.fd or on == 0 and (x.fd or x.kept)) then x.l.fd = on == 1 and by or nil; x.l.kp = on == 2 and {who, by} or nil; cache = nil; T.hereKept = nil; C.refresh(); return true end end; return false
end
function T.canKeep(x) return not x.de and x.now ~= nil and T.deSee() end
function T.canMark(x) if T.KEEP[x.id] or x.de or not x.now or not T.deSee() then return false end; if x.fd or x.now == C.me() then return true end; for _, n in ipairs(T.deers()) do if n == x.now then return true end end; return false end
function T.markDE(id, who, on)             -- on: true or 1 = for disenchant, 2 = keeps it, false = undo
  on = on == true and 1 or tonumber(on) or 0; if on == 1 and T.KEEP[id] then return C.say(T.KEEP[id] .. ".") end; if on == 2 then T.snd("yes") end
  if not T.deSee() or not setMark(id, who, on, C.me()) then return end; local tries = 0
  local function go() tries = tries + 1; local to = T.runChannel() or C.member() == true and "GUILD" or nil; if to and C.send(to, "O;=I;" .. id .. ";" .. who .. ";" .. on) ~= "ok" and tries < 10 then C_Timer.After(5, go) end end; go()
end
-- what I hold, isn't on my list, and nobody who was there still needs, main spec or off-spec
function T.names(r) local o = {}; for _, p in ipairs(C.people(r)) do o[#o + 1] = p.n end; return o end
function T.leftWithMe()
  local run, live = T.lastRaid(); local o = {}; if not run or not T.deSee() or not T.specOf(C.me()) then return o end
  for _, x in ipairs(T.lootRows({loot = run, r = run, raid = run.raid, start = run.start, live = live})) do if x.now == C.me() and not T.KEEP[x.id] and not x.de and not x.fd and not x.kept and not x.mat and not x.sr and not x.sold and not T.tierFor(C.me(), x.id) and #T.lineup(x.id, {people = T.names(run), g = {loot = run, r = run, raid = run.raid, start = run.start, live = live}, drop = x, sr = T.srOf(run)}) == 0 then o[#o + 1] = x end end; return o
end
function T.markHeard(who, rest)
  local id, n, on = rest:match("^=I;(%d+);([^;]+);([012])$"); if not id or who == C.me() or not (T.member(who) or T.rankOf(who)) or not (C.isOfficer(who) or T.leads(who)) then return end; setMark(tonumber(id), n, tonumber(on), who)
end
---------------------------------------------------------------- the limits of one raid, and whose turn it is
-- everybody who was there: {n, sr = wins on a reserve, open = wins without one}
function T.wins(g)
  local by, o = {}, {}; for _, p in ipairs(C.people(g.loot)) do by[p.n] = {n = p.n, c = p.c, sr = 0, open = 0, all = 0}; o[#o + 1] = by[p.n] end
  for _, x in ipairs(T.lootRows(g)) do local p = not x.mat and not x.de and not x.fd and x.now and by[x.now]; if p then p.all = p.all + 1; if x.sr then p.sr = p.sr + 1 elseif x.tier then p.open = p.open + 1 end end end
  for _, p in ipairs(o) do p.srMax = srMax(g.raid); p.full = p.open >= OPEN; p.near = p.sr >= p.srMax or p.srMax > 1 and p.sr == p.srMax - 1 end
  table.sort(o, function(a, b) local x, y = a.open * 10 + a.sr, b.open * 10 + b.sr; if x ~= y then return x > y end; return a.n < b.n end); return o, by
end
-- the smart list: the highest spot that is there (BiS, else Strong, else Side grade), only people who don't have it yet. In that spot the ones with the fewest open wins go first.
-- All of them have the same number = it is open for all of them again, however many that is
function T.turn(g, id)
  local _, by = T.wins(g); local x = T.entry(id); local all, least = {}, nil; if not x then return {}, {}, 0 end; local spot = {b = {}, s = {}, g = {}}
  for n, p in pairs(by) do local t = T.tierFor(n, id); if spot[t] then local _, full = T.specOf(n); if not T.wears(n, id) and not (x.piece and T.wears(n, x.piece[full])) then local got = false; for _, w in ipairs(T.wonBy(n)) do got = got or w.x.id == id and not w.x.de end; if not got then table.insert(spot[t], p) end end end end
  local tier = #spot.b > 0 and "b" or #spot.s > 0 and "s" or "g"; all = spot[tier]; for _, p in ipairs(all) do least = math.min(least or 99, p.open) end
  table.sort(all, function(a, b) return a.n < b.n end); local go, wait = {}, {}; for _, p in ipairs(all) do if p.open == least then go[#go + 1] = p else wait[#wait + 1] = p end end; return go, wait, least or 0, tier
end
---------------------------------------------------------------- one raid in numbers: crystals and other materials, BoEs, greens and blues
function T.tally(g)
  if g.sum then return g.sum end; local s = {mats = {}, boe = {}, small = {}, drops = 0, de = 0, late = false}; local got = {}
  for _, x in ipairs(T.lootRows(g)) do if x.mat then got[x.id] = (got[x.id] or 0) + 1 else s.drops = s.drops + 1; if x.de then s.de = s.de + 1 end; local ok, bind = pcall(function() return (select(14, (C_Item.GetItemInfo or GetItemInfo)(x.id))) end); if ok and bind == 2 then s.boe[#s.boe + 1] = x elseif ok and bind == nil then s.late = true; pcall(C_Item.RequestLoadItemDataByID, x.id) end end end
  local pot = {}; for _, y in ipairs(T.pot(g.r).rows) do for _, m in ipairs(y.mats) do pot[m[1]] = (pot[m[1]] or 0) + m[2] end end
  for id, n in pairs(pot) do got[id] = math.max(got[id] or 0, n) end; s.mats = got                -- the same crystal is seen as a disenchant and in the chat: never count it twice
  for _, x in ipairs(g.r.small or {}) do if x.w then local p = s.small[x.w] or {n = x.w, g = 0, b = 0, list = {}}; s.small[x.w] = p; if x.q == 2 then p.g = p.g + 1 else p.b = p.b + 1 end; p.list[#p.list + 1] = x end end
  s.hasSmall = g.r.small ~= nil; if not s.late then g.sum = s end; return s
end
---------------------------------------------------------------- the audit: every hand-over, disenchant and sale of a raid item, newest first
function T.audit(max)
  local o = {}; for _, g in ipairs(T.guildRuns()) do local ours = {}; for _, x in ipairs(T.lootRows(g)) do ours[x.id] = x end; local picks = g.r.deers
    for _, x in ipairs(g.r.trail or {}) do if ours[x.i] then local ok; if x.de and picks then ok = false; for _, n in ipairs(picks) do ok = ok or n == x.f end end
      o[#o + 1] = {t = x.t, id = x.i, name = x.n, who = x.f, to = x.w, k = x.de and "d" or "t", raid = g.raid, start = g.start, flag = x.de and ok == false or nil, unsure = x.de and ok == nil or nil} end end
    for n, l in pairs(store()) do for _, x in pairs(l) do if x.r == g.start and ours[x.i] then o[#o + 1] = {t = x.t, id = x.i, name = ours[x.i].name, who = n, to = x.to, k = x.k, raid = g.raid, start = g.start, after = true, flag = x.k ~= "t" and not (x.k == "d" and ours[x.i].fd) or nil} end end end end
  table.sort(o, function(a, b) return a.t > b.t end); local all = #o; while #o > max do table.remove(o) end; return o, all
end
---------------------------------------------------------------- performance, for officers. Never a single bad night: it needs several
local perfs, perfsAt = nil, -99
function T.perf()
  if perfs and GetTime() - perfsAt < 5 then return perfs end
  local by, g = {}, T.roster(); local function get(n, c) if not n or not g[n] and n ~= C.me() then return end; local p = by[n]; if not p then local _, full = T.specOf(n); p = {n = n, c = c or g[n] and g[n].c, spec = full, d = 0, dn = 0, h = 0, hn = 0, k = 0, died = 0, raids = {}, nr = 0, tk = 0, off = 0, kind = {h = {s = 0, n = 0, nights = 0}, d = {s = 0, n = 0, nights = 0}, t = {s = 0, n = 0, nights = 0}}, look = 0, flask = 0, food = 0}; by[n] = p end; return p end
  local function role(p) if p.r == "TANK" or p.r == "HEALER" then return p.r end; local _, full = T.specOf(p.n); full = full or ""; return (full:find("Protection") or full:find("Tank")) and "TANK" or (full:find("Holy") or full:find("Discipline") or full:find("Restoration")) and "HEALER" or "DAMAGER" end
  for _, run in ipairs(T.guildRuns()) do local r = run.r; if not run.live then pcall(T.addNums, r) end
    for _, b in ipairs(r.bosses) do if b.ok and b.dm and (b.len or 0) >= 20 then local groups = {DAMAGER = {}, HEALER = {}}
      for _, q in ipairs(b.here or {}) do local x = q.n and b.dm[q.n]; local p = x and get(q.n, q.c); if x then local ro = role(q); local healed = (x.h or 0) > (x.d or 0); if ro == "HEALER" and not healed then ro = "OFF"; if p then p.off = p.off + 1 end end; if p then if ro == "TANK" then p.tk = p.tk + 1 end; p.k = p.k + 1; if (x.k or 0) > 0 then p.died = p.died + 1 end; if not p.raids[run.key] then p.raids[run.key] = true; p.nr = p.nr + 1 end end; if groups[ro] then table.insert(groups[ro], {p = p, v = ro == "HEALER" and (x.h or 0) or (x.d or 0)}) end end end
      for ro, l in pairs(groups) do if #l >= 4 then table.sort(l, function(a, c) return a.v < c.v end); local cut = math.floor(#l / 4 + 0.5); for i, y in ipairs(l) do if y.p and y.v > 0 then local a, m = ro == "HEALER" and "h" or "d", ro == "HEALER" and "hn" or "dn"; y.p[m] = y.p[m] + 1; if i <= cut then y.p[a] = y.p[a] + 1 end end end end end end end
    if r.bosses then local ok, l = pcall(T.consumed, r); if ok then for _, s in ipairs(l) do local p = s.k > 0 and get(s.n); if p then p.look = p.look + s.k; p.flask = p.flask + s.any; p.food = p.food + s.d end end end end end
  for _, x in ipairs(T.parseNights()) do for n, l in pairs(x.by) do local p = get(n); if p then local seen = {}; for _, y in ipairs(l) do local k = y.h and "h" or y.t and "t" or "d"; local z = p.kind[k]; if not seen[k] then seen[k] = true; z.nights = z.nights + 1 end; z.s = z.s + y.p; z.n = z.n + 1; if not z.worst or y.p < z.worst then z.worst = y.p end end end end end
  local o = {}; for _, p in pairs(by) do local z = p.kind; local all = z.h.n + z.d.n + z.t.n
    -- a tank: the spec, or tanked in a third of the kills or parses (off-tanks). A healer who did damage on a fight is not judged on that fight
    p.role = role({n = p.n}); if p.role ~= "TANK" and (p.k > 0 and p.tk / p.k >= 1 / 3 or all > 0 and z.t.n / all >= 1 / 3) then p.role = "TANK" elseif not p.spec and z.h.n > z.d.n then p.role = "HEALER" end
    local my = p.role == "HEALER" and z.h or p.role == "TANK" and (z.t.n > 0 and z.t or z.d) or z.d; p.avg, p.worst, p.pn, p.nights = my.n > 0 and my.s / my.n or nil, my.worst, my.n, my.nights; if p.role == "HEALER" then p.off = math.max(p.off, z.d.n) end; o[#o + 1] = p end; table.sort(o, function(a, b) return a.n < b.n end); perfs, perfsAt = o, GetTime(); return o
end
-- consistently at the bottom: list of {p, share, text}
function T.lowest4(kind)
  local o = {}; for _, p in ipairs(T.perf()) do local v, n
    if p.role == "TANK" then v = nil      -- tanks have their own list: threat and staying alive don't show in a parse
    elseif kind == "ph" or kind == "pd" then if (p.role == "HEALER") == (kind == "ph") and p.nights >= 2 and p.pn >= 6 and p.avg < 40 then v, n = 100 - p.avg, p.pn end
    elseif kind == "d" or kind == "h" then local a, m = p[kind], p[kind .. "n"]; if p.nr >= 2 and m >= 6 and a / m >= 0.4 then v, n = a / m * 100, m end
    elseif kind == "died" then if p.nr >= 2 and p.k >= 6 and p.died / p.k >= 0.15 then v, n = p.died / p.k * 100, p.k end
    elseif p.look >= 6 and p.flask / p.look < 0.75 then v, n = 100 - p.flask / p.look * 100, p.look end
    if v then o[#o + 1] = {p = p, v = v, n = n} end end
  table.sort(o, function(a, b) if a.v ~= b.v then return a.v > b.v end; return a.p.n < b.p.n end); while #o > 5 do table.remove(o) end; return o
end
---------------------------------------------------------------- the winner's own copy: did a raid item leave after the raid?
local function count(id) local get = C_Item and C_Item.GetItemCount or GetItemCount; local ok, n = pcall(get, id, true); return ok and not isSecret(n) and tonumber(n) or nil end
-- my items from our raids that should still be here: id -> {n = how many, start = newest raid}
local function mine()
  local o, me = {}, C.me(); for _, g in ipairs(T.guildRuns()) do for _, x in ipairs(T.lootRows(g)) do if x.now == me and not x.de and not x.mat and not x.sold and not T.fateOf(me, x.id, g.start) then local y = o[x.id] or {n = 0, start = g.start}; o[x.id] = y; y.n = y.n + 1 end end end; return o
end
local function snap() local o = {}; for id, y in pairs(mine()) do local n = count(id); if n and n > 0 then o[id] = {had = n, n = y.n, start = y.start} end end; return o end
local function online() local o = {}; for n, x in pairs(T.roster()) do local c = C.db().mates[n]; if x.on and n ~= C.me() and c and T.verNum(c.tv or c.v) >= T.verNum("0.44.0") and C.isOfficer(n) and x.raw then o[#o + 1] = x.raw end end; table.sort(o); return o end
local function line(x) return ("%d;%s;%d;%s;%d"):format(x.i, x.k, x.t, (x.to or ""):gsub("[;|]", ""), x.r) end
local function whisper(x, to, tries) local s, note = C.send("WHISPER", "O;=W;" .. line(x), to); C.save("Raid loot record to officers", s, note); if s == "busy" and (tries or 0) < 10 then C_Timer.After(5, function() whisper(x, to, (tries or 0) + 1) end) end end
local function tellOfficers(x) if C.isOfficer(C.me()) then C.send("OFFICER", "O;=W!;" .. C.me() .. ";" .. line(x)) else local l = online(); if l[1] then whisper(x, l[1]) end; if l[2] then whisper(x, l[2]) end end end
local function gone(was, kind, to)          -- fewer than before, and fewer than I won in our raids: a second copy from a pug may go without a word
  local me = C.me(); for id, y in pairs(was) do local n = count(id); if n and n < y.had and n < y.n then
    local r = C.rec(); local seen = false; for _, x in ipairs(r and r.trail or {}) do if x.i == id and x.f == me and now() - x.t < 30 then seen = true end end      -- the raid's own trail has it already
    if not seen and keep(me, id, kind, now(), to or "", y.start) then local s = store()[me][id .. ":" .. kind .. ":" .. now()]; if s then tellOfficers(s) end; C.refresh() end end end
end
local shop, deal, partner, dust
local f = CreateFrame("Frame"); for _, e in ipairs({"MERCHANT_SHOW", "MERCHANT_CLOSED", "TRADE_SHOW", "TRADE_CLOSED", "ENCOUNTER_END", "PLAYER_ENTERING_WORLD"}) do if not (C_EventUtils and C_EventUtils.IsEventValid) or C_EventUtils.IsEventValid(e) then pcall(f.RegisterEvent, f, e) end end
pcall(f.RegisterUnitEvent, f, "UNIT_SPELLCAST_START", "player"); pcall(f.RegisterUnitEvent, f, "UNIT_SPELLCAST_SUCCEEDED", "player")
local function on(event, unit, _, spell)
  if event == "MERCHANT_SHOW" then shop = snap()
  elseif event == "MERCHANT_CLOSED" then local was = shop; shop = nil; if was then C_Timer.After(1.5, function() pcall(gone, was, "v") end) end
  elseif event == "TRADE_SHOW" then deal = snap(); local n = UnitName("NPC"); partner = not isSecret(n) and C.short(UnitName("NPC")) or nil
  elseif event == "TRADE_CLOSED" then local was, who = deal, partner; deal = nil; if was then C_Timer.After(2.5, function() pcall(gone, was, "t", who) end) end
  elseif event == "UNIT_SPELLCAST_START" then dust = not isSecret(spell) and spell == 13262 and snap() or nil
  elseif event == "UNIT_SPELLCAST_SUCCEEDED" then if isSecret(spell) or spell ~= 13262 or not dust then return end; local was = dust; dust = nil; C_Timer.After(5, function() pcall(gone, was, "d") end)
  elseif event == "ENCOUNTER_END" then local r, dungeon = C.rec(); if r and not dungeon and T.deSee() then r.led = true end; if r and not dungeon and #T.deers() > 0 then r.deers = {unpack(T.deers())} end; cache = nil
  elseif event == "PLAYER_ENTERING_WORLD" and not T.asked44 then T.asked44 = true; C_Timer.After(math.random(80, 140), function() if C.active() and C.isOfficer(C.me()) then C.send("GUILD", "O;=W?"); C.send("OFFICER", "O;=X?") elseif C.active() then C.send("GUILD", "O;=X?") end end) end
end
f:SetScript("OnEvent", function(_, event, ...) if not C.db() or not C.me() or not C.active() then return end; local ok, err = pcall(on, event, ...); if not ok then C.save("Raid loot record", "error", C.clean(err)) end end)
local answered = {}
function T.fateHeard(who, rest)
  if rest == "=W?" then if not C.isOfficer(who) or GetTime() - (answered[who] or -9999) < 1800 then return end; answered[who] = GetTime(); local x = T.roster()[who]; local i = 0; if not x or not x.raw then return end
    for _, y in pairs(store()[C.me()] or {}) do if now() - y.t < 60 * 86400 and i < 30 then i = i + 1; C_Timer.After(math.random(3, 20) + i * 3, function() whisper(y, x.raw) end) end end; return end
  if not C.isOfficer(C.me()) then return end; local n, more = who, rest:match("^=W;(.*)$"); if not more then n, more = rest:match("^=W!;([^;]+);(.*)$"); if not n or not C.isOfficer(who) then return end end
  local id, kind, t, to, start = more:match("^(%d+);(%a);(%d+);([^;]*);(%d+)$"); id, t, start = tonumber(id), tonumber(t), tonumber(start); if not id or not KIND[kind] or t > now() + 600 or t < now() - 90 * 86400 or #to > 60 or not T.rankOf(n) then return end
  -- the start of a raid differs by a few seconds between copies: use mine
  for _, g in ipairs(T.guildRuns()) do if math.abs(g.start - start) < 4 * 3600 then for _, x in ipairs(T.lootRows(g)) do if x.id == id and x.now == n then start = g.start end end end end
  if keep((n:gsub("|", "")), id, kind, t, (to:gsub("|", "")), start) then C.refresh() end
end
-- everybody's wins at once, newest first
function T.wonAll()
  local o = {}; for _, g in ipairs(T.guildRuns()) do for _, x in ipairs(T.lootRows(g)) do if x.now and not x.mat and not x.de and not x.fd then o[x.now] = o[x.now] or {}; table.insert(o[x.now], {x = x, g = g}) end end end
  for _, l in pairs(o) do table.sort(l, function(a, b) return a.x.t > b.x.t end) end; return o
end
---------------------------------------------------------------- attendance
-- A guild run = at least 5 guild members (that is what makes it one of our raids here). Every raid counts once per lockout week, whichever raid ID somebody was in, so two 10-mans in a week are not two misses.
-- It starts with somebody's first raid with us, the last 10 weeks. An alt counts for the raider its owner typed in. Officers can excuse a miss (bench, real life): O;=X;name;key;1 or 0;when, on the officer channel only.
local WEEK, WEEKS = 7 * 86400, 10
local function excuses() local db = C.db(); db.excuse = db.excuse or {}; return db.excuse end
function T.attendance()
  local stop = T.reset() or now(); local function weekOf(t) return math.floor((stop - t) / WEEK) end
  local ev, by, ros = {}, {}, T.roster()
  for _, g in ipairs(T.guildRuns()) do local w = weekOf(g.start); if w >= 0 and w < WEEKS then local rk = C.raidKey(g.raid); local from = stop - (w + 1) * WEEK; local key = rk .. math.floor(from / 86400 + 0.5); local e = ev[key]; if not e then e = {key = key, raid = g.raid, week = from, t = g.start, who = {}}; ev[key] = e end; e.t = math.min(e.t, g.start); if g.live then e.live = true end
    for _, p in ipairs(C.people(g.loot)) do local card = C.db().mates[p.n] or {}; local n = T.raiderOf(p.n, card) or p.n; if ros[n] or n == C.me() then e.who[n] = p.n ~= n and p.n or true; local x = by[n]; if not x then x = {n = n, c = ros[n] and ros[n].c or p.c, first = g.start, last = g.start}; by[n] = x end; x.first = math.min(x.first, g.start); x.last = math.max(x.last, g.start) end end end end
  local list, o, oldest = {}, {}, 0; for _, e in pairs(ev) do list[#list + 1] = e; oldest = math.max(oldest, weekOf(e.t) + 1) end; table.sort(list, function(a, b) return a.t > b.t end)
  for _, p in pairs(by) do p.log, p.came, p.all, p.excused, p.streak = {}, 0, 0, 0, 0; local run = true
    for _, e in ipairs(list) do local there = e.who[p.n]; if there or e.t >= p.first and not e.live and e.week + WEEK <= now() or there then      -- this week's raid is only a miss when the week is over: there may be another ID
      local ex = excuses()[p.n .. "/" .. e.key]; local ok = ex and ex.on or false; p.all = p.all + 1; if there then p.came = p.came + 1; run = false elseif ok then p.excused = p.excused + 1 elseif run then p.streak = p.streak + 1 end
      p.log[#p.log + 1] = {key = e.key, raid = e.raid, week = e.week, there = there and true or false, alt = type(there) == "string" and there or nil, ok = ok, by = ex and ex.by} end end
    if p.all > 0 then o[#o + 1] = p end end
  table.sort(o, function(a, b) local x, y = a.came / math.max(1, a.all - a.excused), b.came / math.max(1, b.all - b.excused); if x ~= y then return x < y end; return a.n < b.n end); return {list = o, weeks = oldest}
end
function T.excuse(n, key, on)
  if not C.isOfficer(C.me()) then return end; excuses()[n .. "/" .. key] = {on = on, by = C.me(), at = now()}; local text = ("O;=X;%s;%s;%d;%d"):format(n, key, on and 1 or 0, now()); C.send("OFFICER", text); local x = T.roster()[n]; if x and x.on and x.raw and n ~= C.me() and not C.isOfficer(n) then C.send("WHISPER", text, x.raw) end; C.refresh()
end
function T.excuseHeard(who, rest)
  -- a raider asks which of their own misses were excused. The answer goes to that person only
  if rest == "=X?" and not C.isOfficer(who) then
    if not C.isOfficer(C.me()) or GetTime() - (T.toldExcuse and T.toldExcuse[who] or -9999) < 1800 then return end; T.toldExcuse = T.toldExcuse or {}; T.toldExcuse[who] = GetTime(); local x = T.roster()[who]; if not x or not x.raw then return end; local i = 0
    for k, y in pairs(excuses()) do local n, key = k:match("^(.-)/(.+)$"); if n == who and now() - y.at < WEEKS * WEEK and i < 20 then i = i + 1; C_Timer.After(math.random(3, 30) + i * 2, function() C.send("WHISPER", ("O;=X;%s;%s;%d;%d"):format(n, key, y.on and 1 or 0, y.at), x.raw) end) end end; return end
  if not C.isOfficer(who) or not C.isOfficer(C.me()) and rest:match("^=X;([^;/]+);") ~= C.me() then return end
  if rest == "=X?" then if GetTime() - (T.gaveExcuse or -9999) < 600 then return end; T.gaveExcuse = GetTime(); local i = 0; for k, x in pairs(excuses()) do if x.by == C.me() and now() - x.at < WEEKS * WEEK and i < 40 then i = i + 1; local n, key = k:match("^(.-)/(.+)$"); C_Timer.After(5 + i * 3, function() C.send("OFFICER", ("O;=X;%s;%s;%d;%d"):format(n, key, x.on and 1 or 0, x.at)) end) end end; return end
  local n, key, on2, at = rest:match("^=X;([^;/]+);(%w+);([01]);(%d+)$"); at = tonumber(at); if not at or at > now() + 600 then return end; local k = n:gsub("|", "") .. "/" .. key; local old = excuses()[k]; if old and old.at >= at then return end
  excuses()[k] = {on = on2 == "1", by = who, at = at}; C.refresh()
end
---------------------------------------------------------------- what somebody was missing: flask or elixir, and food, before each pull of one raid
-- {k = pulls that were looked at, a = with flask or elixir, d = with food, text = "No flask or elixir: Boss, Boss. No food: Boss"}, or nil
function T.lacked(r, n)
  local o, F, D = {k = 0, a = 0, d = 0}, {}, {}; local function add(l, b) for _, x in ipairs(l) do if x[1] == b then x[2] = x[2] + 1; return end end; l[#l + 1] = {b, 1} end
  for _, b in ipairs(r.bosses or {}) do local x = b.con and b.con[n]; if x and not x.no then o.k = o.k + 1; if x.f or (x.n or 0) > 0 then o.a = o.a + 1 else add(F, b.name) end; if x.d then o.d = o.d + 1 else add(D, b.name) end end end; if o.k == 0 then return end
  local function names(l) local t = {}; for i, x in ipairs(l) do if i <= 4 then t[i] = x[1] .. (x[2] > 1 and " x" .. x[2] or "") end end; return table.concat(t, ", ") .. (#l > 4 and " and " .. #l - 4 .. " more" or "") end
  local t = {}; if #F > 0 then t[1] = "No flask or elixir: " .. names(F) end; if #D > 0 then t[#t + 1] = "No food: " .. names(D) end; o.text = #t > 0 and table.concat(t, ". ") or nil; return o
end
---------------------------------------------------------------- the logs of our raids: an addon can't fetch them, so somebody carries the parses over
-- my own guild raids of the last 4 days that have a kill, are over, and have no parses in the addon yet
function T.logsDue()
  local o, P = {}, T.parseNights(); for _, g in ipairs(T.guildRuns()) do local r = g.r
    if not g.live and r.from == nil and (r.led or C.isOfficer(C.me())) and now() - g.start < 4 * 86400 then local last; for _, b in ipairs(r.bosses) do if b.ok and (not last or b.t > last) then last = b.t end end
      if last and now() - last > 600 then local have = false; for _, x in ipairs(P) do have = have or T.sameRaid(x.raid, g.raid) and math.abs(x.start - g.start) < 12 * 3600 end; if not have then o[#o + 1] = {key = g.key, raid = g.raid, start = g.start} end end end end; return o
end
-- one pop-up a day until they are in, for officers and whoever led the raid. Never inside a raid or in a fight
local function remind()
  local db = C.db(); if not db or not C.me() or not C.active() or db.map.noalert or C.rec() or IsInRaid() or InCombatLockdown() then return end; db.told = db.told or {}; local new = {}
  for _, x in ipairs(T.logsDue()) do local k = "log" .. x.key; if not db.told[k] then db.told[k] = now(); new[#new + 1] = x.raid .. ", " .. date("%b %d", x.start) end end; if #new == 0 then return end; local what = table.concat(new, " and ")
  C.say(C.GOLD .. "Bring the logs in:|r " .. what .. ". Upload the log to our guild on Warcraft Logs, then copy the parses on uncapped.win and paste them into the search box here.")
  T.addToast({title = C.GOLD .. "Bring the logs in|r", text = C.GRAY .. what .. "\nClick to see the three steps.|r", lines = 2, time = 20, click = function() T.openLogs() end})
end
local function tick() C_Timer.After(60, tick); pcall(remind) end; C_Timer.After(90, tick)
---------------------------------------------------------------- raid buffs: who misses what, and a button that tells the raid
-- Only asks for what this group can give: no priest = nobody misses Fortitude. One blessing per paladin, so one paladin = one blessing each.
-- {n, c, no = {what is missing}, far = can't tell} for everybody, how many paladins, who can give what
local MANA = {WARRIOR = false, ROGUE = false}
local GIVES = {{"Fortitude", "PRIEST", "priests"}, {"Mark of the Wild", "DRUID", "druids"}, {"Intellect", "MAGE", "mages", true}, {"Spirit", "PRIEST", "priests", true}}
function T.buffCheck(fresh)
  local o, has, some, num = {}, {}, {}, GetNumGroupMembers(); if isSecret(num) or not num then return o, 0 end; fresh = fresh and not InCombatLockdown()
  for i = 1, num do if fresh then T.lookAt(i) end; local unit = IsInRaid() and "raid" .. i or i == num and "player" or "party" .. i; local n = IsInRaid() and C.short((GetRaidRosterInfo(i))) or unit == "player" and C.me() or C.short(UnitName(unit))
    if n then local _, c = UnitClass(unit); if isSecret(c) or type(c) ~= "string" then c = C.classOf(n) end; local x = T.ate[n]; o[#o + 1] = {n = n, c = c, x = x, no = {}, far = x == nil}; if c then has[c] = (has[c] or 0) + 1 end; for k in pairs(x and x.b or {}) do some[k] = true end end end
  local bless = math.min(2, has.PALADIN or 0)
  for _, p in ipairs(o) do local x, b = p.x, p.x and p.x.b or {}; if x then
    for _, g in ipairs(GIVES) do if has[g[2]] and not b[g[1]] and (not g[4] or MANA[p.c] == nil) and (g[1] ~= "Spirit" or some.Spirit) then p.no[#p.no + 1] = g[1] end end      -- Spirit is a talent: only when somebody in the group has it on
    local n = 0; for k in pairs(b) do if k:sub(1, 1) == "+" then n = n + 1 end end; if n < bless then p.no[#p.no + 1] = "Blessing"; p.bless = n end
    if not x.f and #x.e == 0 then p.no[#p.no + 1] = "Flask" end; if not x.d then p.no[#p.no + 1] = "Food" end end end
  table.sort(o, function(a, d) local x, y = a.far and -1 or #a.no, d.far and -1 or #d.no; if x ~= y then return x > y end; return a.n < d.n end); return o, bless
end
-- the lines for raid chat, one per buff, short enough for the game
function T.buffLines(l)
  local by, first, seen, out = {}, {}, 0, {}; for _, p in ipairs(l) do local f = p.n:match("^%S+"); first[f] = (first[f] or 0) + 1; if not p.far then seen = seen + 1 end end
  for _, p in ipairs(l) do local f = p.n:match("^%S+"); for _, w in ipairs(p.no) do by[w] = by[w] or {}; table.insert(by[w], first[f] == 1 and f or p.n) end end
  local function add(w, label) local x = by[w]; if not x then return end; table.sort(x); local text = label .. ": " .. (#x == seen and seen > 2 and "everybody" or table.concat(x, ", ")); if #text > 230 then text = label .. ": " .. #x .. " of " .. seen .. " miss it" end; out[#out + 1] = text end
  for _, g in ipairs(GIVES) do add(g[1], "Missing " .. g[1] .. " (" .. g[3] .. ")") end; add("Blessing", "Missing a blessing (paladins)"); add("Flask", "No flask or elixir"); add("Food", "No food buff"); return out
end
local toldAt
function T.tellBuffs()                       -- only ever runs when an officer or the raid leader presses the button
  if not T.deSee() and not C.isOfficer(C.me()) then return end; if InCombatLockdown() then return C.say("not during a fight. Try again right after.") end
  if toldAt and GetTime() - toldAt < 20 then return C.say("you just told them. Wait " .. math.ceil(20 - (GetTime() - toldAt)) .. " seconds.") end
  local lines, to = T.buffLines((T.buffCheck(true))), IsInRaid() and "RAID" or "PARTY"; if #lines == 0 then return C.say("nobody in sight misses anything, so nothing was sent.") end
  local write = C_ChatInfo and C_ChatInfo.SendChatMessage or SendChatMessage; toldAt = GetTime(); local ok, err = true, nil; for _, t in ipairs(lines) do if ok then ok, err = pcall(write, t, to) end end
  if not ok then C.save("Raid buffs, telling the raid", "error", C.clean(err)); C.say("the game didn't let the addon write in raid chat. Open the list and call it out.") end; C.refresh()
end
---------------------------------------------------------------- what somebody really plays: talent points per tree
-- Your own copy reads your talents and puts them on your card (sp = the tree with the most points, tp = points per tree). For people without the addon, officers' and the raid leader's copies look at them
-- the way "Inspect" does, one person every few seconds, between fights, only in a guild raid. What was seen that way stays on this PC until you log out. It never changes the roster: it only shows when the two don't match.
local TREE = {["Feral Combat"] = "Feral", ["Feral"] = "Feral"}
function T.talents(cfg, trees)               -- name of the biggest tree, "10/0/41", or nil and why
  local X = C_Traits; if not X or not cfg then return nil, "no talents api" end; if not trees then local i = X.GetConfigInfo(cfg); if isSecret(i) or type(i) ~= "table" then return nil, "no config" end; trees = i.treeIDs end
  local why = "no trees"; for _, tree in ipairs(trees or {}) do local groups = X.GetGroupDisplayInfoByTreeID and X.GetGroupDisplayInfoByTreeID(tree); if isSecret(groups) then return nil, "hidden" end
    if type(groups) == "table" and #groups > 1 then local l, at = {}, {}
      for i, g in ipairs(groups) do local id, name = g.groupID or g.traitNodeGroupID or g.ID or g.id, g.name or g.displayName or g.title or g.displayText; if not id or not name then local f = {}; for k in pairs(g) do f[#f + 1] = tostring(k) end; table.sort(f); return nil, "tree fields: " .. table.concat(f, " ") end; l[i] = {name = name, n = 0, o = tonumber(g.orderIndex) or i}; at[id] = l[i] end
      local all = 0; for _, node in ipairs(X.GetTreeNodes(tree) or {}) do local x = X.GetNodeInfo(cfg, node); if isSecret(x) then return nil, "hidden" end; local r = x and (x.ranksPurchased or x.activeRank); if isSecret(r) then return nil, "hidden" end
        if r and r > 0 then for _, g in ipairs(x.groupIDs or {}) do if at[g] then at[g].n = at[g].n + r; all = all + r; break end end end end
      if all > 0 then table.sort(l, function(a, b) return a.o < b.o end); local top, p = l[1], {}; for i, t in ipairs(l) do p[i] = t.n; if t.n > top.n then top = t end end; return TREE[top.name] or top.name, table.concat(p, "/") end; why = "no points" end end
  return nil, why
end
local own = {at = -99}
function T.myTalents() if GetTime() - own.at > 20 then local ok, s, p = pcall(function() return T.talents(C_ClassTalents and C_ClassTalents.GetActiveConfigID()) end); own = {at = GetTime(), s = ok and s or nil, p = ok and s and p or nil}; C.save("Which spec I play", ok and s and "ok" or "empty", ok and (s and s .. " " .. p or p) or C.clean(s)) end; return own.s, own.p end
T.seenSpec = T.seenSpec or {}
-- spec, points, how ("talents" = their own copy says so, "inspect" = looked at)
function T.plays(n)
  if n == C.me() then local s, p = T.myTalents(); return s, p, "talents" end; local c = C.db().mates[n]; if c and c.tp and c.sp then return c.sp, c.tp, "talents" end
  local x = T.seenSpec[n]; if x and x.s then return x.s, x.p, "inspect" end
end
-- the same as on the BiS list, "Protection Paladin". Feral can be cat or bear, that can't be told from the points
function T.playsFull(n) local s = T.plays(n); local b = T.bis(); if not s or not b then return nil end; local c = n ~= C.me() and C.db().mates[n] and C.db().mates[n].c or C.classOf(n); if type(c) ~= "string" then return nil end; local want = (s .. " " .. c):lower(); for _, x in ipairs(b.specs) do if x:lower() == want then return x end end; return nil end
-- nil = fits or not known, else the spec they really play
function T.otherSpec(n) local b = T.bis(); local full, s = b and b.who[n], T.plays(n); if not full or not s or full:lower():find(s:lower(), 1, true) == 1 then return nil end; return s end
local asked, fails, stop = nil, 0, false
local function lookNext()
  if stop or not T.watching() or not IsInRaid() or not T.deSee() or InCombatLockdown() or UnitIsDeadOrGhost("player") or (InspectFrame and InspectFrame:IsShown()) then return end
  if asked and GetTime() - asked.at < 6 then return end; asked = nil
  for i = 1, GetNumGroupMembers() do local u = "raid" .. i; local n = C.short((GetRaidRosterInfo(i))); local x = n and T.seenSpec[n]; if n and n ~= C.me() and not (C.db().mates[n] and C.db().mates[n].tp) and (not x or GetTime() - x.at > (x.s and 1800 or 120)) then
    local ok, can = pcall(CanInspect, u); local seen = UnitIsVisible(u); if ok and not isSecret(can) and can and not isSecret(seen) and seen then T.seenSpec[n] = {at = GetTime(), s = x and x.s, p = x and x.p}; asked = {n = n, u = u, at = GetTime()}; pcall(NotifyInspect, u); return end end end
end
local function looked(guid)
  local a = asked; if not a then return end; local ok, id = pcall(UnitGUID, a.u); if ok and not isSecret(id) and not isSecret(guid) and guid and id ~= guid then return end; asked = nil
  C_Timer.After(0.2, function()
    if C.short(UnitName(a.u)) ~= a.n then return end; local cfg = Constants and Constants.TraitConsts and Constants.TraitConsts.INSPECT_TRAIT_CONFIG_ID or -1
    local ok2, s, p = pcall(T.talents, cfg); if ok2 and s then fails = 0; T.seenSpec[a.n] = {at = GetTime(), s = s, p = p}; C.save("Somebody else's talents (inspect)", "ok", s .. " " .. p); C.refresh()
    else fails = fails + 1; C.save("Somebody else's talents (inspect)", ok2 and "empty" or "error", ok2 and p or C.clean(s)); if fails >= 8 then stop = true end end end)
end
local e2 = CreateFrame("Frame"); pcall(e2.RegisterEvent, e2, "INSPECT_READY"); e2:SetScript("OnEvent", function(_, _, guid) pcall(looked, guid) end)
function T.lookRound() if T.lookingOn then return end; T.lookingOn = true; local function go() C_Timer.After(3, go); if C.db() and C.me() and C.active() then pcall(lookNext) end end; go() end
C_Timer.After(20, T.lookRound)
---------------------------------------------------------------- your own missing buffs, when a ready check starts. Only you see it
local WHO = {Fortitude = "ask a priest", ["Mark of the Wild"] = "ask a druid", Intellect = "ask a mage", Spirit = "ask a priest", Blessing = "ask a paladin"}
function T.myBuffs()                         -- list of what I miss right now
  if not T.watching() or InCombatLockdown() then return nil end; for i = 1, GetNumGroupMembers() do local n = IsInRaid() and C.short((GetRaidRosterInfo(i))) or i == GetNumGroupMembers() and C.me(); if n == C.me() then T.lookAt(i) end end
  for _, p in ipairs((T.buffCheck())) do if p.n == C.me() then return not p.far and p.no or nil end end; return nil
end
function T.readyMe()
  if C.db().map.nobuff then return end; local l = T.myBuffs(); if not l or #l == 0 then return end
  local o = {}; for i, w in ipairs(l) do o[i] = C.WARN .. w .. "|r" .. (WHO[w] and C.GRAY .. ", " .. WHO[w] .. "|r" or "") end
  T.addToast({key = "ready", title = C.WHITE .. "Ready check: you're missing|r", text = table.concat(o, "\n"), lines = #o, icon = 135987, time = 12}, true); C.say("ready check, you're missing: " .. table.concat(l, ", ") .. ". Only you see this.")
end
local e3 = CreateFrame("Frame"); pcall(e3.RegisterEvent, e3, "READY_CHECK"); e3:SetScript("OnEvent", function() if not C.db() or not C.me() or not C.active() then return end; C_Timer.After(0.3, function() local ok, err = pcall(T.readyMe); if not ok then C.save("Ready check, my buffs", "error", C.clean(err)) end end) end)
---------------------------------------------------------------- tonight's tops: the best three, and your own place. Never who is last
-- key "d" or "h". Per second over the kills and wipes somebody was in. last = only the last pull
function T.tops(run, key, last)
  local by, l = {}, {}; for i, b in ipairs(run.bosses or {}) do if b.dm and (b.len or 0) >= 20 and (not last or i == #run.bosses) then for n, x in pairs(b.dm) do local t = by[n] or {n = n, v = 0, s = 0}; by[n] = t; t.v = t.v + (x[key] or 0); t.s = t.s + b.len end end end
  for _, t in pairs(by) do if t.v > 0 and t.s > 0 then t.p = t.v / t.s; l[#l + 1] = t end end; table.sort(l, function(a, b) if a.p ~= b.p then return a.p > b.p end; return a.n < b.n end)
  local mine, place; for i, t in ipairs(l) do if t.n == C.me() then mine, place = t, i end end; return l, mine, place
end

---------------------------------------------------------------- raid completed
-- the guild raid of the last day with every boss down, and nobody is recording it any more or the last boss is a minute ago
function T.raidOver() local run = T.lastRaid(); if not run or #run.bosses == 0 then return end; local all = T.bossCount(run.raid); return all > 0 and C.downOf(run) >= all and run or nil end
local function raidEnd()
  local db = C.db(); if not db or not C.me() or not C.active() then return end; local run = T.raidOver(); if not run then return end; local last = run.bosses[#run.bosses].t; db.carded = db.carded or {}; for k, t in pairs(db.carded) do if t < C.now() - 14 * 86400 then db.carded[k] = nil end end
  local k = run.raid .. run.start; if db.carded[k] or C.now() - last < 75 or C.now() - last > 3 * 3600 then return end; db.carded[k] = C.now(); local all = C.downOf(run)
  C.say(C.GOOD .. "Raid completed!|r " .. run.raid .. ", " .. all .. " of " .. all .. " down. The score card is on Home and in Past raids.")
  T.addToast({key = "card", title = C.GOOD .. "Raid completed!|r", text = C.WHITE .. run.raid .. ", " .. all .. " of " .. all .. "|r\n" .. C.GRAY .. "Click for the score card.|r", lines = 2, time = 20, click = function() T.openScore(run) end})
end
local function endLoop() pcall(raidEnd); C_Timer.After(20, endLoop) end; C_Timer.After(30, endLoop)

---------------------------------------------------------------- the raiders for the website, inside the officers' copy
-- UNV1~by~time~name^class^level^rank^version^spec^points^how^item level^profession:level,...;...~checksum   level 60 guild members only
-- never in it: who is online or when they were, alts, gear, bags, notes. The website shows officers a spec that doesn't match, it never changes one by itself
function T.crewText()
  local g, L, names, key = T.roster(), {}, {}, {}; local function clean(t) return (tostring(t or ""):gsub("[~;%^|@,:=\n\r]", " ")) end; for n, x in pairs(g) do if (x.level or 0) >= 60 and C.unpackCard and T.CLS[x.c or ""] then names[#names + 1] = n end end; table.sort(names)
  for _, n in ipairs(names) do local x = g[n]; local c = n == C.me() and C.unpackCard(C.myCard()) or C.db().mates[n] or {}; if c.at and C.now() - c.at > 14 * 86400 then c = {} end; local s, p, how = T.plays(n); local jobs = {}
    for _, j in ipairs(T.jobsOf(n)) do if j[1] and j[2] then jobs[#jobs + 1] = clean(j[1]) .. ":" .. j[2] end end
    L[#L + 1] = table.concat({clean(n), T.CLS[x.c], x.level, x.rank or 9, c.v and clean(c.tv or c.v) or "", s and clean(s) or "", s and clean(p) or "", s and (how == "inspect" and "i" or "t") or "", c.il and clean(c.il) or "", table.concat(jobs, ",")}, "^"); key[#key + 1] = table.concat({n, x.rank or 9, c.v and (c.tv or c.v) or "", s or ""}, "^") end      -- a new item level alone is no reason to copy again
  if #L == 0 then return nil end; local all = table.concat(L, ";"); local body = table.concat({"UNV1", clean(C.me()), C.now(), all}, "~"); return body .. "~" .. C.checksum(body), C.checksum(table.concat(key, ";")), #L
end
-- something about the raiders changed since my last copy
function T.crewNew() if not C.isOfficer(C.me()) then return false end; local ok, _, sum = pcall(T.crewText); return ok and sum ~= nil and sum ~= C.db().crewUp end
function T.crewCopied() C.db().crewUp = select(2, T.crewText()) end
---------------------------------------------------------------- who joined and who left (officers only, stays on their PC)
-- Three ways to hear about it: the game's own guild log (by the hour, who invited or removed somebody), the line in chat, and the guild list itself compared with last time
do
local OUT = {left = true, kick = true}
local function book() local db = C.db(); db.door = db.door or {}; return db.door end
local function allowed() return C.active() and C.member() == true and C.isOfficer(C.me()) end
local function classNow(n) local x = T.roster()[n]; local k = C.db().doorKnown; return x and x.c or k and type(k[n]) == "string" and k[n] ~= "" and k[n] or nil end
-- near = how many seconds apart the same thing can be told by two of them
local function note(k, n, t, by, rough, hour)
  local l, same = book(), nil; for _, x in ipairs(l) do if x.n == n and (x.k == k or OUT[x.k] and OUT[k]) then local d = x.t - t; if math.abs(d) < 7200 or x.rough and d > -7200 or rough and x.t > t - 30 * 86400 then same = x; break end end end
  if same then if rough then return end; if same.rough then same.rough, same.t, same.h = nil, t, hour end; if k == "kick" then same.k = "kick" end; same.by = same.by or by; return end
  l[#l + 1] = {k = k, n = n, t = t, by = by, c = classNow(n), rough = rough or nil, h = hour}; table.sort(l, function(a, b) return a.t > b.t end); while #l > 1000 do l[#l] = nil end; return true
end
-- the guild list against the last time. A list that came in half (right after login) is not believed
local function compare()
  if not allowed() then return end; local g, all, db = T.roster(), 0, C.db(); for _ in pairs(g) do all = all + 1 end; local ok, num = pcall(GetNumGuildMembers); if all < 5 or not ok or isSecret(num) or num ~= all then return end
  local k = db.doorKnown; local new = {}; db.doorClass = db.doorClass or {}; for n, x in pairs(g) do new[n] = x.c or ""; if x.c then db.doorClass[n] = x.c end end
  if k then local gone, many = {}, 0; for n in pairs(k) do many = many + 1; if not new[n] then gone[#gone + 1] = n end end; if #gone > math.max(8, many / 3) then return end
    for _, n in ipairs(gone) do note("left", n, now(), nil, true) end; for n in pairs(new) do if not k[n] then note("join", n, now(), nil, true) end end end
  db.doorKnown = new
end
local function readLog()
  if not allowed() or not GetGuildEventInfo or not GetNumGuildEvents then return end; local ok, all = pcall(GetNumGuildEvents); if not ok or isSecret(all) or not all then return end; local asked, l = {}, {}
  for i = 1, all do local fine, kind, a, b, _, y, m, d, h = pcall(GetGuildEventInfo, i); if fine and not isSecret(kind) and not isSecret(a) and not isSecret(b) and a then local t = now() - ((((y or 0) * 12 + (m or 0)) * 30 + (d or 0)) * 24 + (h or 0)) * 3600
      if kind == "invite" and b then asked[C.short(b) or b] = C.short(a) elseif kind == "join" then l[#l + 1] = {"join", C.short(a), t} elseif kind == "quit" then l[#l + 1] = {"left", C.short(a), t} elseif kind == "remove" and b then l[#l + 1] = {"kick", C.short(b), t, C.short(a)} end end end
  for _, x in ipairs(l) do if x[2] then note(x[1], x[2], x[3], x[4] or x[1] == "join" and asked[x[2]] or nil, nil, true) end end
end
local function form(s, back) return "^" .. (s or back):gsub("[%(%)%.%+%-%*%?%[%]%^%$]", "%%%0"):gsub("%%%%?%d?%$?s", "(.+)") .. "$" end
local JOIN, LEFT, KICK = form(ERR_GUILD_JOIN_S, "%s has joined the guild."), form(ERR_GUILD_LEAVE_S, "%s has left the guild."), form(ERR_GUILD_REMOVE_SS, "%s has been kicked out of the guild by %s.")
local function heard(text)
  if isSecret(text) or type(text) ~= "string" or not allowed() then return end
  local n, by = text:match(KICK); if n then note("kick", C.short(n) or n, now(), C.short(by) or by); return end
  n = text:match(LEFT); if n then note("left", C.short(n) or n, now()); return end; n = text:match(JOIN); if n then note("join", C.short(n) or n, now()) end
end
function T.goneAsk() if allowed() then pcall(C_GuildInfo and C_GuildInfo.QueryGuildEventLog or QueryGuildEventLog); C_Timer.After(2, function() pcall(readLog); pcall(compare); C.refresh() end) end end
-- the class of somebody who left: kept from the time they were here, else from our raids and People I ran with
function T.classThen(x)
  if x.c and x.c ~= "" then return x.c end; local db, n = C.db(), x.n; local g = T.roster()[n]; local c = g and g.c or (db.doorClass or {})[n] or (db.met or {})[n] and type(db.met[n]) == "table" and db.met[n].c or nil
  if not c or c == "" then c = C.classOf(n) end; if not c or c == "" then for i = #db.raids, 1, -1 do for _, b in ipairs(db.raids[i].bosses) do for _, p in ipairs(b.here or {}) do if p.n == n and p.c then c = p.c end end end; if c then break end end end
  if c and c ~= "" then x.c = c; return c end
end
function T.goneList() return allowed() and book() or {} end
local e = CreateFrame("Frame"); for _, x in ipairs({"CHAT_MSG_SYSTEM", "GUILD_EVENT_LOG_UPDATE"}) do pcall(e.RegisterEvent, e, x) end
e:SetScript("OnEvent", function(_, what, text) if not C.db() then return end; if what == "CHAT_MSG_SYSTEM" then pcall(heard, text) else pcall(readLog) end end)
local function look() if C.db() then T.goneAsk() end; C_Timer.After(600, look) end; C_Timer.After(40, look)
end
