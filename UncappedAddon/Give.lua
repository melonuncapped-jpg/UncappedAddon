-- Practice runs: what no reserve decides. The loot master's copy shows the drop with everybody's name: give it to somebody, or let everybody roll.
-- Nothing happens on one click: pick a name first, then press Give. Told to the group so every copy writes down the same: O;=M;item;who;item name
local _, T = ...
local C = T.core
local GRAY, WHITE, GOOD, WARN, GOLD = "|cff9c95b3", "|cffece8f5", "|cff9be7a8", "|cffff9a8a", "|cfff0c75e"
local list, pick, away = {}, nil, false
local f
function T.choiceOf(id) for i, y in ipairs(list) do if y.id == id then return y, i end end end
function T.dropChoice(id) local _, i = T.choiceOf(id); if i then table.remove(list, i); pick = nil; T.choose() end end
function T.addChoice(y, why) y.why = why; list[#list + 1] = y; away = false; T.choose(); C.refresh() end
function T.choiceBack() if away then away = false; T.choose() end end      -- the loot was opened again
local function write(id, name, who, by) local r = C.rec(); if not r then return end; r.open = r.open or {}; r.open[#r.open + 1] = {t = C.now(), i = id, n = name, by = by, res = {}, w = who, ml = true}; C.say(name .. ": " .. (by == C.me() and "you give it to " or "the loot master gives it to ") .. GOOD .. who .. "|r."); C.refresh() end
function T.gaveHeard(who, rest)
  local id, to, name = rest:match("^=M;(%d+);([^;]+);(.*)$"); if not id or who == C.me() or not T.on() or not C.isOfficer(who) or not T.member(who) or not T.member(to) then return end
  write(tonumber(id), (name:gsub("|", "")), T.member(to), who)
end
function T.giveTo(y, who)
  local _, i = T.choiceOf(y.id); for k, x in ipairs(list) do if x == y then i = k end end; if not i or list[i] ~= y then return end; if T.lootMaster() == false or not T.on() then C.say(WARN .. "You can't hand out loot right now" .. (T.on() and "" or ": " .. T.whyNot()) .. ".|r"); return end
  table.remove(list, i); pick = nil; write(y.id, y.name, who, C.me()); T.step("given by the loot master: " .. y.name .. " to " .. who)
  local tries = 0; local function tell() tries = tries + 1; if T.on() and C.send(T.runChannel() or "PARTY", ("O;=M;%d;%s;%s"):format(y.id, who, y.name:gsub("[;|]", ""):sub(1, 60))) ~= "ok" and tries < 40 then C_Timer.After(3, tell) end end; tell()
  if C.db().map.nogive then C.say("Hand it over yourself, giving by itself is off.") else T.award({id = y.id, name = y.name, won = who, from = y.from}) end; T.choose()
end
local function people() local o = {C.me()}; for _, u in ipairs(T.others()) do local n = C.short(UnitName(u)); if n then o[#o + 1] = n end end; table.sort(o); return o end
local PURPLE, DARK, LIGHT, WHITE3 = {0.557, 0.243, 0.898}, {0.2, 0.18, 0.28}, {0.85, 0.82, 0.93}, {1, 1, 1}
function T.choose(id)
  if id then local y, i = T.choiceOf(id); if y then table.remove(list, i); table.insert(list, 1, y); pick, away = nil, false end end
  local y, K = list[1], T.look; if not y or away then if f then f:Hide() end; return end
  if not f then
    f = CreateFrame("Frame", "UncappedAddonGive", UIParent); T.giveWin = f; f:SetSize(380, 200); f:SetPoint("CENTER", 380, 40); f:SetFrameStrata("HIGH"); f:SetMovable(true); f:SetClampedToScreen(true); f:EnableMouse(true); f:RegisterForDrag("LeftButton"); f:SetScript("OnDragStart", f.StartMoving); f:SetScript("OnDragStop", f.StopMovingOrSizing)
    f.card = K.card(f); f.title, f.count = K.text(f, "Bold", 16), K.text(f, "Regular", 12, "RIGHT"); K.put(f.title, f, 18, 14, 220, 20); K.put(f.count, f, 240, 17, 92, 15)
    f.x = CreateFrame("Button", nil, f); f.x:SetSize(22, 22); f.x:SetPoint("TOPLEFT", 344, -12); f.x.t = K.text(f.x, "Regular", 17, "CENTER"); f.x.t:SetPoint("CENTER"); f.x.t:SetText(GRAY .. "×|r"); f.x:SetScript("OnClick", function() away = true; f:Hide(); C.say("Not decided yet: " .. #list .. (#list == 1 and " drop" or " drops") .. ". You find " .. (#list == 1 and "it" or "them") .. " under /uncapped, Testing.") end)
    f.icon = f:CreateTexture(nil, "ARTWORK"); f.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92); K.put(f.icon, f, 18, 46, 36, 36); f.name, f.why = K.text(f, "SemiBold", 14), K.text(f, "Regular", 12); K.put(f.name, f, 64, 47, 296, 18); K.put(f.why, f, 64, 66, 296, 16)
    f.hot = CreateFrame("Frame", nil, f); K.put(f.hot, f, 18, 46, 342, 36); f.hot:EnableMouse(true); f.hot:SetScript("OnEnter", function(self) if list[1] then GameTooltip:SetOwner(self, "ANCHOR_CURSOR"); GameTooltip:SetHyperlink("item:" .. list[1].id); GameTooltip:Show() end end); f.hot:SetScript("OnLeave", function() GameTooltip:Hide() end)
    f.names = {}; f.give = K.button(f, 12.5, function() if pick and list[1] then T.giveTo(list[1], pick) end end); f.give.fn = function() if pick and list[1] then T.giveTo(list[1], pick) end end
    f.all = K.button(f, 12.5, function() end); f.all.fn = function() local x = table.remove(list, 1); pick = nil; if x then T.rollForAll(x) end; T.choose() end; f.all:SetScript("OnClick", f.all.fn); f.give:SetScript("OnClick", f.give.fn)
  end
  f.title:SetText("Who gets this?"); f.count:SetText(#list > 1 and GRAY .. "1 of " .. #list .. "|r" or ""); local ok, icon = pcall(function() return C_Item.GetItemIconByID(y.id) end); f.icon:SetTexture(ok and icon or 134400); f.name:SetText(K.item(y.id, y.name)); f.why:SetText(GRAY .. (y.why or "") .. " You decide.|r")
  local who = people(); local still = false; for _, n in ipairs(who) do still = still or n == pick end; if not still then pick = nil end
  for i = 1, math.max(#who, #f.names) do local b, n = f.names[i], who[i]
    if n and not b then b = K.button(f, 12.5, function() end); f.names[i] = b; b.fn = function() pick = b.who; T.choose() end; b:SetScript("OnClick", b.fn) end
    if b then b:SetShown(n ~= nil); b.who = n; if n then b.label(n == pick and n or C.classed(n, C.classOf(n)), 166, n == pick and PURPLE or DARK, n == pick and WHITE3 or LIGHT); b:ClearAllPoints(); b:SetPoint("TOPLEFT", 18 + ((i - 1) % 2) * 176, -(94 + math.floor((i - 1) / 2) * 32)) end end
  end
  local h = 94 + math.ceil(#who / 2) * 32 + 8
  f.give.label(pick and "Give to " .. pick:match("^%S+") or "Pick a name", 166, pick and PURPLE or DARK, pick and WHITE3 or {0.55, 0.52, 0.65}); f.all.label("Let everybody roll", 166, DARK, LIGHT)
  f.give:ClearAllPoints(); f.give:SetPoint("TOPLEFT", 18, -h); f.all:ClearAllPoints(); f.all:SetPoint("TOPLEFT", 194, -h); f:SetHeight(h + 44); f.card(380, h + 44); f:Show()
end
