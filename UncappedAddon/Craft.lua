-- Uncapped Addon: what a recipe needs, and if it is cheaper to buy the finished thing.
-- The game knows the ingredients. If this copy can't read them, one guildie who can answers: O;=C?;recipe · O;=C;recipe;makes item;how many;item.count,item.count
local _, T = ...
local C = T.core
local isSecret = C.isSecret
local function call(fn, ...) if not fn then return end; local ok, a = pcall(fn, ...); if ok and not isSecret(a) then return a end end
local function num(x) return not isSecret(x) and type(x) == "number" and x > 0 and math.floor(x) or nil end
-- what vendors ask for one, in copper, at the normal price. Seen at vendors in Forever, December 2026. Your own Auctionator knows your price with reputation
local SHOP = {[159] = 5, [1179] = 25, [2320] = 10, [2321] = 100, [2324] = 25, [2325] = 1000, [2593] = 150, [2594] = 1500, [2595] = 2000, [2596] = 120, [2604] = 50, [2605] = 100, [2678] = 2, [2692] = 40, [2880] = 100, [3371] = 4, [3372] = 40, [3466] = 2000, [3713] = 160, [3857] = 500, [4289] = 50, [4291] = 500, [4340] = 350, [4341] = 500, [4342] = 2500, [4399] = 200, [4400] = 2000, [4470] = 38, [6217] = 124, [6260] = 50, [6261] = 1000, [6530] = 100, [8343] = 2000, [8925] = 500, [10290] = 2500, [10647] = 2000, [10648] = 500, [11291] = 4500, [14341] = 5000, [17196] = 50, [18256] = 6000, [18567] = 150000}
local function shop(id) local own = AUCTIONATOR_VENDOR_PRICE_CACHE; own = type(own) == "table" and own[tostring(id)]; return SHOP[id] and (type(own) == "number" and own > 0 and own or SHOP[id]) or nil end      -- only real crafting goods, a vendor's sword is not a mat

local function read(id)                       -- from the game itself
  local U = C_TradeSkillUI; local s = U and call(U.GetRecipeSchematic, id, false); if type(s) ~= "table" or type(s.reagentSlotSchematics) ~= "table" then return end; local l = {}
  local basic = Enum and Enum.CraftingReagentType and Enum.CraftingReagentType.Basic or 1
  for _, x in ipairs(s.reagentSlotSchematics) do if x.reagentType == nil or x.reagentType == basic then local i, n = x.reagents and x.reagents[1] and num(x.reagents[1].itemID), num(x.quantityRequired); if i and n then l[#l + 1] = i .. "." .. n end end end
  if #l == 0 then return end; local out = num(s.outputItemID); if not out then local link = call(U.GetRecipeItemLink, id); out = type(link) == "string" and tonumber(link:match("item:(%d+)")) or nil end
  return ("%d;%d;%s"):format(out or 0, out and num(s.quantityMin) or 1, table.concat(l, ","))
end
local function store() local db = C.db(); db.mats = db.mats or {}; return db.mats end
local function known(id) local t = store()[id]; if not t then t = read(id); if t then store()[id] = t end end; return t end
function T.learnMats(ids) for _, id in ipairs(ids) do local t = read(id); if t then store()[id] = t end end end      -- your profession window is open: the newest numbers
local asked, answered, again = {}, {}, {}
function T.askMats(id)
  if not C.active() or GetTime() - (asked[id] or -999) < 300 then return end; asked[id] = GetTime()
  if C.send("GUILD", "O;=C?;" .. id) ~= "ok" then asked[id] = GetTime() - 290 end; C_Timer.After(7, function() C.refresh() end)
end
function T.askingMats(id) return GetTime() - (asked[id] or -999) < 7 end
function T.matsHeard(who, rest)
  local id = tonumber(rest:match("^=C%?;(%d+)$"))
  if id then if InCombatLockdown() or GetTime() - (answered[id] or -999) < 30 or not known(id) then return end
    C_Timer.After(0.3 + math.random() * 4, function() if GetTime() - (answered[id] or -999) < 30 then return end; answered[id] = GetTime(); C.send("GUILD", "O;=C;" .. id .. ";" .. known(id)) end); return end
  local i, text = rest:match("^=C;(%d+);(%d+;%d+;[%d%.,]+)$"); i = tonumber(i); if not i then return end; answered[i] = GetTime(); if asked[i] and not store()[i] then store()[i] = text; C.refresh() end
end
-- {out = item it makes, made = how many, list = {{id, n, p = price of one, d = days old, shop = true}}, cost = mats for ONE finished, missing = mats without a price, price, day = the finished one}
function T.craft(id)
  local t = known(id); if not t then T.askMats(id); return nil end
  local out, made, list = t:match("^(%d+);(%d+);(.+)$"); out, made = tonumber(out), math.max(1, tonumber(made) or 1); if out == 0 then made = 1 end;      -- an enchant makes one, the game puts its bonus in that field (+16 = "16")
  if not out then return nil end
  local o, sum, want, raw = {out = out > 0 and out or nil, made = made, list = {}, missing = 0, old = 0}, 0, {}, 0
  for i, n in list:gmatch("(%d+)%.(%d+)") do i, n = tonumber(i), tonumber(n); local s = shop(i); local p, d = T.newest(i); local x = {id = i, n = n}
    if s and (not p or s <= p) then x.p, x.shop = s, true elseif p then x.p, x.d = p, d; raw = raw + p * n; o.old = math.max(o.old, d or 0) end
    if not s then want[#want + 1] = i end; if x.p then sum = sum + x.p * n else o.missing = o.missing + 1 end; o.list[#o.list + 1] = x end
  if #o.list == 0 then return nil end; o.cost, o.raw = sum / made, raw * 0.95 / made
  if o.out then want[#want + 1] = o.out; o.price, o.day = T.newest(o.out); if o.price then o.old = math.max(o.old, o.day or 0) end end
  T.askPrices(want); if GetTime() - (again[id] or -999) > 60 then again[id] = GetTime(); C_Timer.After(9, function() C.refresh() end); C_Timer.After(45, function() C.refresh() end) end      -- the guild is asked at most every 8 seconds, and a price that didn't come is asked for again
  if o.price and o.missing == 0 then local gap = o.price - o.cost; o.gap = math.abs(gap); o.say = math.abs(gap) < o.price * 0.05 and "same" or gap < 0 and "buy" or "make"; o.win = o.price * 0.95 - o.cost end
  return o
end
