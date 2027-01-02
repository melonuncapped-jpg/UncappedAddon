-- Who gets a drop, by the loot rules all officers agreed on (Dec 29, 2026; Side grade before off-spec since Dec 30). One place for the whole order, everything else in the addon asks here:
-- SR + BiS > BiS > SR + Strong > Strong > SR + Side grade > Side grade > SR + off-spec > off-spec > Trial > disenchant
-- Only the highest spot that is there. In BiS, Strong and Side grade the people with the fewest open wins tonight go first, all the same = everybody again.
-- Reserved, but not on your list: counts as Side grade (Jan 1, 2027). Which items can be reserved is decided on uncapped.win, this only takes the list it gets.
-- Main and off-specs come from the roster on uncapped.win, Trial is the guild rank. Whoever has the item is out.
-- Soft reserves in real raids are not open. Until they are, their list is a TEST: only officers' copies get it, it changes nobody's place, and T.srTonight shows what it would have done.
local _, T = ...
local C = T.core
local isSecret = C.isSecret
T.SPOTS = {"SR + BiS", "BiS", "SR + Strong", "Strong", "SR + Side grade", "Side grade", "SR + off-spec", "Off-spec", "Trial"}
local MAIN, KEY = {b = 2, s = 4, g = 6}, {"b", "b", "s", "s", "g", "g", "o", "o", "t"}
function T.offOf(n) local b = T.bis(); return b and b.off and b.off[n] or nil end
function T.isTrial(n) local x = T.roster()[n]; return x and x.title and x.title:lower():find("trial", 1, true) ~= nil or false end
local function group() local o = {C.me()}; for _, u in ipairs(T.others()) do local n = C.short(UnitName(u)); if n and not isSecret(n) then o[#o + 1] = n end end; return o end
local function live() for _, g in ipairs(T.guildRuns()) do if g.live then return g end end end
-- the reserves that count right now: an open, locked list for the raid I'm in. Whoever isn't in my group is never asked, so all groups of a week can share one list
function T.srNow()
  local r, dungeon = C.rec(); local l = r and not dungeon and T.current(); if not l or T.srIsTest(l) or l.id:sub(1, 1) == "t" or not T.sameRaid(l.raid, r.raid) or math.abs(l.pull - C.now()) > 43200 or not T.locked(l) then return end; return l.sr
end
-- the reserves of a raid that may be over already
function T.srOf(run) local l = T.current(); return l and not T.srIsTest(l) and l.id:sub(1, 1) ~= "t" and T.sameRaid(l.raid, run.raid) and math.abs(l.pull - run.start) < 43200 and T.locked(l) and l.sr or false end
-- who here reserved it, for the loot in front of us
function T.reservedHere(id) local sr = T.srNow(); return sr and sr[id] and (T.srSplit(sr[id])) or {} end
-- the names on a reserve: the ones in my group, and how many are not. Not in a raid = all of them
function T.srSplit(sr)
  local here = {}; if not IsInRaid() then return sr, 0 end; for _, n in ipairs(group()) do here[n] = true end; local o = {}; for _, n in ipairs(sr) do if here[n] then o[#o + 1] = n end end; return o, #sr - #o
end
-- people = who is asked (else my group), g = the raid whose wins count, sr = {item = {names}}, nil = the reserves that count now, false = none, opens = {name = open wins} instead of counting, drop = a drop from the past: whoever holds that very one didn't have it yet
function T.lineup(id, o)
  o = o or {}; local x, spots = T.entry(id), {}; if T.KEEP[id] then return spots end; local opens = o.opens
  if not opens then opens = {}; local g = o.g or live(); if g then for n, p in pairs((select(2, T.wins(g)))) do opens[n] = p.open end end end
  local sr = o.sr; if sr == nil and not o.drop and (not o.g or o.g.live) then sr = T.srNow() end
  if not x then if not (sr and sr[id] and #sr[id] > 0) then return spots end; x = {s = {}} end
  local at, res = {}, {}; for _, n in ipairs(sr and sr[id] or {}) do res[n] = true end
  for _, n in ipairs(o.people or group()) do
    local _, full = T.specOf(n); local t, spec = full and x.s[full], full; t = t ~= "p" and t or nil; local off = T.offOf(n); local k
    if T.isTrial(n) then k = (t or res[n]) and 9 or nil
    elseif t and MAIN[t] then k = MAIN[t] - (res[n] and 1 or 0)
    elseif off and (x.s[off] == "b" or x.s[off] == "s") then k, spec = res[n] and 7 or 8, off
    elseif res[n] then k = 5 end
    if k then local held = o.drop and o.drop.now == n
      if not held and (T.wears(n, id) or x.piece and T.wears(n, x.piece[spec])) then k = nil else for _, w in ipairs(T.wonBy(n)) do if w.x.id == id and not w.x.de and w.x.l ~= (o.drop and o.drop.l) then k = nil; break end end end end
    if k then at[k] = at[k] or {}; table.insert(at[k], n) end
  end
  for k = 1, 9 do local l = at[k]; if l then table.sort(l); local go, wait, least = {}, {}, nil
    if k == 2 or k == 4 or k == 6 then for _, n in ipairs(l) do least = math.min(least or 99, opens[n] or 0) end; for _, n in ipairs(l) do table.insert((opens[n] or 0) == least and go or wait, n) end else go = l end
    spots[#spots + 1] = {k = k, name = T.SPOTS[k], key = KEY[k], go = go, wait = wait, least = least or 0} end end
  return spots
end
---------------------------------------------------------------- the test: what soft reserves would have done tonight. Officers only
function T.srIsTest(l) return l.id:sub(1, 1) ~= "t" and not l.open end
function T.testList(raid)
  if not C.isOfficer(C.me()) then return end; local best, gap
  for _, l in pairs(C.db().lists or {}) do if T.srIsTest(l) and next(l.sr) and (not raid or T.sameRaid(l.raid, raid)) then local d = math.abs(l.pull - C.now()); if d < 7 * 86400 and (not gap or d < gap) then best, gap = l, d end end end; return best
end
-- every drop of a raid: who would roll with the reserves, who rolls without them, who has it. Open wins count as they were when it dropped
function T.srTonight(g, l)
  local people, opens, o = {}, {}, {}; for _, p in ipairs(C.people(g.loot)) do people[#people + 1] = p.n end
  for _, x in ipairs(T.lootRows(g)) do if not x.mat then local who, r = x.now, l.sr[x.id]
    local s1, s2 = T.lineup(x.id, {people = people, opens = opens, drop = x, sr = l.sr})[1], T.lineup(x.id, {people = people, opens = opens, drop = x, sr = false})[1]
    o[#o + 1] = {x = x, with = s1, without = s2, res = r, same = (s1 and s1.name) == (s2 and s2.name) and table.concat(s1 and s1.go or {}, ",") == table.concat(s2 and s2.go or {}, ",")}
    if who and not x.de and not x.fd and x.tier then opens[who] = (opens[who] or 0) + 1 end
  end end; return o
end
---------------------------------------------------------------- how it looks in the window
local GRAY, WHITE, GOOD, WARN, GOLD = "|cff9c95b3", "|cffece8f5", "|cff9be7a8", "|cffff9a8a", "|cfff0c75e"
local ACCENT = C.ACCENT
-- what somebody adds to their roll for a reserved item: +20 for every time somebody else got it. The website counts it
function T.plusOf(id, n) for _, l in ipairs({T.current() or false, T.testList() or false}) do if l and l.plus and l.plus[id] and l.plus[id][n] then for _, w in ipairs(l.sr[id] or {}) do if w == n then return l.plus[id][n] end end end end return 0 end
local function names(l, max, id) local o = {}; for i, n in ipairs(l) do if i <= max then local p = id and T.plusOf(id, n) or 0; o[i] = C.classed(n, C.classOf(n)) .. (p > 0 and GOLD .. " +" .. p .. "|r" or "") end end; return table.concat(o, GRAY .. ", |r") .. (#l > max and GRAY .. " +" .. #l - max .. "|r" or "") end
local function spotText(s, id) return s and (s.k <= 2 and GOLD or WHITE) .. s.name .. "|r" .. GRAY .. ": |r" .. names(s.go, 5, id) or GRAY .. "nobody|r" end
-- the item page: everybody in my group, in order
function T.itemLine(parts, id)
  local n = GetNumGroupMembers(); if isSecret(n) or not n or n < 2 or not (T.entry(id) or #T.reservedHere(id) > 0) then return end
  local rows = {}; for _, s in ipairs(T.lineup(id)) do
    rows[#rows + 1] = {name = #rows + 1 .. ". " .. s.name, sub = names(s.go, 12, id), r = #s.wait > 0 and GRAY .. "then |r" .. names(s.wait, 4) or nil, wide = 260, plain = true, cells = {(#rows == 0 and GOLD or WHITE) .. #rows + 1 .. ". " .. s.name .. "|r", names(s.go, 12, id), #s.wait > 0 and GRAY .. "after them: |r" .. names(s.wait, 5) or ""}} end
  if #rows == 0 then rows[1] = {name = "Nobody here needs it", sub = "Nobody reserved it either, so it gets disenchanted", plain = true, cells = {WHITE .. "Nobody here needs it|r", GRAY .. "nobody reserved it either, so it gets disenchanted|r", ""}} end
  parts[#parts + 1] = {t = "list", title = "Who's in line here", right = "only the first spot rolls. All pass = the next one", cols = {{"Spot", w = 170}, {"Who rolls", w = 330}, {"Won something tonight", w = 258}}, rows = rows}
end
-- Command center, Loot
function T.lineParts(parts, g, item)
  local rows, seen, l, all = {}, {}, T.lootRows(g), T.names(g.loot)
  for i = #l, 1, -1 do local x = l[i]; if not x.mat and not seen[x.id] and #rows < 8 then seen[x.id] = true; local s = T.lineup(x.id, {people = all, g = g}); if s[1] then local a, more = spotText(s[1], x.id), #s[1].wait > 0 and GRAY .. "waits: |r" .. names(s[1].wait, 4) or s[2] and GRAY .. "then |r" .. spotText(s[2], x.id) or ""; if #s[1].wait == 0 and s[1].least > 0 then a = a .. GOLD .. "  open again|r" end
    rows[#rows + 1] = {icon = T.itemIcon(x.id), name = item(x.id, x.name), sub = a .. (more ~= "" and GRAY .. ", |r" .. more or ""), link = "item:" .. x.id, cells = {item(x.id, x.name), a, more}} end end end
  if #rows > 0 then parts[#parts + 1] = {t = "note", h = 44, note = "Order: BiS, Strong, Side grade, off-spec, Trial, disenchant. BiS, Strong and Side grade all use up the 1 open win. Reserved but not on your list counts as Side grade. On nobody's list and not reserved = disenchant. Off-specs come from the roster on uncapped.win: not set there = not in line."}
    parts[#parts + 1] = {t = "list", title = "Round robin: who rolls if it drops again", right = "fewest open wins go first. All the same = open again", cols = {{"Item", w = 210}, {"Who rolls", w = 300}, {"", w = 248}}, rows = rows} end
  local t = T.testList(g.raid); if not t then return end; local o, diff, hit = {}, 0, 0; local picks = 0; for _, w in pairs(t.sr) do picks = picks + #w end
  for _, y in ipairs(T.srTonight(g, t)) do if y.res then hit = hit + 1; if not y.same then diff = diff + 1 end; local x = y.x; local a, b = spotText(y.with), y.same and GRAY .. "same without it|r" or GRAY .. "without: |r" .. spotText(y.without); local who = x.de and GRAY .. "disenchanted|r" or x.now and C.classed(x.now, C.classOf(x.now)) or GRAY .. "not known|r"
    o[#o + 1] = {icon = T.itemIcon(x.id), name = item(x.id, x.name), sub = a .. GRAY .. ", |r" .. b, r = who, link = "item:" .. x.id, cells = {item(x.id, x.name), a, b, who}} end end
  if #o == 0 then o[1] = {name = "Nothing reserved has dropped yet", sub = picks .. " test reserves", plain = true, cells = {GRAY .. "nothing reserved has dropped yet|r", GRAY .. picks .. " test reserves|r", "", ""}} end
  parts[#parts + 1] = {t = "list", title = "Soft reserve test, only officers see it", right = hit > 0 and hit .. (hit == 1 and " reserved drop, " or " reserved drops, ") .. diff .. " would go another way" or "it changes nobody's place", cols = {{"Item", w = 200}, {"With soft reserves", w = 240}, {"", w = 218}, {"Who has it", w = 100, right = true}}, rows = o}
end
-- the points chart: one item (who has how much), or every item of our raids that somebody has points on
function T.pityPart(parts, id)
  local rows = {}; for i, x in ipairs(T.pity(id)) do local t = x.p / 20; rows[i] = {name = C.classed(x.n, C.classOf(x.n)), sub = "went to somebody else " .. (t == 1 and "once" or t .. " times"), r = GOLD .. "+" .. x.p .. "|r", click = function() T.ui.open(function() return T.personPage(x.n) end) end, cells = {C.classed(x.n, C.classOf(x.n)), GRAY .. "went to somebody else " .. (t == 1 and "once" or t .. " times") .. "|r", GOLD .. "+" .. x.p .. "|r"}} end
  if #rows > 0 then parts[#parts + 1] = {t = "list", title = "Points", right = "added to the next roll for it", cols = {{"Who", w = 230}, {"Reserved it, and it", w = 428}, {"", w = 100, right = true}}, rows = rows} end
end
function T.pityList(all)
  local p, made = T.pity(); local ids = {}; for id, l in pairs(p) do ids[#ids + 1] = {id = id, top = l[1].p, n = #l} end; table.sort(ids, function(a, b) if a.top ~= b.top then return a.top > b.top end; if a.n ~= b.n then return a.n > b.n end; return a.id < b.id end)
  local rows = {}; for i, x in ipairs(ids) do if all or i <= 8 then local n = T.name(x.id); if not n then pcall(C_Item.RequestLoadItemDataByID, x.id) end; local e = T.entry(x.id); local link = T.look.item(x.id, n or "item " .. x.id); rows[#rows + 1] = {icon = T.itemIcon(x.id), name = link, sub = T.pityText(x.id, 4), link = "item:" .. x.id, click = function() T.ui.open(function() return T.itemPage(x.id) end) end, cells = {link, T.pityText(x.id, 4), GRAY .. (e and e.place[1] or "") .. "|r"}} end end
  if #ids > #rows then rows[#rows + 1] = {name = ACCENT .. "See all " .. #ids .. "|r", click = function() T.ui.open(function() return {T.pityList(true)} end) end, cells = {ACCENT .. "See all " .. #ids .. "|r", "", ""}} end
  if #rows == 0 then rows[1] = {name = "Nobody has points yet", sub = "They start with the raid week of January 5", plain = true, cells = {GRAY .. "Nobody has points yet|r", GRAY .. "they start with the raid week of January 5|r", ""}} end
  return {t = "list", title = "Points", right = made and "from uncapped.win, " .. date("%b %d, %I:%M %p", made):gsub(" 0", " ") or "+20 for every time it went to somebody else", cols = {{"Item", w = 240}, {"Who has points", w = 388}, {"Raid", w = 130, right = true}}, rows = rows}
end
---------------------------------------------------------------- beta test: when soft reserves lock, and are my picks in?
-- You pick on uncapped.win, never here. "Copy my picks" there gives a receipt for your own addon: UNS1~week~raid~lock~copied~who~item.item~checksum
-- What you picked stays on this PC and never decides loot. The guild only hears THAT you are locked in, never for what. After the lock it gets compared with the list the loot master loaded
local RAIDS = {"Hyjal Summit", "Barrow Deeps", "Onyxia's Lair"}
local TEST = {raid = "Barrow Deeps", week = "2026-12-29", lock = 1798935900, over = 1799125140}      -- the test: all Barrow raids of Jan 2 and 3 lock on Saturday, 7:25 PM Eastern. Over on Monday night
local function eastern(t)                    -- how far Eastern time is behind, summer time included
  local d = date("!*t", t - 5 * 3600); local sun = d.day - (d.wday - 1); local summer = d.month > 3 and d.month < 11 or d.month == 3 and sun >= 8 or d.month == 11 and sun <= 0; return (summer and -4 or -5) * 3600
end
function T.nextLock(t)                       -- Tuesday, 8:55 PM Eastern, and that Tuesday, the raid week starts with it
  t = t or C.now(); local e = t + eastern(t); local days = math.floor(e / 86400); local l = (days + (2 - (days + 4) % 7) % 7) * 86400 + 75300; if l <= e then l = l + 7 * 86400 end; return l - eastern(l + 5 * 3600), date("!%Y-%m-%d", l + 3600)
end
function T.lockTime(pull) if pull >= TEST.lock and pull < TEST.over then return TEST.lock end; return (T.nextLock(pull - 7 * 86400)) end      -- when the soft reserves of a raid locked
function T.pasteMine(text)
  local body, sum = text:gsub("[\r\n`]", ""):match("(UNS1~.*)~(%d+)%s*$"); if not body or C.checksum(body) ~= tonumber(sum) then return "Part of your picks is missing. Copy them again on uncapped.win." end
  local week, raid, lock, made, who, ids = body:match("^UNS1~([%d%-]+)~([^~]*)~(%d+)~(%d+)~([^~]*)~([%d%.]*)$"); if not week then return "This is from another version." end
  if who ~= C.me() and not C.db().on[who] then return "These are the picks of " .. C.clean(who) .. ". Log in with that character to load them." end      -- your own other characters are fine, it waits for them
  local db, r = C.db(), {raid = raid, week = week, lock = tonumber(lock), at = tonumber(made), ids = {}}; for i in ids:gmatch("%d+") do r.ids[#r.ids + 1] = tonumber(i); pcall(C_Item.RequestLoadItemDataByID, tonumber(i)) end
  db.picks = db.picks or {}; local mine = db.picks[who] or {}; for k, x in pairs(mine) do if C.now() - x.lock > 21 * 86400 then mine[k] = nil end end; mine[week .. "|" .. raid] = r; db.picks[who] = mine; C.changed()
  return raid .. ": " .. (#r.ids == 0 and "nothing picked." or #r.ids .. (#r.ids == 1 and " pick" or " picks") .. " saved" .. (who ~= C.me() and " for " .. who or "") .. ", " .. T.pickNames(r.ids) .. ". The guild sees that you're locked in" .. (who ~= C.me() and " once you log in with " .. who or "") .. ", not for what.")
end
-- who is locked in for which raid and week: "2026-12-29:b". Only that, never which items
local LETTER = {["Hyjal Summit"] = "h", ["Barrow Deeps"] = "b", ["Onyxia's Lair"] = "o"}
function T.lockCard()
  local db, o = C.db(), {}; for _, r in pairs(db.picks and db.picks[C.me()] or {}) do if #r.ids > 0 and LETTER[r.raid] and C.now() < r.lock + 3 * 86400 then o[#o + 1] = r.week .. ":" .. LETTER[r.raid] end end
  table.sort(o); return #o > 0 and table.concat(o, ",") or nil
end
function T.lockedIn(x)
  local o, key = {}, x.week .. ":" .. (LETTER[x.raid] or "?"); local g = T.roster(); local function look(n, v) if v and ("," .. v .. ","):find("," .. key .. ",", 1, true) then o[#o + 1] = n end end
  look(C.me(), T.lockCard()); for n, c in pairs(C.db().mates) do if n ~= C.me() and (g[n] or not next(g)) then look(n, c.sk) end end; table.sort(o); return o
end
-- the list on the Soft reserves page, for every raid that isn't locked yet
function T.lockedPart()
  local rows = {}; for _, x in ipairs(T.lockRows()) do if x.left > 0 then local l = T.lockedIn(x); local names, tip = {}, {WHITE .. x.raid .. "|r", GRAY .. "Locked in. What they picked shows after the lock.|r"}; for i, n in ipairs(l) do local c = C.classed(n, C.classOf(n)); tip[#tip + 1] = c; if i <= 8 then names[i] = c end end
    local who = #l == 0 and GRAY .. "nobody yet|r" or table.concat(names, ", ") .. (#l > 8 and GRAY .. " +" .. #l - 8 .. "|r" or ""); local n = x.raid .. (x.tonight and ", this weekend" or x.running and ", this week" or ", next week"); local r = (#l > 0 and GOOD or GRAY) .. #l .. " locked in|r"
    rows[#rows + 1] = {name = n, sub = who, r = r, wide = 110, plain = true, tip = #l > 0 and tip or nil, cells = {WHITE .. n .. "|r", who, r}} end end
  return #rows > 0 and {t = "list", title = "Who is locked in", right = "what they picked shows after the lock", cols = {{"Raid", w = 190}, {"Who", w = 458}, {"", w = 110, right = true}}, rows = rows} or nil
end
function T.pickNames(ids, color) local o = {}; for i, id in ipairs(ids) do o[i] = color and T.look.item(id, T.name(id) or "item " .. id) or T.name(id) or "item " .. id end; return table.concat(o, ", ") end
local function sameIds(a, b) if #a ~= #b then return false end; for _, x in ipairs(a) do local hit = false; for _, y in ipairs(b) do hit = hit or x == y end; if not hit then return false end end; return true end
-- st: none, in (receipt), early (on a list from before the lock), wait (locked, no final list yet), ok, diff, out (locked without a pick)
-- whose picks: mine, else my raider's, else those of another character of mine on this PC. Nobody else hears that
local function pickOwner(key)
  local db, me = C.db(), C.me(); local all = db.picks or {}; local function has(n) return n and all[n] and all[n][key] end; local main = T.mainOf(); if has(me) then return me end; if has(main) then return main end
  for n in pairs(db.on) do if has(n) then return n end end; return T.justAlt() and main or me
end
function T.srLockOf(raid, week, lock)
  local db, t = C.db(), C.now(); local me = pickOwner(week .. "|" .. raid); local x = {raid = raid, week = week, lock = lock, left = lock - t, who = me ~= C.me() and me or nil}; local r = db.picks and db.picks[me] and db.picks[me][week .. "|" .. raid]; local l
  for _, y in pairs(db.lists or {}) do if y.id:sub(1, 1) ~= "t" and T.sameRaid(y.raid, raid) and y.pull > lock and y.pull < lock + 7 * 86400 and (not l or y.made > l.made) then l = y end end
  local on = {}; if l then for id, who in pairs(l.sr) do for _, n in ipairs(who) do if n == me then on[#on + 1] = id end end end; table.sort(on) end; x.r, x.l, x.on = r, l, on
  if l and l.made >= lock then x.ids = on; x.st = r and not sameIds(r.ids, on) and "diff" or #on > 0 and "ok" or "out"
  elseif r and (#r.ids > 0 or not l or r.at >= l.made) then x.ids = r.ids; x.at = r.at; x.st = #r.ids == 0 and (x.left > 0 and "none" or "out") or x.left > 0 and "in" or "wait"
  elseif #on > 0 then x.ids = on; x.at = l.made; x.st = x.left > 0 and "early" or "wait" else x.ids = {}; x.st = x.left > 0 and "none" or "wait" end
  return x
end
function T.lockRows()
  local o, t = {}, C.now(); if t < TEST.over then local x = T.srLockOf(TEST.raid, TEST.week, TEST.lock); x.tonight = true; o[1] = x end
  local lock, week = T.nextLock(t); for _, raid in ipairs(RAIDS) do o[#o + 1] = T.srLockOf(raid, week, lock) end
  local now2 = date("!%Y-%m-%d", lock + eastern(lock) + 3600 - 7 * 86400); if now2 > TEST.week then for i, raid in ipairs(RAIDS) do local x = T.srLockOf(raid, now2, lock - 7 * 86400); if x.r or x.l then x.running = true; table.insert(o, 1, x) end end end      -- the raid week that runs right now
  return o
end
local function clock(t) return (date("%a %I:%M %p", t):gsub(" 0", " ")) end
function T.lockText(x)
  local p = T.pickNames(x.ids, true); if x.st == "ok" then return GOOD .. "Locked and confirmed: |r" .. p, GOOD .. "you're in|r" end
  if x.st == "diff" then return WARN .. "The final list has " .. (#x.on > 0 and "|r" .. p or "nothing from you|r") .. WARN .. ", your receipt says |r" .. T.pickNames(x.r.ids, true), WARN .. "doesn't match|r" end
  if x.st == "out" then return "No reserve. You can still roll, after the reserves in your step", GRAY .. "locked|r" end
  local left = x.left > 0 and (x.left < 3 * 3600 and WARN or x.left < 86400 and GOLD or WHITE) .. T.wait(x.left) .. "|r" or GRAY .. "locked|r"
  if x.st == "wait" then return #x.ids > 0 and (x.who and x.who .. ": " or "Your picks: ") .. p .. GRAY .. ". Waiting for the loot master's final list|r" or "Waiting for the loot master's final list", left end
  if x.st == "none" then return WARN .. "No picks here yet.|r" .. GRAY .. " Pick on uncapped.win, then Copy my picks|r", left end
  return (x.who and x.who .. ": " or "Your picks: ") .. p .. GRAY .. ", " .. (x.st == "in" and "copied " or "on the list from ") .. clock(x.at) .. "|r", left
end
function T.lockPart(page)
  local rows, go = {}, function() T.ui.open(T.lockPage) end; for _, x in ipairs(T.lockRows()) do if page or #rows < 3 then local a, b = T.lockText(x); local n = x.raid .. (x.tonight and ", this weekend" or x.running and ", this week" or ", next week")
    rows[#rows + 1] = {name = n, sub = a, r = b, wide = 110, plain = page, click = not page and go or nil, cells = {WHITE .. n .. "|r", a, b}} end end
  if not page then rows[#rows + 1] = {name = ACCENT .. "How it works|r", sub = "so you don't find out on raid night", click = go, cells = {ACCENT .. "how it works|r", GRAY .. "so you don't find out on raid night|r", ACCENT .. "read|r"}} end
  return {t = "list", title = "Soft reserves (beta test)", right = "locks in", cols = {{"Raid", w = 190}, {"Your picks", w = 468}, {"Locks in", w = 100, right = true}}, rows = rows}
end
-- one chat line after login, a pop-up in the last hour, and a warning when the final list has something else than your receipt. All go off with Raid alerts
local told = {}
function T.lockTell()
  local db = C.db(); if not (db and C.me() and db.on[C.me()] and C.member() == true) or db.map.noalert or T.justAlt() then return end
  for _, x in ipairs(T.lockRows()) do local k = x.week .. x.raid
    if x.st == "diff" and not told[k .. x.l.made] then told[k .. x.l.made] = true; C.say(WARN .. "Your soft reserves for " .. x.raid .. " don't match the final list.|r Final list: " .. (#x.on > 0 and T.pickNames(x.on) or "nothing from you") .. ". Your receipt: " .. T.pickNames(x.r.ids) .. ". Did you change them later on the website? If not, tell the loot master now."); T.addToast({key = "sr" .. k, title = WARN .. "Check your soft reserves|r", text = GRAY .. "The final list for " .. x.raid .. "\ndoesn't match your receipt.|r", lines = 2, time = 20, click = T.toggle})
    elseif x.st == "ok" and not told[k .. x.l.made] then told[k .. x.l.made] = true; C.say(GOOD .. "Your soft reserves for " .. x.raid .. " are locked and confirmed:|r " .. T.pickNames(x.ids) .. ".") end end
  local x = T.lockRows()[1]; for _, y in ipairs(T.lockRows()) do if y.left > 0 then x = y; break end end; if not x or x.left <= 0 or x.left > 36 * 3600 then return end
  local open2 = {}; for _, y in ipairs(T.lockRows()) do if y.lock == x.lock and y.st == "none" then open2[#open2 + 1] = y.raid end end; if #open2 == 0 then return end; local what = table.concat(open2, ", ")
  if not told[x.week] then told[x.week] = true; C.say("Soft reserves (beta test) for " .. what .. " lock in " .. T.wait(x.left) .. ". Your picks aren't in here yet. How it works: |cffffff00/uncapped|r, Overview, Soft reserves. Without one you can still roll, after the reserves.") end
  if x.left <= 3600 and not told[x.week .. "h"] then told[x.week .. "h"] = true; T.addToast({key = "srlock", title = GOLD .. "Soft reserves lock in " .. T.wait(x.left) .. "|r", text = GRAY .. what .. "\nPick on uncapped.win (beta test)|r", lines = 2, time = 15, click = T.toggle}) end
end
local before = T.noteReserve; function T.noteReserve(...) pcall(T.lockTell); return before(...) end
local function again() pcall(T.lockTell); C_Timer.After(300, again) end; C_Timer.After(40, again)
---------------------------------------------------------------- which chat tab our lines go to. Not set, or the tab is gone = the first one, like before
local function tabs() local o = {}; for i = 1, NUM_CHAT_WINDOWS or 10 do local ok, name, _, _, _, _, _, shown, _, docked = pcall(GetChatWindowInfo, i); if ok and i ~= 2 and type(name) == "string" and name ~= "" and (i == 1 or shown or docked) and _G["ChatFrame" .. i] then o[#o + 1] = {n = name, f = _G["ChatFrame" .. i], i = i} end end; return o end
function T.chatTab() local db = C.db(); local want = db and db.map and db.map.chat; if not want then return end; for _, x in ipairs(tabs()) do if x.n == want and x.i ~= 1 then return x.f end end end
function T.chatName() local f = T.chatTab(); return f and C.db().map.chat or "the first tab" end
function T.chatNext() local l, now2, map = tabs(), 1, C.db().map; for i, x in ipairs(l) do if x.n == map.chat then now2 = i end end; local x = l[now2 % math.max(1, #l) + 1]; map.chat = x and x.i ~= 1 and x.n or nil; C.say("our lines show up here now.") end
---------------------------------------------------------------- the pop-up when another guild raid kills a boss. Chat keeps the line and the drops, whatever you pick here
function T.killMuted() local m = C.db().map; if m.nokillpop then return "off" end; if m.killmute and m.killmute > C.now() then return "muted until " .. date("%I:%M %p", m.killmute):gsub("^0", "") end end
function T.killQuiet() local ok, inside, kind = pcall(IsInInstance); return IsInRaid() or ok and inside == true and (kind == "party" or kind == "raid" or kind == "pvp" or kind == "arena") or T.killMuted() ~= nil end      -- never while you raid or run a dungeon yourself
function T.killMute(hours)
  local m = C.db().map; if hours then m.killmute = C.now() + hours * 3600 else m.nokillpop = true end; if T.toaster then T.toaster:Hide() end; T.dropKillPops()
  C.say("no more kill pop-ups" .. (hours and " for " .. hours .. " hours" or "") .. ". Chat still tells you. Settings, Kill pop-up turns it back on.")
end
function T.killSwitch() local m = C.db().map; if T.killMuted() then m.nokillpop, m.killmute = nil, nil else m.nokillpop = true end end
---------------------------------------------------------------- attunement: who can open what. Looks for these three things by name and nothing else, and tells nobody until you say yes (db.att = true, nil = not asked yet, false = no)
-- own = everybody needs their own. Card key "ke": one number for each, 1 = with you, 2 = in the bank, 0 = neither
T.DOORS = {{id = 16309, k = "onyxia", n = "Onyxia", raid = "Onyxia's Lair", thing = "Drakefire Amulet", own = true}, {id = 12344, k = "ubrs", n = "UBRS", thing = "Seal of Ascension"}, {id = 277136, k = "barrow", n = "Barrow prison", raid = "Barrow Deeps", thing = "Brooch of the Wardens"}}
local lastAtt = {}
local function amount(id, bank) local get = C_Item and C_Item.GetItemCount or GetItemCount; local ok, n = pcall(get, id, bank); if ok and not isSecret(n) and type(n) == "number" then return n end end
local function onRing(id)      -- a key can sit on the key ring, which may not count as a bag
  local box = C_Container; if not box or not box.GetContainerNumSlots then return false end; local ok, n = pcall(box.GetContainerNumSlots, -2); if not ok or isSecret(n) or type(n) ~= "number" then return false end
  for i = 1, n do local fine, x = pcall(box.GetContainerItemID, -2, i); if fine and not isSecret(x) and x == id then return true end end; return false
end
function T.myDoor(i)
  local x = T.DOORS[i]; local here = amount(x.id, false); if not here then return lastAtt[i] end      -- the game hides it in some fights: what it was before
  local w = here > 0 and 1 or onRing(x.id) and 1 or nil; if not w then local h = T.have(x.id); w = (h == "worn" or h == "bags") and 1 or h == "bank" and 2 or 0 end; lastAtt[i] = w; return w
end
function T.attCard() if not C.db().att then return end; local o = ""; for i = 1, #T.DOORS do local w = T.myDoor(i); if not w then return end; o = o .. w end; return o end
-- 1, 2, 0, or nil and why it isn't known
function T.door(n, i)
  if n == C.me() then return T.myDoor(i) end; local c = C.db().mates[n]; if not c then return nil, "no addon seen, just ask" end
  local w = tonumber((c.ke or ""):sub(i, i)); if w then return w end; return nil, T.verNum(c.tv or c.v) < T.verNum("0.75.0") and "older addon version, just ask" or "doesn't share it, just ask"
end
function T.doorText(w, x) return w == 1 and GOOD .. "has it|r" or w == 2 and GOLD .. "in the bank|r" or w == 0 and (x.own and WARN .. "not in the bags|r" or GRAY .. "no|r") or GRAY .. "not known|r" end
function T.attSet(on) C.db().att = on; if on then T.snd("yes") end; T.changed(); T.ui.draw() end
local function open() T.ui.open(T.attPage) end
local function toPerson(n) return function() T.ui.open(function() return T.personPage(n) end) end end
function T.doorOf(raid) for i, x in ipairs(T.DOORS) do if x.raid and (raid or ""):lower():find(x.k, 1, true) then return i, x end end end
-- the whole guild
function T.attPage()
  local db, me, tiles, rows, g = C.db(), C.me(), {}, {}, T.roster()
  for i, x in ipairs(T.DOORS) do local w = T.myDoor(i); tiles[i] = {w == 1 and GOOD .. "with you|r" or w == 2 and GOLD .. "in your bank|r" or w == 0 and (x.own and WARN .. "not in your bags|r" or GRAY .. "no|r") or GRAY .. "?|r", x.n} end
  local function add(n, c, on) local cells, s, any = {"", C.classed(n, c)}, {on and 0 or 1, n}, false; for i, x in ipairs(T.DOORS) do local w = T.door(n, i); any = any or w ~= nil; cells[i + 2] = T.doorText(w, x); s[i + 2] = w == 1 and 0 or w == 2 and 1 or w == 0 and 2 or 3 end; if any then rows[#rows + 1] = {name = cells[2], on = on, n = n, cells = cells, s = s, click = toPerson(n), dot = on} end end
  for n, c in pairs(db.mates) do if g[n] and c.ke then add(n, g[n].c or c.c, g[n].on or false) end end; if db.att then add(me, C.classOf(me), true) end
  table.sort(rows, function(a, b) if a.on ~= b.on then return a.on end; return a.n < b.n end)
  local parts = {{t = "hero", title = "Attunement", sub = "Who can open what. Only people who said yes to sharing it", btn = {db.att and "Stop sharing mine" or "Share mine", function() T.attSet(not db.att) end, 138}}, {t = "nums", nums = tiles}}
  if db.att == nil then parts[#parts + 1] = {t = "list", title = "Show the guild what you have?", rows = {{name = "Yes, share it", sub = "only these three things, nothing else in your bags", r = ACCENT .. "share|r", plain = true, click = function() T.attSet(true) end, cells = {WHITE .. "Yes, share it|r", GRAY .. "only these three things|r", ACCENT .. "share|r"}}, {name = "No thanks", sub = "you still see your own, up there", r = ACCENT .. "no|r", plain = true, click = function() T.attSet(false) end, cells = {WHITE .. "No thanks|r", GRAY .. "you still see your own|r", ACCENT .. "no|r"}}}} end
  if #rows > 0 then local cols = {{" ", w = 24}, {"Name", w = 194}}; for i, x in ipairs(T.DOORS) do cols[i + 2] = {x.n, w = 180} end; parts[#parts + 1] = {t = "list", table = true, key = "att", title = "In the guild", right = "online first, click a column to sort", cols = cols, rows = rows} else parts[#parts + 1] = {t = "note", h = 30, note = "Nobody shares it yet. People need version 0.75.0 and have to say yes once."} end
  parts[#parts + 1] = {t = "note", h = 60, note = WHITE .. "Onyxia: |r" .. GRAY .. "everybody needs their own Drakefire Amulet, in the bags. In the bank doesn't count.|r\n" .. WHITE .. "UBRS: |r" .. GRAY .. "one Seal of Ascension per group.|r\n" .. WHITE .. "Barrow prison: |r" .. GRAY .. "one Brooch of the Wardens per raid.|r"}; return parts
end
-- for the page of a raid: names = who is coming, c = their class if known. Everybody needs their own: who can't go in. One is enough: who has it
function T.attPart(raid, who)
  local i, x = T.doorOf(raid); if not i or #who == 0 then return end; local yes, rest, have, bank, no, dunno, coming = {}, {}, 0, 0, 0, 0, {}
  for _, p in ipairs(who) do coming[p.n] = true; local w, why = T.door(p.n, i); local r = {name = C.classed(p.n, p.c or C.classOf(p.n)), n = p.n, click = toPerson(p.n), r = T.doorText(w, x)}
    if w == 1 then have = have + 1; yes[#yes + 1] = r else if w == 2 then bank = bank + 1; r.o, r.sub = 1, "has it, but it must be in the bags" elseif w == 0 then no = no + 1; r.o, r.sub = 2, x.own and "not attuned, or the game doesn't show the bank" or "" else dunno = dunno + 1; r.o, r.sub = 3, why end; rest[#rest + 1] = r end end
  local rows = {}; table.sort(rest, function(a, b) if a.o ~= b.o then return a.o < b.o end; return a.n < b.n end); table.sort(yes, function(a, b) return a.n < b.n end)
  if x.own then
    for k, r in ipairs(rest) do if k <= 5 then rows[k] = r end end; if #rest == 0 then rows[1] = {name = GOOD .. "Everybody has the amulet|r", plain = true, cells = {GOOD .. "everybody has the amulet|r"}} end
    rows[#rows + 1] = {name = ACCENT .. "See everybody|r", r = GRAY .. have .. " can go in" .. (#rest > 5 and ", " .. #rest - 5 .. " more here" or "") .. "|r", click = function() T.ui.open(function() local all = {}; for _, r in ipairs(rest) do all[#all + 1] = r end; for _, r in ipairs(yes) do all[#all + 1] = r end; return {{t = "hero", title = x.raid, sub = x.thing .. ", everybody needs their own", btn = {"Whole guild", open, 120}}, {t = "nums", nums = {{GOOD .. have .. "|r", "Can go in"}, {GOLD .. bank .. "|r", "In the bank"}, {WARN .. no .. "|r", "Not in the bags"}, {GRAY .. dunno .. "|r", "Not known"}}}, {t = "list", rows = all}} end) end}
  else
    for k, r in ipairs(yes) do if k <= 3 then r.sub = "in this raid"; rows[k] = r end end
    if #yes == 0 then local other = {}; for n, c in pairs(C.db().mates) do if not coming[n] and T.roster()[n] and T.door(n, i) == 1 then other[#other + 1] = {name = C.classed(n, C.classOf(n) or c.c), n = n, sub = "has it, but isn't in this raid", r = GOLD .. "could help|r", click = toPerson(n)} end end; table.sort(other, function(a, b) return a.n < b.n end)
      rows[1] = {name = dunno > 0 and "Nobody we know of" or WARN .. "Nobody has it|r", sub = dunno > 0 and dunno .. (dunno == 1 and " person" or " people") .. " not known, just ask" or "the prison stays closed", plain = true, r = ""}; for k, r in ipairs(other) do if k <= 3 then rows[#rows + 1] = r end end end
    rows[#rows + 1] = {name = ACCENT .. "See the whole guild|r", click = open}
  end
  for _, r in ipairs(rows) do r.cells = r.cells or {r.name, r.sub and GRAY .. r.sub .. "|r" or "", r.r or ""} end
  return {t = "list", title = x.own and "At the door" or "Who has the Brooch", right = x.own and x.thing .. ", everybody needs their own" or "one per raid is enough", cols = {{"", w = 220}, {"", w = 388}, {"", w = 150, right = true}}, rows = rows}
end
-- only for a raid you signed up for in the next 7 days, and only when your own is missing
function T.attNeed()
  for _, r in ipairs(T.nextRaids()) do local i, x = T.doorOf(r.raid ~= "" and r.raid or r.title); local me = i and T.mySpot(r); if me and x.own and r.pull - C.now() < 7 * 86400 then local w = T.myDoor(i); if w == 2 then return "Onyxia amulet", GOLD .. "in your bank, take it with you|r", open elseif w == 0 then return "Onyxia amulet", WARN .. "not in your bags|r", open end end
    if me and C.db().att == nil then return "Attunement", GOLD .. "share yours?|r", open end end
end
local ASK = {attunement = true, attuned = true, attunements = true, keys = true, key = true, ubrs = true, ony = true, brooch = true, amulet = true, ["drakefire amulet"] = true, ["seal of ascension"] = true, ["brooch of the wardens"] = true}
function T.attAsk(low) return ASK[low] end
