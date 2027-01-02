-- Uncapped Addon: who can make what, crafting cooldowns, the BiS list, the guild list and your own numbers.
-- Recipes are read when YOU open your profession window, and shared with the guild as numbers. Cooldowns stay on this PC.
local ADDON, T = ...
local C = T.core
local GRAY, WHITE, GOOD, WARN, ACCENT, GOLD = C.GRAY, C.WHITE, C.GOOD, C.WARN, C.ACCENT, C.GOLD
local isSecret, now, short = C.isSecret, C.now, C.short
local function call(fn, ...) if not fn then return end; local ok, a, b, c, d = pcall(fn, ...); if ok and not isSecret(a) then return a, b, c, d end end

---------------------------------------------------------------- names and icons of spells and items
local function spellName(id) local n = call(C_Spell and C_Spell.GetSpellName or GetSpellInfo, id); return type(n) == "string" and n or nil end
local function spellIcon(id) return call(C_Spell and C_Spell.GetSpellTexture or GetSpellTexture, id) or 134400 end
T.spellName, T.spellIcon = spellName, spellIcon
function T.name(id) local n = call(C_Item.GetItemNameByID, id); if not n then T.missing = true; local kept = C.db() and C.db().names; n = kept and kept[tonumber(id)] end; return n end
function T.itemIcon(id) return call(C_Item.GetItemIconByID, id) or 134400 end
local SLOT = {INVTYPE_HEAD = "Head", INVTYPE_NECK = "Neck", INVTYPE_SHOULDER = "Shoulders", INVTYPE_CLOAK = "Back", INVTYPE_CHEST = "Chest", INVTYPE_ROBE = "Chest", INVTYPE_WRIST = "Wrist", INVTYPE_HAND = "Hands", INVTYPE_WAIST = "Waist", INVTYPE_LEGS = "Legs", INVTYPE_FEET = "Feet", INVTYPE_FINGER = "Ring", INVTYPE_TRINKET = "Trinket", INVTYPE_WEAPON = "One-hand", INVTYPE_WEAPONMAINHAND = "Main hand", INVTYPE_WEAPONOFFHAND = "Off hand", INVTYPE_HOLDABLE = "Off hand", INVTYPE_SHIELD = "Shield", INVTYPE_2HWEAPON = "Two-hand", INVTYPE_RANGED = "Ranged", INVTYPE_RANGEDRIGHT = "Ranged", INVTYPE_THROWN = "Ranged", INVTYPE_RELIC = "Relic"}
local ORDER = {}; for i, n in ipairs({"Head", "Neck", "Shoulders", "Back", "Chest", "Wrist", "Hands", "Waist", "Legs", "Feet", "Ring", "Trinket", "Main hand", "One-hand", "Two-hand", "Off hand", "Shield", "Ranged", "Relic"}) do ORDER[n] = i end
function T.slot(id) local ok, _, _, _, loc = pcall(C_Item.GetItemInfoInstant, id); return ok and not isSecret(loc) and SLOT[loc] or "" end
-- the game only knows the names of items it has seen. Ask for the ones a search can find, a few at a time
function T.preload()
  if T.loaded then return end; T.loaded = true; T.nameless(); local want, seen = {}, {}
  local function add(id) id = tonumber(id); if id and not seen[id] and not T.name(id) then seen[id] = true; want[#want + 1] = id end end
  for id in pairs((T.bis() or {}).items or {}) do add(id) end; for _, c in pairs(C.db().mates) do for id in (c.ge or ""):gmatch("%d+:(%d+)") do add(id) end end
  if C.me() then for id in (C.unpackCard(C.myCard()).ge or ""):gmatch("%d+:(%d+)") do add(id) end end
  local i = 0; local function step() for _ = 1, 40 do i = i + 1; if not want[i] then C.refresh(); return end; call(C_Item.RequestLoadItemDataByID, want[i]) end; C_Timer.After(0.5, step) end; step()
end

---------------------------------------------------------------- the guild, from the game's own list
local roster, rosterAt, listed = {}, -999, {}
function T.roster()
  if GetTime() - rosterAt < 10 then return roster end; rosterAt = GetTime(); call(C_GuildInfo and C_GuildInfo.GuildRoster or GuildRoster); local o = {}
  for i = 1, call(GetNumGuildMembers) or 0 do
    local raw, title, rank, level, _, zone, _, _, online, _, class = GetGuildRosterInfo(i); local n = not isSecret(raw) and short(raw)
    if n and not isSecret(online) then
      local x = {n = n, raw = raw, rank = not isSecret(rank) and rank or 99, title = not isSecret(title) and type(title) == "string" and title or nil, level = not isSecret(level) and level or 0, zone = not isSecret(zone) and zone or nil, on = online and true or false, c = not isSecret(class) and class or nil}; local id = select(17, GetGuildRosterInfo(i)); if not isSecret(id) and type(id) == "string" then x.g = id end
      if not x.on then local y, m, d, h = call(GetGuildRosterLastOnline, i); if y then x.ago = ((y * 12 + m) * 30 + d) * 24 + h end end; o[n] = x
    end
  end
  if next(o) then roster = o end; return roster
end
if GuildRoster or C_GuildInfo then call(C_GuildInfo and C_GuildInfo.GuildRoster or GuildRoster) end
function T.ago(h) if not h then return "" end; return h < 1 and "just now" or h < 24 and h .. "h" or h < 24 * 60 and math.floor(h / 24) .. "d" or math.floor(h / 720) .. "mo" end
function T.jobsOf(n)
  local db, c, o = C.db(), n == C.me() and C.unpackCard(C.myCard()) or C.db().mates[n], {}
  if c and c.j then for j, r in c.j:gmatch("([^:,]+):(%d+)") do o[#o + 1] = {j, tonumber(r)} end
  else if GetTime() - (listed.at or -999) > 300 then listed = {at = GetTime(), g = call(C.guildList) or {}} end; local m = listed.g[n]; if m then if m.a then o[#o + 1] = {m.a} end; if m.b then o[#o + 1] = {m.b} end end end
  return o
end
local SPEC = {Protection = "Prot", Discipline = "Disc", Restoration = "Resto", Marksmanship = "MM", ["Beast Mastery"] = "BM", Assassination = "Assa", Retribution = "Ret", Destruction = "Destro", Affliction = "Affli", Demonology = "Demo", Enhancement = "Enh", Elemental = "Ele", Balance = "Boomkin"}
-- what everybody calls them. Only for showing: the lists and the website keep the real name
function T.nick(s) return s and (s:gsub("Balance Druid", "Boomkin"):gsub("Boomkin Druid", "Boomkin")) or nil end
function T.nickFull(s) return s == "Balance Druid" and "Balance Druid (Boomkin)" or s end
local ALSO = {["Balance Druid"] = "moonkin boomie", ["Feral Tank Druid"] = "bear", ["Feral DPS Druid"] = "cat kitty", ["Restoration Druid"] = "rdruid tree", ["Shadow Priest"] = "spriest", ["Holy Priest"] = "hpriest", ["Holy Paladin"] = "hpal hpally", ["Protection Paladin"] = "prot pally", ["Retribution Paladin"] = "ret pally", ["Restoration Shaman"] = "rsham rshaman", ["Enhancement Shaman"] = "enhance"}
function T.specOf(n) local b = T.bis(); local full = b and b.who[n]; if full then local s = full:match("^(.*) %a+$") or full; return SPEC[s] or s, full end; local c = n == C.me() and C.unpackCard(C.myCard()) or C.db().mates[n]; if n == C.me() then local own = (C.db().map.spec or {})[n]; if own then local s = own:match("^(.*) %a+$") or own; return SPEC[s] or s, own end end; local pf = T.playsFull and T.playsFull(n); if pf then local s = pf:match("^(.*) %a+$") or pf; return SPEC[s] or s, pf end; if c and c.sp then return SPEC[c.sp] or c.sp end end
-- the specs of your class on the BiS list, and is this character on the raid roster (then the site knows the spec)
function T.mySpecs() local _, c = UnitClass("player"); local o = {}; if type(c) ~= "string" or C.isSecret(c) then return o end; c = " " .. c:sub(1, 1) .. c:sub(2):lower(); for _, s in ipairs((T.bis() or {}).specs or {}) do if s:sub(-#c) == c then o[#o + 1] = s end end; table.sort(o); return o end
function T.onRoster() local b = T.bis(); return b and b.who[C.me()] ~= nil or false end

---------------------------------------------------------------- recipes
-- db.recipes["Name/E"] = {t = minute it was read, r = skill, ids = "base 36 steps"}
local PROF = {[171] = "A", [164] = "B", [333] = "E", [202] = "G", [165] = "L", [197] = "T", [185] = "C", [186] = "M"}
local LETTER = {A = "Alchemy", B = "Blacksmithing", E = "Enchanting", G = "Engineering", L = "Leatherworking", T = "Tailoring", C = "Cooking", M = "Mining"}
local BYNAME = {}; for k, v in pairs(LETTER) do BYNAME[v] = k end
T.LETTER = LETTER
local DIGIT = "0123456789abcdefghijklmnopqrstuvwxyz"
local function b36(n) local s = ""; repeat local d = n % 36; s = DIGIT:sub(d + 1, d + 1) .. s; n = math.floor(n / 36) until n == 0; return s end
local function packIds(ids) table.sort(ids); local o, last = {}, 0; for i, id in ipairs(ids) do o[i] = b36(id - last); last = id end; return table.concat(o, ".") end
local function unpackIds(t) local o, last = {}, 0; for x in t:gmatch("[^%.]+") do last = last + (tonumber(x, 36) or 0); o[#o + 1] = last end; return o end
local makers, names, stamp = nil, {}, 0      -- makers[recipe] = {"Name", ...}
local function changed() makers = nil; stamp = stamp + 1; C.refresh() end
function T.makers()
  if makers then return makers end; makers = {}
  for key, x in pairs(C.db().recipes) do local n = key:match("^(.*)/"); for _, id in ipairs(unpackIds(x.ids)) do local m = makers[id]; if not m then m = {p = key:match("/(.*)$")}; makers[id] = m end; m[#m + 1] = n end end
  return makers
end
-- the game only knows a name once it has loaded the spell. Ask the profession system too, and request what is missing
local requested = {}
function T.recipeName(id)
  local n = names[id]; if n then return n end; n = spellName(id); if n == "" then n = nil end
  if not n and C_TradeSkillUI and C_TradeSkillUI.GetRecipeInfo then local r = call(C_TradeSkillUI.GetRecipeInfo, id); if type(r) == "table" and not isSecret(r.name) and type(r.name) == "string" and r.name ~= "" then n = r.name end end
  if not n and not requested[id] then requested[id] = true; call(C_Spell and C_Spell.RequestLoadSpellData, id) end
  names[id] = n; return n
end
-- the picture of what it makes. The spell itself often only has a plain one
local icons = {}
function T.recipeIcon(id)
  if icons[id] then return icons[id] end; local U, pic = C_TradeSkillUI, nil
  if U then local link = call(U.GetRecipeItemLink, id); local it = type(link) == "string" and tonumber(link:match("item:(%d+)")); if it then pic = call(C_Item.GetItemIconByID, it) end
    if not pic then local r = call(U.GetRecipeInfo, id); if type(r) == "table" and not isSecret(r.icon) and r.icon and r.icon ~= 0 then pic = r.icon end end end
  if pic then icons[id] = pic end; return pic or spellIcon(id)
end
function T.nameless() local n = 0; for id in pairs(T.makers()) do if not T.recipeName(id) then n = n + 1 end end; return n end
function T.skill(n, p) local x = C.db().recipes[n .. "/" .. p]; return x and x.r or 0 end
-- recipes whose name has the text in it: best match first
function T.recipes(q)
  q = q:lower(); local o = {}
  for id, m in pairs(T.makers()) do local n = T.recipeName(id); local at = n and T.match(q, n); if at then o[#o + 1] = {id = id, n = n, m = m, s = (at == 0 and 0 or at <= 2 and n:lower():find("%f[%a]" .. q:gsub("%p", "%%%0") .. "%f[%A]") and 1 or at + 1) * 1000 + #n} end end
  table.sort(o, function(a, b) if a.s ~= b.s then return a.s < b.s end; return a.id < b.id end); return o
end
-- same profession, recipe list known, but this one isn't on it
function T.without(id, p) local has, o = {}, {}; for _, n in ipairs(T.makers()[id] or {}) do has[n] = true end; for key in pairs(C.db().recipes) do local n, q = key:match("^(.*)/(.*)$"); if q == p and not has[n] then o[#o + 1] = n end end; table.sort(o); return o end
function T.crafters(id)
  local g, o = T.roster(), {}; for _, n in ipairs(T.makers()[id] or {}) do local x = g[n]; o[#o + 1] = {n = n, on = x and x.on or n == C.me(), zone = x and x.zone, ago = x and x.ago, raw = x and x.raw or n} end
  table.sort(o, function(a, b) if a.on ~= b.on then return a.on end; return a.n < b.n end); return o
end
local fewer = {}
local function keepRecipes(p, rank, ids)
  local me, db = C.me(), C.db(); if not me or not p or #ids == 0 then return end; local key, text = me .. "/" .. p, packIds(ids); local old = db.recipes[key]
  if old and old.ids == text and old.r == rank then return end
  if old and #unpackIds(old.ids) > #ids and fewer[key] ~= #ids then fewer[key] = #ids; return end         -- the game fills the list bit by bit: believe a shorter list only the second time
  if not old then C.say("read " .. #ids .. " " .. LETTER[p] .. " recipes. The guild can find them in the search now.") end
  db.recipes[key] = {t = math.floor(now() / 60), r = rank or 0, ids = text}; changed(); if C.active() then C_Timer.After(math.random(4, 15), function() T.givePage(key) end) end
end
local function keepCooldown(id, left) local me = C.me(); local mine = C.db().cd[me] or {}; if left and left > 0 then mine[id] = math.floor(now() + left) elseif mine[id] and mine[id] > now() + 5 then mine[id] = now() end; if next(mine) then C.db().cd[me] = mine end end
local function yes(fn) local v = call(fn); return v and true or false end
function T.readRecipes()
  if not C.me() or InCombatLockdown() then return end
  local ids, p, rank, how, seen = {}, nil, 0, "none", "no profession"
  local U = C_TradeSkillUI
  if U and U.GetAllRecipeIDs and U.GetRecipeInfo then
    how = "new"; if yes(U.IsTradeSkillLinked) or yes(U.IsTradeSkillGuild) or yes(U.IsTradeSkillGuildMember) or yes(U.IsNPCCrafting) then C.save("Recipes in my profession window", "empty", "somebody else's list" .. (yes(U.IsTradeSkillLinked) and ", linked" or "") .. (yes(U.IsTradeSkillGuild) and ", guild" or "") .. (yes(U.IsNPCCrafting) and ", npc" or "")); return end                  -- somebody else's list
    local info = call(U.GetBaseProfessionInfo); if type(info) == "table" then p = PROF[info.professionID] or PROF[info.parentProfessionID or 0] or BYNAME[info.professionName or ""] or BYNAME[info.parentProfessionName or ""]; rank = info.skillLevel or 0; seen = tostring(info.professionName) .. " " .. tostring(info.professionID) end
    local child = call(U.GetChildProfessionInfo); if type(child) == "table" then p = p or PROF[child.professionID] or PROF[child.parentProfessionID or 0] or BYNAME[child.professionName or ""] or BYNAME[child.parentProfessionName or ""]; rank = math.max(rank, child.skillLevel or 0) end
    for _, id in ipairs(call(U.GetAllRecipeIDs) or {}) do local r = call(U.GetRecipeInfo, id); if type(r) == "table" and not isSecret(r.learned) and r.learned then ids[#ids + 1] = id; if not isSecret(r.name) and type(r.name) == "string" then names[id] = r.name end; local left = call(U.GetRecipeCooldown, id); keepCooldown(id, type(left) == "number" and left or 0) end end
  end
  if #ids == 0 and GetNumTradeSkills and GetTradeSkillRecipeLink then
    how = "old"; if yes(IsTradeSkillLinked) then return end; local name, r = call(GetTradeSkillLine); p, rank = BYNAME[name or ""], r or 0
    for i = 1, call(GetNumTradeSkills) or 0 do local _, kind = call(GetTradeSkillInfo, i); local link = kind ~= "header" and call(GetTradeSkillRecipeLink, i); local id = type(link) == "string" and tonumber(link:match("enchant:(%d+)") or link:match("spell:(%d+)")); if id then ids[#ids + 1] = id; keepCooldown(id, call(GetTradeSkillCooldown, i) or 0) end end
  end
  if #ids == 0 and GetNumCrafts and GetCraftRecipeLink then
    how = "craft"; local name, r = call(GetCraftDisplaySkillLine); p, rank = BYNAME[name or ""], r or 0
    for i = 1, call(GetNumCrafts) or 0 do local link = call(GetCraftRecipeLink, i); local id = type(link) == "string" and tonumber(link:match("enchant:(%d+)")); if id then ids[#ids + 1] = id end end
  end
  C.save("Recipes in my profession window", #ids > 0 and "ok" or "empty", #ids .. " known, " .. seen .. ", way: " .. how .. ", without a name: " .. T.nameless())
  -- the list can be late: look again a few times while the window is open
  if #ids == 0 and (T.tries or 0) < 5 then T.tries = (T.tries or 0) + 1; C_Timer.After(2, function() pcall(T.readRecipes) end) elseif #ids > 0 then T.tries = 0 end
  if p and rank == 0 then for _, j in ipairs(T.jobsOf(C.me())) do if j[1] == LETTER[p] then rank = j[2] or 0 end end end
  if T.learnMats and how == "new" then pcall(T.learnMats, ids) end; keepRecipes(p, rank, ids); C.refresh()
end
-- your crafting cooldowns, this character only
function T.cooldowns()
  -- of all your characters on this PC, this one first when two are ready at the same time
  local o, me = {}, C.me() or ""; for who, l in pairs(C.db() and C.db().cd or {}) do for id, at in pairs(l) do local n = T.recipeName(id); if n then o[#o + 1] = {name = n, id = id, who = who, ready = at <= now(), left = math.max(0, at - now()), other = who ~= me} end end end
  table.sort(o, function(a, b) if a.left ~= b.left then return a.left < b.left end; if a.other ~= b.other then return not a.other end; if a.name ~= b.name then return a.name < b.name end; return a.who < b.who end); return o
end
-- a crafting cooldown of any of your characters is ready: our own sound and one chat line per character. Waits while you're in a raid, a dungeon or a fight
-- db.cdSaid["Name/recipe"] = {the cooldown, when it was said}: once per cooldown, and again when you log in half a day later and it's still not used
function T.cdTell(login)
  local db = C.db(); if not db or not C.me() or not C.active() or db.map.nocd or IsInInstance() or InCombatLockdown() then return false end; db.cdSaid = db.cdSaid or {}; local t, by, order, keep = now(), {}, {}, {}
  for _, x in ipairs(T.cooldowns()) do local k, at = x.who .. "/" .. x.id, db.cd[x.who][x.id]; local was = db.cdSaid[k]; if x.ready then local old = was and was[1] == at; keep[k] = old and was or {at, 0}
    if not old or login and t - was[2] > 12 * 3600 then keep[k] = {at, t}; if not by[x.who] then by[x.who] = {}; order[#order + 1] = x.who end; local n = x.name:find("^Transmute") and "Transmute" or x.name; local seen; for _, y in ipairs(by[x.who]) do seen = seen or y == n end; if not seen then table.insert(by[x.who], n) end end end end
  db.cdSaid = keep; if #order == 0 then return true end; T.snd("cool")
  for i, n in ipairs(order) do if i <= 6 then C.say(GOOD .. (#by[n] == 1 and "Cooldown ready|r for " or "Cooldowns ready|r for ") .. C.classed(n, C.classOf(n)) .. ": " .. WHITE .. table.concat(by[n], ", ") .. "|r") end end
  if #order > 6 then C.say("and for " .. #order - 6 .. " more. Overview, Cooldowns has them all.") end; return true
end
do local first = true; local function look() local ok, done = pcall(T.cdTell, first); if ok and done then first = false end; C_Timer.After(20, look) end; C_Timer.After(15, look) end
function T.wait(s) s = math.max(0, s); local d, h, m = math.floor(s / 86400), math.floor(s / 3600) % 24, math.floor(s / 60) % 60; return d > 0 and d .. "d " .. h .. "h" or h > 0 and h .. "h " .. m .. "m" or m .. "m" end

---------------------------------------------------------------- the BiS list, from uncapped.win
-- UNB1~made~specs~bosses~name:spec~item:boss:spec+tier, then + and the side grades (copies before 0.26 skip those)~checksum. Officers paste it, their copies pass it on.
local parsed
local function readBis(text)
  local body, sum = text:match("^(UNB1~.*)~(%d+)$"); if not body or C.checksum(body) ~= tonumber(sum) then return nil end
  local f = {}; for x in (body .. "~"):gmatch("([^~]*)~") do f[#f + 1] = x end; if #f ~= 6 then return nil end
  local b = {made = tonumber(f[2]) or 0, text = text, specs = {}, items = {}, who = {}}; for x in f[3]:gmatch("[^,]+") do b.specs[#b.specs + 1] = x end
  local places = {}; for x in (f[4] .. ";"):gmatch("([^;]*);") do local raid, boss = x:match("^(.-)%^(.*)$"); places[#places + 1] = {raid or x, boss or ""} end
  for n, k in f[5]:gmatch("([^:,]+):(%d+)") do b.who[n] = b.specs[k + 1] end; b.link = {}; for n in f[5]:gmatch("([^:,]+):%d+%*") do b.link[n] = true end; b.off = {}; for n, k in f[5]:gmatch("([^:,]+):%d+%*?/(%d+)") do b.off[n] = b.specs[k + 1] end      -- /number = off-spec, * = connected to Discord on uncapped.win
  for id, p, list, side, why in f[6]:gmatch("(%w+):(%d+):(%w*)%+?(%w*)!?(%w*)") do local x, i = {place = places[p + 1] or {"", ""}, s = {}, y = {}}, 0; for k, t in (list .. side):gmatch("(%d+)(%a)") do local s = b.specs[k + 1] or "?"; x.s[s] = t; local y = why:sub(i * 2 + 1, i * 2 + 2); i = i + 1; if #y == 2 then x.y[s] = y end end; b.items[tonumber(id, 36)] = x end
  if next(b.items) then b.items[18422] = b.items[18422] or {place = {"Onyxia's Lair", "Onyxia"}, s = {}} end      -- the head itself is on nobody's list, what you get for it is
  return b
end
function T.bis() local db = C.db(); if not db or not db.bis then return nil end; if not parsed or parsed.text ~= db.bis.text then parsed = readBis(db.bis.text); local n = 0; for _ in pairs(parsed and parsed.items or {}) do n = n + 1 end; if n < T.leastBis then parsed, db.bis = nil, nil; return nil end end; return parsed end      -- an empty list from before 0.23.1 is thrown away
T.leastBis = 100                              -- a list this short is a broken copy, never replace a good one with it
local function keepBis(text, by) local b = readBis(text); if not b then return nil end; local n = 0; for _ in pairs(b.items) do n = n + 1 end; if n < T.leastBis then return "empty" end; local db = C.db(); if db.bis and db.bis.made >= b.made then return false end
  local same = db.bis and db.bis.text:gsub("^UNB1~%d+", ""):gsub("~%d+$", "") == text:gsub("^UNB1~%d+", ""):gsub("~%d+$", ""); db.bis = {text = text, made = b.made, by = by}; T.loaded = nil; changed(); return true, same, b end
-- this version brings a list along (List.lua). It only counts when it is newer than the one you have
function T.unpackShipped() local db, made = C.db(), T.shipped and tonumber(T.shipped:match("^UNB1~(%d+)~")); if made and db and not (db.bis and db.bis.made >= made) then keepBis(T.shipped, "this version") end; pcall(T.cleanMeters); if T.jeeves then pcall(T.jeeves) end end
function T.jeevesBis(text) return keepBis(text, "Jeeves") end
function T.pasteBis(text)
  if not C.isOfficer(C.me()) then return "Only officers can load the BiS list." end; text = text:match("UNB1~.*~%d+"); if not text then return "Part of the BiS list is missing. Copy it again." end
  local new, same, b = keepBis(text, C.me()); if new == "empty" then return "The BiS list in that text is empty, so I kept the one you have. Reload uncapped.win and copy again." elseif new == nil then return "Part of the BiS list is missing. Copy it again." elseif not new then return "You already have this BiS list or a newer one." end
  local n = 0; for _ in pairs(b.items) do n = n + 1 end; C_Timer.After(3, function() T.givePage("=bis"); T.tellIndex() end); return "BiS list loaded, " .. n .. " items" .. (same and ", nothing new" or "") .. ". Everyone online has it in a few minutes, just stay logged in."
end
local TIER, BETTER = {b = "BiS", s = "Strong", g = "Side grade", p = "Pre-raid"}, {b = 1, s = 2, g = 3, p = 4}
-- raid → bosses → drops. Tier tokens count for the boss that drops them. Bosses in the order they were killed in the guild's raids
local RAIDS = {"Hyjal Summit", "Barrow Deeps", "Onyxia's Lair"}; T.RAIDS = RAIDS
local ALIAS = {["Kathris the Haunted"] = "Kathris", ["Dreambound Cache"] = "Nythus the Dreambound", ["Not on Wowhead yet"] = "Boss not known yet", ["Barrow Deeps"] = "Boss not known yet", ["Boss not named yet"] = "Boss not known yet", ["Ravus and Darlissa"] = "Ravus"}
local function bossName(n) n = n:gsub("%s*%b()", ""):gsub(" / .*$", ""):match("^%s*(.-)%s*$"); return ALIAS[n] or n end
-- the game calls the fight with Ravus and Darlissa "Torment of the Sayaad", the loot lists use their names
local SAYAAD = {ravus = true, darlissa = true}
local ALIAS = {["priestess of the eclipse"] = "anara chillwind", ["sylvestris and stormwraith"] = "sylvestris dusksong"}      -- the fight has another name than the one who drops
local function sameBoss(a, b) a, b = a:lower(), b:lower(); a, b = ALIAS[a] or a, ALIAS[b] or b; if a:find("sayaad", 1, true) then a, b = b, a end; if b:find("sayaad", 1, true) then return SAYAAD[a:match("^%a+") or ""] or a:find("sayaad", 1, true) ~= nil end; return a == b or a:find(b, 1, true) ~= nil or b:find(a, 1, true) ~= nil end; T.sameBoss = sameBoss
local journal
function T.journal(raid)
  local b = T.bis(); if not b then return {} end; if not journal or journal.b ~= b then journal = {b = b} end; if journal[raid] then return journal[raid] end
  local list, by, order = {}, {}, {}
  for id, x in pairs(b.items) do if x.place[1] == raid then local n = bossName(x.place[2]); local o = by[n]; if not o then o = {n = n, ids = {}}; by[n] = o; list[#list + 1] = o end; o.ids[#o.ids + 1] = id end end
  local best; for _, r in ipairs(C.db().raids) do if T.sameRaid(r.raid, raid) and (not best or #r.bosses > #best.bosses) then best = r end end
  for _, x in pairs(C.db().site) do local ok, r = pcall(C.unpackRaid, x); if ok and r and T.sameRaid(r.raid, raid) and (not best or #r.bosses > #best.bosses) then best = r end end
  for i, k in ipairs(best and best.bosses or {}) do for _, o in ipairs(list) do if not order[o.n] and sameBoss(o.n, k.name) then order[o.n] = i end end end
  local last = {["Trash"] = 900, ["Boss not known yet"] = 901}; table.sort(list, function(p, q) local x, y = last[p.n] or order[p.n] or 500, last[q.n] or order[q.n] or 500; if x ~= y then return x < y end; return p.n < q.n end); journal[raid] = list; return list
end
-- the list has the finished tier pieces, the boss drops the token: "Corrupted Helm of the Sentinel" counts for everyone whose tier helm is on the list
local FAMILY = {Harbinger = "Warrior Shaman Warlock", Sentinel = "Paladin Rogue Priest", Warden = "Hunter Mage Druid"}
local PIECE = {Helm = "Head", Pauldrons = "Shoulders", Chestguard = "Chest", Gloves = "Hands", Leggings = "Legs", Boots = "Feet"}
local HEAD, REWARDS = {[18422] = true, [18423] = true}, {18404, 18406, 18403}      -- Head of Onyxia (Horde, Alliance) · Tooth Pendant, Blood Talisman, Dragonslayer's Signet
function T.entry(id)
  local b = T.bis(); local x = b and b.items[id]; if not x or next(x.s) then return x end; b.tokens = b.tokens or {}; if b.tokens[id] then return b.tokens[id] end
  if HEAD[id] then                             -- Onyxia's head is a quest: you pick one of three rewards, the best one counts for each spec
    local o = {place = x.place, s = {}, piece = {}}; for _, i in ipairs(REWARDS) do for s, t in pairs((b.items[i] or {s = {}}).s) do if t ~= "p" and (not o.s[s] or BETTER[t] < BETTER[o.s[s]]) then o.s[s], o.piece[s] = t, i end end end; b.tokens[id] = o; return o end
  local slot, family = (T.name(id) or ""):match("^Corrupted (%a+) of the (%a+)"); slot, family = PIECE[slot or ""], FAMILY[family or ""]; if not slot or not family then return x end
  local o = {place = x.place, s = {}, piece = {}}
  for i, y in pairs(b.items) do if y.place[1] == x.place[1] and y.place[2]:lower():find("token", 1, true) and T.slot(i) == slot then for s, t in pairs(y.s) do if family:find(s:match("(%a+)$") or "?", 1, true) and (not o.s[s] or BETTER[t] < BETTER[o.s[s]]) then o.s[s], o.piece[s] = t, i end end end end
  if next(o.s) then b.tokens[id] = o end; return o
end
-- what a drop is for me: b = BiS, s = Strong, g = side grade, nil. And if I have it already
function T.forMe(id) local _, full = T.specOf(C.me()); local x = T.entry(id); local t = x and full and x.s[full] or nil; return t ~= "p" and t or nil, T.have and (T.have(id) or t and x.piece and T.have(x.piece[full])) or nil end
function T.countBis(ids) local n, own, strong, side = 0, 0, 0, 0; for _, id in ipairs(ids) do local t, have = T.forMe(id); if t == "b" then n = n + 1; if have then own = own + 1 end elseif t == "s" and not have then strong = strong + 1 elseif t == "g" and not have then side = side + 1 end end; return n, own, strong, side end
T.TIER = TIER
-- the same for the off-spec on the roster. Only BiS and Strong count there, like in the loot rules
function T.forOff(id) local off = T.offOf and T.offOf(C.me()); local x = off and T.entry(id); local t = x and x.s[off]; if t == "b" or t == "s" then return t, off end end
-- "BiS: Disc Priest, ..." for one item. mine = is it on the list of your own spec
function T.bisLine(id)
  local x = T.entry(id); if not x then return end; local by, _, mine = {b = {}, s = {}, g = {}, p = {}}, T.specOf(C.me()); for s, t in pairs(x.s) do table.insert(by[t], T.nick(s)) end; for _, l in pairs(by) do table.sort(l) end
  return by, x, mine and x.s[mine]
end
function T.bisFor(spec, tier) local b, o = T.bis(), {}; for id, x in pairs(b and b.items or {}) do if x.s[spec] == tier then o[#o + 1] = {id = id, slot = T.slot(id), place = x.place} end end; table.sort(o, function(a, c) local p, q = ORDER[a.slot] or 99, ORDER[c.slot] or 99; if p ~= q then return p < q end; return a.id < c.id end); return o end
function T.specs(q) local o, words = {}, {}; for w in q:lower():gmatch("%S+") do words[#words + 1] = w end; for _, s in ipairs((T.bis() or {}).specs or {}) do local low, ok = " " .. s:lower() .. " " .. ((SPEC[s:match("^(.*) %a+$") or ""] or "") .. " " .. (ALSO[s] or "")):lower(), #words > 0; for _, w in ipairs(words) do ok = ok and low:find(" " .. w, 1, true) ~= nil end; if ok then o[#o + 1] = s end end; return o end
-- the people on uncapped.win who want this drop and don't have it: b, s, g = names without me, has = names, up = how many have it higher on their list than me
function T.rivals(id, cards)
  local b, x, me = T.bis(), T.entry(id), C.me(); local o = {b = {}, s = {}, g = {}, has = {}, up = 0}; if not b or not x then return o end; cards = cards or {}; local _, full = T.specOf(me); local mine = BETTER[full and x.s[full] or ""] or 9
  for n, s in pairs(b.who) do local t = x.s[s]; if n ~= me and t and o[t] then
    if not cards[n] then local c, w = C.db().mates[n], {}; for i in ((c and c.ge) or ""):gmatch("%d+:(%d+):?%d*") do w[tonumber(i)] = true end; cards[n] = w end
    if cards[n][id] or x.piece and cards[n][x.piece[s]] then table.insert(o.has, n) else table.insert(o[t], n); if BETTER[t] < mine then o.up = o.up + 1 end end end end
  for _, l in ipairs({o.b, o.s, o.g, o.has}) do table.sort(l) end; return o
end
local function names(l, max) return table.concat(l, ", ", 1, math.min(#l, max)) .. (#l > max and " +" .. #l - max or "") end
-- pointing at "4 ahead of you": only the people, with their spec, best first
function T.whoTip(tip, id)
  local w, b, x = T.rivals(id), T.bis(), T.entry(id); local mine = T.forMe(id); local at = BETTER[mine or ""] or 9; tip:AddLine(T.name(id) or "This drop"); if mine then tip:AddLine(GOLD .. TIER[mine] .. " for you|r") end
  local function part(head, l) if #l == 0 then return end; tip:AddLine(" "); tip:AddLine(head .. ", " .. #l .. "|r")
    table.sort(l, function(p, q) local s, t = b.who[p] or "", b.who[q] or ""; local c, d = s:match("(%a+)$") or "", t:match("(%a+)$") or ""; if c ~= d then return c < d end; if s ~= t then return s < t end; return p < q end)
    for i = 1, math.min(#l, 14) do local s = b.who[l[i]] or ""; tip:AddDoubleLine(C.classed(l[i], (s:match("(%a+)$") or ""):upper()), GRAY .. s .. "|r") end; if #l > 14 then tip:AddLine(GRAY .. "and " .. #l - 14 .. " more|r") end end
  for _, k in ipairs({"b", "s", "g"}) do part((k == "b" and GOLD or k == "s" and ACCENT or GRAY) .. (BETTER[k] < at and "Ahead of you: " or mine == k and "Same as you: " or "Behind you: ") .. TIER[k], w[k]) end; part(GOOD .. "Has it already", w.has)
  if #w.b + #w.s + #w.g + #w.has == 0 then tip:AddLine(GRAY .. "Nobody else on the roster has it on their list|r") end
  local l = T.current(); local sr = l and x and T.sameRaid(l.raid, x.place[1]) and l.sr[id]; if sr and #sr > 0 then part(GOOD .. "Reserved it", {unpack(sr)}) end
end
-- the extra lines when you point at a drop inside the addon window
local function guildLines(tip, id, mine)
  local w, x = T.rivals(id), T.entry(id); local at = BETTER[mine or ""] or 9; local function line(c, head, l) if #l > 0 then tip:AddLine(c .. head .. ": |r" .. WHITE .. names(l, 8) .. "|r", 1, 1, 1, true) end end
  if #w.b + #w.s + #w.g + #w.has > 0 then tip:AddLine(" "); tip:AddLine(GRAY .. "In Uncapped|r") end
  for _, k in ipairs({"b", "s", "g"}) do line(k == "b" and GOLD or k == "s" and ACCENT or GRAY, (mine and BETTER[k] < at and "Ahead of you, " or mine == k and "Same as you, " or "") .. TIER[k], w[k]) end; line(GOOD, "Has it", w.has)
  local l = T.current(); if l and x and T.sameRaid(l.raid, x.place[1]) then local sr, away = T.srSplit(l.sr[id] or {}); tip:AddLine(GOOD .. "Reserved: |r" .. (#sr > 0 and WHITE .. names(sr, 8) or GRAY .. (away > 0 and "nobody here" or not T.locked(l) and "hidden until they lock" or "nobody")) .. (away > 0 and GRAY .. ", " .. away .. " in other groups" or "") .. "|r", 1, 1, 1, true) end
  local pt = T.pityText(id, 8); if pt then tip:AddLine(GOLD .. "Points: |r" .. pt, 1, 1, 1, true) end
end
-- raid drops that aren't gear: what they are and who they are for. They are on nobody's BiS list, so without this they drop and nobody knows
-- starts a legendary: no list, no rolls, never "for disenchant"
T.KEEP = {[266151] = "Starts the legendary Taldramir. Never disenchant, ask an officer"}
T.ODD = {[266151] = T.KEEP[266151], [16665] = "Spell book, only for Hunters", [18705] = "Quest item, only for Hunters", [266436] = "For Priests, Shamans and Druids", [280603] = "A mount. It's on nobody's list", [17966] = "An 18 slot bag. It's on nobody's list", [275985] = "Quest item, gives a little reputation"}
for _, id in ipairs({277172, 277174, 277175, 277178, 277179}) do T.ODD[id] = "Quest item. All five shards go to one player" end
T.LEARN = {}; for job, ids in pairs({E = "279295 279296 279297 279298 279299 279300", T = "279315 279316 279317 279318 279319 279320", L = "279301 279302 279303 279304 279305 279306 279307", B = "279308 279309 279310 279311 279312 279313 279314", G = "18291 279321 279322"}) do for id in ids:gmatch("%d+") do T.LEARN[tonumber(id)] = LETTER[job] end end
-- who in my group could learn a recipe: has the profession, and isn't known to have it already
function T.learners(id)
  local job, o, has = T.LEARN[id], {}, {}; local name = (T.name(id) or ""):gsub("^%a+: ", ""); for r, m in pairs(T.makers()) do if name ~= "" and T.recipeName(r) == name then for _, n in ipairs(m) do has[n] = true end end end
  local all = {C.me()}; for _, u in ipairs(T.others()) do local n = C.short(UnitName(u)); if n and not isSecret(n) then all[#all + 1] = n end end
  for _, n in ipairs(all) do if not has[n] then for _, j in ipairs(T.jobsOf(n)) do if j[1] == job then o[#o + 1] = n end end end end; table.sort(o); return o
end
-- who in my group is in line for a drop, by our loot rules: the highest spot that is there (BiS, Strong, Side grade), only people who don't have it. During a guild raid the ones with the fewest open wins tonight go first
function T.inLine(id) return T.lineup(id), T.wanted(id) end
function T.lineFor(id)
  local s, w = T.inLine(id); if not w then return end; local ask = {}; for _, n in ipairs(T.askOff(id, w)) do if not T.offOf(n) and not T.isTrial(n) then ask[#ask + 1] = n end end      -- no off-spec on the roster: ask
  local a, b = s[1], s[2]; local maybe = #ask > 0 and "\n" .. GRAY .. "No off-spec on the roster, ask: |r" .. T.few(ask, 8) or ""
  if not a then if #ask > 0 then return GOLD .. "Off-spec next, ask: |r" .. T.few(ask, 8) .. GRAY .. "\nThey have no off-spec on the roster|r" end; return GRAY .. (#w.w + #w.b + #w.s + #w.g > 0 and "Everybody here who wants it has it" or "It's on nobody's list here, and nobody reserved it") .. "|r" end
  local t = GOLD .. "First in line here (" .. a.name .. "): |r" .. T.few(a.go, 8); if #a.wait > 0 then t = t .. GRAY .. "\nAfter them, won something tonight: |r" .. T.few(a.wait, 6) end
  if a.k > 6 then return t .. maybe end; if b then t = t .. GRAY .. "\nAll pass? Then " .. b.name .. ": |r" .. T.few(b.go, 6) end; return t
end
-- the people standing in my group who want it, for the loot master. Asked again after 3 seconds
function T.hereLine(id)
  local n = GetNumGroupMembers(); if isSecret(n) or not n or n < 2 then return end; T.hereKept = T.hereKept or {}; local k = T.hereKept[id]; if k and GetTime() - k.at < 3 then return k.t end
  local t; if T.LEARN[id] then local l = T.learners(id); t = #l > 0 and WHITE .. "Can learn it here: |r" .. T.few(l, 8) or GRAY .. "Nobody here is known to have the profession|r"
  else t = T.lineFor(id) end
  T.hereKept[id] = {at = GetTime(), t = t}; return t
end
-- the BiS line has to be seen in a hurry, in the middle of a raid: a star, capitals, and every spec in its class color
local STAR = "|TInterface\\TargetingFrame\\UI-RaidTargetingIcon_1:16:16:0:-1|t"
local function loud(l) local o = {}; for i, s in ipairs(l) do o[i] = C.classed(s:upper(), (s == "Boomkin" and "DRUID" or s:match("(%a+)$") or ""):upper()) end; return table.concat(o, GRAY .. ", |r") end
local function onTooltip(tip, data)
  local db = C.db(); if not db or db.map.notip and not T.tipId or not db.bis or not C.active() then return end
  local id = type(data) == "table" and data.id or nil; if not id and tip.GetItem then local _, link = tip:GetItem(); if link and not isSecret(link) then id = tonumber(link:match("item:(%d+)")) end end; if not id or isSecret(id) then return end
  local odd = T.ODD[id] or T.LEARN[id] and "Recipe for " .. T.LEARN[id]; if odd then tip:AddLine(" "); tip:AddLine(STAR .. " " .. GOLD .. odd .. "|r", 1, 1, 1, true); if T.LEARN[id] then local t = T.hereLine(id); if t then tip:AddLine(t, 1, 1, 1, true) end end; return end
  local by, _, mine = T.bisLine(id); if not by then return end
  if T.nobody(id) then tip:AddLine(" "); tip:AddLine(T.NOBODY, 1, 1, 1, true); if T.tipId ~= id then tip:AddLine(GRAY .. "Nobody reserved it = it gets disenchanted|r", 1, 1, 1, true) end end
  if mine then tip:AddLine(mine == "b" and STAR .. " " .. GOLD .. "BiS FOR YOU|r" or GOLD .. TIER[mine] .. " for you|r") end; local ot, os = T.forOff(id); if ot then tip:AddLine(GOLD .. TIER[ot] .. " for your off-spec|r" .. GRAY .. " (" .. T.nick(os) .. ")|r") end; local got = T.haveText and T.haveText(id); if got then tip:AddLine(GOOD .. "You have it: |r" .. WHITE .. got .. "|r") end
  if HEAD[id] then tip:AddLine(GRAY .. "Quest: pick one of Tooth Pendant (melee, hunter), Blood Talisman (tank) or Dragonslayer's Signet (caster, healer)|r", 1, 1, 1, true) end
  if #by.b > 0 then tip:AddLine(" "); tip:AddLine(STAR .. " " .. GOLD .. "BiS FOR:|r " .. loud(by.b), 1, 1, 1, true) end; if #by.b > 0 then local w, all = {}, {}; for s, t in pairs((T.entry(id) or {s = {}}).s) do if t == "b" then all[#all + 1] = s end end; table.sort(all); for i, s in ipairs(all) do local y = T.whyFor(id, s, true); if y and i <= 5 then w[#w + 1] = T.nick(s) .. ": " .. y end end; if #w > 0 then tip:AddLine(GRAY .. "Why (sites that pick it)  " .. table.concat(w, ". ") .. (#all > 5 and ". +" .. #all - 5 or "") .. "|r", 1, 1, 1, true) end end
  if #by.s > 0 then tip:AddLine(GRAY .. "Strong: " .. table.concat(by.s, ", ") .. "|r", 1, 1, 1, true) end
  if (T.tipId == id or #by.b + #by.s == 0) and #by.g > 0 then tip:AddLine(GRAY .. "Side grade: " .. table.concat(by.g, ", ") .. "|r", 1, 1, 1, true) end
  if T.tipId ~= id and (#by.b + #by.s + #by.g > 0 or #T.reservedHere(id) > 0) then local t = T.hereLine(id); if t then tip:AddLine(t, 1, 1, 1, true) end end
  if T.tipId ~= id then local pt = T.pityText(id, 5); if pt then tip:AddLine(GOLD .. "Points: |r" .. pt, 1, 1, 1, true) end end
  if T.tipId == id then guildLines(tip, id, mine ~= "p" and mine or nil) end
end
if TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall and Enum and Enum.TooltipDataType then pcall(TooltipDataProcessor.AddTooltipPostCall, Enum.TooltipDataType.Item, function(tip, data) if tip == GameTooltip or tip == ItemRefTooltip then pcall(onTooltip, tip, data) end end)
elseif GameTooltip and GameTooltip.HookScript then pcall(GameTooltip.HookScript, GameTooltip, "OnTooltipSetItem", function(tip) pcall(onTooltip, tip) end) end

---------------------------------------------------------------- a drop in your raid: who in the group is it BiS for
-- Only the people in that raid. The first copy that opens the body tells the others: O;=D;item.item. It says who it is BiS for, never who won it.
local function wears(n, id) local c = n == C.me() and C.unpackCard(C.myCard()) or C.db().mates[n]; for i in ((c and c.ge) or ""):gmatch("%d+:(%d+):?%d*") do if tonumber(i) == id then return true end end; return false end
local function listSpec(n)                   -- the spec on uncapped.win. Not on it yet: the spec of the person's card
  local b = T.bis(); if b.who[n] then return b.who[n] end; local pf = T.playsFull and T.playsFull(n); if pf then return pf end; local c = n == C.me() and C.unpackCard(C.myCard()) or C.db().mates[n]; if not c or not c.sp or not c.c then return end
  local want = (c.sp .. " " .. c.c):lower(); for _, s in ipairs(b.specs) do if s:lower() == want then return s end end
end
-- no main spec wants it: off-specs are next (BiS or Strong for the off-spec). The addon doesn't know off-specs, so it names everybody whose class has such a spec
function T.askOff(id, w)
  local x = T.entry(id); if not x or not w then return {} end; local cls, skip, o = {}, {}, {}
  for s, t in pairs(x.s) do if t == "b" or t == "s" then cls[(s:match("(%a+)$") or "?"):lower()] = true end end; for _, k in ipairs({"b", "s", "g", "w"}) do for _, n in ipairs(w[k] or {}) do skip[n] = true end end
  local all = {C.me()}; for _, u in ipairs(T.others()) do local n = C.short(UnitName(u)); if n and not isSecret(n) then all[#all + 1] = n end end
  for _, n in ipairs(all) do local c = C.classOf(n); if not skip[n] and type(c) == "string" and cls[c:lower()] and not wears(n, id) then o[#o + 1] = n end end; table.sort(o); return o
end
-- raid gear that is on no spec's list at all. Careful with what isn't loaded yet: a tier token without its name must never look like that
function T.nobody(id)
  if #T.reservedHere(id) > 0 then return false end      -- somebody here wants it
  local x, n = T.entry(id), T.name(id); if not x or not n or T.ODD[id] or T.LEARN[id] or HEAD[id] or T.slot(id) == "" or n:find("^Corrupted ") then return false end
  for _, t in pairs(x.s) do if t ~= "p" then return false end end; for _, raid in ipairs(T.RAIDS) do if x.place[1] == raid then return true end end; return false
end
-- why an item is on the list for a spec: which of the five sites pick it, and what the sims say. The site sends it (bislist.js, WHY). short = for the tooltip
local FIVE = {"Wowhead", "Icy Veins", "BisBeard", "WoWForeverBiSList", "Kovarel"}
local SIMS = {["1"] = "both sims pick it", ["2"] = "both sims pick another one", ["3"] = "the sites split, this one sims higher", ["4"] = "the sites split, the other one sims higher", ["5"] = "nothing in this slot is on 3 lists, so 2 is enough", ["6"] = "the best one that isn't PvP", ["7"] = "SixtySim: best when you heal a group, or level with it", ["8"] = "SixtySim: close to the best when you heal a group", ["9"] = "SixtySim: clearly behind the best when you heal a group", ["a"] = "Icy Veins' threat set and SixtySim both wear it"}
function T.whyFor(id, spec, short)
  local x = T.entry(id); if not x or not x.s[spec] then return nil end; local y = x.y and x.y[spec]; if x.piece and x.piece[spec] then local p = (T.bis().items or {})[x.piece[spec]]; y = p and p.y and p.y[spec] end
  if not y or x.s[spec] == "p" then return nil end; local mask, l = tonumber(y:sub(1, 1), 36) or 0, {}; for i, n in ipairs(FIVE) do if math.floor(mask / 2 ^ (i - 1)) % 2 == 1 then l[#l + 1] = n end end
  local sim = SIMS[y:sub(2, 2)]; if short then return #l .. " of 5" .. (({["1"] = " + both sims", ["3"] = " + sim", ["5"] = ", best in the slot", ["6"] = ", best without PvP", ["7"] = ", best in the healer sim", ["a"] = ", for threat"})[y:sub(2, 2)] or "") end
  return "on " .. #l .. " of 5 sites" .. (#l > 0 and ": " .. table.concat(l, ", ") or "") .. (sim and ". " .. sim:sub(1, 1):upper() .. sim:sub(2) or "")
end
-- one short line: what this item is for the person who has it. "BiS" for the raid spec, else the best other spec of the class, else who it is for
function T.fitText(n, id)
  local x = T.entry(id); if not x then return end; if T.KEEP[id] then return "starts the legendary" end; if T.nobody(id) then return "nobody's list" end
  local _, full = T.specOf(n); local t = full and x.s[full]; if t and t ~= "p" then return TIER[t] end
  local c = C.classOf(n); c = type(c) == "string" and c:lower() or "?"; local best, spec, other, ospec
  for s, k in pairs(x.s) do if k ~= "p" then if (s:match("(%a+)$") or ""):lower() == c then if not best or BETTER[k] < BETTER[best] or k == best and s < spec then best, spec = k, s end elseif not other or BETTER[k] < BETTER[other] or k == other and s < ospec then other, ospec = k, s end end end
  if best then local s = spec:match("^(.*) %a+$") or spec; return TIER[best] .. " for " .. (SPEC[s] or s) .. (full and ", off-spec" or "") end
  if other then local s, cl = ospec:match("^(.*) (%a+)$"); return TIER[other] .. " for " .. T.nick((SPEC[s] or s or "") .. " " .. (cl or "")) end
end
T.NOBODY = WARN .. "NOBODY'S LIST.|r " .. GRAY .. "Not BiS, Strong or Side grade for any spec|r"
function T.wanted(id)                        -- names in the group: BiS, Strong, and who wears it already
  local x = T.entry(id); if not x then return end
  local o, all = {b = {}, s = {}, g = {}, w = {}, q = {}}, {C.me()}; for _, u in ipairs(T.others()) do local n = C.short(UnitName(u)); if n and not isSecret(n) then all[#all + 1] = n end end
  for _, n in ipairs(all) do local s = listSpec(n); local t = s and x.s[s]; if not s then o.q[#o.q + 1] = n elseif t == "b" or t == "s" or t == "g" then if wears(n, id) or x.piece and wears(n, x.piece[s]) then if t == "b" then table.insert(o.w, n) end else table.insert(o[t], n) end end end
  table.sort(o.b); table.sort(o.s); table.sort(o.g); o.none = T.nobody(id); o.keep = T.KEEP[id]; o.off = T.askOff(id, o); return o
end
local function short3(l, max) local o = {}; for i, n in ipairs(l) do if i <= max then o[i] = n == C.me() and GOOD .. "you|r" or WHITE .. (n:match("^%S+") or n) .. "|r" end end; return table.concat(o, ", ") .. (#l > max and GRAY .. " +" .. #l - max .. "|r" or "") end
T.few = short3
local function forWhom(w, max)
  if #w.b > 0 then return GOLD .. "BiS: |r" .. short3(w.b, max) end; if #w.s > 0 then return ACCENT .. "Strong: |r" .. short3(w.s, max) end; if #w.g > 0 then return GRAY .. "Side grade: |r" .. short3(w.g, max) end
  if w.keep then return GOLD .. w.keep .. "|r" end; if w.none then return T.NOBODY end; if #w.b + #w.s == 0 and w.off and #w.off > 0 then return GOLD .. "Off-spec, ask: |r" .. short3(w.off, max) end; return GRAY .. (#w.w > 0 and "Everyone with it as BiS has it" or "Nobody here has it on their list" .. (#w.q > 0 and ". Spec not known: |r" .. short3(w.q, 5) or "|r"))
end
-- everybody on uncapped.win with this item on their list: spec -> names, and who wears it already
function T.wantedBy(id)
  local b, x = T.bis(), T.entry(id); local o = {b = {}, s = {}, g = {}, p = {}}; if not x then return o end
  for s, t in pairs(x.s) do local l = {spec = s, names = {}}; for n, k in pairs(b.who) do if k == s then l.names[#l.names + 1] = {n = n, has = wears(n, id) or x.piece and x.piece[s] and wears(n, x.piece[s]) or false} end end; table.sort(l.names, function(p, q) return p.n < q.n end); table.insert(o[t], l) end
  for _, l in pairs(o) do table.sort(l, function(p, q) return p.spec < q.spec end) end; return o
end
local dropped = {}                           -- item -> how many bosses were down when it was shown
function T.showDrops(ids)                    -- true = something new
  local run, dungeon = C.rec(); if not run or dungeon then return false end; local at, new = #run.bosses, {}
  for _, id in ipairs(ids) do local key = run.start .. ":" .. id; if dropped[key] ~= at then new[#new + 1] = id end end; if #new == 0 then return false end
  for _, id in ipairs(new) do dropped[run.start .. ":" .. id] = at; pcall(C_Item.RequestLoadItemDataByID, id) end
  if C.db().nodrops or not T.bis() then return true end
  local function show(tries)
    local rows, late = {}, false; for _, id in ipairs(new) do local w = T.wanted(id); if w then local _, link = (C_Item.GetItemInfo or GetItemInfo)(id); if not link then late = true end; rows[#rows + 1] = {id = id, link = link or T.name(id) or "item " .. id, w = w, o = #w.b > 0 and 0 or #w.s > 0 and 1 or #w.g > 0 and 2 or 3, me = 1}; for _, n in ipairs(w.b) do if n == C.me() then rows[#rows].me = 0 end end end end
    if late and tries < 6 then C_Timer.After(0.5, function() show(tries + 1) end); return end; if #rows == 0 then return end
    table.sort(rows, function(a, b) if a.o ~= b.o then return a.o < b.o end; if a.me ~= b.me then return a.me < b.me end; return a.id < b.id end)
    local l, mine = {}, false; for i, r in ipairs(rows) do mine = mine or r.me == 0; C.say(r.link .. "  " .. forWhom(r.w, 8)); if i <= 4 then l[#l + 1] = "|T" .. T.itemIcon(r.id) .. ":13:13:0:0:64:64:5:59:5:59|t " .. r.link:gsub("|h%[(.-)%]|h", "|h%1|h"); l[#l + 1] = "      " .. forWhom(r.w, 4) end end
    if #rows > 4 then l[#l + 1] = GRAY .. "and " .. #rows - 4 .. " more, see your chat|r" end
    T.addToast({title = mine and GOLD .. "Your BiS dropped!|r" or WHITE .. (#rows == 1 and "A drop" or #rows .. " drops") .. "|r", text = table.concat(l, "\n"), lines = #l, icon = T.itemIcon(rows[1].id), time = 15}, true)
  end
  show(0); return true
end
function T.dropSeen()                        -- this copy opened a body
  local run, dungeon = C.rec(); if not run or dungeon then return end; local ids, seen = {}, {}
  for i = 1, GetNumLootItems() or 0 do local link = GetLootSlotLink(i); local id = T.good(link); if id and not seen[id] and not T.isMat(link) and #ids < 12 then seen[id] = true; ids[#ids + 1] = id end end
  if #ids == 0 or not T.showDrops(ids) then return end
  local tries, text = 0, "O;=D;" .. table.concat(ids, "."); local function go() tries = tries + 1; local to = T.runChannel(); if to and C.send(to, text) ~= "ok" and tries < 20 then C_Timer.After(3, go) end end; go()
end
function T.dropHeard(who, rest) if not T.member(who) or not rest:find("^[%d%.]+$") then return end; local ids = {}; for x in rest:gmatch("%d+") do if #ids < 12 then ids[#ids + 1] = tonumber(x) end end; T.showDrops(ids) end

---------------------------------------------------------------- connect your Discord on uncapped.win: needed for soft reserves
-- true = one of your characters is connected, false = the list says no, nil = the list doesn't know
-- this character is an alt: who is your raider? Typed in by hand, kept on this PC and never sent. db.alt is the other one, which the guild can see
function T.mainOf() local db, me = C.db(), C.me(); return db and me and ((db.altHere or {})[me] or (db.alt or {})[me]) or nil end
function T.mainSet(t)
  local db, me = C.db(), C.me(); t = (t or ""):gsub("[|;=,%c]", ""); db.altHere = db.altHere or {}; if t == "" then db.altHere[me] = nil; return true end
  local low, hit = t:lower(), nil; local names = {}; for n in pairs(T.roster()) do names[n] = true end; for n in pairs((T.bis() or {who = {}}).who) do names[n] = true end
  for n in pairs(names) do if n:lower() == low then hit = n end end; if not hit then local many = 0; for n in pairs(names) do if n:lower():match("^%S+") == low then hit, many = n, many + 1 end end; if many ~= 1 then hit = nil end end
  if not hit then return nil, "Nobody in the guild is called " .. t .. ". Type the whole name of your raider." end; if hit == me then return nil, "That is this character." end; db.altHere[me] = hit; return true, hit
end
-- an alt that doesn't raid itself: its raider picks the soft reserves, so nobody asks here
function T.justAlt() local b = T.bis(); if b and b.who[C.me()] then return false end; local l = UnitLevel("player"); return T.mainOf() ~= nil or type(l) == "number" and not C.isSecret(l) and l > 0 and l < 60 end      -- nobody below 60 raids with us
function T.connected() local b = T.bis(); if not b or not next(b.link) then return nil end; if b.link[C.me()] or b.link[T.mainOf() or ""] then return true end; for n in pairs(C.db().on) do if b.link[n] then return true end end; return false end
function T.needLink()
  local db = C.db(); if not db or not C.active() or (UnitLevel("player") or 0) < 60 then return false end; if T.mainOf() then return false end; local c = T.connected(); if c then return false end
  return not db.map.linked      -- "I did it" is enough. The list in the addon can be older than your connection, so it never argues
end
function T.copySite() T.link("uncapped.win/#me") end
function T.linkReminder()                    -- one small pop-up, every third day at most
  local db = C.db(); if not T.needLink() or now() - (db.linkAt or 0) < 3 * 86400 or IsInInstance() or InCombatLockdown() then return end; db.linkAt = now()
  C.say(GOLD .. "Connect your Discord on uncapped.win.|r " .. GRAY .. "You need it to pick your soft reserves.|r")
  T.addToast({title = GOLD .. "Connect your Discord|r", text = GRAY .. "On uncapped.win, once. You need it to\npick your soft reserves. Click for the link.|r", lines = 2, time = 15, click = T.copySite})
end
C_Timer.After(100, function() pcall(T.linkReminder) end)

---------------------------------------------------------------- raid times and who signed up, from uncapped.win (it reads the Raid-Helper sign-ups)
-- UNN1~made~id^start^title^raid^leader^size^name:role:status:class,...;...~checksum. An officer pastes it, officers' copies hand it out:
-- O;=A;made = "is there a newer one than this?" · O;=P;made;piece;how many;text
local nextRead, nextParts, nextGave = nil, {}, -999
local CLASS = {[0] = "WARRIOR", "PALADIN", "HUNTER", "ROGUE", "PRIEST", "SHAMAN", "MAGE", "WARLOCK", "DRUID"}
T.ROLE = {T = "Tank", H = "Healer", M = "Melee", R = "Ranged", X = "DPS"}
-- the sign-up only says "DPS". Melee or ranged comes from the spec on uncapped.win, else from the class, else we don't know
local MELEE = {["Arms Warrior"] = 1, ["Fury Warrior"] = 1, ["Assassination Rogue"] = 1, ["Combat Rogue"] = 1, ["Subtlety Rogue"] = 1, ["Retribution Paladin"] = 1, ["Enhancement Shaman"] = 1, ["Feral DPS Druid"] = 1, ["Feral Tank Druid"] = 1, ["Survival Hunter"] = 1}
local function dps(p) local b = T.bis(); local full = b and b.who[p.n]; if full and MELEE[full] then return "M" end; local c = full and full:match("(%a+)$"):upper() or p.c; if type(c) ~= "string" then return "X" end; c = c:upper(); return (c == "WARRIOR" or c == "ROGUE" or c == "PALADIN") and "M" or "R" end
function T.farOrNear(n) local _, full = T.specOf(n); if full then return dps({n = n, c = full:match("(%a+)$")}) == "M" and "M" or MELEE[full] and "M" or "R" end; local c = C.classOf(n); if not c or c == "DRUID" or c == "SHAMAN" then return "X" end; return dps({n = n, c = c}) end      -- M, R, or X = can't tell
local function readNext(text)
  local body, sum = text:match("^(UNN1~.*)~(%d+)$"); if not body or C.checksum(body) ~= tonumber(sum) then return nil end
  local made, list = body:match("^UNN1~(%d+)~(.*)$"); if not made then return nil end; local o = {made = tonumber(made), text = text, raids = {}}
  for one in (list .. ";"):gmatch("([^;]+);") do local p = one:match("^pts%^(.*)$")
    if p then o.pts = {}; for id, who in (p .. "!"):gmatch("(%d+):([^!]*)!") do local l = {}; for n, v in (who .. ","):gmatch("([^,]-)%.(%d+),") do l[#l + 1] = {n = n, p = tonumber(v)} end; if #l > 0 then o.pts[tonumber(id)] = l end end end      -- who has points on which item, the website counts them
    local f = {}; for x in (one .. "^"):gmatch("([^%^]*)%^") do f[#f + 1] = x end
    if #f >= 7 then local r = {id = f[1], pull = tonumber(f[2]) or 0, title = f[3], raid = f[4], lead = f[5], size = tonumber(f[6]) or 0, who = {}, n = 0}
      for n, role, st, c in f[7]:gmatch("([^:,]+):(%a):(%a):(%d*)") do r.who[#r.who + 1] = {n = n, r = role, s = st, c = CLASS[tonumber(c) or -1]}; if st == "i" or st == "l" then r.n = r.n + 1 end end; o.raids[#o.raids + 1] = r end end
  table.sort(o.raids, function(x, y) return x.pull < y.pull end); return o
end
function T.nextRaids()
  local db = C.db(); if not db or not db.next then return {}, nil end; if not nextRead or nextRead.text ~= db.next.text then nextRead = readNext(db.next.text) end
  local b = T.bis(); if nextRead and nextRead.by ~= (b or 0) then nextRead.by = b or 0; for _, r in ipairs(nextRead.raids) do for _, p in ipairs(r.who) do if p.r ~= "T" and p.r ~= "H" then p.r = dps(p) end end end end
  local o = {}; for _, r in ipairs(nextRead and nextRead.raids or {}) do if r.pull > now() - 3 * 3600 then o[#o + 1] = r end end; return o, nextRead and nextRead.made
end
-- points on an item, highest first: +20 for every time it went to somebody else while you had it reserved. nil = the item, else all of them
function T.pity(id) T.nextRaids(); local p = nextRead and nextRead.pts or {}; if id then return p[id] or {} end; return p, nextRead and nextRead.made end
function T.pityText(id, max) local l, o = T.pity(id), {}; for i, x in ipairs(l) do if i <= (max or 5) then o[i] = C.classed(x.n, C.classOf(x.n)) .. GOLD .. " +" .. x.p .. "|r" end end; return #o > 0 and table.concat(o, GRAY .. ", |r") .. (#l > #o and GRAY .. " +" .. #l - #o .. " more|r" or "") or nil end
function T.mySpot(r) for _, p in ipairs(r.who) do if p.n == C.me() then return p end end end
function T.inTime(t) local m = math.ceil((t - now()) / 60); return m <= 0 and "running" or m < 60 and "in " .. m .. " min" or m < 1440 and "in " .. math.floor(m / 60) .. "h " .. m % 60 .. "m" or "" end
function T.raidDay(t) return (date("%Y%m%d", t) == date("%Y%m%d", now()) and "Tonight" or date("%Y%m%d", t) == date("%Y%m%d", now() + 86400) and "Tomorrow" or date("%a, %b %d", t):gsub(" 0", " ")) .. ", " .. date("%I:%M %p", t):gsub("^0", "") end
local function keepNext(text) local x = readNext(text); if not x or x.made > now() + 7200 then return nil end; local db = C.db(); if db.next and db.next.made >= x.made then return false end; db.next = {text = text, made = x.made}; nextRead = x; C.refresh(); C_Timer.After(5, function() pcall(T.raidAlerts) end); return true, #x.raids end
function T.giveNext()
  local db = C.db(); if not db.next or not C.isOfficer(C.me()) then return end; nextGave = GetTime(); local text, made = db.next.text, db.next.made; local n, i = math.ceil(#text / 200), 1
  local function step() if i > n or not db.next or db.next.made ~= made then return end; local state = C.send("GUILD", ("O;=P;%d;%d;%d;%s"):format(made, i, n, text:sub((i - 1) * 200 + 1, i * 200))); if state == "ok" then i = i + 1 end; C_Timer.After(state == "ok" and 1.2 or state == "busy" and 2.5 or 30, step) end; step()
end
function T.pasteNext(text)
  if not C.isOfficer(C.me()) then return "Only officers can load the raid times." end; text = text:match("UNN1~.*~%d+"); if not text then return "Part of the raid times is missing. Copy it again." end
  local new, n = keepNext(text); if new == nil then return "Part of the raid times is missing. Copy it again." elseif not new then return "You already have these raid times or newer ones." end
  C_Timer.After(4, T.giveNext); return "Raid times loaded, " .. n .. (n == 1 and " raid." or " raids.")
end
function T.askNext() local db = C.db(); if C.active() then C.send("GUILD", "O;=A;" .. (db.next and db.next.made or 0)) end end
function T.onNext(who, rest)
  local db = C.db(); local ask = rest:match("^=A;(%d+)$")
  if ask then ask = tonumber(ask); local mine = db.next and db.next.made or 0
    if mine > ask and C.isOfficer(C.me()) then local at = GetTime(); C_Timer.After(math.random(2, 14), function() if nextGave < at and not (nextParts.at and nextParts.at > at) then T.giveNext() end end)
    elseif ask > mine and GetTime() - (T.askedNext or -999) > 120 then T.askedNext = GetTime(); C_Timer.After(math.random(15, 40), T.askNext) end; return end
  local made, i, n, piece = rest:match("^=P;(%d+);(%d+);(%d+);(.*)$"); made, i, n = tonumber(made), tonumber(i), tonumber(n); if not made or n > 80 or i < 1 or i > n or not C.isOfficer(who) then return end
  if db.next and db.next.made >= made then nextParts.at = GetTime(); return end; local p = nextParts
  if p.made ~= made or p.who ~= who then if p.made and p.made > made and GetTime() - p.at < 20 then return end; p = {made = made, who = who, got = 0}; nextParts = p; C_Timer.After(45 + n * 2, function() if nextParts == p and p.got < n and (T.nextTries or 0) < 5 then T.nextTries = (T.nextTries or 0) + 1; nextParts = {}; T.askNext() end end) end
  p.at = GetTime(); if not p[i] then p[i] = piece; p.got = p.got + 1 end; if p.got == n then keepNext(table.concat(p, "", 1, n)); T.nextTries = 0; nextParts = {at = GetTime()} end
end
-- a pop-up 1 hour and 15 minutes before a raid, only for people who signed up
function T.raidAlerts()
  local db = C.db(); if not db or not C.active() or db.map.noalert then return end; db.told = db.told or {}; for k, t in pairs(db.told) do if t < now() - 86400 then db.told[k] = nil end end
  for _, r in ipairs((T.nextRaids())) do local me, left = T.mySpot(r), (r.pull - now()) / 60
    if me and (me.s == "i" or me.s == "l" or me.s == "t") and left > 0 and left <= 60 then local k = r.id .. (left <= 15 and ":15" or ":60") .. C.me()
      if not db.told[k] then db.told[k] = now(); local text = r.title .. " starts " .. T.inTime(r.pull) .. "."; C.say(GOLD .. text .. "|r " .. GRAY .. "You signed up as " .. T.ROLE[me.r] .. (me.s == "t" and " (tentative)" or "") .. ".|r")
        T.addToast({title = GOLD .. r.title .. " " .. T.inTime(r.pull) .. "|r", text = GRAY .. "You signed up as " .. T.ROLE[me.r] .. ".\nClick to see who is in.|r", lines = 2, time = 15, click = function() T.openRaid(r) end}) end end end
end
local function tick() C_Timer.After(30, tick); pcall(T.raidAlerts) end; C_Timer.After(45, tick)

---------------------------------------------------------------- how the other raids are doing tonight
-- O;=R;raid;size;leader;bosses down;wipes;boss;1 or 0;pull;seconds: sent right after every pull, the game allows nothing during a fight.
-- Kills also come from the boss news, which every version since 0.10 sends. db.away[leader] = the raid
local function away(key) local db = C.db(); db.away = db.away or {}; for k, x in pairs(db.away) do if now() - x.at > 4 * 3600 then db.away[k] = nil end end; local x = db.away[key] or {lead = key, kills = {}, start = now()}; db.away[key] = x; x.at = now(); return x end
local function raidOf(boss) for _, raid in ipairs(RAIDS) do for _, o in ipairs(T.journal(raid)) do if o.n ~= "Trash" and o.n ~= "Boss not known yet" and sameBoss(o.n, boss) then return raid end end end; for _, x in pairs(C.db().site) do local ok, r = pcall(C.unpackRaid, x); if ok and r then for _, b in ipairs(r.bosses) do if b.name == boss then return r.raid end end end end end
local function addKill(x, name, len, pull, ids) for _, k in ipairs(x.kills) do if k.n == name then k.len = len or k.len; k.pull = pull or k.pull; if ids and ids ~= "" then k.ids = ids end; return end end; x.kills[#x.kills + 1] = {n = name, t = now(), len = len, pull = pull, ids = ids} end
function T.awayDone(x) local all = x.raid and T.bossCount(x.raid) or 0; if all == 0 or x.said or math.max(#x.kills, x.down or 0, T.cardDown(x) or 0) < all then return end; x.said = true; if not C.db().nokills then C.say(GOOD .. (x.lead:match("^%S+") or x.lead) .. "'s " .. x.raid .. " is completed!|r All " .. all .. " down. See it on Home.") end end
function T.awayKill(who, leader, size, name, len, pull, ids)
  local x = away(leader ~= "" and leader or who); x.from = who; x.size = size and size > 0 and size or x.size; x.raid = raidOf(name) or x.raid; local before = #x.kills; addKill(x, name, len, pull, ids); if #x.kills > before then x.last = {n = name, ok = true, t = now(), pull = pull} end; T.awayDone(x); C.refresh()
end
-- the kill goes out right away, the drops follow when the body is looted. The leader's copy is first, so it isn't said twice
local born, saidKill = GetTime(), {}
function T.killDelay() local ok, l, a = pcall(function() return UnitIsGroupLeader("player"), UnitIsGroupAssistant("player") end); return ok and not isSecret(l) and l == true and 0.3 or ok and not isSecret(a) and a == true and 1 + math.random() or 2.5 + math.random() * 5 end
function T.killSaid(name) return saidKill[name] ~= nil and GetTime() - saidKill[name] < 900 end
function T.killLine(name, leader, size, len, pull) return GOOD .. name .. " is down!|r " .. WHITE .. ((leader or "") ~= "" and (leader:match("^%S+") or leader) .. "'s " or "") .. ((size or 0) > 0 and size .. "-man" or "raid") .. "|r" .. GRAY .. ", " .. ("%d:%02d"):format(math.floor((len or 0) / 60), (len or 0) % 60) .. ((pull or 1) > 1 and ", pull " .. pull or ", first pull") .. "|r" end
function T.awayHeard(who, rest)
  local raid, size, leader, down, wipes, name, ok, pull, len = rest:match("^=R;([^;]*);(%d+);([^;]*);(%d+);(%d+);([^;]*);([01]);(%d+);(%d+)$"); if not raid then return end
  T.saidProgress = T.saidProgress or {}; if T.member(who) then if ok == "1" then T.heaven(name, leader) end; T.saidProgress[name .. ok .. pull] = GetTime(); T.heardProgress = GetTime(); return end
  local x = away(leader ~= "" and leader or who); x.from, x.raid, x.size, x.down, x.wipes = who, raid, tonumber(size), tonumber(down), tonumber(wipes)
  if name ~= "" then local same = x.last and x.last.n == name and x.last.ok == (ok == "1") and x.last.pull == tonumber(pull); if not same then x.last = {n = name, ok = ok == "1", t = now(), pull = tonumber(pull)} end; if ok == "1" then local before = #x.kills; addKill(x, name, tonumber(len), tonumber(pull)); if #x.kills > before and GetTime() - born > 90 and not T.killSaid(name) then saidKill[name] = GetTime(); T.heaven(name, leader); if not C.db().nokills then C.say(T.killLine(name, leader, tonumber(size), tonumber(len), tonumber(pull))) end end; T.awayDone(x) end end; C.refresh()
end
function T.tellProgress(run, b, tries)
  if (run.guild or 0) < 5 or C.rec() ~= run then return end; local pull, wipes, leader = 0, 0, ""
  for _, x in ipairs(run.bosses) do if x.e == b.e and x.t <= b.t then pull = pull + 1 end; if not x.ok then wipes = wipes + 1 end end
  local name = b.name:gsub("[;\n]", " "):sub(1, 50); local key = name .. (b.ok and 1 or 0) .. pull; T.saidProgress = T.saidProgress or {}; if T.saidProgress[key] and GetTime() - T.saidProgress[key] < 300 then return end
  if IsInRaid() then for i = 1, GetNumGroupMembers() do local n, rank = GetRaidRosterInfo(i); if not isSecret(rank) and rank == 2 then leader = short(n) or "" end end end
  if C.send("GUILD", ("O;=R;%s;%d;%s;%d;%d;%s;%d;%d;%d"):format(run.raid:gsub(";", " "):gsub("^The ", ""), run.size or 0, leader, C.downOf(run), wipes, name, b.ok and 1 or 0, pull, b.len or 0)) == "ok" then T.saidProgress[key] = GetTime(); C_Timer.After(3, function() pcall(T.tellKills, run, leader) end)
  elseif (tries or 0) < 45 then C_Timer.After(b.ok and (tries or 0) < 8 and 2 or 20, function() pcall(T.tellProgress, run, b, (tries or 0) + 1) end) end
end
-- O;=K;leader;boss^seconds ago^length^pull^item.item;... = every kill so far. A copy that missed one (reload, own boss fight) fills it in
function T.tellKills(run, leader)
  local parts, pulls = {}, {}; for _, b in ipairs(run.bosses) do pulls[b.e] = (pulls[b.e] or 0) + 1; if b.ok then local ids = T.epics(run, b); while #ids > 8 do table.remove(ids) end; parts[#parts + 1] = ("%s^%d^%d^%d^%s"):format(b.name:gsub("[;%^\n]", " "):sub(1, 40), math.max(0, now() - b.t), b.len or 0, pulls[b.e], table.concat(ids, ".")) end end
  local i = 1; local function step() if i > #parts then return end; local t = "O;=K;" .. leader; local n = i; while parts[n] and #t + #parts[n] < 230 do t = t .. ";" .. parts[n]; n = n + 1 end; if n == i then return end; if C.send("GUILD", t) == "ok" then i = n; C_Timer.After(2, step) end end; step()
end
function T.killsHeard(who, rest)
  if T.member(who) then return end; local leader, list = rest:match("^=K;([^;]*);(.+)$"); if not leader then return end; local x = away(leader ~= "" and leader or who); x.from = who
  for name, ago, len, pull, ids in (list .. ";"):gmatch("([^;%^]+)%^(%d+)%^(%d+)%^(%d+)%^?([%d%.]*);") do local before = #x.kills; addKill(x, name, tonumber(len), tonumber(pull), ids); if #x.kills > before then x.kills[#x.kills].t = now() - tonumber(ago) end; x.raid = x.raid or raidOf(name) end
  table.sort(x.kills, function(p, q) return p.t < q.t end); C.refresh()
end
function T.askAway() if GetTime() - (T.askedAway or -999) < 240 then return end; T.askedAway = GetTime(); C.send("GUILD", "O;=Q") end     -- after an own pull: messages can get lost during a boss fight
-- somebody logged in: one copy in the raid says once more where we are
function T.progressAgain()
  local run, dungeon = C.rec(); if not run or dungeon or #run.bosses == 0 or now() - run.bosses[#run.bosses].t > 3600 then return end
  local asked = GetTime(); C_Timer.After(math.random(8, 40), function() if C.rec() == run and (T.heardProgress or -999) < asked and GetTime() - (T.againAt or -999) > 120 then T.againAt = GetTime(); T.saidProgress = {}; T.tellProgress(run, run.bosses[#run.bosses], 0) end end)
end
-- the guild card of somebody in that raid has the lockout: "The Barrow Deeps:3/8". Right even when kill messages got lost, with every version of the addon
-- Only within three hours of the last boss message: the lockout stays on the card until the weekly reset, and a raid from two nights ago looked live again each time the card came in
function T.cardDown(x)
  local best, at; for _, n in ipairs({x.from or "", x.lead or ""}) do local c = C.db().mates[n]; if c and c.lo and (c.at or 0) >= x.start and c.at <= x.at + 10800 then for raid, down in c.lo:gmatch("([^,:]+):(%d+)/%d+") do down = tonumber(down); if T.sameRaid(raid, x.raid or "") and (not best or down > best) then best, at = down, c.at end end end end
  return best, at
end
function T.awayRaids() local db, o = C.db(), {}; for _, x in pairs(db.away or {}) do local _, seen = T.cardDown(x); if now() - math.max(x.at, seen or 0) < 5400 and not T.member(x.lead) and not (x.from and T.member(x.from)) then o[#o + 1] = x end end; table.sort(o, function(p, q) return p.start < q.start end); return o end
-- how many bosses the raid has: known for the raids of today, else from the lockout or the most the guild ever killed in one night
local SIZE = {["Hyjal Summit"] = 13, ["Barrow Deeps"] = 8, ["Onyxia's Lair"] = 1}      -- a copy that never raided there only knew what the guild killed so far
function T.bossCount(raid) local n = 0; for name, all in pairs(SIZE) do if T.sameRaid(name, raid) then n = all end end; for i = 1, GetNumSavedInstances() or 0 do local name, _, _, _, _, _, _, isRaid, _, _, all = GetSavedInstanceInfo(i); if isRaid and not isSecret(name) and not isSecret(all) and type(all) == "number" and T.sameRaid(name, raid) then n = math.max(n, all) end end; for _, r in ipairs(C.db().raids) do if T.sameRaid(r.raid, raid) then n = math.max(n, C.downOf(r)) end end; for _, x in pairs(C.db().site) do local ok, r = pcall(C.unpackRaid, x); if ok and r and T.sameRaid(r.raid, raid) then n = math.max(n, C.downOf(r)) end end; return n end

---------------------------------------------------------------- passing recipes and the BiS list on
-- K = "this is what I have" (one number) · I = the list of what I have · A = send me this one · P = a piece of it. Page "=bis" is only believed from officers.
local function pages() local o, db = {}, C.db(); for key, x in pairs(db.recipes) do o[key] = x.t end; if db.bis and #db.bis.text > 3000 * math.min(1, T.leastBis / 100) then o["=bis"] = math.floor(db.bis.made / 60) end; return o end      -- a broken short list is not offered to anybody
local function digest() local n, sum = 0, 0; for key, t in pairs(pages()) do n = n + 1; sum = (sum + C.checksum(key .. t)) % 1000003 end; return n .. "." .. sum end
local tellIndex, ask
local queue, going, parts, asked, tries, told = {}, false, {}, {}, {}, {at = -999}
local function pump() if going then return end; local x = table.remove(queue, 1); if not x then return end; going = true; local state = C.send("GUILD", x[1])
  if state == "busy" then table.insert(queue, 1, x); C_Timer.After(2, function() going = false; pump() end); return end
  if state ~= "ok" then x.n = (x.n or 0) + 1; if x.n < 5 then table.insert(queue, 1, x) else queue = {} end; C_Timer.After(state == "off" and 600 or 90, function() going = false; pump() end); return end
  C_Timer.After(1.5, function() going = false; pump() end) end
local function put(t) if #queue < 400 then queue[#queue + 1] = {t}; pump() end end
function T.bookHello() put("K;" .. digest()); C_Timer.After(5, function() pcall(T.nudge) end) end
function T.givePage(key)
  local db, text, t = C.db(), nil, nil; if key == "=bis" then if not db.bis or not C.isOfficer(C.me()) then return end; text, t = db.bis.text, math.floor(db.bis.made / 60) else local x = db.recipes[key]; if not x then return end; text, t = x.r .. "_" .. x.ids, x.t end
  local n = math.ceil(#text / 190); if n > 120 then return end; for i = 1, n do put(("P;%s;%d;%d;%d;%s"):format(key, t, i, n, text:sub((i - 1) * 190 + 1, i * 190))) end
end
function tellIndex()
  local list, out = {}, {""}; for key, t in pairs(pages()) do list[#list + 1] = key .. "." .. b36(t) end; table.sort(list)
  for _, v in ipairs(list) do if #out[#out] + #v > 220 then out[#out + 1] = "" end; out[#out] = out[#out] .. (out[#out] == "" and "" or ",") .. v end; for _, v in ipairs(out) do put("I;" .. digest() .. ";" .. v) end
end
T.tellIndex = function() tellIndex() end
local wants, asking = {}, false
function ask()
  if asking then return end; asking = true
  local function step() local key; for k, t in pairs(wants) do local p = parts[k]; if (pages()[k] or 0) >= t then wants[k] = nil elseif not (p and GetTime() - p.at < 20) and GetTime() - (asked[k] or -999) > (parts[k] and 60 or 300) and (tries[k] or 0) < 4 then key = k; break end end
    if not key then asking = false; for k in pairs(wants) do if (tries[k] or 0) >= 4 then wants[k] = nil; tries[k] = nil end end; if next(wants) then C_Timer.After(30, ask) end; return end; asked[key] = GetTime(); tries[key] = (tries[key] or 0) + 1; put("A;" .. key .. ";" .. wants[key]); C_Timer.After(math.random(4, 9), step) end
  C_Timer.After(math.random(2, 12), step)
end
local heard = {}
function T.onBook(kind, who, rest)
  if kind == "K" then
    if rest == digest() then return end; local at = GetTime()
    if next(pages()) then C_Timer.After(math.random(4, 40), function() if told.at < at or told.d ~= digest() then if GetTime() - (T.toldIndex or -999) > 120 then T.toldIndex = GetTime(); tellIndex() end end end) end
  elseif kind == "I" then
    local d, list = rest:match("^([%d%.]+);(.*)$"); if not d then return end; told = {at = GetTime(), d = d}; local have, more = pages(), false
    for key, t in (list .. ","):gmatch("([^,]-)%.(%w+),") do t = tonumber(t, 36); heard[key] = math.max(heard[key] or 0, t or 0); if t and t > (have[key] or 0) and t < now() / 60 + 120 then wants[key] = math.max(wants[key] or 0, t); more = true end end
    if more then ask() end
    if d ~= digest() and not T.answering then T.answering = true; C_Timer.After(math.random(20, 60), function() T.answering = nil; for key, t in pairs(pages()) do if t > (heard[key] or 0) and GetTime() - (T.toldIndex or -999) > 300 then T.toldIndex = GetTime(); tellIndex(); return end end end) end
  elseif kind == "A" then
    local key, t = rest:match("^(.-);(%d+)$"); if not key or (pages()[key] or 0) < tonumber(t) then return end
    C_Timer.After(key:match("^(.*)/") == C.me() and 0.5 or math.random(2, 12), function() local p = parts[key]; if not (p and GetTime() - p.at < 20) and GetTime() - (T.gave and T.gave[key] or -999) > 30 then T.gave = T.gave or {}; T.gave[key] = GetTime(); T.givePage(key) end end)
  elseif kind == "P" then
    local key, t, i, n, piece = rest:match("^(.-);(%d+);(%d+);(%d+);(.*)$"); t, i, n = tonumber(t), tonumber(i), tonumber(n); if not i or n > 120 or i < 1 or i > n then return end
    local p = parts[key]; if not p or p.who ~= who or p.t ~= t then if p and GetTime() - p.at < 20 then return end; p = {who = who, t = t, got = 0}; parts[key] = p end; p.at = GetTime()
    if (pages()[key] or 0) >= t then return end; if key == "=bis" and not C.isOfficer(who) then return end
    if not p[i] then p[i] = piece; p.got = p.got + 1 end; p.n = n
    if p.got < n then wants[key] = math.max(wants[key] or 0, t); if p.got == 1 then C_Timer.After(40, ask) end; if p.got % 5 == 0 then C.refresh() end; return end; parts[key] = nil; wants[key] = nil; local text = table.concat(p, "", 1, n)
    if key == "=bis" then keepBis(text, who); return end
    local name, letter = key:match("^([^/;,|]+)/(%u)$"); if not name or not LETTER[letter] or name == C.me() or t > now() / 60 + 120 then return end      -- nobody can tell me what I know
    local r, ids = text:match("^(%d+)_([%w%.]+)$"); if ids then C.db().recipes[key] = {t = t, r = tonumber(r), ids = ids}; changed() end
  end
end
T.digest = digest
-- how much of the BiS list has arrived: 12, 53
function T.coming() local p = parts["=bis"]; if p and p.n and GetTime() - p.at < 180 then return p.got, p.n end end
-- once per login: remind crafters whose recipes are still missing
function T.nudge()
  if T.nudged or not C.active() or InCombatLockdown() then return end; T.nudged = true; local o = {}
  for _, j in ipairs(T.jobsOf(C.me())) do local p = BYNAME[j[1]]; if p and p ~= "M" and not C.db().recipes[C.me() .. "/" .. p] then o[#o + 1] = j[1] end end
  if #o > 0 then C.say("open your " .. table.concat(o, " and ") .. " window once, so the guild can find what you make.") end
end

---------------------------------------------------------------- your runs, all of them, and this week's numbers
-- somebody else's copy of a raid I was in myself, also while it is still running
function T.sameNight(x) local me = C.me(); if not me or not x.text:find(me, 1, true) then return false end; for _, d in ipairs(C.db().raids) do if #d.bosses > 0 and T.sameRaid(d.raid, x.raid) and math.abs(d.start - x.start) < 4 * 3600 then return true end end; return false end
function T.runs(raids)                       -- newest first: {r = full record or nil, raid, start, size, down, wipes, drops, deaths, len, from}
  local db, o, me = C.db(), {}, C.me()
  local function add(r) local wipes, drops = 0, T.dropsIn(r.loot); for _, b in ipairs(r.bosses) do drops = drops + T.dropsIn(b.loot); if not b.ok then wipes = wipes + 1 end end; o[#o + 1] = {r = r, raid = r.raid, start = r.start, size = r.size, down = C.downOf(r), wipes = wipes, drops = drops, deaths = r.deaths, len = #r.bosses > 0 and C.lengthOf(r) or 0, from = r.from, practice = r.practice, live = r == C.rec()} end
  if raids then for _, r in ipairs(db.raids) do local x = r.lockout and db.site[C.raidKey(r.raid) .. r.lockout]; add(r); if x then o[#o].site = C.unpackRaid(x); local w = o[#o].site; local n = #w.loot; for _, b in ipairs(w.bosses) do n = n + #b.loot end; o[#o].drops = n end end
    for key, x in pairs(db.site) do if not C.ownRaid(key) then add(C.unpackRaid(x)) end end; for key, x in pairs(db.shared) do if not C.ownRaid(key) and not db.site[key] and not T.sameNight(x) then add(C.unpackRaid(x)); for _, y in ipairs(T.awayRaids()) do if T.awayRun(y) == o[#o].r then o[#o].live = true end end end end
  else for _, r in ipairs(db.dungeons) do if not r.me or r.me == me then add(r) end end end
  for _, h in ipairs(db.hist) do if (h.isRaid or false) == (raids or false) and (raids or not h.me or h.me == me) then o[#o + 1] = h end end
  table.sort(o, function(a, b) return a.start > b.start end); return o
end
function T.week()
  local from = (T.reset() or now()) - 7 * 86400; local s = {dungeons = 0, bosses = 0, deaths = 0}
  for _, x in ipairs(T.runs(false)) do if x.start >= from and x.down > 0 then s.dungeons = s.dungeons + 1; s.bosses = s.bosses + x.down; s.deaths = s.deaths + (x.deaths or 0) end end
  for _, x in ipairs(T.runs(true)) do if x.start >= from and x.down > 0 and not x.from then s.bosses = s.bosses + x.down; s.deaths = s.deaths + (x.deaths or 0) end end
  return s
end
function T.fastest()                         -- the fastest full run of the dungeon you run most. Full = the last boss died, or as many bosses as your best run
  local runs, count, most = T.runs(false), {}, {}; for _, x in ipairs(runs) do if x.down > 0 then count[x.raid] = (count[x.raid] or 0) + 1; most[x.raid] = math.max(most[x.raid] or 0, x.down) end end
  local name, n = nil, 0; for k, v in pairs(count) do if v > n or v == n and k < (name or "") then name, n = k, v end end; if not name then return end
  local best; for _, x in ipairs(runs) do if x.raid == name and x.down >= most[name] and x.len > 0 and (not best or x.len < best) then best = x.len end end; return name, best
end

---------------------------------------------------------------- the guild list for the website
-- Officers' copies write the guild list into their own file, so the website can show the real rank names, who was last online, and professions of people without the addon.
-- No notes, no zones. It is never sent in game. At most every 5 minutes, not in a fight. {t = time, ranks = {[number] = name}, list = {"name~rank~level~class~hours since last online~profession,profession"}}
local savedAt = -999
function T.saveGuild()
  if GetTime() - savedAt < 300 or InCombatLockdown() or not C.db() then return end; local r = T.rankOf and C.me() and T.rankOf(C.me()); if not r or r > 2 then return end
  local ranks, list = {}, {}; for n, x in pairs(T.roster()) do
    if x.rank < 99 then if x.title then ranks[x.rank] = x.title end; local j = {}; for _, y in ipairs(T.jobsOf(n)) do j[#j + 1] = y[1] end
      list[#list + 1] = table.concat({n, x.rank, x.level, x.c or "", x.on and 0 or x.ago or "", table.concat(j, ",")}, "~") end end
  if #list == 0 then return end; table.sort(list); savedAt = GetTime(); C.db().guildlist = {t = time(), by = C.me(), ranks = ranks, list = list}
end

---------------------------------------------------------------- events
local f, soon = CreateFrame("Frame"), false
for _, e in ipairs({"TRADE_SKILL_SHOW", "TRADE_SKILL_LIST_UPDATE", "TRADE_SKILL_UPDATE", "CRAFT_SHOW", "CRAFT_UPDATE", "NEW_RECIPE_LEARNED", "TRADE_SKILL_DATA_SOURCE_CHANGED", "SPELL_DATA_LOAD_RESULT", "GUILD_ROSTER_UPDATE"}) do if not (C_EventUtils and C_EventUtils.IsEventValid) or C_EventUtils.IsEventValid(e) then pcall(f.RegisterEvent, f, e) end end
f:SetScript("OnEvent", function(_, event) if not C.db() then return end
  if event == "GUILD_ROSTER_UPDATE" then C_Timer.After(2, function() pcall(T.saveGuild) end); if T.ui and T.ui.shown and T.ui.shown() then rosterAt = math.min(rosterAt, GetTime() - 8) end; return end
  if event == "SPELL_DATA_LOAD_RESULT" then if next(requested) and T.ui and T.ui.shown and T.ui.shown() then C.refresh() end; return end
  if event == "TRADE_SKILL_SHOW" then T.tries = 0 end
  if soon then return end; soon = true; C_Timer.After(1.5, function() soon = false; local ok, err = pcall(T.readRecipes); if not ok then C.save("Recipes in my profession window", "error", C.clean(err)) end end) end)
