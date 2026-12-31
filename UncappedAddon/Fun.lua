-- Uncapped Addon: completely pointless numbers. From the game's own Statistics page, and a few things counted here (steps, jumps, kisses).
-- Guildmates with the addon see each other's. Turn it off in the page itself. O;=F;number.value,... = mine · O;=F? = show me yours
local _, T = ...
local C = T.core
-- Values come from the game's own Statistics page.
-- It only reads them, it never changes anything.
-- Big numbers win, that is the whole idea.
-- Emotes, steps and jumps are counted here.
-- Counting starts with the first version that has this file.
-- Only the totals are shared with the guild.
-- Dungeons, raids and towns all count the same.
-- Everybody can stop sharing in Settings.
-- Deaths from falling count too, sorry.
-- Broken counters are skipped.
-- You see your own place next to the winner.
-- Yesterday's numbers are replaced by the newest ones.
-- Useless on purpose.
-- Nothing here helps you raid.
-- And that is the point.
local PETALS = {121, 117, 110, 97, 127802}
function T.petals() return #PETALS end
local now, isSecret = C.now, C.isSecret
-- {award, what it counts, name on the Statistics page or own counter, pvp}. The place in this list is sent, so only add at the end
local L = {
  {"Never sits still", "steps walked, more or less", "=step"}, {"Pogo stick", "jumps", "=jump"}, {"Best hugger", "hugs given", "number of hugs", "=hug"}, {"Hopeless romantic", "kisses blown", "=kiss"}, {"Watch your shoes", "times spat at something", "=spit"},
  {"Dance floor regular", "dances", "=dance"}, {"Gas leak", "farts", "=fart"}, {"Moo", "moos", "=moo"}, {"Smooth talker", "flirts", "=flirt"}, {"All aboard", "times being a train", "=train"},
  {"Easiest audience", "times laughed out loud", "total times lol'd", "=laugh"}, {"Zero sympathy", "songs on the world's smallest violin", "total times playing world's smallest violin", "=violin"}, {"Not angry, just disappointed", "facepalms", "total facepalms", "=facepalm"}, {"Biggest fan", "cheers", "total cheers", "=cheer"}, {"Too friendly", "waves", "total waves", "=wave"},
  {"Homesick", "times hearthed", "number of times hearthed"}, {"Frequent flyer", "flight paths taken", "flight paths taken"}, {"Never walks anywhere", "mage portals taken", "mage portals taken"}, {"Taxi please", "summons accepted", "summons accepted"},
  {"Graveyard regular", "deaths", "total deaths"}, {"Gravity expert", "deaths from falling", "deaths from falling"}, {"Forgot to breathe", "deaths from drowning", "deaths from drowning"}, {"Thought it was a hot tub", "deaths from fire and lava", "deaths from fire and lava"}, {"Swam too far", "deaths from fatigue", "deaths from fatigue"},
  {"Commitment issues", "quests abandoned", "quests abandoned"}, {"Yes to everything", "quests completed", "quests completed"}, {"Pest control", "creatures killed", "creatures killed"}, {"Enemy of squirrels", "critters killed", "critters killed"},
  {"Always hungry", "food eaten", "food eaten"}, {"Always thirsty", "drinks finished", "beverages consumed"}, {"Boo-boo kit", "bandages used", "bandages used"}, {"Potion problem", "healing potions drunk", "healing potions used", "health potions consumed"}, {"Saved by the light", "times redeemed by paladins", "redeemed by paladins"}, {"Priest's favorite", "times resurrected by priests", "resurrected by priests"},
  {"Warmonger", "honorable kills", "total honorable kills", pvp = true}, {"Last hit", "killing blows", "total killing blows", pvp = true}, {"Duel champion", "duels won", "duels won", pvp = true}, {"Good sport", "duels lost", "duels lost", pvp = true}, {"Punching bag", "deaths from the other side", "deaths from other players", "total deaths from opposite faction", pvp = true},
  {"Flag runner", "battlegrounds played", "battlegrounds played", pvp = true}, {"Winner", "battlegrounds won", "battlegrounds won", pvp = true}, {"Menace in the open world", "killing blows out in the world", "world killing blows", pvp = true},
  {"Water cooler", "conjured waters traded away", "=water"},
}
T.FUNLIST = L
local function book() local db = C.db(); db.fun = db.fun or {}; return db.fun end
local function own() local db = C.db(); db.count = db.count or {}; local me = C.me() or "?"; db.count[me] = db.count[me] or {}; return db.count[me] end

