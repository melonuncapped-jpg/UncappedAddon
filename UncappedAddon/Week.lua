-- The weekly dungeon quest ("In Demand - ..." from Pix Xizzix in Booty Bay): which three dungeons it is, what you still need, who in the guild has it.
-- One copy that has the quest is enough, everybody's window then shows this week's three. When a guild group walks into one of those dungeons and somebody doesn't have it,
-- the people who DO have it are told, so they can offer it. Sharing is always a click by a person, never by itself.
-- On the card: wq = quest number, wt = its name, wh = which of the three are done (101). To the group: O;=J;quest number = "I'm sharing it now", O;=J!;quest number;done = "I have it"
local _, T = ...
local C = T.core
local GRAY, WHITE, GOOD, WARN, GOLD = "|cff9c95b3", "|cffece8f5", "|cff9be7a8", "|cffff9a8a", "|cfff0c75e"
local SINCE = "0.42.0"
local GIVER = "Pix Xizzix, Booty Bay"
-- name on screen, words the game uses for the place, boss, item. In the order of the quest text
local SETS = {
  ["titan relics"] = {{"Sunken Temple", "sunken temple,atal'hakkar", "Shade of Eranikus", "Ysera's Tear"}, {"Blackmaw Hold", "blackmaw", "Varrox Bleakhoof", "Mark of Xavius"}, {"Shaper's Terrace", "shaper's terrace", "Nanaya", "Freya's Sigil"}},
  ["plague records"] = {{"Scholomance", "scholomance", "Darkmaster Gandling", "Headmaster's Records"}, {"Stratholme (undead side)", "stratholme", "Baron Rivendare", "Grain Shipment"}, {"Stratholme (live side)", "stratholme", "Grand Crusader Dathrohan", "Dathrohan's Correspondence"}},
  ["ancient elven curiosities"] = {{"Dire Maul East", "dire maul", "Alzzin the Wildshaper", "Felvine Seed"}, {"Dire Maul West", "dire maul", "Prince Tortheldrin", "Ancient Memento"}, {"Dire Maul North", "dire maul", "King Gordok", "Pinky Ring"}},
  ["blackrock legal records"] = {{"Upper Blackrock Spire", "blackrock spire", "General Drakkisath", "Nefarian's Remit"}, {"Lower Blackrock Spire", "blackrock spire", "Overlord Wyrmthalak", "Overseer's License"}, {"Blackrock Depths", "blackrock depths", "Emperor Dagran Thaurissan", "Bronzebeard Wedding Contract"}},
}
local function low(t) return ((t or ""):lower():gsub("\226\128\153", "'")) end
local function name(title) return (title:gsub("^In Demand[%s%-:]*", ""):gsub("[;=|%c]", ""):sub(1, 40)) end
-- my own copy of the quest: {id, name, have = {true, false, ...}, items}. nil = not in the quest log
function T.wkMine()
  for i = 1, C_QuestLog.GetNumQuestLogEntries() or 0 do
    local q = C_QuestLog.GetInfo(i); local title = q and q.title
    if title and not C.isSecret(title) and not q.isHeader and title:find("^In Demand") then
      local x = {id = q.questID, name = name(title), have = {}, items = {}}; local set = SETS[low(x.name)]
      for k, o in ipairs(C_QuestLog.GetQuestObjectives(q.questID) or {}) do local text = type(o.text) == "string" and not C.isSecret(o.text) and o.text or ""; local at = k
        for n, s in ipairs(set or {}) do if low(text):find(low(s[4]), 1, true) then at = n end end
        x.have[at] = o.finished and true or false; x.items[at] = (text:gsub("^%s*%d+/%d+%s*", ""):gsub("%s*:?%s*%d+/%d+%s*$", "")) end
      return x
    end
  end
