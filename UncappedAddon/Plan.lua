-- Uncapped Addon: what is the best use of the gold? One big item for one raider, or librams for everybody.
-- It looks at what each raider wears (from their card), what gold can buy for their spec (BiS list items that sell at the auction house, and the three Dire Maul librams), and what it costs in the guild's scans.
-- The gain is a rough number: 1 point is about 1 Strength, Agility or Intellect that the spec can use. Set bonuses, procs and hit caps are not in it. Officers and the raid leader only.
local _, T = ...
local C = T.core
local isSecret = C.isSecret

---------------------------------------------------------------- what an item gives, read from its own tooltip
local W = {
  heal = {int = 1, spi = .8, sta = .1, heal = .45, mp5 = 2.5, crit = 14, haste = 10},
  cast = {int = .4, spi = .1, sta = .1, sp = .86, crit = 14, hit = 10, haste = 10},
  phys = {str = 1, agi = 1, sta = .1, ap = .5, crit = 14, hit = 10, haste = 10, exp = 10, dps = 7},
  hunt = {agi = 1, int = .1, sta = .1, ap = .5, crit = 14, hit = 10, haste = 10, rdps = 7},
  tank = {sta = 1, str = .5, agi = .7, def = 1.5, dodge = 12, parry = 15, block = 5, bv = .3, hit = 10, exp = 10, armor = .05, ap = .2, crit = 5, dps = 3},
}
local ROLE = {["Discipline Priest"] = "heal", ["Holy Priest"] = "heal", ["Holy Paladin"] = "heal", ["Restoration Druid"] = "heal", ["Restoration Shaman"] = "heal", ["Protection Warrior"] = "tank", ["Protection Paladin"] = "tank", ["Feral Tank Druid"] = "tank",
  ["Shadow Priest"] = "cast", ["Balance Druid"] = "cast", ["Elemental Shaman"] = "cast", ["Beast Mastery Hunter"] = "hunt", ["Marksmanship Hunter"] = "hunt", ["Survival Hunter"] = "hunt"}
