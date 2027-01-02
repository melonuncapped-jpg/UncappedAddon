-- The roll window in real raids, in testing. The loot master (an officer) turns it on for the night and opens a body. One item after the other:
-- the highest place in line gets Roll and Pass, everybody else sees who is asked. All pass = the next place. Our whole loot order is in Line.lua.
-- It stops at the name: nothing is handed over by the addon, the loot master gives the item by hand.
-- Rolls are the game's own /roll 1 to 100, so nobody can make one up and somebody without the window can type it. The loot master's copy decides who is asked and tells the others:
-- O;=S;n;key;item;name = a new item, O;=S;t;key;turn;seconds;place;names = who may roll now, O;=S;u;key;turn;more names, O;=S;w;key;who;text = the end, O;=S;x = stop
-- from everybody: O;=S;a;key = my window is open, O;=S;p;key;turn = pass
local _, T = ...
local C = T.core
local isSecret = C.isSecret
local GRAY, WHITE, GOOD, WARN, GOLD = "|cff9c95b3", "|cffece8f5", "|cff9be7a8", "|cffff9a8a", "|cfff0c75e"
local PURPLE, DARK, LIGHT, WHITE3 = {0.557, 0.243, 0.898}, {0.2, 0.18, 0.28}, {0.85, 0.82, 0.93}, {1, 1, 1}
local LEN, MORE = 25, 20
local on, queue, cur, seen, f = false, {}, nil, {}, nil
local function channel() return IsInRaid() and "RAID" or "PARTY" end
local function grouped() local n = GetNumGroupMembers(); return not isSecret(n) and n and n > 1 end
local function tell(text, tries) tries = tries or 0; if not grouped() then return end; local r = C.send(channel(), text); if r ~= "ok" and r ~= "off" then if tries < 8 then C_Timer.After(1, function() tell(text, tries + 1) end) else C.save("Roll window", "blocked", tostring(r)) end end; return r end
local function group() local o = {C.me()}; for _, u in ipairs(T.others()) do local n = C.short(UnitName(u)); if n and not isSecret(n) then o[#o + 1] = n end end; return o end
local function few(l, m) return #l == 0 and "nobody" or table.concat(l, ", ", 1, math.min(m or 25, #l)) .. (#l > (m or 25) and " +" .. #l - (m or 25) or "") end
function T.specFull(n) local _, full = T.specOf(n); return full end
-- the people here without a spec on the roster of uncapped.win: the addon can't put them in line
function T.unknown() local o = {}; for _, n in ipairs(group()) do if not T.specFull(n) then o[#o + 1] = n end end; table.sort(o); return o end
function T.trying() return on end
function T.tryNow() return cur end
---------------------------------------------------------------- the window
local paint
local function close() if f then f:Hide() end end
local function mine(v) return v.may and v.may[C.me()] end
local function pass() local v = cur; if not v or v.done or not mine(v) or v.press then return close() end; v.press = "pass"; v.pass[C.me()] = true; tell("O;=S;p;" .. v.key .. ";" .. v.turn); paint(); T.tryCheck() end
local function roll() local v = cur; if not v or v.done or not mine(v) or v.press then return end; v.press = "roll"; RandomRoll(1, 100); paint(); T.rollPressed(v) end
local function build()
  local K = T.look; f = CreateFrame("Frame", "UncappedAddonRoll", UIParent); f:SetSize(360, 176); f:SetPoint("CENTER", 0, 190); f:SetFrameStrata("HIGH"); f:SetMovable(true); f:SetClampedToScreen(true); f:EnableMouse(true); f:RegisterForDrag("LeftButton"); f:SetScript("OnDragStart", f.StartMoving); f:SetScript("OnDragStop", f.StopMovingOrSizing)
  f.card = K.card(f); f.title, f.time = K.text(f, "Bold", 15), K.text(f, "Regular", 12, "RIGHT"); K.put(f.title, f, 16, 12, 230, 19); K.put(f.time, f, 200, 15, 116, 15)
  f.x = CreateFrame("Button", nil, f); f.x:SetSize(22, 22); f.x:SetPoint("TOPLEFT", 326, -10); f.x.t = K.text(f.x, "Regular", 17, "CENTER"); f.x.t:SetPoint("CENTER"); f.x.t:SetText(GRAY .. "×|r"); f.x:SetScript("OnClick", function() if cur then cur.shut = true end; close() end)
  f.icon = f:CreateTexture(nil, "ARTWORK"); f.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92); K.put(f.icon, f, 16, 42, 36, 36); f.name, f.why = K.text(f, "SemiBold", 14), K.text(f, "Regular", 12); K.put(f.name, f, 62, 43, 282, 18); K.put(f.why, f, 62, 62, 282, 16)
  f.hot = CreateFrame("Frame", nil, f); K.put(f.hot, f, 16, 42, 328, 36); f.hot:EnableMouse(true); f.hot:SetScript("OnEnter", function(self) if cur then GameTooltip:SetOwner(self, "ANCHOR_CURSOR"); GameTooltip:SetHyperlink("item:" .. cur.id); GameTooltip:Show() end end); f.hot:SetScript("OnLeave", function() GameTooltip:Hide() end)
  f.ask, f.sub = K.text(f, "SemiBold", 13), K.text(f, "Regular", 12); K.put(f.ask, f, 16, 88, 328, 17); K.put(f.sub, f, 16, 107, 328, 16)
  f.roll, f.pass = K.button(f, 13.5), K.button(f, 13.5); f.roll:SetScript("OnClick", roll); f.pass:SetScript("OnClick", pass); f.roll:ClearAllPoints(); f.roll:SetPoint("TOPLEFT", 16, -132); f.pass:ClearAllPoints(); f.pass:SetPoint("TOPLEFT", 184, -132)
end
function paint()
  local v, K, me = cur, T.look, C.me(); if not v or not v.open or v.shut then return end; if not f then build() end; local my = mine(v)
  f.title:SetText(v.done and "Done" or my and GOLD .. "Your turn|r" or "Rolling for"); f.time:SetText((v.done or not v.till) and GRAY .. "in testing|r" or GRAY .. math.max(0, math.ceil(v.till - GetTime())) .. " s, in testing|r")
  local ok, icon = pcall(function() return C_Item.GetItemIconByID(v.id) end); f.icon:SetTexture(ok and icon or 134400); f.name:SetText(K.item(v.id, T.name(v.id) or v.name))
  local full, t = T.specFull(me), T.forMe(v.id); f.why:SetText(not full and WARN .. "The addon doesn't know your spec: uncapped.win|r" or GRAY .. "You: " .. full .. ", |r" .. (t and WHITE .. (T.TIER[t] or "") .. "|r" or WHITE .. "not on your list|r"))
  local names = {}; for i, n in ipairs(v.names or {}) do names[i] = C.classed(n:match("^%S+"), C.classOf(n)) .. (v.got[n] and WHITE .. " " .. v.got[n] .. "|r" or v.pass[n] and GRAY .. " passed|r" or "") end
  if v.done then f.ask:SetText(v.end1 or ""); f.sub:SetText(v.end2 or "") else f.ask:SetText(v.place and GRAY .. "Asked now: |r" .. GOLD .. v.place .. "|r" or GRAY .. "Wait a second|r"); f.sub:SetText(table.concat(names, GRAY .. ", |r")) end
  local show = my and not v.done; f.roll:SetShown(show and true or false); f.pass:SetShown(show and true or false); if show then f.roll.label(v.got[me] and "You rolled " .. v.got[me] or v.press == "roll" and "Rolling" or "Roll", 160, v.press and DARK or PURPLE, v.press and LIGHT or WHITE3); f.pass.label(v.press == "pass" and "You passed" or "Pass", 160, DARK, LIGHT) end
  local h = show and 172 or 134; f:SetHeight(h); f.card(360, h); f:Show()
end
local function beat()                        -- once a second while an item is up
  local v = cur; if not v or v.done then return end; if GetTime() - v.at > 420 then v.done = true; close(); return end
  if not v.open and not InCombatLockdown() then v.open = true; v.ack[C.me()] = true; if v.by ~= C.me() then C_Timer.After(math.random() * 2, function() tell("O;=S;a;" .. v.key) end) end end      -- never pops up in a fight
  paint(); if v.by == C.me() then T.tryCheck() end; C_Timer.After(1, beat)
end
local function begin(key, id, name, by) if not T.name(id) then pcall(C_Item.RequestLoadItemDataByID, id) end; cur = {key = key, id = id, name = name, by = by, at = GetTime(), turn = 0, got = {}, pass = {}, ack = {}, hidden = 0, log = {}}; beat() end
local function setTurn(v, turn, sec, place, names) v.turn, v.till, v.place, v.names, v.may, v.got, v.pass, v.press = turn, GetTime() + sec, place, names, {}, {}, {}, nil; for _, n in ipairs(names) do v.may[n] = true end; if v.may[C.me()] then v.shut = nil end; paint() end
local function finish(v, a, b) if v.done then return end; v.done, v.end1, v.end2 = true, a, b; if v.open then paint() end; C_Timer.After(10, function() if cur == v then close() end end) end
---------------------------------------------------------------- the loot master's copy runs it
local function reserved(id) for _, l in ipairs({T.current() or false, T.testList() or false}) do if l and l.sr[id] and math.abs(l.pull - C.now()) < 43200 then return l.sr[id] end end; return {} end
local nextOne
local function ask(v, sec, place, names)     -- first names are enough when nobody else here has the same one
  local n1 = {}; for _, n in ipairs(group()) do local a = n:match("^%S+"); n1[a] = (n1[a] or 0) + 1 end; local t = v.turn + 1; local text = ("O;=S;t;%s;%d;%d;%s;"):format(v.key, t, sec, place)
  for i, n in ipairs(names) do local a = n:match("^%S+"); a = n1[a] == 1 and a or n; if #text + #a > 235 then tell(text); text = ("O;=S;u;%s;%d;"):format(v.key, t) end; text = text .. a .. "," end; tell(text)
  setTurn(v, t, sec, place, names); v.longer = nil; C.say(GOLD .. v.name .. "|r, " .. place .. ": " .. few(names, 12))
end
local function over(v, who, text, last)
  tell(("O;=S;w;%s;%s;%s"):format(v.key, who or "", text)); pcall(T.rollEnd, v, who, text); finish(v, who and C.classed(who, C.classOf(who)) .. WHITE .. " gets it|r" or WHITE .. text .. "|r", who and GRAY .. text .. ". The loot master hands it over|r" or "")
  C.say(GOLD .. v.name .. "|r: " .. (who and GOOD .. who .. "|r, " .. text .. ". Now give it to them by hand." or text .. "."))
  local got, none, here = 0, {}, group(); for _, n in ipairs(here) do if v.ack[n] then got = got + 1 else none[#none + 1] = n end end; table.sort(none); if #none > 0 then C.say(GRAY .. "Window open for " .. got .. " of " .. #here .. ". Not for: " .. few(none) .. ".|r") end
  local un = T.unknown(); if #un > 0 and not T.saidWho then T.saidWho = true; C.say(WARN .. "No spec on the roster, so never in line: " .. few(un) .. ".|r") end
  local db = C.db(); db.tries = db.tries or {}; table.insert(db.tries, {t = C.now(), i = v.id, n = v.name, here = #here, got = got, hidden = v.hidden, none = none, who = who, text = text, log = v.log}); while #db.tries > 60 do table.remove(db.tries, 1) end; C.refresh(); C_Timer.After(5, function() nextOne() end)
end
local function plan(v)                       -- the places in line, one after the other. Somebody who won something tonight is asked after the others in the same place
  local o = {}; for _, s in ipairs(T.lineup(v.id, {sr = {[v.id] = v.sr}})) do if #s.go > 0 then o[#o + 1] = {s.name, s.go} end; if #s.wait > 0 then o[#o + 1] = {s.name .. " with a win tonight", s.wait} end end; return o
end
local function onward(v) v.tied = nil; local s = table.remove(v.plan, 1); if s then ask(v, LEN, s[1], s[2]) else over(v, nil, #v.log == 0 and "On nobody's list here, disenchant" or "Nobody rolled, disenchant") end end
function T.tryCheck()                        -- everybody asked has rolled or passed, or the time is up
  local v = cur; if not v or v.done or v.by ~= C.me() or not v.names then return end; local open, best, top, silent = 0, nil, {}, {}
  for _, n in ipairs(v.names) do local r = v.got[n]; if r then r = r + T.plusOf(v.id, n); if not best or r > best then best, top = r, {n} elseif r == best then top[#top + 1] = n end elseif not v.pass[n] then open = open + 1; silent[#silent + 1] = n end end
  local late = GetTime() >= v.till; if open > 0 and not late then return end
  if v.fake then return over(v, nil, "Just a test. " .. (top[1] and "Highest roll: " .. few(top, 3) .. ", " .. best .. ". " or "") .. "Nobody gets anything") end
  if open > 0 and not v.longer then v.longer = true; local blind = {}; for _, n in ipairs(silent) do if not v.ack[n] then blind[#blind + 1] = n end end      -- no window over there: more time once, they can type /roll
    if #blind > 0 then v.till = GetTime() + MORE; C.say(WARN .. "No window at " .. few(blind) .. ".|r Ask them. They can type /roll, " .. MORE .. " seconds more."); return end end
  local l = {p = v.place, r = {}}; for _, n in ipairs(v.names) do l.r[#l.r + 1] = n .. " " .. (v.got[n] or v.pass[n] and "pass" or "no answer") end; v.log[#v.log + 1] = l
  if #top > 1 then C.say(GOLD .. "Tie|r at " .. best .. ": " .. few(top) .. " roll again."); v.tied = v.tied or v.place; return ask(v, LEN, "Tie, roll again", top) end
  if top[1] then local p = T.plusOf(v.id, top[1]); return over(v, top[1], (v.tied or v.place) .. (v.tied and ", after a tie" or "") .. ", rolled " .. best - p .. (p > 0 and " + " .. p or "")) end; onward(v)
end
function nextOne()
  if cur and not cur.done or #queue == 0 or not grouped() then return end; if InCombatLockdown() or T.bossFight() then C_Timer.After(3, nextOne); return end; local y = table.remove(queue, 1)
  local steps = y.fake and {{"Everybody, just a test", group()}} or plan({id = y.id, sr = y.sr}); if #steps == 0 then C.say(GOLD .. y.name .. "|r: on nobody's list here, disenchant."); C_Timer.After(0.5, nextOne); return end
  local key = tostring(math.floor(GetTime() * 10) % 1000000); local r = C.send(channel(), ("O;=S;n;%s;%d;%s"):format(key, y.id, y.name:gsub("[;|~]", ""):sub(1, 50)))
  if r ~= "ok" then y.tries = (y.tries or 0) + 1; if y.tries < 15 then table.insert(queue, 1, y); C_Timer.After(2, nextOne) else C.say(WARN .. "The roll window didn't go out (" .. tostring(r) .. "). Do " .. y.name .. " by hand.|r"); C.save("Roll window", "blocked", tostring(r)) end; return end
  begin(key, y.id, y.name, C.me()); local v = cur; v.sr, v.plan, v.fake = y.sr, steps, y.fake; C_Timer.After(1.5, function() if cur == v and not v.done then onward(v) end end)
end
function T.tryItem(id, name) if T.KEEP[id] then return C.say(T.KEEP[id] .. ".") end; if not C.isOfficer(C.me()) or not grouped() then return C.say("this needs a group with you as an officer.") end; if #queue > 15 then return end; queue[#queue + 1] = {id = id, name = name or T.name(id) or "item " .. id, sr = reserved(id)}; nextOne() end
function T.trySet(x)
  if x and (not C.isOfficer(C.me()) or not grouped()) then return C.say("only an officer in a group can turn this on.") end; on = x and true or false; C.db().tryOn = on and C.now() or nil; if not on then queue = {}; if cur and not cur.done and cur.by == C.me() then tell("O;=S;x"); cur.done = true; close() end end
  C.say("the roll window is " .. (on and "on. Open a body as the loot master: whoever is in line gets asked, you give the item by hand." or "off.")); C.refresh()
end
function T.tryAll() if not C.isOfficer(C.me()) or not grouped() then return C.say("this needs a group with you as an officer.") end; if cur and not cur.done then return end; queue[#queue + 1] = {id = 278519, name = "Votive Ring", sr = {}, fake = true}; nextOne() end
-- the loot window opened on my PC. Only raid gear from our list, every drop once
local function look()
  if not on or not grouped() or T.lootMaster() == false then return end; local n = GetNumLootItems(); if isSecret(n) or not n then return end
  for i = 1, n do local link = GetLootSlotLink(i); if not isSecret(link) and type(link) == "string" then local id, name = tonumber(link:match("item:(%d+)")), link:match("%[(.-)%]"); local ok, from = pcall(function() return (GetLootSourceInfo(i)) end); from = ok and not isSecret(from) and tostring(from) or "?"; local k = from .. ":" .. (id or 0) .. ":" .. i
    if id and T.KEEP[id] and not seen[k] then seen[k] = GetTime(); C.say(GOLD .. (name or "This one") .. ":|r " .. T.KEEP[id] .. ". The roll window leaves it alone.") elseif id and (T.entry(id) or T.nobody(id) or #reserved(id) > 0) and not (seen[k] and GetTime() - seen[k] < 1200) then seen[k] = GetTime(); T.tryItem(id, name) end end end
end
---------------------------------------------------------------- what the others say
function T.tryHeard(who, rest)
  local k, x = rest:match("^=S;(%a);?(.*)$"); who = T.member(who); if not k or not who then return end; local v = cur
  if k == "n" then local key, id, name = x:match("^(%d+);(%d+);(.*)$"); if not key or not C.isOfficer(who) or v and not v.done and v.by ~= who then return end; begin(key, tonumber(id), (name:gsub("|", "")), who); return end
  if not v then return end; if k == "x" then if who == v.by then v.done = true; close() end; return end; local key, more = x:match("^(%d+);?(.*)$"); if key ~= v.key or v.done then return end
  if k == "a" then v.ack[who] = true elseif k == "p" then v.ack[who] = true; if tonumber(more) == v.turn and v.may and v.may[who] and not v.got[who] then v.pass[who] = true; paint(); T.tryCheck() end
  elseif who ~= v.by then return
  elseif k == "t" or k == "u" then local t, sec, place, l; if k == "t" then t, sec, place, l = more:match("^(%d+);(%d+);([^;]*);(.*)$") else t, l = more:match("^(%d+);(.*)$") end; if not t then return end; local names = {}; for n in l:gmatch("[^,]+") do names[#names + 1] = T.member(n) end
    if k == "t" then setTurn(v, tonumber(t), math.min(60, tonumber(sec)), (place:gsub("|", "")), names) elseif tonumber(t) == v.turn then for _, n in ipairs(names) do v.names[#v.names + 1] = n; v.may[n] = true end; paint() end
  elseif k == "w" then local n, text = more:match("^([^;]*);(.*)$"); n = n ~= "" and T.member(n) or nil; text = (text or ""):gsub("|", ""); pcall(T.rollEnd, v, n, text); finish(v, n and C.classed(n, C.classOf(n)) .. WHITE .. " gets it|r" or WHITE .. text .. "|r", n and GRAY .. text .. ". The loot master hands it over|r" or "") end
end
local line
function T.tryRolled(text)
  local v = cur; if not v or v.done or not v.may then return end; if isSecret(text) then v.hidden = v.hidden + 1; return end
  line = line or "^" .. (RANDOM_ROLL_RESULT or "%s rolls %d (%d-%d)"):gsub("[%^%$%(%)%.%[%]%*%+%-%?]", "%%%0"):gsub("%%s", "(.-)"):gsub("%%d", "(%%d+)") .. "$"
  local who, n, a, b = text:match(line); who = who and T.member(who); if who and who == C.me() and a == "1" and b == "100" and v.names and not v.may[who] then T.snd("no") end; if who and a == "1" and b == "100" and v.may[who] and not v.got[who] and not v.pass[who] then v.got[who] = tonumber(n); if who == C.me() then v.press = "roll" end; paint(); T.tryCheck() end      -- the first roll counts, only from people who are asked right now
end
local e = CreateFrame("Frame"); for _, x in ipairs({"LOOT_OPENED", "CHAT_MSG_SYSTEM", "GROUP_LEFT"}) do pcall(e.RegisterEvent, e, x) end
local function safe(fn, ...) local ok, err = pcall(fn, ...); if not ok then C.save("Roll window", "error", C.clean(err)) end end
e:SetScript("OnEvent", function(_, event, text) if not C.db() then return end
  if event == "LOOT_OPENED" then if on then for _, s in ipairs({0.3, 1.2}) do C_Timer.After(s, function() safe(look) end) end end elseif event == "GROUP_LEFT" then on, queue = false, {}; C.db().tryOn = nil; if cur then cur.done = true; close() end else safe(T.tryRolled, text) end end)

-- it was on before a reload or a disconnect, and the group is still there: on again
C_Timer.After(12, function() local db = C.db(); if on or not db or not db.tryOn then return end; if C.now() - db.tryOn < 8 * 3600 and grouped() and C.isOfficer(C.me()) then on = true; C.say("the roll window is still on."); C.refresh() elseif C.now() - db.tryOn >= 8 * 3600 then db.tryOn = nil end end)
