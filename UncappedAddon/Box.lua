-- The Undermine Satchel, the box you get for the weekly dungeon quest: what was in yours, and who got what.
-- The addon is the judge: it writes down what comes out while the box is being opened. Nobody can type anything in, and nothing from before this version is known.
-- One treasure per box: Gold Nugget, Huge Quartz Gem, Silver Necklace or Gold Ring, plus some materials. On the card: bc = how often each of the four, bh = the last five (day:treasure), bw = this week's box
local _, T = ...
local C = T.core
local SATCHEL = 271994
local TREASURE = {{"Gold Nugget", 10}, {"Huge Quartz Gem", 20}, {"Silver Necklace", 40}, {"Gold Ring", 100}}
TREASURE[0] = {"No treasure", 0}              -- about one box in five has only materials
T.TREASURE = TREASURE
local function off() local h = C.db().hide; return h and h.box or false end      -- turned off: nothing is written down, nothing is shared
local AT = {}; for i, x in ipairs(TREASURE) do AT[x[1]:lower()] = i end
local function mine() local db = C.db(); db.box = db.box or {}; local me = C.me() or "?"; db.box[me] = db.box[me] or {}; return db.box[me] end
function T.boxes() return mine() end          -- newest first: {t = when, k = which treasure, u = the reset after it, i = {{id, how many, name}}}
local function week() return T.reset() or 0 end
local function sameWeek(a, b) return a and b and math.abs(a - b) < 7200 end
function T.boxCount(l) local n = {0, 0, 0, 0}; for _, x in ipairs(l or mine()) do if n[x.k] then n[x.k] = n[x.k] + 1 end end; return n end
function T.boxCard(key)
  local l = mine(); if #l == 0 or off() then return end
  if key == "bc" then return table.concat(T.boxCount(l), ".") end
  if key == "bh" then local o = {}; for i = 1, math.min(5, #l) do o[i] = math.floor(l[i].t / 86400) .. ":" .. l[i].k end; return table.concat(o, ".") end
  local x, u = l[1], week(); if not sameWeek(x.u, u) then return end; local o = {x.k}; for i, y in ipairs(x.i) do if i <= 6 and not AT[(y[3] or ""):lower()] then o[#o + 1] = y[1] .. ":" .. y[2] end end; return table.concat(o, ".")
end
-- everybody whose boxes this copy knows: {n, count = {4 numbers}, last = {{day, treasure}}, week = treasure of this week, mats = {{id, n}}}
function T.boxBoard()
  local o = {}
  local function add(n, c, valid)
    local a, b, d, e = (c.bc or ""):match("^(%d+)%.(%d+)%.(%d+)%.(%d+)$"); if not a then return end
    local x = {n = n, count = {tonumber(a), tonumber(b), tonumber(d), tonumber(e)}, last = {}, mats = {}}; x.all, x.gold = 0, 0; for i, k in ipairs(x.count) do x.all = x.all + k; x.gold = x.gold + k * TREASURE[i][2] end
    for day, k in (c.bh or ""):gmatch("(%d+):([0-4])") do x.last[#x.last + 1] = {tonumber(day), tonumber(k)} end
    if valid and c.bw then x.week = tonumber(c.bw:match("^([0-4])")); for id, k in c.bw:gmatch("%.(%d+):(%d+)") do x.mats[#x.mats + 1] = {tonumber(id), tonumber(k)} end end
    if x.all > 0 or #x.last > 0 then o[#o + 1] = x end
  end
  add(C.me(), {bc = T.boxCard("bc"), bh = T.boxCard("bh"), bw = T.boxCard("bw")}, true)
  for n, c in pairs(off() and {} or C.db().mates) do if n ~= C.me() then add(n, c, c.wu and tonumber(c.wu) and tonumber(c.wu) > C.now()) end end
  table.sort(o, function(p, q) if p.gold ~= q.gold then return p.gold > q.gold end; return p.n < q.n end); return o
end
-- the pop-out: who got what this week
function T.boxTip(k)
  local by, any = {[0] = {}, {}, {}, {}, {}}, false; for _, x in ipairs(T.boxBoard()) do if x.week then any = true; table.insert(by[x.week], C.classed(x.n, C.classOf(x.n))) end end
  local o = {C.ACCENT .. "This week in the guild|r"}; if not any then o[2] = C.GRAY .. "Nobody opened one yet.|r"; return o end
  for i = 4, 0, -1 do if #by[i] > 0 then o[#o + 1] = (i == k and C.GOLD or C.WHITE) .. TREASURE[i][1] .. "|r" .. C.GRAY .. ", " .. #by[i] .. "|r"; for j, n in ipairs(by[i]) do if j <= 8 then o[#o + 1] = "   " .. n end end; if #by[i] > 8 then o[#o + 1] = C.GRAY .. "   and " .. #by[i] - 8 .. " more|r" end end end; return o
end
local function have() local get = C_Item and C_Item.GetItemCount or GetItemCount; local ok, n = pcall(get, SATCHEL); return ok and not C.isSecret(n) and tonumber(n) or nil end
local before, open, buf = nil, nil, {}       -- satchels in the bags, the loot window of a box, and what the chat said in the last seconds
local function put(l, link, n) local id, name = link:match("item:(%d+).-%[(.-)%]"); id = tonumber(id); if not id then return end; for _, y in ipairs(l) do if y[1] == id then y[2] = math.max(y[2], n); return end end; l[#l + 1] = {id, n, name} end
local function treasure(l) for _, y in ipairs(l) do local k = AT[(y[3] or ""):lower()]; if k then return k end end end
-- is this loot window the satchel? true, false, or nil when the game doesn't say
local function isSatchel(from)
  local ok, hit = pcall(function() local some; for bag = 0, 4 do for slot = 1, C_Container.GetContainerNumSlots(bag) or 0 do if C_Container.GetContainerItemID(bag, slot) == SATCHEL then local g = C_Item.GetItemGUID(ItemLocation:CreateFromBagAndSlot(bag, slot)); if type(g) == "string" and not C.isSecret(g) then some = some or false; if g == from then return true end end end end end; return some end); if ok then return hit end
end
local function opened()
  if off() then open, buf = nil, {}; return end; local sure = open and open.sure and GetTime() - open.at < 180; local l = open and GetTime() - open.at < 180 and open.l or {}; if not sure and not treasure(l) then l = {}; for _, x in ipairs(buf) do if GetTime() - x.at < 8 then put(l, x.link, x.n) end end end
  open, buf = nil, {}; local k = treasure(l) or sure and #l > 0 and 0 or nil; if not k then C.save("Weekly box", "odd", #l .. " items, no treasure"); return end
  table.sort(l, function(a, b) local x, y = AT[(a[3] or ""):lower()] or 0, AT[(b[3] or ""):lower()] or 0; if x ~= y then return x > y end; return a[1] < b[1] end)
  local all = mine(); table.insert(all, 1, {t = C.now(), k = k, u = week(), i = l}); while #all > 104 do table.remove(all) end; C.save("Weekly box", "ok", TREASURE[k][1])
  local n = T.boxCount(all)[k]; if k == 0 then C.say(C.GOLD .. "Weekly box:|r only materials this time.") else C.say(C.GOLD .. "Weekly box: " .. TREASURE[k][1] .. "!|r " .. (n == 1 and "Your first one" or "That is number " .. n) .. " since the addon keeps count.") end; C.refresh(); C.changed(); C_Timer.After(130, C.changed)
end
local f = CreateFrame("Frame"); for _, e in ipairs({"LOOT_OPENED", "LOOT_READY", "CHAT_MSG_LOOT", "BAG_UPDATE_DELAYED", "PLAYER_ENTERING_WORLD"}) do if not (C_EventUtils and C_EventUtils.IsEventValid) or C_EventUtils.IsEventValid(e) then pcall(f.RegisterEvent, f, e) end end
local function on(event, text)
  if event == "BAG_UPDATE_DELAYED" then local n = have(); if not n then return end; local was = before; before = n; if was and n < was then C_Timer.After(1.5, function() local ok, err = pcall(opened); if not ok then C.save("Weekly box", "error", C.clean(err)) end end) end
  elseif event == "PLAYER_ENTERING_WORLD" then C_Timer.After(3, function() before = have() end)
  elseif event == "CHAT_MSG_LOOT" then if (before or 0) == 0 or C.isSecret(text) or type(text) ~= "string" then return end; local item, who = T.chatLoot(text); if item and who == C.me() then buf[#buf + 1] = {at = GetTime(), link = item, n = tonumber(text:match("|h|rx(%d+)")) or tonumber(text:match("x(%d+)%.?$")) or 1}; if #buf > 30 then table.remove(buf, 1) end end
  else if (have() or 0) == 0 then return end; local ok, from = pcall(function() return (GetLootSourceInfo(1)) end); if not ok or C.isSecret(from) or type(from) ~= "string" or not from:find("^Item") then return end
    local l = {}; for i = 1, GetNumLootItems() or 0 do local link = GetLootSlotLink(i); if type(link) == "string" and not C.isSecret(link) then local ok2, n = pcall(function() return (select(3, GetLootSlotInfo(i))) end); put(l, link, ok2 and not C.isSecret(n) and tonumber(n) or 1) end end; local sat = isSatchel(from); if sat ~= false and (sat or treasure(l)) then open = {at = GetTime(), l = l, sure = sat or false} end end
end
f:SetScript("OnEvent", function(_, event, ...) if not C.db() or not C.me() then return end; local ok, err = pcall(on, event, ...); if not ok then C.save("Weekly box", "error", C.clean(err)) end end)