---------------------------------------------------------------- counting: emotes, jumps and steps
local EMOTE = {HUG = "hug", KISS = "kiss", BLOW = "kiss", SPIT = "spit", DANCE = "dance", FART = "fart", MOO = "moo", FLIRT = "flirt", TRAIN = "train", LAUGH = "laugh", LOL = "laugh", VIOLIN = "violin", FACEPALM = "facepalm", PALM = "facepalm", CHEER = "cheer", WAVE = "wave"}
local function add(k, n) if C.db() and C.active() then local o = own(); o[k] = (o[k] or 0) + (n or 1) end end
local lastE, lastAt = nil, 0
local function emote(name) if isSecret(name) or type(name) ~= "string" then return end; local k = EMOTE[name:upper()]; if not k or name == lastE and GetTime() - lastAt < 0.1 then return end; lastE, lastAt = name, GetTime(); add(k) end      -- the old and the new function can both run for one emote
if hooksecurefunc then
  if DoEmote then pcall(hooksecurefunc, "DoEmote", emote) end; if C_ChatInfo and C_ChatInfo.PerformEmote then pcall(hooksecurefunc, C_ChatInfo, "PerformEmote", emote) end
  local air = 0; if JumpOrAscendStart then pcall(hooksecurefunc, "JumpOrAscendStart", function() if GetTime() - air > 0.7 and not (IsSwimming and IsSwimming()) and not (UnitIsDeadOrGhost and UnitIsDeadOrGhost("player")) then air = GetTime(); add("jump") end end) end
end
local yards = 0
local function walk() C_Timer.After(1, walk); pcall(function()
  local v = GetUnitSpeed and GetUnitSpeed("player"); if not v or isSecret(v) or v <= 0 or v > 14 or IsMounted() or UnitOnTaxi("player") or IsSwimming() then return end; yards = yards + v
  if yards >= 100 then add("step", math.floor(yards * 1.2)); yards = 0 end end) end; C_Timer.After(20, walk)      -- a yard is about 1.2 steps