end
local function valid(c) local u = c and tonumber(c.wu); return u ~= nil and u > C.now() end
-- this week's quest, from my own quest log, else from a guildmate's card. Remembered until the reset
function T.wkNow()
  local db, mine = C.db(), T.wkMine(); local until_ = T.reset()
  if mine then db.wk = {id = mine.id, name = mine.name, items = mine.items, u = until_ or C.now() + 86400} end
  if db.wk and db.wk.u <= C.now() then db.wk = nil end
  if not mine then local best, votes = nil, {}
    for _, c in pairs(db.mates) do local id = tonumber(c.wq); if id and c.wt and c.wt ~= "" and valid(c) and (not until_ or math.abs(tonumber(c.wu) - until_) < 7200) then votes[id] = (votes[id] or 0) + 1; if not best or votes[id] > votes[best.id] then best = {id = id, name = c.wt:gsub("|", ""), u = tonumber(c.wu)} end end end
    if best and not (db.wk and db.wk.id == best.id) then db.wk = best end end
  if db.wk then db.weekids[db.wk.id] = db.weekids[db.wk.id] or "In Demand - " .. db.wk.name end
  return db.wk, mine
end
local function places(wk) local set = SETS[low(wk.name)]; if set then return set end; local o = {}; for _, x in ipairs(wk.items or {}) do if x ~= "" then o[#o + 1] = {x, nil, "", x} end end; return o end
T.wkPlaces = places
-- the four quests, for the info page. {name, places}
function T.wkSets() local o = {}; for _, n in ipairs({"Titan Relics", "Plague Records", "Blackrock Legal Records", "Ancient Elven Curiosities"}) do o[#o + 1] = {n, SETS[n:lower()]} end; return o end
-- for the card
function T.wkCard(key)
  local wk, mine = T.wkNow(); local done = T.weekly() == "done"; if not wk or not (mine or done) then return end
  if key == "wq" then return wk.id elseif key == "wt" then return wk.name end
  if done then return "111" end; local t = ""; for i = 1, #mine.have do t = t .. (mine.have[i] and 1 or 0) end; return t
end
-- the moment the last dungeon of the weekly is done: when, and which guildmates were in my group. Shown for a day in Today in Uncapped
local wasOpen = {}
function T.wkFinish()
  local db, me, mine = C.db(), C.me(), T.wkMine(); if not db or not me then return end; if not mine or #mine.have == 0 then wasOpen[me] = nil; return end
  local all = true; for i = 1, #mine.have do all = all and mine.have[i] and true or false end
  if all and wasOpen[me] == mine.id then db.wkdone = db.wkdone or {}; local names = {}; for _, u in ipairs(IsInGroup() and not IsInRaid() and T.others() or {}) do local n = C.short(UnitName(u)); if n and n ~= me and T.roster()[n] then names[#names + 1] = n end end; table.sort(names); db.wkdone[me] = {t = C.now(), w = table.concat(names, ",")}; C.changed() end; wasOpen[me] = not all and mine.id or nil
end
function T.wkDone(key) local db = C.db(); local x = not db.noweek and db.wkdone and db.wkdone[C.me() or "?"]; if not x or C.now() - x.t > 86400 then return end; if key == "wf" then return x.t end; return x.w ~= "" and x.w or nil end
-- the part of this week's quest that is in the place where I am
function T.wkHere()
  local wk = T.wkNow(); if not wk then return end; local ok, inst, kind = pcall(GetInstanceInfo); if not ok or C.isSecret(inst) or C.isSecret(kind) or (kind ~= "party" and kind ~= "raid") then return end
  local o = {}; for i, p in ipairs(places(wk)) do for w in (p[2] or ""):gmatch("[^,]+") do if low(inst):find(w, 1, true) then o[#o + 1] = i; break end end end
  return #o > 0 and o or nil, inst, wk
end
local function channel() local ok, lfg = pcall(function() return IsInGroup and LE_PARTY_CATEGORY_INSTANCE and IsInGroup(LE_PARTY_CATEGORY_INSTANCE) end); return ok and lfg == true and "INSTANCE_CHAT" or IsInRaid() and "RAID" or "PARTY" end
local function inGroup() local n = GetNumGroupMembers(); return not C.isSecret(n) and n > 1 end
-- in one of the three dungeons every copy tells its group "I have it": O;=J!;quest number;1 when it is done
local said = {}
local function tellGroup() if C.db().noweek or not T.wkHere() or not inGroup() then return end; local wk, mine = T.wkNow(); local done = T.weekly() == "done"; if mine or done then C.send(channel(), "O;=J!;" .. wk.id .. ";" .. (done and 1 or 0)) end end
function T.wkSaid(who, rest) local id, d = rest:match("^=J!;(%d+);([01])$"); if id and T.member(who) then said[who] = {id = tonumber(id), done = d == "1", at = C.now()}; C.refresh() end end
-- "has", "done", "no" or nil when nobody can tell. The game often says "no" about somebody who has it, so their own addon comes first, and a "no" needs them close by
local function state(u, n, wk)
  local x = said[n]; if x and x.id == wk.id and C.now() - x.at < 7200 then return x.done and "done" or "has" end
  local c = n and C.db().mates[n]; local v = c and C.weekText(c); if v == "done" then return "done" end
  local ok, on = pcall(function() return C_QuestLog.IsUnitOnQuest(u, wk.id) end); if ok and not C.isSecret(on) and on then return "has" end
  if v and (not c.wq or tonumber(c.wq) == wk.id) then return "has" end
  local ok2, l = pcall(UnitLevel, u); if ok2 and not C.isSecret(l) and l and l > 0 and l < 60 then return end
  local ok3, near = pcall(UnitIsVisible, u); near = ok3 and not C.isSecret(near) and near and true or false
  if near and ok and not C.isSecret(on) and on == false then return "no" end
  if c and valid(c) and not c.w then return "no" end
end
-- the guild members in my group: who has it, who doesn't
function T.wkGroup()
  local wk = T.wkNow(); local has, no = {}, {}; if not wk then return has, no end
  for _, u in ipairs(T.others()) do local n = C.short(UnitName(u)); if n and T.inGuild(u) then local s = state(u, n, wk); if s == "has" then has[#has + 1] = n elseif s == "no" then no[#no + 1] = n end end end
  table.sort(has); table.sort(no); return has, no
end
local function names(l) local o = {}; for i, n in ipairs(l) do if i <= 4 then o[i] = n end end; local rest = #l - #o; if rest > 0 then return table.concat(o, ", ") .. " and " .. rest .. " more" end; return #o > 1 and table.concat(o, ", ", 1, #o - 1) .. " and " .. o[#o] or o[1] or "" end
local tip                                     -- the pop-up that asks me to share, so it can go away when somebody else did
local function drop() if tip and T.toaster and T.toaster.click == tip then T.toaster:Hide() end; tip = nil end
-- the button. A person pressed it
local sharedAt = -99
function T.wkShare()
  local wk, mine = T.wkNow(); if not mine then return C.say("You don't have the weekly dungeon quest yourself.") end; if not inGroup() then return C.say("You are not in a group.") end
  if GetTime() - sharedAt < 5 then return end; sharedAt = GetTime()
  local okP, can = pcall(function() return C_QuestLog.IsPushableQuest(mine.id) end); if okP and not C.isSecret(can) and can == false then C.save("Share the weekly", "blocked", "not shareable now"); return C.say(WARN .. "The game says this quest can't be shared right now.|r") end
  local ok, err = pcall(function() C_QuestLog.SetSelectedQuest(mine.id); QuestLogPushQuest() end); C.save("Share the weekly", ok and "ok" or "blocked", C.clean(err))
  if not ok then return C.say(WARN .. "The game didn't let me share it.|r Open your quest log, click " .. wk.name .. " and press Share.") end
  drop(); C.send(channel(), "O;=J;" .. mine.id); C.say(GOOD .. "Offered " .. wk.name .. " to your group.|r They have to click Accept and be close to you.")
  C_Timer.After(20, function() if not inGroup() then return end; local _, no = T.wkGroup(); if #no > 0 then C.say(GOLD .. names(no) .. (#no == 1 and " still doesn't" or " still don't") .. " have it.|r Too far away, a full quest log, or the window was closed. You can share it again.") else C.say(GOOD .. "All guild members in your group have it now.|r") end; C.refresh() end)
end
function T.wkHeard(who, rest)
  local id = tonumber(rest:match("^=J;(%d+)$")); local wk, mine = T.wkNow(); if not id or not T.member(who) or wk and wk.id ~= id then return end; drop(); sharedAt = GetTime()
  if not mine and T.weekly() ~= "done" then C.say(GOLD .. who .. " is sharing the weekly dungeon quest with you.|r Click Accept.") end
end
-- in one of the three dungeons with guild members: who doesn't have it? Told once per person and visit, and once more three minutes later
local visit, told = nil, {}
local function look(again)
  if C.db().noweek then return end; local at, inst, wk = T.wkHere(); if not at then visit = nil; return end; if visit ~= inst then visit, told = inst, {} end; if not inGroup() then return end
  if InCombatLockdown() then C_Timer.After(10, function() pcall(look, again) end); return end
  local _, mine = T.wkNow(); local done = T.weekly() == "done"; local has, no = T.wkGroup(); local me = C.me()
  if not mine and not done and UnitLevel("player") >= 60 and (not told[me] or again and told[me] == 1) then told[me] = (told[me] or 0) + 1
    local text = #has > 0 and names(has) .. (#has == 1 and " has it and can share it with you." or " have it and can share it with you.") or "Nobody from the guild in this group has it. You get it from " .. GIVER .. "."
    C.say(GOLD .. "This dungeon is part of the weekly quest, and you don't have it yet.|r " .. text); T.addToast({title = GOLD .. "You don't have the weekly yet|r", text = GRAY .. text .. "|r", lines = 2, time = 12}) end
  if #no == 0 or not (mine or done) then return end
  local new = {}; for _, n in ipairs(no) do if not told[n] or again and told[n] == 1 then new[#new + 1] = n; told[n] = (told[n] or 0) + 1 end end; if #new == 0 then return end
  C.say(GOLD .. names(new) .. (#new == 1 and " doesn't" or " don't") .. " have the weekly for this dungeon (" .. wk.name .. ").|r" .. (mine and " You have it, so you can share it: /uncapped, Overview." or #has > 0 and " " .. names(has) .. " can share it." or " Nobody here can share it."))
  if not mine then return end
  -- one after the other gets the pop-up, so not five people share at once
  local order, i = {me}, 1; for _, n in ipairs(has) do local c = C.db().mates[n]; if c and T.verNum(c.tv or c.v) >= T.verNum(SINCE) then order[#order + 1] = n end end; table.sort(order); for k, n in ipairs(order) do if n == me then i = k end end
  C_Timer.After((i - 1) * 20, function()
    local _, still = T.wkGroup(); if #still == 0 or not T.wkHere() or GetTime() - sharedAt < 25 then return end; tip = T.wkShare
    T.addToast({title = GOLD .. "Share the weekly?|r", text = WHITE .. names(still) .. "|r" .. GRAY .. (#still == 1 and " doesn't" or " don't") .. " have it yet.\nClick here to offer it.|r", lines = 2, time = 20, click = T.wkShare})
  end)
end
T.wkLook = look
-- once a day at login: this week's three, when you don't have the quest
function T.wkRemind()
  local db = C.db(); if db.noweek or UnitLevel("player") < 60 or T.weekly() then return end; local wk = T.wkNow(); if not wk then return end
  db.wkday = db.wkday or {}; local today = date("%Y%m%d"); if db.wkday[C.me()] == today then return end; db.wkday[C.me()] = today
  local o = {}; for i, p in ipairs(places(wk)) do o[i] = p[1] end; local text = #o > 0 and table.concat(o, ", ") or "Three dungeon bosses"
  C.say(GOLD .. "Weekly dungeon quest: " .. wk.name .. ".|r " .. text .. ". You don't have it yet: " .. GIVER .. "."); T.addToast({title = GOLD .. "This week: " .. wk.name .. "|r", text = GRAY .. text .. "\nYou don't have it yet: " .. GIVER .. "|r", lines = 3, time = 12, click = T.wkOpen})
end
-- the blue swirl. The game's own picture when this client has it, else ours
local swirl
function T.wkIcon(size)
  if not swirl then swirl = "file"; for _, a in ipairs({"quest-recurring-available", "Recurringavailablequesticon", "UI-QuestPoiRecurring-QuestBang"}) do local ok, i = pcall(function() return C_Texture.GetAtlasInfo(a) end); if ok and i then swirl = a; break end end end
  size = size or 14; return swirl == "file" and "|TInterface\\AddOns\\" .. C.ADDON .. "\\week.tga:" .. size .. ":" .. size .. ":0:0|t" or "|A:" .. swirl .. ":" .. size .. ":" .. size .. "|a"
end
-- where somebody stands this week: "done", "has" + "1/3", "no", or nil when this copy can't know (no addon, or not seen since the reset)
function T.wkOf(n, c, level)
  if n == C.me() then local v = T.weekly(); if v == "done" then return v end; if v then return "has", v end; return UnitLevel("player") >= 60 and "no" or nil end
  if not c or not valid(c) then return end; if c.w == "done" then return "done" end; if c.w then return "has", c.w, c.wh end; if (level or 0) > 0 and level < 60 or (tonumber(c.l) or 60) < 60 then return end; return "no"
end
-- which of the three somebody did: {{dungeon, true/false}}, and "done" / "has" / "no". No list = their version doesn't say which ones
function T.wkParts(n, c)
  local wk = T.wkNow(); local s, v, h = T.wkOf(n, c); if not wk or not s then return end; if n == C.me() then h = T.wkCard("wh") elseif s == "done" then h = "111" end
  if s == "no" or not h or c and c.wq and tonumber(c.wq) ~= wk.id then return s, v, nil, wk end; local o = {}; for i, p in ipairs(places(wk)) do o[i] = {p[1], h:sub(i, i) == "1"} end; return s, v, o, wk
end
-- the lines for the box when you point at somebody
function T.wkTip(n, c, o)
  local s, v, l, wk = T.wkParts(n, c); if not s then return end
  o[#o + 1] = {T.wkIcon(13) .. " " .. WHITE .. wk.name .. "|r", s == "done" and GOOD .. "done|r" or s == "no" and WARN .. "doesn't have it|r" or GOLD .. v:gsub("/", " of ") .. "|r"}
  if s == "has" then if l then for _, x in ipairs(l) do o[#o + 1] = {(x[2] and GOOD or GRAY) .. "     " .. x[1] .. "|r", x[2] and GOOD .. "done|r" or WARN .. "needs it|r"} end else o[#o + 1] = GRAY .. "     which ones shows after they update|r" end end
end
-- guild members who have it this week, with what they still need
function T.wkGuild()
  local wk, mine = T.wkNow(); local o = {}; if not wk then return o end
  local function add(n, h, v, at) o[#o + 1] = {n = n, h = h, v = v, at = at} end
  if mine or T.weekly() == "done" then add(C.me(), T.wkCard("wh"), T.weekly()) end
  for n, c in pairs(C.db().mates) do local v = C.weekText(c); if v and n ~= C.me() and (not c.wq or tonumber(c.wq) == wk.id) then add(n, c.wh, v, c.at) end end
  table.sort(o, function(a, b) local x, y = a.v == "done" and 1 or 0, b.v == "done" and 1 or 0; if x ~= y then return x < y end; return a.n < b.n end); return o
end
local f, last, busy = CreateFrame("Frame"), nil, false
do local e = CreateFrame("Frame"); pcall(e.RegisterEvent, e, "QUEST_LOG_UPDATE"); e:SetScript("OnEvent", function() pcall(T.wkFinish) end) end
for _, e in ipairs({"PLAYER_ENTERING_WORLD", "GROUP_ROSTER_UPDATE", "QUEST_ACCEPTED", "QUEST_REMOVED", "QUEST_LOG_UPDATE"}) do if not (C_EventUtils and C_EventUtils.IsEventValid) or C_EventUtils.IsEventValid(e) then pcall(f.RegisterEvent, f, e) end end
local function try(what, fn, ...) local ok, err = pcall(fn, ...); if not ok then C.save("Weekly: " .. what, "error", C.clean(err)) end end
local later = 0
f:SetScript("OnEvent", function(_, event)
  if not C.db() then return end
  if event == "PLAYER_ENTERING_WORLD" then
    C_Timer.After(5, function() if C.active() then try("I have it", tellGroup) end end); C_Timer.After(12, function() if C.active() then try("dungeon", look) end end); C_Timer.After(192, function() if C.active() then try("dungeon", look, true) end end); C_Timer.After(75, function() if C.active() and not IsInInstance() then try("reminder", T.wkRemind) end end)
  elseif event == "GROUP_ROSTER_UPDATE" then if later == 0 then later = 1; C_Timer.After(6, function() if C.active() then try("I have it", tellGroup) end end); C_Timer.After(15, function() later = 0; if C.active() then try("group", look) end end) end
  elseif not busy then busy = true          -- the quest changed: tell the guild, now and once more when the first try came too early
    C_Timer.After(4, function() busy = false; if not C.active() then return end; try("quest", function() local v = (T.weekly() or "none") .. (T.wkCard("wh") or ""); if v ~= last then tellGroup(); local first = last == nil; last = v; C.refresh(); if not first then C.changed(); C_Timer.After(130, C.changed) end end end) end) end
end)