function T.planRole(full) if not full then return end; if ROLE[full] then return ROLE[full] end; return (full:find("Mage") or full:find("Warlock")) and "cast" or "phys" end
local function linesOf(id)
  local o = {}; local get = C_TooltipInfo and (C_TooltipInfo.GetItemByID and function() return C_TooltipInfo.GetItemByID(id) end or C_TooltipInfo.GetHyperlink and function() return C_TooltipInfo.GetHyperlink("item:" .. id) end)
  if get then local ok, d = pcall(get); if ok and type(d) == "table" then for _, l in ipairs(d.lines or {}) do for _, t in ipairs({l.leftText or "", l.rightText or ""}) do if not isSecret(t) and t ~= "" then o[#o + 1] = t end end end end end
  return o
end
local stats = {}
local function statsOf(id)
  if stats[id] then return stats[id] end; if not T.name(id) then pcall(C_Item.RequestLoadItemDataByID, id); return end; local s, any = {}, false
  local function add(k, v) v = tonumber(v); if v then s[k] = (s[k] or 0) + v; any = true end end
  for _, raw in ipairs(linesOf(id)) do local t = raw:lower():gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
    if t:find("^set:") or t:find("^%(%d+%) set") or t:find("^requires") then -- not part of the item itself
    elseif t:find("^use:") or t:find("^chance on hit") or t:find("^equip:.*chance to ") and not t:find("your chance to") then s.more = true; any = true
    else
      for n, k in pairs({strength = "str", agility = "agi", intellect = "int", spirit = "spi", stamina = "sta"}) do add(k, t:match("^%+(%d+) " .. n)) end
      add("armor", t:match("^(%d+) armor")); local dps = t:match("([%d%.]+) damage per second"); if dps then add("dps", dps) end
      local h, d = t:match("healing done by up to (%d+) and damage done by up to (%d+)"); if h then add("heal", h); add("sp", d)
      else local both = t:match("damage and healing done by .-up to (%d+)") or t:match("healing and .-damage done by .-up to (%d+)") or t:match("^%+(%d+) spell power"); if both then add("heal", both); add("sp", both)
        elseif t:find("healing done by") then add("heal", t:match("up to (%d+)")) elseif t:find("damage done by") then add("sp", t:match("up to (%d+)")) else add("heal", t:match("^%+(%d+) healing")) end end
      add("mp5", t:match("restores (%d+) mana per 5")); if not t:find("undead") and not t:find("forms only") then add("ap", t:match("^%+(%d+) attack power") or t:match("%+(%d+) attack power") or t:match("attack power by (%d+)")) end
      add("crit", t:match("critical strike.- by ([%d%.]+)%%")); add("hit", t:match("chance to hit.- by ([%d%.]+)%%")); add("haste", t:match("haste.- by ([%d%.]+)%%") or t:match("attack.- speed.- by ([%d%.]+)%%")); add("exp", t:match("expertise.- by ([%d%.]+)"))
      add("def", t:match("defense %+(%d+)") or t:match("defense.- by (%d+)")); add("dodge", t:match("dodge.- by ([%d%.]+)%%")); add("parry", t:match("parry.- by ([%d%.]+)%%")); add("block", t:match("chance to block.- by ([%d%.]+)%%")); add("bv", t:match("block value.- by (%d+)"))
    end end
  if not any then return end; stats[id] = s; return s
end
function T.power(id, full)
  local role, s = T.planRole(full), statsOf(id); if not role or not s then return end; local w, sum = W[role], 0
  local ok, _, _, _, loc = pcall(C_Item.GetItemInfoInstant, id); local far = ok and (loc == "INVTYPE_RANGED" or loc == "INVTYPE_RANGEDRIGHT" or loc == "INVTYPE_THROWN")
  for k, v in pairs(s) do if type(v) == "number" then local x = w[k] or 0; if k == "dps" then x = far and (w.rdps or 0) or not far and not full:find("Druid") and w.dps or 0 end
    if role == "phys" and (k == "str" and full:find("Rogue") or k == "agi" and (full:find("Warrior") or full:find("Paladin"))) then x = .5 end; sum = sum + v * x end end
  return sum, s.more or false
end

---------------------------------------------------------------- what gold can buy
local SLOTS = {INVTYPE_HEAD = {1}, INVTYPE_NECK = {2}, INVTYPE_SHOULDER = {3}, INVTYPE_CHEST = {5}, INVTYPE_ROBE = {5}, INVTYPE_WAIST = {6}, INVTYPE_LEGS = {7}, INVTYPE_FEET = {8}, INVTYPE_WRIST = {9}, INVTYPE_HAND = {10}, INVTYPE_FINGER = {11, 12}, INVTYPE_TRINKET = {13, 14}, INVTYPE_CLOAK = {15},
  INVTYPE_WEAPON = {16}, INVTYPE_WEAPONMAINHAND = {16}, INVTYPE_2HWEAPON = {16}, INVTYPE_WEAPONOFFHAND = {17}, INVTYPE_HOLDABLE = {17}, INVTYPE_SHIELD = {17}, INVTYPE_RANGED = {18}, INVTYPE_RANGEDRIGHT = {18}, INVTYPE_THROWN = {18}, INVTYPE_RELIC = {18}}
-- the three librams of Lorekeeper Lydros: what he wants, and what it gives the role (eternadex, conquestcapped, metabot: the same costs, Dec 28)
local LIB = {
  heal = {n = "Arcanum of Focus", what = "+8 spell damage and healing", id = 18333, gain = 8 * .45, need = {{18333, 1}, {18335, 1}, {14344, 4}, {12753, 2}}},
  cast = {n = "Arcanum of Focus", what = "+8 spell damage and healing", id = 18333, gain = 8 * .86, need = {{18333, 1}, {18335, 1}, {14344, 4}, {12753, 2}}},
  phys = {n = "Arcanum of Rapidity", what = "+1% haste", id = 18332, gain = 10, need = {{18332, 1}, {18335, 1}, {14344, 2}, {12938, 2}}},
  tank = {n = "Arcanum of Protection", what = "+1% dodge", id = 18334, gain = 12, need = {{18334, 1}, {18335, 1}, {14344, 2}, {12735, 1}}}}; LIB.hunt = LIB.phys
local EXTRA = {[12753] = "Skin of Shadow", [12938] = "Blood of Heroes", [12735] = "Frayed Abomination Stitching"}
local function buyable() local o, b = {}, T.bis(); for id, x in pairs(b and b.items or {}) do local a, c = x.place[1], x.place[2]; if a:find("BoE", 1, true) or a:find("^Crafted") or c:find("BoE", 1, true) then o[#o + 1] = id end end; table.sort(o); return o end
function T.planIds() local o, seen = buyable(), {}; for _, l in pairs(LIB) do for _, x in ipairs(l.need) do if not seen[x[1]] then seen[x[1]] = true; o[#o + 1] = x[1] end end end; return o end
-- the libram for one slot: copper, and what is missing a price (each brings those along)
local function libCost(l) local sum, bring = 0, {}; for _, x in ipairs(l.need) do local p = T.newest(x[1]); if p then sum = sum + p * x[2] elseif EXTRA[x[1]] then bring[#bring + 1] = x[2] .. " " .. EXTRA[x[1]] else return end end; return sum, #bring > 0 and table.concat(bring, ", ") or nil end
local function wornOf(n) local c = n == C.me() and C.unpackCard(C.myCard()) or C.db().mates[n]; if not c or not c.ge then return end; local o, any = {}, false; for s, id, e in c.ge:gmatch("(%d+):(%d+):?(%d*)") do o[tonumber(s)] = {id = tonumber(id), e = tonumber(e) or 0}; any = true end; return any and o or nil end
-- every option for these people: {who, name, id, cost, gain, slot, lib, more}. gone = people without a card or spec
function T.options(people)
  local o, gone, wait, b = {}, {}, 0, T.bis(); local items = buyable(); local dear = 0
  for _, n in ipairs(people) do local _, full = T.specOf(n); local role = T.planRole(full); local w = wornOf(n)
    if not role or not w or not b then gone[#gone + 1] = n else
      local l = LIB[role]; local cost, bring = libCost(l); if cost and cost > 0 then for _, s in ipairs({1, 7}) do if w[s] and w[s].e == 0 then o[#o + 1] = {who = n, name = l.n, id = l.id, what = l.what .. (s == 1 and ", head" or ", legs"), cost = cost, gain = l.gain, slot = s, lib = true, bring = bring} end end end
      for _, id in ipairs(items) do local t = b.items[id].s[full]; if t == "b" or t == "s" or t == "g" then local price = T.newest(id); if price then local ok, _, _, _, loc = pcall(C_Item.GetItemInfoInstant, id); local at = ok and SLOTS[loc]; local new, more = T.power(id, full)
        if not new then wait = wait + 1 elseif at then local has, low, slot, unknown = false, nil, nil, false
          for _, s in ipairs(at) do local x = w[s]; if x and x.id == id then has = true end; local p = 0; if x then p = T.power(x.id, full); if not p then unknown = true end end; if p and (not low or p < low) then low, slot = p, s end end
          if loc == "INVTYPE_2HWEAPON" and w[17] then local p = T.power(w[17].id, full); if p then low = (low or 0) + p else unknown = true end end
          if unknown then wait = wait + 1 elseif not has and low and new - low >= 1 then o[#o + 1] = {who = n, name = T.name(id) or "item " .. id, id = id, what = T.TIER[t] .. ", " .. T.slot(id), cost = price, gain = new - low, slot = slot, more = more} end end end end end end end
  for _, x in ipairs(o) do x.rate = x.gain / math.max(1, x.cost / 10000) end      -- points for one gold
  table.sort(o, function(a, c) if a.rate ~= c.rate then return a.rate > c.rate end; if a.who ~= c.who then return a.who < c.who end; return a.slot < c.slot end); return o, gone, wait
end
-- spend a budget: the most points for the gold. fair = everybody gets one thing before anybody gets a second
function T.spend(opts, gold, fair)
  local o, left, slot, count, sum = {}, gold, {}, {}, 0
  local function round(max) for _, x in ipairs(opts) do local k = x.who .. x.slot .. (x.lib and "l" or "i"); if x.cost <= left and not slot[k] and (count[x.who] or 0) < max then slot[k] = true; count[x.who] = (count[x.who] or 0) + 1; left = left - x.cost; sum = sum + x.gain; o[#o + 1] = x end end end
  if fair then for i = 1, 16 do round(i) end else round(99) end; return o, gold - left, sum
end
-- the two ways to go: everybody a libram, or the one big item
function T.twoWays(opts)
  local a, one = {cost = 0, gain = 0, n = 0, who = {}}, nil; for _, x in ipairs(opts) do if x.lib then a.cost, a.gain, a.n = a.cost + x.cost, a.gain + x.gain, a.n + 1 elseif not one or x.gain > one.gain then one = x end end; return a, one
end
-- who is it for: the group you are in, else everyone from the last guild raid
function T.planPeople(r) local o = {}; if IsInGroup() then o[1] = C.me(); for _, u in ipairs(T.others()) do local n = C.short(UnitName(u)); if n and not isSecret(n) then o[#o + 1] = n end end; return o, "your group" end; for _, p in ipairs(r and C.people(r) or {}) do o[#o + 1] = p.n end; return o, "the last raid" end
