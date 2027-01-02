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
  {"Warrior of the Night", "times the night called you", "=o1", odd = true}, {"That Kind of Orc", "times you didn't stop clicking", "=o2", odd = true}, {"Personal Space", "times somebody had enough of you", "=o3", odd = true}, {"Woke Somebody Up", "times somebody answered", "=o4", odd = true},
  {"Me Got the Good Stuff", "offers from a friendly troll", "=o5", odd = true}, {"Up Before the Peons", "mornings with the rooster", "=o6", odd = true}, {"Mrglglgl", "rolls that made a murloc dance", "=o7", odd = true}, {"Trust Issues", "warnings about your friends", "=o8", odd = true},
  {"Stared Too Long", "times something stared back", "=o9", odd = true}, {"So Close", "rolls lost by 1", "=o10", odd = true}, {"Bonk", "bonks", "=o11", odd = true},
}
T.FUNLIST = L
local function book() local db = C.db(); db.fun = db.fun or {}; return db.fun end
local function own() local db = C.db(); db.count = db.count or {}; local me = C.me() or "?"; db.count[me] = db.count[me] or {}; return db.count[me] end

---------------------------------------------------------------- counting: emotes, jumps and steps
local EMOTE = {HUG = "hug", KISS = "kiss", BLOW = "kiss", SPIT = "spit", DANCE = "dance", FART = "fart", MOO = "moo", FLIRT = "flirt", TRAIN = "train", LAUGH = "laugh", LOL = "laugh", VIOLIN = "violin", FACEPALM = "facepalm", PALM = "facepalm", CHEER = "cheer", WAVE = "wave"}
local function add(k, n) if C.db() and C.active() then local o = own(); o[k] = (o[k] or 0) + (n or 1) end end
function T.funAdd(k) pcall(add, k) end
-- a few of them stay quiet until you have one yourself
function T.funHas(x) return (own()[x[3]:sub(2)] or 0) > 0 end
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
  if rest:sub(1, 3) == "=FU" or rest:sub(1, 3) == "=FV" or rest:sub(1, 3) == "=FX" then return T.useHeard(who, rest) end
  if rest:sub(1, 3) == "=FI" then return T.matchHeard(who, rest) end; if rest:sub(1, 3) == "=FG" then return T.placeHeard(who, rest) end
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
-- one person's own PvP numbers by what they count ("honorable kills" = 812)
function T.funOf(n) local o, x = {}, n == C.me() and {v = T.funMine()} or book()[n]; for i, y in ipairs(L) do if y.pvp and x then o[y[2]] = x.v[i] end end; return o end
-- the quiet ones of one person: name and number, nothing else
function T.funOdd(n) local o, x = {}, n == C.me() and {v = T.funMine()} or book()[n]; for i, y in ipairs(L) do if y.odd and x and (x.v[i] or 0) > 0 then o[#o + 1] = {y[1], x.v[i]} end end; return o end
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
  local mine = T.upMe(); if m > 0 and new and mine and fits(mine, k) then T.pvpPop({key = "up", title = C.GOLD .. "You've got company|r", text = C.classed(who, C.classOf(who)) .. C.GRAY .. "\nis up for |r" .. C.WHITE .. KIND[k] .. "|r" .. C.GRAY .. " too|r", lines = 2, time = 12, click = function() T.openRed("up") end}) end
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
  if o.d ~= day() then o.d, o.k, o.z, o.b, o.w, o.p = day(), 0, {}, 0, 0, {} end; o.p = o.p or {}; return o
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
  local side = GetBattlefieldArenaFaction and GetBattlefieldArenaFaction(); if side == nil or isSecret(side) then side = UnitFactionGroup and UnitFactionGroup("player") == "Horde" and 0 or 1 end; if won == side then o.w = o.w + 1 end
  local z = GetRealZoneText and GetRealZoneText(); if type(z) == "string" and not isSecret(z) and z ~= "" then local y = o.p[z] or {0, 0}; o.p[z] = y; y[1] = y[1] + 1; if won == side then y[2] = y[2] + 1 end end C_Timer.After(5, function() T.pvpTell(true) end)
end
function T.pvpDay() readKills(); local o = mineP(); if not o then return end; local z, zk; for n, k in pairs(o.z) do if k > (zk or 0) then z, zk = n, k end end; return {k = o.k, z = z, b = o.b, w = o.w} end
-- the weekly PvP quests, Field of Honor: one opens every week and the old ones stay open. Week 10 isn't known yet
local FIRST, HONOR = 96911, {{"Win 10 duels", "u", 500}, {"Finish 3 battles in Warsong Gulch", "w", 500}, {"Kill 25 players in Warsong Gulch", "w", 500}, {"Finish 3 battles in Arathi Basin", "a", 750}, {"Kill 25 players in Arathi Basin", "a", 750}, {"Finish 3 battles on the Darkspear Islands", "d", 750}, {"Kill 25 players on the Darkspear Islands", "d", 750}, {"Kill 25 players in the Battle Ring, Gurubashi Arena", "o", 1000}, {"Kill 200 players in Alterac Valley", "v", 1000}}
function T.honorText(i) return HONOR[i] end
function T.honorWeek() return math.max(1, math.min(10, math.floor((now() - 1793714400) / 604800) + 1)) end      -- by the date: the game's own week number for the ranks is one lower than the quests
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
  local t = ("O;=FP;%d;%d;%s;%d;%d;%s"):format(day(), x.k, (x.z or ""):gsub("[;|~%c]", ""):sub(1, 40), x.b, x.w, h and h.i or ""); if t == pText and not force then return end; pTold, pText = GetTime(), t; C.send("GUILD", t); local p = T.placeText(); if p then C.send("GUILD", p) end
end
function T.pvpAsk() T.upAsk(); if GetTime() - pAsked < 300 then return end; pAsked = GetTime(); C.send("GUILD", "O;=FP?"); T.pvpTell() end
function T.pvpHeard(who, rest)
  if rest == "=FP?" then C_Timer.After(1 + math.random() * 8, function() pcall(T.pvpTell, true); pcall(T.matchTell, true) end); return end
  local d, k, z, b, w, h = rest:match("^=FP;(%d+);(%d+);([^;]*);(%d+);(%d+);(%d*)$"); if not d or who == C.me() then return end; k, b, w = tonumber(k), tonumber(b), tonumber(w); if k > 5000 or b > 200 or w > b then return end
  local db = C.db(); db.pvpd = db.pvpd or {}; local was = db.pvpd[who]; db.pvpd[who] = {p = was and was.d == tonumber(d) and was.p or nil, d = tonumber(d), k = k, z = z ~= "" and z:gsub("|", "") or nil, b = b, w = w, h = tonumber(h), at = now()}; C.refresh()
end
function T.pvpToday()                        -- everybody with something today: {n, k, z, b, w, h}
  local o, g, me = {}, T.roster(), C.me(); local x = T.pvpDay(); if x then local h = T.honorQuest(); o[1] = {n = me, k = x.k, z = x.z, b = x.b, w = x.w, h = h and h.i, at = now()} end
  for n, y in pairs(C.db().pvpd or {}) do if n ~= me and g[n] and y.d == day() then o[#o + 1] = {n = n, k = y.k, z = y.z, b = y.b, w = y.w, h = y.h, at = y.at} elseif now() - y.at > 7 * 86400 then C.db().pvpd[n] = nil end end
  table.sort(o, function(a, b) if a.k ~= b.k then return a.k > b.k end; return a.n < b.n end); return o
end
-- who is in a battleground right now. The guild list of the game shows the zone to everybody
local ZONES = {["Warsong Gulch"] = true, ["Arathi Basin"] = true, ["Darkspear Islands"] = true, ["Alterac Valley"] = true}
function T.inBG() local by, o = {}, {}; for n, x in pairs(T.roster()) do if x.on and x.zone and ZONES[x.zone] then if not by[x.zone] then by[x.zone] = {}; o[#o + 1] = {x.zone, by[x.zone]} end; local l = by[x.zone]; l[#l + 1] = n end end; for _, x in ipairs(o) do table.sort(x[2]) end; table.sort(o, function(a, b) return a[1] < b[1] end); return o end
-- today by battleground. "O;=FG;day;v.318.4.2,a.20.1.0" = letter of the place, kills, played, won
local PLACE, LETTER = {w = "Warsong Gulch", a = "Arathi Basin", d = "Darkspear Islands", v = "Alterac Valley"}, {}; for k, v in pairs(PLACE) do LETTER[v] = k end
function T.placeText()
  local o, l = mineP(), {}; if not o then return end; for k, z in pairs(PLACE) do local y = o.p[z]; if y or o.z[z] then l[#l + 1] = ("%s.%d.%d.%d"):format(k, o.z[z] or 0, y and y[1] or 0, y and y[2] or 0) end end
  table.sort(l); return #l > 0 and "O;=FG;" .. day() .. ";" .. table.concat(l, ",") or nil
end
function T.placeHeard(who, rest)
  local d, t = rest:match("^=FG;(%d+);([%l%d%.,]+)$"); local y = d and who ~= C.me() and (C.db().pvpd or {})[who]; if not y or y.d ~= tonumber(d) then return end
  local p = {}; for k, a, b, w in t:gmatch("(%l)%.(%d+)%.(%d+)%.(%d+)") do a, b, w = tonumber(a), tonumber(b), tonumber(w); if PLACE[k] and a <= 5000 and b <= 200 and w <= b then p[#p + 1] = {PLACE[k], a, b, w} end end; y.p = p; C.refresh()
end
-- {place, kills, played, won} of one person today, most kills first
function T.placesOf(n)
  local o = {}; if n == C.me() then T.pvpDay(); local m = mineP(); for z in pairs(LETTER) do local y = m and m.p[z]; if m and (y or m.z[z]) then o[#o + 1] = {z, m.z[z] or 0, y and y[1] or 0, y and y[2] or 0} end end
  else local y = (C.db().pvpd or {})[n]; for _, x in ipairs(y and y.d == day() and y.p or {}) do o[#o + 1] = x end end
  table.sort(o, function(a, b) if a[2] ~= b[2] then return a[2] > b[2] end; return a[1] < b[1] end); return o
end
-- which guildmates are in the SAME battleground. The guild list only knows the zone, so every copy says who of the guild is in its own group: when it queues, and inside. Nothing of this is saved
-- "O;=FI;letter or -;when the match began, 0 = not inside;name,name"
local side2, mTold, mText, mWait = {}, -999, "", false
local function myMatch()
  local num = GetNumGroupMembers(); if isSecret(num) or not num then num = 0 end; local g, me, l = T.roster(), C.me(), {}
  for i = 1, num do local u = not IsInRaid() and (i == num and "player" or "party" .. i); local n = u == "player" and me or C.short(u and UnitName(u) or not u and (GetRaidRosterInfo(i)) or nil); if n and n ~= me and g[n] then l[#l + 1] = n end end; table.sort(l)
  local ok, on, kind = pcall(IsInInstance); local z = ok and on and kind == "pvp" and GetRealZoneText and GetRealZoneText(); z = type(z) == "string" and not isSecret(z) and LETTER[z] and z or nil
  local ran = z and GetBattlefieldInstanceRunTime and plainNum(GetBattlefieldInstanceRunTime()); return {z = z, run = ran and ran > 0 and math.floor(now() - ran / 1000) or 0, l = l, at = now()}
end
local function queued() for i = 1, 3 do local ok, s = pcall(GetBattlefieldStatus or function() end, i); if ok and not isSecret(s) and (s == "queued" or s == "confirm") then return true end end end
function T.matchTell(force)
  if C.db().nofun or not C.active() then return end; local m = myMatch(); if not m.z and not (#m.l > 0 and queued()) then return end
  local t, size = {}, 0; for _, n in ipairs(m.l) do size = size + #n + 1; if size < 200 then t[#t + 1] = n end end; t = (m.z and LETTER[m.z] or "-") .. ";" .. m.run .. ";" .. table.concat(t, ",")
  if GetTime() - mTold < (force and 20 or 45) or not force and t:gsub(";%d+;", ";") == mText then return end
  mTold = GetTime(); local r = C.send("GUILD", "O;=FI;" .. t); if r == "ok" then mText = t:gsub(";%d+;", ";") elseif not mWait then mWait = true; C_Timer.After(50, function() mWait = false; pcall(T.matchTell) end) end      -- the game can hold messages back in there: try again
end
function T.matchHeard(who, rest)
  local k, run, t = rest:match("^=FI;([%l%-]);(%d+);([^;|]*)$"); run = tonumber(run); if not k or who == C.me() or k ~= "-" and not PLACE[k] then return end
  local l = {}; for n in t:gmatch("[^,]+") do l[#l + 1] = n end; side2[who] = {z = PLACE[k], run = run, l = l, at = now()}; C.refresh()
end
-- {zone, {names}, when it began, sure = they're known to be together}. People nobody has told us about stand together at the end of their zone
function T.matches()
  local o = {}; for _, x in ipairs(T.inBG()) do local z, all, up2, here = x[1], x[2], {}, {}; for _, n in ipairs(all) do up2[n], here[n] = n, true end
    local function top(n) while up2[n] ~= n do n = up2[n] end; return n end; local function join(a, b) a, b = top(a), top(b); if a ~= b then up2[b] = a end end
    local info, runs = {}, {}; for _, n in ipairs(all) do local m = n == C.me() and myMatch() or side2[n]; if m and now() - m.at < 5400 and (not m.z or m.z == z) then info[n] = m; for _, b in ipairs(m.l) do if here[b] then join(n, b); info[b] = info[b] or true end end
        if m.z and m.run > 0 then for _, r in ipairs(runs) do if math.abs(r[2] - m.run) <= 10 then join(r[1], n) end end; runs[#runs + 1] = {n, m.run} end end end
    local by, list, rest2 = {}, {}, {}; for _, n in ipairs(all) do if not info[n] then rest2[#rest2 + 1] = n else local k = top(n); if not by[k] then by[k] = {z, {}, nil, sure = true}; list[#list + 1] = by[k] end; table.insert(by[k][2], n); local m = info[n]; if m ~= true and m.run > 0 then by[k][3] = m.run end end end
    table.sort(list, function(a, b) if #a[2] ~= #b[2] then return #a[2] > #b[2] end; return a[2][1] < b[2][1] end); if #rest2 > 0 then list[#list + 1] = {z, rest2, nil, sure = false, more = #list > 0} end
    for _, y in ipairs(list) do o[#o + 1] = y end end; return o
end
local f = CreateFrame("Frame"); for _, e in ipairs({"GROUP_ROSTER_UPDATE", "PLAYER_PVP_KILLS_CHANGED", "UPDATE_BATTLEFIELD_STATUS", "UPDATE_BATTLEFIELD_SCORE", "PVP_MATCH_COMPLETE", "PLAYER_ENTERING_WORLD", "PLAYER_LEVEL_UP"}) do pcall(f.RegisterEvent, f, e) end
f:SetScript("OnEvent", function(_, e, level) if not C.db() then return end; if e == "PLAYER_LEVEL_UP" then if level == 60 then C.db().sixty = C.db().sixty or {}; C.db().sixty[C.me() or "?"] = now(); C.changed() end elseif e == "PLAYER_PVP_KILLS_CHANGED" then pcall(readKills) elseif e == "GROUP_ROSTER_UPDATE" then pcall(T.matchTell) else pcall(readEnd); pcall(T.matchTell); if e == "PLAYER_ENTERING_WORLD" then C_Timer.After(8, function() pcall(readKills) end) end end end)
function T.sixtySince() local t = C.db().sixty and C.db().sixty[C.me() or "?"]; return t and now() - t < 86400 and t or nil end
C_Timer.After(60 + math.random(1, 60), function() pcall(T.pvpTell) end)

---------------------------------------------------------------- duel tournaments. Anybody can host. The host's copy decides, everybody else's only shows it
-- t = {id, name, host, best = 1 or 3, prize, made, st = "o" open, "r" running, "d" done, "x" called off, rev, p = names, m = matches}. A match: a, b (places in p, 0 = not known yet, -1 = free round), x, y = duels won, w = who won (1 or 2), s seconds, h health left of the winner
local MAXP, sending, seenRev = 32, {}, {}
local function duels() local db = C.db(); db.duels = db.duels or {}; return db.duels end
local function tidy(s, n) return (tostring(s or ""):gsub("[~;,|%c]", ""):gsub("^%s+", ""):gsub("%s+$", ""):sub(1, n)) end
local function pack(t)
  local m = {}; for i, x in ipairs(t.m) do m[i] = table.concat({x.a, x.b, x.x, x.y, x.w or 0, x.s or 0, x.h or 0, x.q or 0}, ".") end
  return table.concat({t.name, t.best, t.prize or "", t.made, t.st, table.concat(t.p, ","), table.concat(m, ";"), t.at or 0, t.ban or ""}, "~")
end
local function unpack2(id, host, rev, text)
  local f = {}; for x in (text .. "~"):gmatch("([^~]*)~") do f[#f + 1] = x end; if #f ~= 9 then return end; local t = {id = id, host = host, rev = rev, name = tidy(f[1], 40), best = f[2] == "1" and 1 or 3, prize = f[3] ~= "" and tidy(f[3], 60) or nil, made = tonumber(f[4]) or 0, st = f[5], p = {}, m = {}, at = tonumber(f[8]) or 0, ban = f[9]:gsub("[^epb]", "")}
  if not t.st:match("^[ordx]$") or t.name == "" then return end; for n in f[6]:gmatch("[^,]+") do if #t.p < MAXP then t.p[#t.p + 1] = tidy(n, 40) end end
  for x in f[7]:gmatch("[^;]+") do local a, b, c, d, w, sec, h, dq = x:match("^(%-?%d+)%.(%-?%d+)%.(%d+)%.(%d+)%.(%d)%.(%d+)%.(%d+)%.([012])$"); if not a then return end; a, b, w = tonumber(a), tonumber(b), tonumber(w); if a > #t.p or b > #t.p then return end; t.m[#t.m + 1] = {a = a, b = b, x = tonumber(c), y = tonumber(d), w = w > 0 and w < 3 and w or nil, s = tonumber(sec) > 0 and tonumber(sec) or nil, h = tonumber(h) > 0 and tonumber(h) or nil, q = dq ~= "0" and tonumber(dq) or nil} end
  if #t.m > 31 then return end; return t
end
local function tell2(t)
  if sending[t.id] then return end; sending[t.id] = true
  C_Timer.After(0.6, function() sending[t.id] = nil; local text = pack(t); local n = math.max(1, math.ceil(#text / 170)); for k = 1, n do C_Timer.After((k - 1) * 0.35, function() C.send("GUILD", ("O;=TD;%s;%d;%d;%d;%s;%s"):format(t.id, t.rev, k, n, t.host, text:sub((k - 1) * 170 + 1, k * 170))) end) end end)
end
local function changed2(t) t.rev = t.rev + 1; tell2(t); C.refresh() end
local function mine2(t) return t and t.host == C.me() end; T.duMine = mine2
function T.duGet(id) return duels()[id] end
function T.duGuest(n) local g = T.roster(); return next(g) ~= nil and not g[n] and n ~= C.me() end
function T.duAll(st)                         -- newest first
  local o, t = {}, now(); for id, x in pairs(duels()) do if x.st == "x" and t - x.made > 86400 or x.st ~= "d" and t - x.made > 3 * 86400 then duels()[id] = nil elseif st:find(x.st, 1, true) then o[#o + 1] = x end end
  table.sort(o, function(a, b) return a.made > b.made end); return o
end
function T.duIn(t, n) for i, x in ipairs(t.p) do if x:lower() == (n or ""):lower() then return i end end end
-- hosting
function T.duHost() local me = C.me(); for _, x in ipairs(T.duAll("or")) do if x.host == me then return x end end; local t = {id = tostring(now()), host = me, name = me:match("^%S+") .. "'s duels", best = 3, made = now(), st = "o", rev = 0, p = {me}, m = {}, at = 0, ban = ""}; duels()[t.id] = t; changed2(t); return t end
function T.duSet(t, k, v) if not mine2(t) then return end; if k == "name" then v = tidy(v, 40); if v == "" then return end elseif k == "prize" then v = tidy(v, 60); if v == "" then v = nil end end; t[k] = v; changed2(t) end
function T.duAdd(t, n) n = tidy(n, 40); if not mine2(t) or t.st ~= "o" then return end; if n == "" then return C.say("target a player first, or type a name.") end; if T.duIn(t, n) then return C.say(n .. " is in already.") end; if #t.p >= MAXP then return C.say("full, " .. MAXP .. " is the most.") end; for g in pairs(T.roster()) do if g:lower() == n:lower() then n = g end end; t.p[#t.p + 1] = n; changed2(t) end
function T.duTarget(t) local ok, is = pcall(UnitIsPlayer, "target"); local n = ok and is == true and C.short(UnitName("target")); T.duAdd(t, n or "") end
function T.duDrop(t, n) local i = T.duIn(t, n); if mine2(t) and t.st == "o" and i then table.remove(t.p, i); changed2(t) end end
function T.duJoin(t, on)
  if t.st ~= "o" then return end; if mine2(t) then if on then T.duAdd(t, C.me()) else T.duDrop(t, C.me()) end; return end
  local h = T.roster()[t.host]; if not h or not h.on then return C.say(t.host .. " has to be online for that.") end; t.asked = on and GetTime() or nil; C.send("GUILD", ("O;=TJ;%s;%d"):format(t.id, on and 1 or 0)); C.refresh()
end
function T.duOff(t) if mine2(t) then t.st = "x"; t.at = now(); changed2(t) end end
-- the bracket: 5 people = 8 places, so three of them get a free round. m holds round 1 first, then round 2 and so on
function T.duRounds(t) local o, k, per = {}, 1, (#t.m + 1) / 2; while per >= 1 do local r = {}; for i = 1, per do r[i] = k; k = k + 1 end; o[#o + 1] = r; per = per / 2 end; return o end
local function onward(t, i)
  local x = t.m[i]; local who = x.w == 1 and x.a or x.w == 2 and x.b or 0; local from, per = 0, (#t.m + 1) / 2; while i > from + per do from = from + per; per = per / 2 end
  if per == 1 then return nil end; local k = from + per + math.ceil((i - from) / 2); return t.m[k], (i - from) % 2 == 1 and "a" or "b", who
end
local function settle(t, i) local n, side, who = onward(t, i); if n then n[side] = who end end
function T.duStart(t)
  if not mine2(t) or t.st ~= "o" then return end; if #t.p < 2 then return C.say("two people at least.") end; for i = #t.p, 2, -1 do local j = math.random(i); t.p[i], t.p[j] = t.p[j], t.p[i] end
  local size = 2; while size < #t.p do size = size * 2 end; t.m = {}; for i = 1, size - 1 do t.m[i] = {a = 0, b = 0, x = 0, y = 0} end; local free, k = size - #t.p, 1
  for i = 1, size / 2 do local m = t.m[i]; m.a = k; k = k + 1; if i <= free then m.b, m.w = -1, 1 else m.b = k; k = k + 1 end end; t.st = "r"; for i = 1, size / 2 do if t.m[i].w then settle(t, i) end end; changed2(t)
end
function T.duReady(x) return x.a > 0 and x.b > 0 and not x.w end
local lastHit = {}
function T.duWon(t, i, side, secs, hp)       -- side 1 or 2 won one duel
  local x = t.m[i]; if not mine2(t) or t.st ~= "r" or not x or not T.duReady(x) then return end; if side == 1 then x.x = x.x + 1 else x.y = x.y + 1 end; x.s, x.h = secs, hp; x.l = side
  if math.max(x.x, x.y) > t.best / 2 then x.w = side; settle(t, i); if i == #t.m then t.st, t.at = "d", now() end end; changed2(t)
end
-- the house rules: what isn't allowed. The addon only tells the host, throwing somebody out is always the host's click
T.DURULES = {{"e", "Engineering"}, {"p", "Potions"}, {"b", "Bandages"}}
function T.duRule(t, k) if not mine2(t) or t.st ~= "o" then return end; if (t.ban or ""):find(k) then t.ban = t.ban:gsub(k, "") else t.ban = (t.ban or "") .. k end; changed2(t) end
function T.duBans(t) local o = {}; for _, x in ipairs(T.DURULES) do if (t.ban or ""):find(x[1]) then o[#o + 1] = x[2]:lower() end end; return #o > 0 and table.concat(o, ", ") or nil end
function T.duOut(t, i, side) local x = t.m[i]; if not mine2(t) or t.st ~= "r" or not x or not T.duReady(x) then return end; x.w, x.q = 3 - side, side; settle(t, i); if i == #t.m then t.st, t.at = "d", now() end; changed2(t) end
local ENG = {"grenade", "bomb", "dynamite", "sapper", "net%-o%-matic", "death ray", "shrink ray", "mind control cap", "rocket boots", "rocket helmet", "harm prevention", "dragon gun", "land mine", "mortar", "battle chicken", " reflector", "target dummy", "seaforium", "dragonling", "cloaking device"}
local POT = {["restore mana"] = true, ["free action"] = true, ["living free action"] = true, ["invulnerability"] = true, ["speed"] = true, ["stoneshield"] = true, ["greater stoneshield"] = true, ["rage"] = true, ["great rage"] = true, ["mighty rage"] = true, ["petrification"] = true, ["cure ailments"] = true}
function T.duKind(n) n = (n or ""):lower(); if n == "first aid" or n:find("bandage") then return "b" end; if n:find("potion") or POT[n] then return "p" end; if n == "living bomb" then return end; for _, w in ipairs(ENG) do if n:find(w) then return "e" end end end
function T.duBack(t, i)                      -- the host takes the last duel of a match back, as long as the next match hasn't started
  local x = t.m[i]; if not mine2(t) or not x or x.x + x.y == 0 and not x.q or t.st == "x" then return end; local n, side = onward(t, i); if x.w and n and (n.x + n.y > 0 or n.w) then return C.say("the next match has started already.") end
  if x.q then x.w, x.q = nil, nil; if n then n[side] = 0 end; if t.st == "d" then t.st, t.at = "r", 0 end; return changed2(t) end
  local s = x.w or x.l or (x.x >= x.y and 1 or 2); if s == 1 and x.x == 0 then s = 2 elseif s == 2 and x.y == 0 then s = 1 end; if s == 1 then x.x = x.x - 1 else x.y = x.y - 1 end; x.w, x.s, x.h, x.l = nil, nil, nil, nil; if n then n[side] = 0 end; if t.st == "d" then t.st, t.at = "r", 0 end; changed2(t)
end
function T.duChamp(t) local x = t.st == "d" and t.m[#t.m]; return x and x.w and t.p[x.w == 1 and x.a or x.b] or nil end
function T.duNext(t, n) local i = T.duIn(t, n); if t.st ~= "r" or not i then return end; for k, x in ipairs(t.m) do if T.duReady(x) and (x.a == i or x.b == i) then return x, t.p[x.a == i and x.b or x.a], k end end end
-- the best of all finished tournaments: {name, duels won, tournaments won}, guildmates only
function T.duBest() local by, o, g = {}, {}, T.roster(); local function add(n, k, v) if n and (g[n] or n == C.me()) then by[n] = by[n] or {n, 0, 0}; by[n][k] = by[n][k] + v end end; for _, t in ipairs(T.duAll("d")) do for _, x in ipairs(t.m) do if x.a > 0 and x.b > 0 then add(t.p[x.a], 2, x.x); add(t.p[x.b], 2, x.y) end end; add(T.duChamp(t), 3, 1) end; for _, x in pairs(by) do if x[2] > 0 then o[#o + 1] = x end end; table.sort(o, function(a, b) if a[3] ~= b[3] then return a[3] > b[3] end; if a[2] ~= b[2] then return a[2] > b[2] end; return a[1] < b[1] end); return o end

-- who won: the game writes it in chat for everybody close by. Whoever stands there tells the host's copy
local function same(a, b) a, b = (a or ""):lower():gsub("[%s%-]", ""), (b or ""):lower():gsub("[%s%-]", ""); return a ~= "" and a == b end
local function sameName(full, seen) if same(full, seen) then return true end; local s = C.short(seen) or seen; return same(full, s) or not s:find(" ") and same(full:match("^%S+"), s) end
local function patternOf(g, plainText) g = type(g) == "string" and g or plainText; local first = g:find("%%2%$s") and g:find("%%1%$s") and g:find("%%2%$s") < g:find("%%1%$s"); local p = g:gsub("%%%d?%$?s", "\1"):gsub("[%^%$%(%)%%%.%[%]%*%+%-%?]", "%%%0"):gsub("\1", "(.+)"); return "^" .. p .. "$", first end
local KO, koFlip = patternOf(DUEL_WINNER_KNOCKOUT, "%1$s has defeated %2$s in a duel"); local FLED, fledFlip = patternOf(DUEL_WINNER_RETREAT, "%2$s has fled from %1$s in a duel")
local COUNT = "^" .. (type(DUEL_COUNTDOWN) == "string" and DUEL_COUNTDOWN or "Duel starting: %d"):gsub("%%d", "\1"):gsub("[%^%$%(%)%%%.%[%]%*%+%-%?]", "%%%0"):gsub("\1", "(%%d+)") .. "$"
local began, heardAt = nil, {}
local function find(w, l) for _, t in ipairs(T.duAll("r")) do for i, x in ipairs(t.m) do if T.duReady(x) then local a, b = t.p[x.a], t.p[x.b]; if sameName(a, w) and sameName(b, l) then return t, i, 1 elseif sameName(b, w) and sameName(a, l) then return t, i, 2 end end end end end
local function result(id, i, side, secs, hp)
  local t = duels()[id]; if not mine2(t) then return end; local k = id .. "/" .. i; local h = lastHit[k]
  if h and GetTime() - h.at < 12 and h.side == side then local x = t.m[i]; if x and (secs and not x.s or hp and not x.h) then x.s, x.h = x.s or secs, x.h or hp; changed2(t) end; return end; lastHit[k] = {at = GetTime(), side = side}; T.duWon(t, i, side, secs, hp)
end
function T.duMyMatch() for _, t in ipairs(T.duAll("r")) do local x, other, k = T.duNext(t, C.me()); if x then return t, x, k, other end end end
local function flag(id, i, side, what) local t = duels()[id]; local x = mine2(t) and t.m[i]; if not x or x.a < 1 or x.b < 1 then return end; x.f = x.f or {}; local k = side .. what; if x.f[k] then return end; x.f[k] = {side, what}; local n = t.p[side == 1 and x.a or x.b]; C.say(C.WARN .. n .. " used " .. what .. "|r in " .. t.name .. ". Open the match to decide."); T.pvpPop({key = "flag" .. id .. i, title = C.WARN .. "Not allowed in this one|r", text = C.classed(n, C.classOf(n)) .. C.GRAY .. " used |r" .. C.WHITE .. what .. "|r", lines = 1, time = 12, click = function() T.openRed("duels"); T.ui.open(function() return T.duelMatchPage(id, i) end) end}); C.refresh() end
-- during my own duel: what I use, and what the one I have targeted uses, if the game shows it
local function onCast(unit, spell)
  if not began or GetTime() < began - 4 or GetTime() > began + 1800 or isSecret(spell) or not spell then return end; local t, x, i, other = T.duMyMatch(); if not t or (t.ban or "") == "" then return end; local n
  if unit == "player" then n = C.me() else local ok, y = pcall(UnitName, "target"); if not ok or isSecret(y) or not sameName(other, C.short(UnitName("target")) or "") then return end; n = other end
  local ok, name = pcall(function() local get = C_Spell and C_Spell.GetSpellName or GetSpellInfo; return (get(spell)) end); if not ok or type(name) ~= "string" or isSecret(name) then return end; local k = T.duKind(name); if not k or not t.ban:find(k) then return end
  local side = t.p[x.a]:lower() == n:lower() and 1 or 2; name = tidy(name, 40); if mine2(t) then flag(t.id, i, side, name) else C.send("GUILD", ("O;=TU;%s;%d;%d;%s"):format(t.id, i, side, name)) end
end
local function onChat(text)
  if isSecret(text) or type(text) ~= "string" then return end; local n = text:match(COUNT); if n then if not began or GetTime() > began + 5 then local t = T.duMyMatch(); local ban = t and T.duBans(t); if ban then C.say(C.GOLD .. t.name .. ":|r not allowed: " .. ban .. ".") end end; began = GetTime() + tonumber(n); return end
  local a, b = text:match(KO); if a and koFlip then a, b = b, a end; if not a then a, b = text:match(FLED); if a and fledFlip then a, b = b, a end end; if not a then return end
  local me = C.me(); local iWon = sameName(me, a); local secs = began and (iWon or sameName(me, b)) and math.floor(GetTime() - began + 0.5) or nil; if secs and (secs < 1 or secs > 3000) then secs = nil end; began = nil
  local hp; if iWon then local h, m = UnitHealth("player"), UnitHealthMax("player"); if not isSecret(h) and not isSecret(m) and (m or 0) > 0 then hp = math.max(1, math.min(100, math.floor(h / m * 100 + 0.5))) end end
  local t, i, side = find(a, b); if not t then return end; if mine2(t) then return result(t.id, i, side, secs, hp) end
  local k = t.id .. "/" .. i; C_Timer.After((secs or hp) and 0.2 or 1 + math.random() * 2, function() if not secs and not hp and heardAt[k] and GetTime() - heardAt[k] < 6 then return end; C.send("GUILD", ("O;=TR;%s;%d;%d;%d;%d"):format(t.id, i, side, secs or 0, hp or 0)) end)
end
function T.pvpPop(x) if C.db().map.nopvppop or inside() then return end; T.addToast(x) end
-- messages: =TD? who has some · =TD the tournament in pieces · =TJ I'm in, or not · =TR somebody won a duel
local got2, askedD, parts2 = {}, -999, {}
function T.duAsk() if GetTime() - askedD < 120 then return end; askedD = GetTime(); C.send("GUILD", "O;=TD?") end
local toldOf, toldTurn = {}, {}
local function arrived(t, old)
  local me = C.me(); if t.st == "o" and not old and now() - t.made < 7200 and not toldOf[t.id] then toldOf[t.id] = true; T.pvpPop({key = "duel" .. t.id, title = C.GOLD .. "Duel tournament!|r", text = C.classed(t.host, C.classOf(t.host)) .. C.GRAY .. " hosts |r" .. C.WHITE .. t.name .. "|r\n" .. C.GRAY .. "Click to join|r", lines = 2, time = 15, click = function() T.openRed("duels"); T.duOpen(t.id) end}) end
  T.duTurn(t)
end
function T.duTurn(t)
  local x, other, k = T.duNext(t, C.me()); if x and not toldTurn[t.id .. k] then toldTurn[t.id .. k] = true; T.pvpPop({key = "turn" .. t.id, title = C.GOLD .. "Your duel is up|r", text = C.GRAY .. "Against |r" .. C.classed(other, C.classOf(other)) .. C.GRAY .. ", best of " .. t.best .. "\n" .. t.name .. "|r", lines = 2, time = 15, click = function() T.openRed("duels"); T.duOpen(t.id) end}) end
end
function T.duHeard(who, rest)
  if rest == "=TD?" then for _, t in ipairs(T.duAll("ord")) do local h = T.roster()[t.host]; local near = now() - math.max(t.made, t.at or 0) < 14 * 86400; if mine2(t) and near then C_Timer.After(math.random() * 2, function() tell2(t) end) elseif near and not (h and h.on) then C_Timer.After(3 + math.random() * 9, function() if (seenRev[t.id] or {}).at and GetTime() - seenRev[t.id].at < 15 then return end; tell2(t) end) end end; return end
  local id, on = rest:match("^=TJ;(%d+);([01])$"); if id then local t = duels()[id]; if mine2(t) and t.st == "o" then local i = T.duIn(t, who); if on == "1" and not i and #t.p < MAXP then t.p[#t.p + 1] = who; changed2(t) elseif on == "0" and i then table.remove(t.p, i); changed2(t) end end; return end
  local rid, i, side, secs, hp = rest:match("^=TR;(%d+);(%d+);([12]);(%d+);(%d+)$"); if rid then heardAt[rid .. "/" .. i] = GetTime(); secs, hp = tonumber(secs), tonumber(hp); result(rid, tonumber(i), tonumber(side), secs > 0 and secs or nil, hp > 0 and hp <= 100 and hp or nil); return end
  local uid, ui, us, what = rest:match("^=TU;(%d+);(%d+);([12]);([^;]+)$"); if uid then local t = duels()[uid]; local x = mine2(t) and t.m[tonumber(ui)]; if x and x.a > 0 and x.b > 0 and (who == t.p[x.a] or who == t.p[x.b]) then flag(uid, tonumber(ui), tonumber(us), tidy(what, 40)) end; return end
  local tid, rev, k, n, host, part = rest:match("^=TD;(%d+);(%d+);(%d+);(%d+);([^;]+);(.*)$"); if not tid then return end; rev, k, n = tonumber(rev), tonumber(k), tonumber(n); if n > 14 or k < 1 or k > n or host == C.me() then return end; seenRev[tid] = {at = GetTime()}
  local old = duels()[tid]; if old and (old.host ~= host or old.rev >= rev) then return end; local key = who .. tid; local g = parts2[key]; if not g or g.rev ~= rev or g.n ~= n then g = {rev = rev, n = n, l = {}}; parts2[key] = g end; g.l[k] = part; for j = 1, n do if not g.l[j] then return end end; parts2[key] = nil
  local t = unpack2(tid, host, rev, table.concat(g.l)); if not t then return end; duels()[tid] = t; arrived(t, old); C.refresh()
end
local e3 = CreateFrame("Frame"); pcall(e3.RegisterUnitEvent, e3, "UNIT_SPELLCAST_SUCCEEDED", "player", "target"); e3:SetScript("OnEvent", function(_, _, unit, _, spell) if began then pcall(onCast, unit, spell) end end)
local e2 = CreateFrame("Frame"); pcall(e2.RegisterEvent, e2, "CHAT_MSG_SYSTEM"); e2:SetScript("OnEvent", function(_, _, text) if C.db() and C.active() and next(duels()) then pcall(onChat, text) end end)
C_Timer.After(45 + math.random() * 30, function() if C.db() and C.active() then pcall(T.duAsk) end end)
---------------------------------------------------------------- sounds (in here and not in a file of its own, so a /reload after an update is enough)
do
-- Everything you can hear. The numbers are the game's own sounds, they are already on your PC. confirm.ogg and cooldown_ready.ogg are the only files, made by us from plain tones.
-- Two switches in Settings: "Menu sounds" (clicks and pages, db.map.nosnd) and "Fun sounds" (rolls, rare drops, our biggest kills, db.map.nofunsnd)
-- id = a sound, file = one sound file of the game, own = ours, at = seconds to wait, stop = cut it off after that many seconds
-- any = one of these at random, never the same twice in a row. row = one after the other, from the start again after a while. voice = somebody talks, so the one before stops
local SND = {
  open = {id = 841, menu = 9}, back = {id = 854, menu = 8}, page = {id = 856, menu = 2}, click = {id = 854, menu = 1}, over = {id = 869},
  me = {id = 44344, menu = 5}, testing = {menu = 6, voice = true, row = {{id = 7094}, {id = 6287}, {id = 6288}, {id = 6289}, {id = 6284}, {id = 6285}, {id = 6286}, {id = 6290}, {id = 7095}}},
  room = {menu = 6, voice = true, any = {{file = 551328}, {file = 551329}, {file = 551330}, {file = 551331}, {file = 551332}}}, raids = {file = 557804, menu = 5, voice = true}, link = {file = 558144, menu = 6, voice = true}, pump = {menu = 5, voice = true, any = {{file = 551772}, {file = 551773}, {file = 555889}}}, sr = {file = 552727, menu = 5, voice = true}, check = {file = 561322, menu = 5, voice = true},
  ask = {menu = 6, fun = true, voice = true, any = {{file = 564185}, {file = 564196}, {file = 564184}, {file = 562906}, {file = 562912}, {file = 562915}}}, night = {file = 551771, menu = 10, fun = true, voice = true}, touch = {file = 559630, menu = 7, fun = true, voice = true}, race = {menu = 6, fun = true, voice = true},
  hello = {menu = 6, voice = true, any = {{file = 562815}, {file = 562814}, {file = 562816}}},
  audit = {id = 12188, menu = 5}, bank = {id = 12188, menu = 5}, price = {id = 891, menu = 5}, used = {id = 891, menu = 5, ["then"] = {file = 550785, at = 0.5}}, make = {id = 316770, menu = 5}, done = {id = 6199}, dead = {id = 8581}, name = {file = 567741}, yes = {own = "confirm.ogg"}, cool = {own = "cooldown_ready.ogg", alert = true}, cds = {own = "cooldown_ready.ogg", menu = 6},
  no = {id = 316775, fun = true}, betray = {id = 8584, fun = true}, win = {id = 316769, fun = true}, party = {id = 8485, fun = true, stop = 4}, one = {id = 2775, fun = true}, woah = {id = 316447, fun = true}, heaven = {id = 316733, fun = true}, crow = {id = 316765, fun = true}}
T.SND = SND
local talking
local function play(s, channel)
  if s.any then local i = math.random(#s.any - (s.last and 1 or 0)); if s.last and i >= s.last then i = i + 1 end; s.last = i; s = {id = s.any[i].id, file = s.any[i].file, voice = s.voice}
  elseif s.row then s.at2 = s.seen and GetTime() - s.seen < 30 and s.at2 % #s.row + 1 or 1; s.seen = GetTime(); s = {id = s.row[s.at2].id, voice = s.voice} end
  if s.voice and talking and StopSound then pcall(StopSound, talking); talking = nil end
  local ok, fine, handle = pcall(function() if s.own then return PlaySoundFile("Interface\\AddOns\\UncappedAddon\\" .. s.own, channel) elseif s.file then return PlaySoundFile(s.file, channel) end; return PlaySound(s.id, channel) end)
  if ok and fine and s.voice then talking = handle end
  if ok and fine and s.stop and handle and StopSound then C_Timer.After(s.stop, function() pcall(StopSound, handle) end) end
  if s["then"] then C_Timer.After(s["then"].at, function() play(s["then"], channel) end) end
end
-- some of them are counted, only when they really played
local ODD = {night = "o1", touch = "o3", race = "o4", ask = "o5", crow = "o6", party = "o7", betray = "o8", dead = "o9", one = "o10", name = "o11"}
function T.snd(k)
  local s, map = SND[k], C.db() and C.db().map; if not s or not map then return end; if s.alert then play(s, "Master") elseif s.fun then if map.nofunsnd then return end; play(s, "Master") else if map.nosnd then return end; play(s, "SFX") end
  if ODD[k] then T.funAdd(ODD[k]) end
end
-- one click, one sound: everything that wants to be heard in the same moment is collected, the most special one wins
local want
function T.tick(k) local s = SND[k]; if not s or s.fun and (not C.db() or C.db().map.nofunsnd) then return end; if want then if (s.menu or 0) > (SND[want].menu or 0) then want = k end; return end; want = k; C_Timer.After(0, function() local w = want; want = nil; T.snd(w) end) end
-- the page that is open says its name while it is drawn. A new name = its sound
local was
function T.pageSound(key, quiet) if key ~= was then was = key; if key and not quiet then local who = key:match("^who (.+)"); if who then T.poked(who) else T.tick((key:match("^%a+"))) end end end end
-- a click in the left menu. again = that page is open already
function T.menuSound(k, again) if k == "testing" or k == "room" then T.tick(k) elseif k == "raids" and not again and math.random(4) == 1 then T.tick("raids") elseif k == "link" and T.needLink() then T.tick("link") end end
local lastOver, lastDead = -9, -99
function T.hoverSound() if GetTime() - lastOver > 0.04 then lastOver = GetTime(); T.snd("over") end end
function T.deadSound() if GetTime() - lastDead > 6 then lastDead = GetTime(); T.snd("dead") end end
local function fighting() return InCombatLockdown() or T.bossFight() and IsInRaid() end
-- people have a voice too, by race: {men, women}. The game's own guild list says who is what, nothing is written down or sent
local RACES = {Orc = {6023, 6029}, Scourge = {6044, 6048}, Troll = {5942, 5954}, Tauren = {6010, 6064}}; T.RACES = RACES
local pokes, calm, mad, lastWho, said, at = {}, -999, -999, nil, 0, {5, 10, 15}
local function voiceOf(n)
  local x = T.roster()[n]; local ok, _, _, _, race, sex = pcall(GetPlayerInfoByGUID, x and x.g or ""); if not ok or C.isSecret(race) or C.isSecret(sex) then return end
  local v = RACES[race or ""]; return v and v[sex == 3 and 2 or 1]
end
-- now and then somebody answers. Whoever keeps clicking gets one annoyed line, later a second one, and only then they've had enough
function T.poked(n)
  local t = GetTime(); if t < mad or fighting() then return end
  pokes[#pokes + 1] = t; while pokes[1] and t - pokes[1] > 90 do table.remove(pokes, 1) end
  local k = #pokes; if k == 1 then said, at = 0, {math.random(4, 6), math.random(9, 11), math.random(14, 17)} end
  if said >= 2 and k >= at[3] then pokes, mad = {}, t + 600; T.tick("touch"); return end
  local must = said == 0 and k >= at[1] or said == 1 and k >= at[2]; if not must and (t < calm or n == lastWho or math.random(10) ~= 1) then lastWho = n; return end
  lastWho = n; local v = voiceOf(n); if v then calm, said = t + 120, said + 1; SND.race.id = v; T.tick("race") end
end
---------------------------------------------------------------- somebody lives in the corner of the Overview
local LIVES, REST = {{id = 6192}, {id = 6196}, {id = 6197}, {file = 558144}, {file = 558133}, {file = 558142}, {file = 558146}}, 3600
local unit, step, last, busy = nil, 0, -999, false
local function move(n) pcall(unit.SetAnimation, unit, n) end
local function dress() pcall(unit.SetDisplayInfo, unit, 10038); move(busy and 69 or 0) end
local function poke()
  local t = GetTime(); if busy or t - last < 0.5 then return end; step = t - last > 60 and 1 or step + 1; last = t
  local s = LIVES[step]; SND.unit = {id = s.id, file = s.file, fun = true, voice = true}; T.snd("unit")
  if step < #LIVES then move(60); C_Timer.After(2.5, function() if last == t and not busy then move(0) end end); return end
  T.funAdd("o2"); busy, step = true, 0; C.db().map.rest = C.now() + REST; unit.b:Hide(); move(69)
  C_Timer.After(5, function() local a = 1; local function fade() a = a - 0.1; if a > 0 then pcall(unit.SetAlpha, unit, a); C_Timer.After(0.05, fade) else busy = false; unit:Hide(); pcall(unit.SetAlpha, unit, 1) end end; fade() end)
end
-- win = our window, room = the corner is free. It never stands on a line
function T.corner(win, room)
  local map = C.db().map; local here = room and not map.nofunsnd and not fighting() and (busy or (map.rest or 0) < C.now()); if not here then if unit and not busy then unit:Hide() elseif unit then unit:SetShown(room) end; return end
  if not unit then
    local ok, f = pcall(CreateFrame, "PlayerModel", nil, win); if not ok or not f then return end; unit = f; f:SetSize(91, 100); f:SetPoint("BOTTOMRIGHT", win, "BOTTOMRIGHT", -20, 12); f:SetFrameLevel(win:GetFrameLevel() + 12); f:Hide(); f:SetScript("OnShow", dress)
    local b = CreateFrame("Button", nil, f); f.b = b; b:SetSize(64, 92); b:SetPoint("BOTTOM", f, "BOTTOM", 0, 4); b:SetFrameLevel(f:GetFrameLevel() + 1); b:SetScript("OnClick", poke)
  end
  if not unit:IsShown() then unit.b:SetShown(not busy); unit:Show(); dress() end
end
function T.askSound() if math.random(40) == 1 and not fighting() then T.tick("ask") end end
local opens = math.random(2, 3)
function T.openSound() local h = tonumber(date("%H")) or 12; if h < 2 or h > 4 or fighting() or not C.db() or C.db().map.nofunsnd then return "open" end; opens = opens - 1; if opens > 0 then return "open" end; opens = math.random(2, 3); return "night" end
---------------------------------------------------------------- hello to somebody new, one line in guild chat. Only when you press it
local joined, joinedAt, hiAt = nil, -999, -999
local e4 = CreateFrame("Frame"); pcall(e4.RegisterEvent, e4, "CHAT_MSG_SYSTEM"); e4:SetScript("OnEvent", function(_, _, text)
  if C.isSecret(text) or type(text) ~= "string" then return end; local form = (ERR_GUILD_JOIN_S or "%s has joined the guild."):gsub("[%(%)%.%+%-%*%?%[%]%^%$]", "%%%0"):gsub("%%%%?s", "(.+)")
  local n = text:match("^" .. form .. "$"); n = n and C.short(n); if n and n ~= C.me() then joined, joinedAt = n, GetTime(); C.refresh() end end)
function T.newbie() return joined and GetTime() - joinedAt < 1800 and joined or nil end
function T.welcomeText() local n = T.newbie(); return "Welcome to <Uncapped>" .. (n and ", " .. n or "") .. "! Join our Discord: https://discord.gg/Yc4UFgWdTS  Get our addon on CurseForge: https://www.curseforge.com/wow/addons/uncapped or GitHub: https://github.com/melonuncapped-jpg/UncappedAddon" end
function T.welcome()
  if T.outside() then return end; if GetTime() - hiAt < 60 then return C.say("You just wrote it. Once a minute is enough.") end
  local write = C_ChatInfo and C_ChatInfo.SendChatMessage or SendChatMessage; local ok = pcall(write, T.welcomeText(), "GUILD"); if not ok then return C.say(C.WARN .. "The game didn't let me write in guild chat right now.|r") end
  hiAt, joined = GetTime(), nil; T.tick("hello"); C.refresh()
end
---------------------------------------------------------------- rolls
function T.rollPressed(v) local roster, pals = T.roster(), false; for _, n in ipairs(v.names or {}) do if n ~= C.me() and roster[n] then pals = true end end; if pals and not v.fake and math.random(5) == 1 then T.snd("betray") end end
-- the end of an item on everybody's own copy. text = "SR + BiS, rolled 54 + 20"
function T.rollEnd(v, who, text)
  local me = C.me(); local a, b = (text or ""):match("rolled (%d+) %+ (%d+)"); a, b = tonumber(a or (text or ""):match("rolled (%d+)")), tonumber(b) or 0; if not who or not a then return end
  if who == me then if b >= 80 then T.snd("party") elseif text:find("^SR %+ BiS") then T.snd("win") end; return end
  local mine = v.got and v.got[me]; if mine and mine + T.plusOf(v.id, me) == a + b - 1 then T.snd("one") end
end
---------------------------------------------------------------- the whole guild hears about it
-- the hardest last bosses. Add new ones here when a new raid comes out
T.HARDEST = {["Umbrinoth"] = true, ["The Wild King"] = true}
local sung = {}
function T.heaven(name, leader) if not T.HARDEST[name] then return end; local k = name .. (leader or ""); if sung[k] and GetTime() - sung[k] < 900 then return end; for o, t in pairs(sung) do if o:sub(1, #name) == name and GetTime() - t < 120 then return end end; sung[k] = GetTime()
  local tries = 0; local function go() tries = tries + 1; if fighting() then if tries < 120 then C_Timer.After(5, go) end; return end; T.snd("heaven") end; C_Timer.After(1, go) end
-- the two drops that make everybody look up
T.WOAH = {[266151] = "Twisted Bough of the World Tree", [280603] = "Mossmane Groverunner"}
local shown = {}
function T.woah(id, boss, leader)
  local n = T.WOAH[id]; if not n or shown[id] and GetTime() - shown[id] < 1800 then return end; shown[id] = GetTime(); n = T.name(id) or n
  local where = "from " .. boss .. ((leader or "") ~= "" and ", in " .. (leader:match("^%S+") or leader) .. "'s raid" or ""); C.say(C.GOLD .. "WOAH!|r |cffa335ee" .. n .. "|r just dropped, " .. where .. ".")
  if fighting() and IsInRaid() then return end; local ok, icon = pcall(function() return C_Item.GetItemIconByID(id) end)
  T.addToast({key = "woah" .. id, snd = "woah", title = "|cffa335ee" .. n .. "|r", text = C.GOLD .. "This just dropped!|r\n" .. C.GRAY .. where .. "|r", icon = ok and icon or nil, lines = 2, time = 12}, true)
end
function T.woahIn(ids, boss, leader) for id in tostring(ids or ""):gmatch("%d+") do T.woah(tonumber(id), boss, leader) end end
---------------------------------------------------------------- the clock
local function clock() C_Timer.After(20, clock); local db = C.db(); if not db or date("%H:%M") ~= "07:00" or db.crow == date("%Y%m%d") or not C.active() or fighting() then return end; db.crow = date("%Y%m%d"); T.snd("crow") end; C_Timer.After(20, clock)
end