---------------------------------------------------------------- the Statistics page of the game
local page, pageAt = {}, -999
local function stats()
  if GetTime() - pageAt < 120 or not GetStatisticsCategoryList then return page end; pageAt = GetTime(); local o = {all = {}}
  for _, cat in ipairs(GetStatisticsCategoryList()) do for i = 1, GetCategoryNumAchievements(cat) or 0 do local id, name = GetAchievementInfo(cat, i)
    if id and not isSecret(name) and type(name) == "string" then local v = GetStatistic(id); v = not isSecret(v) and type(v) == "string" and not v:find("|") and not v:find("%a") and tonumber((v:gsub("[^%d%.]", ""))); if v and v > 0 then o[name:lower()] = v; o.all[#o.all + 1] = {name, v} end end end end
  page = o; return o
end
function T.funMine() local s, c, o = stats(), own(), {}; for i, x in ipairs(L) do local best; for k = 3, #x do local key = x[k]; local v = key:sub(1, 1) == "=" and c[key:sub(2)] or s[key]; if v and v > (best or 0) then best = v end end; if best then o[i] = math.floor(best) end end; return o end
local PVP = {"honorable", "killing blow", "battleground", "duel", "arena", "warsong", "arathi", "alterac", "darkspear", "opposite faction", "other players"}
function T.pvpMine() local o = {}; for _, x in ipairs(stats().all or {}) do local low = x[1]:lower(); for _, w in ipairs(PVP) do if low:find(w, 1, true) then o[#o + 1] = x; break end end end; return o end

---------------------------------------------------------------- how often you beat this place. The game counts the last boss of every dungeon on its own Statistics page, since the character's first day
-- raids without such a counter: our own records, so only since the addon. Nothing of this is saved or sent
local ALSO = {["the temple of atal'hakkar"] = "sunken temple", ["temple of atal'hakkar"] = "sunken temple"}
local function plain(n) n = tostring(n or ""):lower():gsub("^the ", ""); return ALSO[n] or ALSO["the " .. n] or n end
local spots, spotsAt = {}, -999
local function counters()                    -- every last boss the game counts, also those at zero
  if GetTime() - spotsAt < 60 or not GetStatisticsCategoryList then return spots end; spotsAt = GetTime(); local o = {}
  for _, cat in ipairs(GetStatisticsCategoryList()) do for i = 1, GetCategoryNumAchievements(cat) or 0 do local id, name = GetAchievementInfo(cat, i)
    if id and not isSecret(name) and type(name) == "string" then local boss, place = name:match("^(.-) [kK]ills? %((.+)%)$"); if boss then local v = GetStatistic(id); if not isSecret(v) then o[#o + 1] = {n = place, boss = boss, c = tonumber((tostring(v or ""):gsub("%D", ""))) or 0} end end end end end
  spots = o; return o
end
function T.beaten(zero)                      -- {n = "Scholomance", boss = "Darkmaster Gandling", c = 15}, most first
  local o = {}; for _, x in ipairs(counters()) do if x.c > 0 or zero then o[#o + 1] = x end end
  for _, raid in ipairs(T.RAIDS or {}) do local got = false; for _, y in ipairs(o) do got = got or plain(y.n) == plain(raid) end
    if not got then local c = 0; for _, r in ipairs(T.runs(true)) do if T.sameRaid(r.raid, raid) and r.down > 0 and not r.from then c = c + 1 end end; if c > 0 then o[#o + 1] = {n = raid, c = c, own = true} end end end
  table.sort(o, function(a, b) if a.c ~= b.c then return a.c > b.c end; return a.n < b.n end); return o
end
function T.beatenHere(name)                  -- a place can have two counters: Upper and Lower Blackrock Spire
  local o, p = {}, plain(name); for _, x in ipairs(T.beaten(true)) do local q = plain(x.n); if q == p or q == "upper " .. p or q == "lower " .. p or p:find(q, 1, true) == 1 then o[#o + 1] = x end end; return o
end
local function times(c) return c == 0 and "never" or c == 1 and "once" or c == 2 and "twice" or c .. " times" end
function T.visitText(name)
  local l, o = T.beatenHere(name), {}; if #l == 0 then return end; local any = false; for _, x in ipairs(l) do any = any or x.c > 0 end; if not any then return "You haven't beaten " .. name .. " on this character yet. Good luck!" end
  if l[1].own then return (l[1].c == 1 and "One guild raid" or l[1].c .. " guild raids") .. " in " .. l[1].n .. " so far, counted since you have the addon." end
  for i, x in ipairs(l) do o[i] = x.n .. " " .. times(x.c) end; return "You have beaten " .. table.concat(o, ", ") .. "."
end
local saidAt = {}
function T.visit(name) if C.db().map.novisit or saidAt[name] and GetTime() - saidAt[name] < 3600 then return end; saidAt[name] = GetTime(); local t = T.visitText(name); if t then C.say(t) end end

---------------------------------------------------------------- everybody's
local told, asked = -9999, -9999
local function tell() if C.db().nofun or not C.active() or GetTime() - told < 600 then return end; told = GetTime(); local text = ""
  local function out() if text ~= "" then C.send("GUILD", "O;=F;" .. text); text = "" end end
  for i, v in pairs(T.funMine()) do local e = i .. "." .. v; if #text + #e > 235 then out() end; text = text .. (text == "" and "" or ",") .. e end; out() end
function T.funAsk() if GetTime() - asked < 600 then return end; asked = GetTime(); C.send("GUILD", "O;=F?"); tell() end
function T.funHeard(who, rest)
  if rest:sub(1, 3) == "=FB" or rest:sub(1, 3) == "=FC" then return T.bgHeard(who, rest) end; if rest:sub(1, 3) == "=FP" then return T.pvpHeard(who, rest) end; if rest == "=F?" then C_Timer.After(math.random(1, 20), function() pcall(tell) end); return end
  local t = rest:match("^=F;([%d%.,]+)$"); if not t then return end; local b = book(); local o = b[who] or {v = {}}; o.at = now(); b[who] = o; for i, v in t:gmatch("(%d+)%.(%d+)") do i, v = tonumber(i), tonumber(v); if L[i] and v < 1e9 then o.v[i] = v end end; C.refresh()
end
C_Timer.After(180 + math.random(1, 120), function() pcall(tell) end)
-- one award: {name, value} best first
function T.funRank(i)
  local o, me, g = {}, C.me(), T.roster(); local mine = T.funMine()[i]; if mine then o[1] = {me, mine} end
  for n, x in pairs(book()) do if n ~= me and x.v[i] and x.v[i] > 0 and (g[n] or not next(g)) and now() - x.at < 45 * 86400 then o[#o + 1] = {n, x.v[i]} end end
  table.sort(o, function(a, b) if a[2] ~= b[2] then return a[2] > b[2] end; return a[1] < b[1] end); return o
end
---------------------------------------------------------------- counting: conjured water that goes to somebody else in a trade. Only the number is kept, not who got it
local WATER, giving = {[5350] = true, [2288] = true, [2136] = true, [3772] = true, [8077] = true, [8078] = true, [8079] = true}, 0
local function waters()
  local n = 0; for i = 1, 6 do local link = GetTradePlayerItemLink(i); if link and not isSecret(link) then local id, name = link:match("item:(%d+)"), link:match("%[(.-)%]") or ""
    if WATER[tonumber(id)] or name:find("^Conjured .*Water$") then local _, _, many = GetTradePlayerItemInfo(i); n = n + (not isSecret(many) and tonumber(many) or 1) end end end; return n
end
local w = CreateFrame("Frame"); for _, k in ipairs({"TRADE_SHOW", "TRADE_PLAYER_ITEM_CHANGED", "TRADE_ACCEPT_UPDATE", "UI_INFO_MESSAGE"}) do pcall(w.RegisterEvent, w, k) end
w:SetScript("OnEvent", function(_, event, _, text)
  if event == "TRADE_SHOW" then giving = 0
  elseif event == "UI_INFO_MESSAGE" then if giving > 0 and not isSecret(text) and text == ERR_TRADE_COMPLETE then add("water", giving); giving = 0 end
  else local ok, n = pcall(waters); if ok then giving = n end end
end)

---------------------------------------------------------------- PvP: the rank, and who is up for battlegrounds
-- the game keeps the rank as a hidden reputation. Each week has a highest rank you can reach
local RANKREP = 2800
local function plainNum(v) return type(v) == "number" and not isSecret(v) and v or nil end
function T.pvpRank()                         -- {rank, into the next one, what it costs, points up to this week's highest rank, that rank}
  local api = C_MajorFactions; if not api or not api.GetMajorFactionProgressionInfo then return end; local ok, x = pcall(api.GetMajorFactionProgressionInfo, RANKREP); if not ok or type(x) ~= "table" or isSecret(x) then return end
  local r, have = plainNum(x.renownLevel), plainNum(x.renownReputationEarned); if not r or not have then return end; local cap = plainNum(x.currentWeekProgressiveMaxLevel)
  local function total(n) if n <= 0 then return 0 end; if not api.GetTotalReputationForRenownLevel then return end; local fine, v = pcall(api.GetTotalReputationForRenownLevel, RANKREP, n); return fine and plainNum(v) or nil end
  local a, b = total(r), cap and cap > 0 and total(cap); return {r = r, have = have, need = plainNum(x.renownLevelThreshold), cap = cap and cap > 0 and cap or nil, left = a and b and math.max(0, b - a - have) or nil, max = plainNum(x.maxLevel)}
end
function T.pvpCard() if C.db().nofun then return end; local x = T.pvpRank(); return x and x.r > 0 and x.r or nil end
-- when the rank went up last, so everybody can see it for a day ("Tomp is PvP rank 8"). The first look only writes the rank down
function T.pvpSince()
  if C.db().nofun then return end; local x, me, db = T.pvpRank(), C.me(), C.db(); if not x or not me then return end; db.prank = db.prank or {}; local o = db.prank[me]
  if not o or x.r < o.r then db.prank[me] = {r = x.r}; return end; if x.r > o.r then o.r, o.t = x.r, now() end; return o.t and now() - o.t < 86400 and o.t or nil
end
function T.pvpRanks()                        -- {name, rank}, highest first. Only people who have one
  local o, g, me = {}, T.roster(), C.me(); local x = T.pvpRank(); if x and x.r > 0 then o[1] = {me, x.r} end
  for n, c in pairs(C.db().mates) do local r = tonumber(c.pr); if n ~= me and r and r > 0 and r <= 14 and g[n] and now() - (c.at or 0) < 45 * 86400 then o[#o + 1] = {n, r} end end
  table.sort(o, function(a, b) if a[2] ~= b[2] then return a[2] > b[2] end; return a[1] < b[1] end); return o
end
-- Want company?: pressed by hand, one thing at a time, two hours at most, gone when you log out. Nothing of it is saved
-- b any battleground, w Warsong, a Arathi, d Darkspear, v Alterac, o out in the world, u duels
T.KINDS = {{"b", "Any battleground"}, {"w", "Warsong Gulch"}, {"a", "Arathi Basin"}, {"d", "Darkspear Islands"}, {"v", "Alterac Valley"}, {"o", "World PvP"}, {"u", "Duels"}}
local KIND = {}; for _, x in ipairs(T.KINDS) do KIND[x[1]] = x[2] end; function T.kindName(k) return KIND[k] or "?" end
local BG = {b = true, w = true, a = true, d = true, v = true}; local function fits(a, b) return a == b or BG[a] and BG[b] and (a == "b" or b == "b") or false end
local UPTIME, up, upAsked, upGave = 7200, {}, -999, -999
local function live(n) local x = up[n]; return x and x.t > GetTime() and x or nil end
-- the first line is for version 0.70, which only knows battlegrounds
local function upTell() local x = live(C.me()); local m = x and math.max(1, math.floor((x.t - GetTime()) / 60)) or 0; if not x or BG[x.k] then C.send("GUILD", "O;=FB;" .. m) end; C.send("GUILD", "O;=FC;" .. m .. ";" .. (x and x.k or "-")) end
function T.upMe() local x = live(C.me()); return x and x.k or nil end
function T.upFor(k) up[C.me()] = k and k ~= T.upMe() and {t = GetTime() + UPTIME, k = k} or nil; upTell(); C.refresh() end
function T.upAsk() if GetTime() - upAsked < 60 then return end; upAsked = GetTime(); C.send("GUILD", "O;=FB?") end
function T.upList()                          -- {name, kind, minutes left}
  local o, g, me = {}, T.roster(), C.me(); for n in pairs(up) do local x = live(n); if x and (n == me or g[n] and g[n].on) then o[#o + 1] = {n, x.k, math.ceil((x.t - GetTime()) / 60)} end end
  table.sort(o, function(a, b) return a[1] < b[1] end); return o
end
local function inside() local ok, i = pcall(IsInInstance); return ok and i == true end
local function heardUp(who, m, k)
  if who == C.me() or not KIND[k] and m > 0 then return end; local new = not live(who) or up[who].k ~= k; up[who] = m > 0 and {t = GetTime() + math.min(m * 60, UPTIME), k = k} or nil; C.refresh()
  local mine = T.upMe(); if m > 0 and new and mine and fits(mine, k) and not inside() then T.addToast({key = "up", title = C.GOLD .. "You've got company|r", text = C.classed(who, C.classOf(who)) .. C.GRAY .. "\nis up for |r" .. C.WHITE .. KIND[k] .. "|r" .. C.GRAY .. " too|r", lines = 2, time = 12, click = function() T.openRed("up") end}) end
end
function T.bgHeard(who, rest)
  if rest == "=FB?" then if live(C.me()) and GetTime() - upGave > 20 then upGave = GetTime(); C_Timer.After(math.random() * 4, upTell) end; return end
  local m = tonumber(rest:match("^=FB;(%d+)$")); if m then local v = C.db().mates[who]; if not v or T.verNum(v.tv or v.v) < T.verNum("0.71.0") then heardUp(who, m, "b") end; return end
  local m2, k = rest:match("^=FC;(%d+);(%-?%l?)$"); if m2 then heardUp(who, tonumber(m2), k) end
end
function T.upInvite(n) local x = T.roster()[n]; if not x then return end; local fn = C_PartyInfo and C_PartyInfo.InviteUnit or InviteUnit; if IsInGroup() and not UnitIsGroupLeader("player") then return C.say("only the group leader can invite.") end; pcall(fn, x.raw or n); C.say("invited " .. n .. ".") end

---------------------------------------------------------------- kills and battlegrounds of today: counted here, so the PvP side knows who is raking it up, and where
local function day() return math.floor((now() - 14 * 3600) / 86400) end      -- starts at 9 in the morning ET, like the daily reset
local function mineP()                       -- d day, k kills, z = {zone = kills}, b battlegrounds, w won
  local db, me = C.db(), C.me(); if not db or not me then return end; db.pvpme = db.pvpme or {}; local o = db.pvpme[me]; if not o then o = {}; db.pvpme[me] = o end
  if o.d ~= day() then o.d, o.k, o.z, o.b, o.w = day(), 0, {}, 0, 0 end; return o
end
local function kills() if not GetPVPLifetimeStats then return end; local ok, n = pcall(GetPVPLifetimeStats); return ok and plainNum(n) or nil end
local function readKills()
  if not C.active() then return end; local o, n = mineP(), kills(); if not o or not n then return end; local new = o.last and n - o.last or 0; o.last = n
  if new > 0 and new < 1000 then o.k = o.k + new; local z = GetRealZoneText and GetRealZoneText(); if type(z) == "string" and not isSecret(z) and z ~= "" then o.z[z] = (o.z[z] or 0) + new end end
end
local counted = false
local function readEnd()
  local ok, on, kind = pcall(IsInInstance); if not ok or not on or kind ~= "pvp" then counted = false; return end; if counted or not C.active() then return end
  local fine, won = pcall(GetBattlefieldWinner or function() end); if not fine or won == nil or isSecret(won) then return end; counted = true; local o = mineP(); if not o then return end; o.b = o.b + 1
  local side = GetBattlefieldArenaFaction and GetBattlefieldArenaFaction(); if side == nil or isSecret(side) then side = UnitFactionGroup and UnitFactionGroup("player") == "Horde" and 0 or 1 end; if won == side then o.w = o.w + 1 end; C_Timer.After(5, function() T.pvpTell(true) end)
end
function T.pvpDay() readKills(); local o = mineP(); if not o then return end; local z, zk; for n, k in pairs(o.z) do if k > (zk or 0) then z, zk = n, k end end; return {k = o.k, z = z, b = o.b, w = o.w} end
-- the weekly PvP quests, Field of Honor: one opens every week and the old ones stay open. Week 10 isn't known yet
local FIRST, HONOR = 96911, {{"Win 10 duels", "u", 500}, {"Finish 3 battles in Warsong Gulch", "w", 500}, {"Kill 25 players in Warsong Gulch", "w", 500}, {"Finish 3 battles in Arathi Basin", "a", 750}, {"Kill 25 players in Arathi Basin", "a", 750}, {"Finish 3 battles on the Darkspear Islands", "d", 750}, {"Kill 25 players on the Darkspear Islands", "d", 750}, {"Kill 25 players in the Battle Ring, Gurubashi Arena", "o", 1000}, {"Kill 200 players in Alterac Valley", "v", 1000}}
function T.honorText(i) return HONOR[i] end
function T.honorWeek() local api = C_MajorFactions and C_MajorFactions.GetMajorFactionProgressionInfo; local ok, x = pcall(api or function() end, RANKREP); local w = ok and type(x) == "table" and not isSecret(x) and plainNum(x.weekNumber); return math.max(1, math.min(10, w and w > 0 and w or math.floor((now() - 1793714400) / 604800) + 1)) end
function T.honorQuest()                      -- {i = the first one not done, week, done = all of them, text, have, need, on = in your quest log}
  local q = C_QuestLog; if not q or not q.IsQuestFlaggedCompleted or (UnitLevel("player") or 0) < 60 then return end; local week = T.honorWeek()
  for i = 1, week do local ok, did = pcall(q.IsQuestFlaggedCompleted, FIRST + i); if not ok or isSecret(did) then return end
    if not did then local o = {i = i, week = week, info = HONOR[i]}; local a, on = pcall(q.IsOnQuest or function() end, FIRST + i); o.on = a and on == true or false
      if o.on and q.GetQuestObjectives then local b, l = pcall(q.GetQuestObjectives, FIRST + i); local y = b and type(l) == "table" and l[1]; if type(y) == "table" and not isSecret(y.numFulfilled) then o.have, o.need = plainNum(y.numFulfilled), plainNum(y.numRequired) end end; return o end end
  return {i = 0, week = week, done = true}
end
-- "O;=FP;day;kills;place;battlegrounds;won;Field of Honor step": sent when somebody opens the PvP side, and after a battleground. Goes off with the pointless numbers
local pTold, pText, pAsked = -999, "", -999
function T.pvpTell(force)
  if C.db().nofun or not C.active() or GetTime() - pTold < (force and 20 or 120) then return end; local x = T.pvpDay(); if not x then return end; local h = T.honorQuest()
  local t = ("O;=FP;%d;%d;%s;%d;%d;%s"):format(day(), x.k, (x.z or ""):gsub("[;|~%c]", ""):sub(1, 40), x.b, x.w, h and h.i or ""); if t == pText and not force then return end; pTold, pText = GetTime(), t; C.send("GUILD", t)
end
function T.pvpAsk() T.upAsk(); if GetTime() - pAsked < 300 then return end; pAsked = GetTime(); C.send("GUILD", "O;=FP?"); T.pvpTell() end
function T.pvpHeard(who, rest)
  if rest == "=FP?" then C_Timer.After(1 + math.random() * 8, function() pcall(T.pvpTell, true) end); return end
  local d, k, z, b, w, h = rest:match("^=FP;(%d+);(%d+);([^;]*);(%d+);(%d+);(%d*)$"); if not d or who == C.me() then return end; k, b, w = tonumber(k), tonumber(b), tonumber(w); if k > 5000 or b > 200 or w > b then return end
  local db = C.db(); db.pvpd = db.pvpd or {}; db.pvpd[who] = {d = tonumber(d), k = k, z = z ~= "" and z:gsub("|", "") or nil, b = b, w = w, h = tonumber(h), at = now()}; C.refresh()
end
function T.pvpToday()                        -- everybody with something today: {n, k, z, b, w, h}
  local o, g, me = {}, T.roster(), C.me(); local x = T.pvpDay(); if x then local h = T.honorQuest(); o[1] = {n = me, k = x.k, z = x.z, b = x.b, w = x.w, h = h and h.i, at = now()} end
  for n, y in pairs(C.db().pvpd or {}) do if n ~= me and g[n] and y.d == day() then o[#o + 1] = {n = n, k = y.k, z = y.z, b = y.b, w = y.w, h = y.h, at = y.at} elseif now() - y.at > 7 * 86400 then C.db().pvpd[n] = nil end end
  table.sort(o, function(a, b) if a.k ~= b.k then return a.k > b.k end; return a.n < b.n end); return o
end
-- who is in a battleground right now. The guild list of the game shows the zone to everybody
local ZONES = {["Warsong Gulch"] = true, ["Arathi Basin"] = true, ["Darkspear Islands"] = true, ["Alterac Valley"] = true}
function T.inBG() local by, o = {}, {}; for n, x in pairs(T.roster()) do if x.on and x.zone and ZONES[x.zone] then if not by[x.zone] then by[x.zone] = {}; o[#o + 1] = {x.zone, by[x.zone]} end; local l = by[x.zone]; l[#l + 1] = n end end; for _, x in ipairs(o) do table.sort(x[2]) end; table.sort(o, function(a, b) return a[1] < b[1] end); return o end
local f = CreateFrame("Frame"); for _, e in ipairs({"PLAYER_PVP_KILLS_CHANGED", "UPDATE_BATTLEFIELD_STATUS", "UPDATE_BATTLEFIELD_SCORE", "PVP_MATCH_COMPLETE", "PLAYER_ENTERING_WORLD", "PLAYER_LEVEL_UP"}) do pcall(f.RegisterEvent, f, e) end
f:SetScript("OnEvent", function(_, e, level) if not C.db() then return end; if e == "PLAYER_LEVEL_UP" then if level == 60 then C.db().sixty = C.db().sixty or {}; C.db().sixty[C.me() or "?"] = now(); C.changed() end elseif e == "PLAYER_PVP_KILLS_CHANGED" then pcall(readKills) else pcall(readEnd); if e == "PLAYER_ENTERING_WORLD" then C_Timer.After(8, function() pcall(readKills) end) end end end)
function T.sixtySince() local t = C.db().sixty and C.db().sixty[C.me() or "?"]; return t and now() - t < 86400 and t or nil end
C_Timer.After(60 + math.random(1, 60), function() pcall(T.pvpTell) end)
