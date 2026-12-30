-- Who gets a drop, by the loot rules all officers agreed on (Dec 29, 2026). One place for the whole order, everything else in the addon asks here:
-- SR + BiS > BiS > SR + Strong > Strong > SR + off-spec > off-spec > SR + Side grade > Side grade > Trial > disenchant
-- Only the highest spot that is there. In BiS, Strong and Side grade the people with the fewest open wins tonight go first, all the same = everybody again.
-- Main and off-specs come from the roster on uncapped.win, Trial is the guild rank. Whoever has the item is out.
-- Soft reserves in real raids are not open. Until they are, their list is a TEST: only officers' copies get it, it changes nobody's place, and T.srTonight shows what it would have done.
local _, T = ...
local C = T.core
local isSecret = C.isSecret
T.SPOTS = {"SR + BiS", "BiS", "SR + Strong", "Strong", "SR + off-spec", "Off-spec", "SR + Side grade", "Side grade", "Trial"}
local MAIN, KEY = {b = 2, s = 4, g = 8}, {"b", "b", "s", "s", "o", "o", "g", "g", "t"}
function T.offOf(n) local b = T.bis(); return b and b.off and b.off[n] or nil end
function T.isTrial(n) local x = T.roster()[n]; return x and x.title and x.title:lower():find("trial", 1, true) ~= nil or false end
local function group() local o = {C.me()}; for _, u in ipairs(T.others()) do local n = C.short(UnitName(u)); if n and not isSecret(n) then o[#o + 1] = n end end; return o end
local function live() for _, g in ipairs(T.guildRuns()) do if g.live then return g end end end
-- people = who is asked (else my group), g = the raid whose wins count, sr = {item = {names}} or nil, opens = {name = open wins} instead of counting, drop = a drop from the past: whoever holds that very one didn't have it yet
function T.lineup(id, o)
  o = o or {}; local x, spots = T.entry(id), {}; if not x then return spots end; local opens = o.opens
  if not opens then opens = {}; local g = o.g or live(); if g then for n, p in pairs((select(2, T.wins(g)))) do opens[n] = p.open end end end
  local at, res = {}, {}; for _, n in ipairs(o.sr and o.sr[id] or {}) do res[n] = true end
  for _, n in ipairs(o.people or group()) do
    local _, full = T.specOf(n); local t, spec = full and x.s[full], full; t = t ~= "p" and t or nil; local off = T.offOf(n); local k
    if T.isTrial(n) then k = t and 9 or nil
    elseif t == "b" or t == "s" then k = MAIN[t] - (res[n] and 1 or 0)
    elseif off and (x.s[off] == "b" or x.s[off] == "s") then k, spec = res[n] and 5 or 6, off
    elseif t == "g" then k = res[n] and 7 or 8 end
    if k then local held = o.drop and o.drop.now == n
      if not held and (T.wears(n, id) or x.piece and T.wears(n, x.piece[spec])) then k = nil else for _, w in ipairs(T.wonBy(n)) do if w.x.id == id and not w.x.de and w.x.l ~= (o.drop and o.drop.l) then k = nil; break end end end end
    if k then at[k] = at[k] or {}; table.insert(at[k], n) end
  end
  for k = 1, 9 do local l = at[k]; if l then table.sort(l); local go, wait, least = {}, {}, nil
    if k == 2 or k == 4 or k == 8 then for _, n in ipairs(l) do least = math.min(least or 99, opens[n] or 0) end; for _, n in ipairs(l) do table.insert((opens[n] or 0) == least and go or wait, n) end else go = l end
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
    local s1, s2 = T.lineup(x.id, {people = people, opens = opens, drop = x, sr = l.sr})[1], T.lineup(x.id, {people = people, opens = opens, drop = x})[1]
    o[#o + 1] = {x = x, with = s1, without = s2, res = r, same = (s1 and s1.name) == (s2 and s2.name) and table.concat(s1 and s1.go or {}, ",") == table.concat(s2 and s2.go or {}, ",")}
    if who and not x.de and not x.fd and x.tier then opens[who] = (opens[who] or 0) + 1 end
  end end; return o
end
---------------------------------------------------------------- how it looks in the window
local GRAY, WHITE, GOOD, WARN, GOLD = "|cff9c95b3", "|cffece8f5", "|cff9be7a8", "|cffff9a8a", "|cfff0c75e"
-- what somebody adds to their roll for a reserved item: +20 for every time somebody else got it. The website counts it
function T.plusOf(id, n) for _, l in ipairs({T.current() or false, T.testList() or false}) do if l and l.plus and l.plus[id] and l.plus[id][n] then for _, w in ipairs(l.sr[id] or {}) do if w == n then return l.plus[id][n] end end end end return 0 end
local function names(l, max, id) local o = {}; for i, n in ipairs(l) do if i <= max then local p = id and T.plusOf(id, n) or 0; o[i] = C.classed(n, C.classOf(n)) .. (p > 0 and GOLD .. " +" .. p .. "|r" or "") end end; return table.concat(o, GRAY .. ", |r") .. (#l > max and GRAY .. " +" .. #l - max .. "|r" or "") end
local function spotText(s, id) return s and (s.k <= 2 and GOLD or WHITE) .. s.name .. "|r" .. GRAY .. ": |r" .. names(s.go, 5, id) or GRAY .. "nobody|r" end
-- the item page: everybody in my group, in order
function T.itemLine(parts, id)
  local n = GetNumGroupMembers(); if isSecret(n) or not n or n < 2 or not T.entry(id) then return end
  local rows = {}; for _, s in ipairs(T.lineup(id)) do
    rows[#rows + 1] = {name = #rows + 1 .. ". " .. s.name, sub = names(s.go, 12, id), r = #s.wait > 0 and GRAY .. "then |r" .. names(s.wait, 4) or nil, wide = 260, plain = true, cells = {(#rows == 0 and GOLD or WHITE) .. #rows + 1 .. ". " .. s.name .. "|r", names(s.go, 12, id), #s.wait > 0 and GRAY .. "after them: |r" .. names(s.wait, 5) or ""}} end
  if #rows == 0 then rows[1] = {name = "Nobody here needs it", sub = "By our loot rules it gets disenchanted", plain = true, cells = {WHITE .. "Nobody here needs it|r", GRAY .. "by our loot rules it gets disenchanted|r", ""}} end
  parts[#parts + 1] = {t = "list", title = "Who's in line here", right = "only the first spot rolls. All pass = the next one", cols = {{"Spot", w = 170}, {"Who rolls", w = 330}, {"Won something tonight", w = 258}}, rows = rows}
end
-- Command center, Loot
function T.lineParts(parts, g, item)
  local rows, seen, l, all = {}, {}, T.lootRows(g), T.names(g.loot)
  for i = #l, 1, -1 do local x = l[i]; if not x.mat and not seen[x.id] and #rows < 8 then seen[x.id] = true; local s = T.lineup(x.id, {people = all, g = g}); if s[1] then local a, more = spotText(s[1], x.id), #s[1].wait > 0 and GRAY .. "waits: |r" .. names(s[1].wait, 4) or s[2] and GRAY .. "then |r" .. spotText(s[2], x.id) or ""; if #s[1].wait == 0 and s[1].least > 0 then a = a .. GOLD .. "  open again|r" end
    rows[#rows + 1] = {icon = T.itemIcon(x.id), name = item(x.id, x.name), sub = a .. (more ~= "" and GRAY .. ", |r" .. more or ""), link = "item:" .. x.id, cells = {item(x.id, x.name), a, more}} end end end
  if #rows > 0 then parts[#parts + 1] = {t = "note", h = 44, note = "Order: BiS, Strong, off-spec, Side grade, Trial, disenchant. BiS, Strong and Side grade all use up the 1 open win. On nobody's list = straight to disenchant. Off-specs come from the roster on uncapped.win: not set there = not in line."}
    parts[#parts + 1] = {t = "list", title = "Round robin: who rolls if it drops again", right = "fewest open wins go first. All the same = open again", cols = {{"Item", w = 210}, {"Who rolls", w = 300}, {"", w = 248}}, rows = rows} end
  local t = T.testList(g.raid); if not t then return end; local o, diff, hit = {}, 0, 0; local picks = 0; for _, w in pairs(t.sr) do picks = picks + #w end
  for _, y in ipairs(T.srTonight(g, t)) do if y.res then hit = hit + 1; if not y.same then diff = diff + 1 end; local x = y.x; local a, b = spotText(y.with), y.same and GRAY .. "same without it|r" or GRAY .. "without: |r" .. spotText(y.without); local who = x.de and GRAY .. "disenchanted|r" or x.now and C.classed(x.now, C.classOf(x.now)) or GRAY .. "not known|r"
    o[#o + 1] = {icon = T.itemIcon(x.id), name = item(x.id, x.name), sub = a .. GRAY .. ", |r" .. b, r = who, link = "item:" .. x.id, cells = {item(x.id, x.name), a, b, who}} end end
  if #o == 0 then o[1] = {name = "Nothing reserved has dropped yet", sub = picks .. " test reserves", plain = true, cells = {GRAY .. "nothing reserved has dropped yet|r", GRAY .. picks .. " test reserves|r", "", ""}} end
  parts[#parts + 1] = {t = "list", title = "Soft reserve test, only officers see it", right = hit > 0 and hit .. (hit == 1 and " reserved drop, " or " reserved drops, ") .. diff .. " would go another way" or "it changes nobody's place", cols = {{"Item", w = 200}, {"With soft reserves", w = 240}, {"", w = 218}, {"Who has it", w = 100, right = true}}, rows = o}
end
