-- Uncapped Addon: the guild bank, open for everybody. Who put in what, and what happened with the disenchants of a raid.
-- The game's own bank log is read when somebody opens the guild bank. It only goes back 25 lines a tab, so it is kept here, and nothing is thrown away (Luna's rule: transparent from day one). The website has the same archive for people who join later.
-- Everybody sees both: what went in and what was taken out (all officers agreed, Dec 30, 2026).
-- An officer can write a note on a line: where it came from, where it went. O;=TN;minute;kind;name;item;count;when;note. kind: in, gone or fix = everybody sees it.
-- out = a note on something taken out from before 0.57, written when only officers saw those. It stays with officers until somebody writes it again (note.pub)
-- O;=TO;minute:name:item:count:o or f,... = taken out, f = a repair paid by the guild
-- O;=T;minute:name:item:count,... = deposits (item 0 = gold in copper) · O;=T?;number = what I have. Only officers' copies are believed, and the page says how many of them saw it
local _, T = ...
local C = T.core
local now, isSecret = C.now, C.isSecret
local KEEP, MOST, MATS = 3650 * 86400, 20000, {}
for _, id in ipairs(T.MATLIST) do MATS[id] = true end
local function book() local db = C.db(); db.gbank = db.gbank or {list = {}}; return db.gbank end
local function isIn(x) return x.k == "in" end
local function open2(x) return isIn(x) or x.note and x.note.pub end      -- may everybody see this note?
-- one line of the log. The game only says how long ago it was, so the same line may be off by an hour or two the next time
local function merge(lines, who)
  local b, used, new, more = book(), {}, {}, {}
  for _, x in ipairs(lines) do local best, gap
    for i, y in ipairs(b.list) do if not used[i] and (y.k == x.k or y.k == "out" and x.k == "fix") and y.n == x.n and y.i == x.i and y.c == x.c then local d = math.abs(y.t - x.t); if d <= math.max(7500, (now() - x.t) * .05) and (not gap or d < gap) then best, gap = i, d end end end
    if best then used[best] = true; local y = b.list[best]; y.k = x.k; y.by = y.by or {}; if not y.by[who] then y.by[who] = true; more[#more + 1] = y end else new[#new + 1] = {t = x.t, k = x.k, n = x.n, i = x.i, c = x.c, by = {[who] = true}} end end
  for _, x in ipairs(new) do b.list[#b.list + 1] = x end; for i = #b.list, 1, -1 do if now() - b.list[i].t > KEEP then table.remove(b.list, i) end end
  table.sort(b.list, function(p, q) if p.t ~= q.t then return p.t > q.t end; if p.n ~= q.n then return p.n < q.n end; if p.i ~= q.i then return p.i < q.i end; return p.c > q.c end); while #b.list > MOST do table.remove(b.list) end
  if #new + #more > 0 then C.refresh() end; for _, x in ipairs(more) do new[#new + 1] = x end; return new      -- new lines, and the ones this person confirms for the first time
end

---------------------------------------------------------------- telling the others
local line = {}
local function noteLine(x) return {to = open2(x) and "GUILD" or "OFFICER", t = ("O;=TN;%d;%s;%s;%d;%d;%d;%s"):format(math.floor(x.t / 60), (x.k == "out" and open2(x)) and "gone" or open2(x) and x.k or "out", x.n:gsub("[:,;]", ""), x.i, x.c, x.note.at, x.note.t or "")} end
local function pump() local x = table.remove(line, 1); if not x then line.on = nil; return end; local s = C.send(x.to or "GUILD", x.t); if s ~= "ok" then x.n = (x.n or 0) + 1; if x.n < 6 then table.insert(line, 1, x) end end; C_Timer.After(s == "ok" and 2 or 20, pump) end
local function tell(list)
  if not C.isOfficer(C.me()) then return end; local text, n = "", 0; local function out() if text ~= "" then line[#line + 1] = {t = "O;=T;" .. text}; text = "" end end
  for _, x in ipairs(list) do if isIn(x) and n < 90 then n = n + 1; local e = ("%d:%s:%d:%d"):format(math.floor(x.t / 60), x.n:gsub("[:,;]", ""), x.i, x.c); if #text + #e > 235 then out() end; text = text .. (text == "" and "" or ",") .. e end end; out(); n = 0
  local function out3() if text ~= "" then line[#line + 1] = {t = "O;=TO;" .. text}; text = "" end end
  for _, x in ipairs(list) do if not isIn(x) and n < 90 then n = n + 1; local e = ("%d:%s:%d:%d:%s"):format(math.floor(x.t / 60), x.n:gsub("[:,;]", ""), x.i, x.c, x.k == "fix" and "f" or "o"); if #text + #e > 235 then out3() end; text = text .. (text == "" and "" or ",") .. e end end; out3(); n = 0; for _, x in ipairs(list) do if x.note and open2(x) and n < 40 then n = n + 1; line[#line + 1] = noteLine(x) end end
  if not line.on and line[1] then line.on = true; pump() end
end
local function recent(gone) local o = {}; for _, x in ipairs(book().list) do if (gone == nil or isIn(x) ~= gone) and now() - x.t < 21 * 86400 then o[#o + 1] = x end end; return o end
local gave = -9999
local function count(gone) local d, n = recent(gone), 0; for _, x in ipairs(d) do if x.note and open2(x) then n = n + 1 end end; return #d + n end      -- gone = true: what was taken out, false: what went in
local function trim(t) t = (t or ""):gsub("[|%c]", " "):gsub("^%s+", ""):gsub("%s+$", ""); while #t > 120 do t = t:sub(1, -2) end; t = t:gsub("[\192-\255]?[\128-\191]*$", function(e) local b = e:byte(); return b and b >= 192 and #e < (b >= 240 and 4 or b >= 224 and 3 or 2) and "" or e end); return t end      -- never half a letter
function T.bankNote(x, t)                    -- an officer writes, empty takes it away again
  if not C.isOfficer(C.me()) then return end; t = trim(t); if t == (x.note and x.note.t or "") then return end; x.note = {t = t ~= "" and t or nil, by = C.me(), at = now(), pub = not isIn(x) or nil}
  line[#line + 1] = noteLine(x); if not line.on then line.on = true; pump() end; C.refresh()
end
local function noteHeard(who, rest)
  local m, k, n, i, c, at, t = rest:match("^=TN;(%d+);(%a+);([^;]+);(%d+);(%d+);(%d+);(.*)$"); if not m or not C.isOfficer(who) then return end; m, i, c, at = tonumber(m) * 60, tonumber(i), tonumber(c), tonumber(at); n = n:gsub("|", "")
  local pub = k == "gone" or k == "fix"; if k ~= "in" and not pub and (k ~= "out" or not C.isOfficer(C.me())) then return end; if k == "gone" then k = "out" end
  if m > now() + 7200 or m < now() - KEEP or at > now() + 600 or c < 1 or c > 1e9 then return end
  local best, gap; for _, y in ipairs(book().list) do if y.k == k and y.n == n and y.i == i and y.c == c then local d = math.abs(y.t - m); if d <= math.max(7500, (now() - m) * .05) and (not gap or d < gap) then best, gap = y, d end end end
  if not best then merge({{t = m, k = k, n = n, i = i, c = c}}, who); for _, y in ipairs(book().list) do if y.k == k and y.n == n and y.i == i and y.c == c and y.t == m then best = y end end end
  if best and not (best.note and best.note.at >= at) then t = trim(t); best.note = {t = t ~= "" and t or nil, by = who, at = at, pub = pub or nil}; C.refresh() end
end
function T.bankAsk() if C.active() then C.send("GUILD", "O;=T?;" .. count(false) .. ";" .. count(true)) end end
function T.bankHeard(who, rest)
  if rest:sub(1, 4) == "=TN;" then return noteHeard(who, rest) end
  local n, m2 = rest:match("^=T%?;(%d+);?(%d*)$"); n, m2 = tonumber(n), tonumber(m2)      -- copies before 0.57 only know deposits
  if n then local mine = recent(); if (count(false) > n or m2 and count(true) > m2) and C.isOfficer(C.me()) and GetTime() - gave > 600 then local at = GetTime(); C_Timer.After(math.random(5, 60), function() if gave < at then gave = GetTime(); tell(mine) end end) end; return end
  local t = rest:match("^=TO?;(.+)$"); if not t or not C.isOfficer(who) then return end; gave = GetTime(); local o, gone = {}, rest:sub(1, 4) == "=TO;"
  for m, name, i, c, how in t:gmatch("(%d+):([^:,]+):(%d+):(%d+):?(%a?)") do m, i, c = tonumber(m) * 60, tonumber(i), tonumber(c); if m < now() + 7200 and m > now() - KEEP and c > 0 and c < 1e9 then o[#o + 1] = {t = m, k = gone and (how == "f" and "fix" or "out") or "in", n = name:gsub("|", ""), i = i, c = c} end end; merge(o, who)
end

---------------------------------------------------------------- reading the log while the bank is open
local open, want, seen, openedAt = false, {}, 0, nil
local function ago(y, m, d, h) y, m, d, h = tonumber(y) or 0, tonumber(m) or 0, tonumber(d) or 0, tonumber(h) or 0; return now() - ((y * 365 + m * 30 + d) * 24 + h) * 3600 end
local function person(n) if isSecret(n) or type(n) ~= "string" then return end; return C.short(n) end
function T.bankRead()
  if not open then return end; local o, hid = {}, 0; local me = C.me()
  for tab = 1, GetNumGuildBankTabs() or 0 do for i = 1, GetNumGuildBankTransactions(tab) or 0 do
    local kind, name, link, count, _, _, y, m, d, h = GetGuildBankTransaction(tab, i); if isSecret(kind) or isSecret(link) or isSecret(count) or isSecret(h) then hid = hid + 1 else
      local id = type(link) == "string" and tonumber(link:match("item:(%d+)")); name = person(name); if id and name and (kind == "deposit" or kind == "withdraw") then o[#o + 1] = {t = ago(y, m, d, h), k = kind == "deposit" and "in" or "out", n = name, i = id, c = tonumber(count) or 1} end end end end
  for i = 1, GetNumGuildBankMoneyTransactions() or 0 do
    local kind, name, amount, y, m, d, h = GetGuildBankMoneyTransaction(i); if isSecret(kind) or isSecret(amount) or isSecret(h) then hid = hid + 1 else
      name = person(name); amount = tonumber(amount); if name and amount and amount > 0 and (kind == "deposit" or kind == "withdraw" or kind == "repair") then o[#o + 1] = {t = ago(y, m, d, h), k = kind == "deposit" and "in" or kind == "repair" and "fix" or "out", n = name, i = 0, c = amount} end end end
  seen = #o
  C.save("Guild bank log", #o > 0 and "ok" or hid > 0 and "hidden" or "empty", seen .. " lines" .. (hid > 0 and ", " .. hid .. " hidden" or "")); if #o == 0 then return end
  local new = merge(o, me); book().at = now(); T.askWhere(new); if #new > 0 then tell(new) end
end
-- an officer just took something out: ask them right away what it was for. Only their own line, only from the last hours
function T.askWhere(new)
  if not C.isOfficer(C.me()) or not T.bankTook or GetTime() - T.bankTook > 120 then return end
  for _, x in ipairs(new) do if x.k == "out" and x.n == C.me() and not x.note and now() - x.t < 7200 then T.bankTook = nil
    T.addToast({key = "bankwhy", title = "|cfff0c75eWhat was it for?|r", text = "|cff9c95b3You took something out of the guild bank.\nClick to write a note, everyone sees it.|r", lines = 2, time = 20, click = function() if T.ui and T.ui.note then T.ui.note(x) end end}); return end end
end
local soon
local function later() if soon then return end; soon = true; C_Timer.After(1.2, function() soon = nil; local ok, err = pcall(T.bankRead); if not ok then C.save("Guild bank log", "error", C.clean(err)) end end) end
local function ask() if not open or not C.active() or not QueryGuildBankLog or not GetNumGuildBankTabs then return end; local n = 0
  for tab = 1, GetNumGuildBankTabs() or 0 do n = n + 1; C_Timer.After(n * 0.7, function() if open then pcall(QueryGuildBankLog, tab) end end) end; C_Timer.After((n + 1) * 0.7, function() if open then pcall(QueryGuildBankLog, (MAX_GUILDBANK_TABS or 8) + 1) end end); C_Timer.After((n + 1) * 0.7 + 2, later) end
local f = CreateFrame("Frame"); for _, e in ipairs({"GUILDBANKFRAME_OPENED", "GUILDBANKFRAME_CLOSED", "GUILDBANKLOG_UPDATE", "GUILDBANK_UPDATE_MONEY", "GUILDBANKBAGSLOTS_CHANGED", "PLAYER_INTERACTION_MANAGER_FRAME_SHOW", "PLAYER_INTERACTION_MANAGER_FRAME_HIDE"}) do if not (C_EventUtils and C_EventUtils.IsEventValid) or C_EventUtils.IsEventValid(e) then pcall(f.RegisterEvent, f, e) end end
f:SetScript("OnEvent", function(_, event, kind)
  if not C.db() then return end; local bank = Enum and Enum.PlayerInteractionType and Enum.PlayerInteractionType.GuildBanker or 10
  if event == "GUILDBANKFRAME_OPENED" or event == "PLAYER_INTERACTION_MANAGER_FRAME_SHOW" and kind == bank then if not open then open, openedAt = true, GetTime(); C_Timer.After(1, ask) end
  elseif event == "GUILDBANKFRAME_CLOSED" or event == "PLAYER_INTERACTION_MANAGER_FRAME_HIDE" and kind == bank then open = false
  elseif event == "GUILDBANKLOG_UPDATE" and open then later()
  elseif open and (event == "GUILDBANK_UPDATE_MONEY" or event == "GUILDBANKBAGSLOTS_CHANGED") and not T.bankAgain and openedAt and GetTime() - openedAt > 8 then T.bankAgain = true; T.bankTook = GetTime(); C_Timer.After(3, function() T.bankAgain = nil; if open then ask() end end) end      -- something moved: read the log again
end)
C_Timer.After(75, function() pcall(T.bankAsk) end)

---------------------------------------------------------------- for the page
function T.bankLog() local o = {}; for _, x in ipairs(book().list) do o[#o + 1] = x end; return o, book().at end
function T.noteOf(x) local n = x.note; return n and n.t and (open2(x) or C.isOfficer(C.me())) and n or nil end
-- added up by person. Items count with the newest auction price anybody shared, un = items nobody has a price for. A price is only a guess of what it was worth
function T.bankBy()
  local by, o = {}, {}; for _, x in ipairs(book().list) do local p = by[x.n]; if not p then p = {n = x.n, gin = 0, vin = 0, nin = 0, gout = 0, vout = 0, nout = 0, fix = 0, un = 0}; by[x.n] = p; o[#o + 1] = p end
    if x.k == "fix" then p.fix = p.fix + x.c elseif x.i == 0 then local k = isIn(x) and "gin" or "gout"; p[k] = p[k] + x.c
    else local pr = T.newest and T.newest(x.i); local v, c = isIn(x) and "vin" or "vout", isIn(x) and "nin" or "nout"; p[c] = p[c] + x.c; if pr then p[v] = p[v] + pr * x.c else p.un = p.un + x.c end end end
  table.sort(o, function(a, b) local x, y = a.gin + a.vin, b.gin + b.vin; if x ~= y then return x > y end; return a.n < b.n end); return o
end
-- the whole book as text for the archive on uncapped.win. The website only adds what it doesn't have. UNG1~who copied~when~names~item=name,...~minute^kind^name^item^count^note by^note when^note;...~checksum
function T.bankText()
  local names, at, items, seen2, L = {}, {}, {}, {}, {}; local function clean(t) return (tostring(t or ""):gsub("[~;%^|@,=\n\r]", " ")) end
  local function n(x) x = clean(x); if not at[x] then names[#names + 1] = x; at[x] = #names end; return at[x] end; local l = book().list
  for i = #l, 1, -1 do local x = l[i]; if x.i > 0 and not seen2[x.i] then seen2[x.i] = true; local nm = T.name(x.i); if nm then items[#items + 1] = x.i .. "=" .. clean(nm) end end
    local e = {math.floor(x.t / 60), x.k == "in" and "i" or x.k == "fix" and "f" or "o", n(x.n), x.i, x.c}; if x.note and x.note.t and open2(x) then e[6], e[7], e[8] = n(x.note.by or "?"), x.note.at or 0, clean(x.note.t) end; L[#L + 1] = table.concat(e, "^") end
  local body = table.concat({"UNG1", clean(C.me()), now(), table.concat(names, ","), table.concat(items, ","), table.concat(L, ";")}, "~"); return body .. "~" .. C.checksum(body)
end
-- lines and notes since the last time I copied it for the website
function T.bankNew() local b, n = book(), 0; if not C.isOfficer(C.me()) then return 0 end; for _, x in ipairs(b.list) do if x.note and x.note.t and open2(x) then n = n + 1 end end; return math.max(0, #b.list + n - (b.up or 0)), #b.list + n end
function T.bankCopied() book().up = select(2, T.bankNew()) end
function T.bankSeen(x) local n = 0; for _ in pairs(x.by or {}) do n = n + 1 end; return n end
-- a raid's disenchants next to what the same person put in the bank until the next raid, 7 days at most
function T.bankRaids()
  local runs, o = {}, {}; for _, x in ipairs(T.runs(true)) do if x.r then local p = T.pot(x.r); local by = {}; for _, y in ipairs(p.rows) do if y.by and #y.mats > 0 then local z = by[y.by] or {items = 0, mats = {}, guess = false}; by[y.by] = z; z.items = z.items + 1; z.guess = z.guess or y.guess; for _, m in ipairs(y.mats) do z.mats[m[1]] = (z.mats[m[1]] or 0) + m[2] end end end; if next(by) then runs[#runs + 1] = {raid = x.raid, start = x.start, by = by} end end end
  for i, r in ipairs(runs) do for n, z in pairs(r.by) do local stop = r.start + 7 * 86400; for k = i - 1, 1, -1 do if runs[k].by[n] then stop = math.min(stop, runs[k].start); break end end
    local put, gold = {}, 0; for _, x in ipairs(book().list) do if isIn(x) and x.n == n and x.t >= r.start - 3600 and x.t < stop then if x.i == 0 then gold = gold + x.c elseif MATS[x.i] then put[x.i] = (put[x.i] or 0) + x.c end end end
    o[#o + 1] = {raid = r.raid, start = r.start, n = n, items = z.items, mats = z.mats, guess = z.guess, put = put, gold = gold} end end
  table.sort(o, function(a, b) if a.start ~= b.start then return a.start > b.start end; return a.n < b.n end); return o
end
---------------------------------------------------------------- who paid the repair: you or the guild bank. One line in your own chat, never saved or sent
-- The repair button itself says which of the two it is. A line only comes when the bill is really gone a moment later
local bill, asked = 0, nil
local function cost() local ok, c, can = pcall(GetRepairAllCost); if not ok or isSecret(c) or type(c) ~= "number" then return nil end; return c end
local function coins(c) local g, s, k, o = math.floor(c / 10000), math.floor(c / 100) % 100, c % 100, {}; if g > 0 then o[#o + 1] = g .. "g" end; if s > 0 then o[#o + 1] = s .. "s" end; if k > 0 then o[#o + 1] = k .. "c" end; return T.coins(table.concat(o, " ")) end
function T.repaired(guild)
  local c = cost(); if not c or c == 0 then c = bill end; if c == 0 then return end
  local mine = {guild = guild and true or false, c = asked and math.max(asked.c, c) or c}; asked = mine
  C_Timer.After(1.2, function()
    if asked ~= mine then return end; asked = nil; local left = cost(); if left and left > 0 then bill = left; return end; bill = 0   -- not paid, for example no guild bank money for your rank
    if not C.db() or C.db().map.norepair then return end
    C.say("repaired for " .. C.WHITE .. coins(mine.c) .. "|r, paid by " .. (mine.guild and "|cff7ee787the GUILD BANK|r" or C.WARN .. "YOU|r") .. ".")
  end)
end
if hooksecurefunc and RepairAllItems and GetRepairAllCost then
  pcall(hooksecurefunc, "RepairAllItems", function(guild) pcall(T.repaired, guild) end)
  local f = CreateFrame("Frame"); pcall(f.RegisterEvent, f, "MERCHANT_SHOW"); f:SetScript("OnEvent", function() bill = cost() or 0 end)
end
---------------------------------------------------------------- what you use up: potions, flasks, food, oils, bandages. Only on this PC, never sent
-- Something you can use is gone from your bags right after you cast or drank, and no shop, mail, trade, bank or profession window is open: that counts as used.
-- The price is the newest one from the auction house at that moment. Without one it waits (u, and q of that day) until somebody in the guild has a price, and g says it came later.
-- db.uses[character] = {start, all = {[item] = {n, c = copper, u = without a price, t = last, g}}, days = {[day] = {n, c, q = {[item] = n}, g}}}
local shops, had, cast, soon, late = {}, nil, nil, false, false
local function day(t) return date("%Y-%m-%d", t - 6 * 3600) end          -- a raid night ends at 6 in the morning
local function usable(id) local ok, _, _, _, _, _, class, sub = pcall(C_Item.GetItemInfoInstant, id); return ok and not isSecret(class) and (class == 0 or class == 7 and sub == 2) end
local function pack()
  local o = {}; for bag = 0, 4 do for slot = 1, C_Container.GetContainerNumSlots(bag) or 0 do local x = C_Container.GetContainerItemInfo(bag, slot)
    if isSecret(x) then return nil end; if x then if isSecret(x.itemID) or isSecret(x.stackCount) then return nil end; if x.itemID and usable(x.itemID) then o[x.itemID] = (o[x.itemID] or 0) + (x.stackCount or 1) end end end end; return o
end
function T.uses() local db, me = C.db(), C.me(); if not db or not me then return nil end; db.uses = db.uses or {}; local u = db.uses[me] or {start = now(), all = {}, days = {}}; db.uses[me] = u; return u end
local function used(id, n)
  local u = T.uses(); if not u then return end; local p = T.newest(id); local x, d = u.all[id] or {n = 0, c = 0, u = 0}, day(now()); u.all[id] = x; local z = u.days[d] or {n = 0, c = 0}; u.days[d] = z
  x.n, x.t, z.n = x.n + n, now(), z.n + n; if p then x.c = x.c + p * n; z.c = z.c + p * n else x.u = x.u + n; z.q = z.q or {}; z.q[id] = (z.q[id] or 0) + n end
  for k in pairs(u.days) do if k < day(now() - 40 * 86400) then u.days[k] = nil end end
end
local function compare()
  soon = false; local is = pack(); if not is then late = true; return end   -- the game hides the bags in some fights. Then it is compared after the fight
  if had and cast and (late or GetTime() - cast < 2.5) and not next(shops) then for id, n in pairs(had) do local gone = n - (is[id] or 0); if gone > 0 and gone <= 20 then used(id, gone) end end end
  had, cast, late = is, nil, false
end
-- prices that came in later. Gives back what is still without one
function T.usedFill()
  local u, want = T.uses(), {}; if not u then return want end
  for id, x in pairs(u.all) do if (x.u or 0) > 0 then local p = T.newest(id)
    if not p then want[#want + 1] = id else
      local left = x.u; x.c, x.u, x.g = x.c + p * x.u, 0, true
      for _, z in pairs(u.days) do local n = z.q and z.q[id]; if n then n = math.min(n, left); z.c, z.g, left = z.c + p * n, true, left - n; z.q[id] = nil end end
      local z = left > 0 and x.t and u.days[day(x.t)]; if z then z.c, z.g = z.c + p * left, true end end end end      -- from before 0.80 only the last day is known
  table.sort(want); return want
end
-- copper of the last days, 1 = tonight
function T.usedIn(days) local u, n, c = T.uses(), 0, 0; local late = false; local from = day(now() - (days - 1) * 86400); for k, z in pairs(u and u.days or {}) do if k >= from then n, c, late = n + z.n, c + z.c, late or z.g or false end end; return n, c, late end
function T.usedList() local u, l, n, c, no = T.uses(), {}, 0, 0, 0; for id, x in pairs(u and u.all or {}) do l[#l + 1] = {id = id, n = x.n, c = x.c, u = x.u, t = x.t, g = x.g}; n, c, no = n + x.n, c + x.c, no + x.u end; table.sort(l, function(a, b) if a.c ~= b.c then return a.c > b.c end; if a.n ~= b.n then return a.n > b.n end; return a.id < b.id end); return l, n, c, no end
local e = CreateFrame("Frame"); pcall(e.RegisterUnitEvent, e, "UNIT_SPELLCAST_SUCCEEDED", "player")
local OPEN = {MERCHANT_SHOW = "m", MAIL_SHOW = "p", TRADE_SHOW = "t", BANKFRAME_OPENED = "b", AUCTION_HOUSE_SHOW = "a", TRADE_SKILL_SHOW = "s", PLAYER_INTERACTION_MANAGER_FRAME_SHOW = "i"}
local SHUT = {MERCHANT_CLOSED = "m", MAIL_CLOSED = "p", TRADE_CLOSED = "t", BANKFRAME_CLOSED = "b", AUCTION_HOUSE_CLOSED = "a", TRADE_SKILL_CLOSE = "s", PLAYER_INTERACTION_MANAGER_FRAME_HIDE = "i"}
for k in pairs(OPEN) do pcall(e.RegisterEvent, e, k) end; for k in pairs(SHUT) do pcall(e.RegisterEvent, e, k) end; for _, k in ipairs({"BAG_UPDATE_DELAYED", "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED", "PLAYER_ENTERING_WORLD"}) do pcall(e.RegisterEvent, e, k) end
local function later(s) if soon then return end; soon = true; C_Timer.After(s, function() local ok, err = pcall(compare); if not ok then soon = false; C.save("What I use up", "error", C.clean(err)) end end) end
e:SetScript("OnEvent", function(_, event)
  if OPEN[event] then if not next(shops) then pcall(compare) end; shops[OPEN[event]] = true
  elseif SHUT[event] then local k = SHUT[event]; C_Timer.After(1, function() if next(shops) then had = nil; shops[k] = nil; later(0.1) end end)
  elseif event == "UNIT_SPELLCAST_SUCCEEDED" then cast = GetTime()
  elseif event == "PLAYER_REGEN_DISABLED" then shops = {}
  elseif event == "PLAYER_ENTERING_WORLD" then had, shops = nil, {}; later(4)
  else later(0.4) end
end)

---------------------------------------------------------------- what everybody used in our raids, boss by boss, with the price at the auction house. Guests too
-- Nothing new is sent for it: this copy saw everybody's flask, elixirs and food before each pull, and people with the addon tell the raid which potions they used (b.con in the raid's own record). The same stands in Warcraft Logs
local ITEM = {["Flask of Supreme Power"] = 13512, ["Flask of Distilled Wisdom"] = 13511, ["Flask of the Titans"] = 13510, ["Flask of Natural Aggression"] = 274274, ["Flask of Natural Precision"] = 274275, ["Elixir of the Mongoose"] = 13452, ["Greater Arcane Elixir"] = 13454, ["Greater Mageblood Elixir"] = 250341, ["Elixir of the Phalanx"] = 250329, ["Winterfall Firewater"] = 12820, ["Lesser Cleric's Elixir"] = 250331, ["Gift of Arthas"] = 9088, ["Lesser Mageblood Elixir"] = 250340, ["Elixir of Shadow Power"] = 9264, ["Elixir of Holy Power"] = 21546, ["Rumsey Rum Black Label"] = 21151, ["Greater Cleric's Elixir"] = 250333, ["Elixir of Sages"] = 250338, ["Elixir of the Sages"] = 13447, ["Elixir of the Owl"] = 250337, ["Elixir of Nature Power"] = 250343, ["Elixir of the Grizzly"] = 250351, ["Elixir of Minor Force"] = 247755, ["Troll's Blood Elixir"] = 3826, ["Elixir of Brute Force"] = 13453, ["Elixir of Greater Fortitude"] = 250335, ["Elixir of Greater Strength"] = 9206, ["Arcane Elixir"] = 9155, ["Minor Mageblood Elixir"] = 250339, ["Elixir of Strength"] = 250349, ["Lesser Arcane Elixir"] = 250342, ["Elixir of the Whale"] = 250348, ["Elixir of Greater Intellect"] = 9179, ["Major Mana Potion"] = 13444, ["Major Healing Potion"] = 13446, ["Goblin Sapper Charge"] = 10646, ["Greater Shadow Protection Potion"] = 13459, ["Superior Mana Potion"] = 13443, ["Major Frenzy Potion"] = 250943, ["Dense Dynamite"] = 18641, ["Heavy Runecloth Bandage"] = 14530, ["Frenzy Potion"] = 250940, ["Mighty Rage Potion"] = 13442, ["Major Spellblasting Potion"] = 250937, ["Dark Rune"] = 20520, ["Thistle Tea"] = 7676, ["Greater Frenzy Potion"] = 250941, ["Greater Stoneshield Potion"] = 13455, ["Greater Fire Protection Potion"] = 13457, ["Magic Resistance Potion"] = 9036, ["Limited Invulnerability Potion"] = 3387, ["Free Action Potion"] = 5634}
local byName, byAt = nil, -999
local function idOf(name)                    -- a buff can be called "Supreme Power", the flask "Flask of Supreme Power"
  for _, n in ipairs({name, "Flask of " .. name, "Elixir of " .. name}) do if ITEM[n] then return ITEM[n], n end end
  if not byName or GetTime() - byAt > 300 then byName, byAt = {}, GetTime(); for id, n in pairs(C.db().names or {}) do if type(n) == "string" then byName[n] = id end end end
  for _, n in ipairs({name, "Flask of " .. name, "Elixir of " .. name}) do if byName[n] then return byName[n], n end end
end
function T.useItem(name) local id, nm = idOf(name); return nm or name, id, id and T.newest(id) or nil end
-- one pull of one person: {n name, c copper, used = {{name, times, copper}}, on = {name}}. A flask costs once in two hours, an elixir once in half an hour, a wipe doesn't take them. After that it's only "still on".
-- Checked against what really left Melon's bags on Dec 30: 4, 4 and 3 elixirs, 1 flask and 12 mana potions in 14 pulls
local cache, cacheKey, cacheAt = nil, nil, -999
function T.conPulls()
  local key = 0; for _, r in ipairs(C.db().raids) do key = key + #r.bosses * 7 + (r.start or 0) % 1000 end; if cache and cacheKey == key and GetTime() - cacheAt < 20 then return cache end; local o, want = {}, {}
  for ri, r in ipairs(C.db().raids) do local st, k = {}, {}; for _, b in ipairs(r.bosses) do k[b.e] = (k[b.e] or 0) + 1
    if b.con then local p = {b = b.name, k = k[b.e], ok = b.ok, t = b.t, r = ri, raid = r.raid, c = 0, who = {}, seen = {}}; for n, x in pairs(b.con) do local y = {n = n, c = 0, used = {}, on = {}}; st[n] = st[n] or {}; if not x.no then p.seen[n] = true end
        local function put(name, times, rest) local nm, id, price = T.useItem(name); if rest and st[n][nm] and b.t - st[n][nm] < rest then if st[n][nm] < b.t then y.on[#y.on + 1] = nm end; return end; st[n][nm] = b.t; if id and not price then want[id] = true end; y.used[#y.used + 1] = {nm, times, (price or 0) * times}; y.c = y.c + (price or 0) * times end
        for name, c in tostring(x.p or x.q or ""):gmatch("([^,]+):(%d+)") do if not name:find("^Mana ") and not name:find("Healthstone") then put(name, tonumber(c)) end end      -- mana gems and healthstones are made by the class, they cost nothing
        if x.f then put(x.f, 1, 7200) end; for e in tostring(x.e or ""):gmatch("[^,]+") do e = e:gsub("^%s+", ""); if e ~= "" then put(e, 1, 1740) end end
        y.food = x.d; if #y.used + #y.on > 0 then table.sort(y.used, function(a, c) if a[3] ~= c[3] then return a[3] > c[3] end; return a[1] < c[1] end); p.c = p.c + y.c; p.who[#p.who + 1] = y end end
      table.sort(p.who, function(a, c) if a.c ~= c.c then return a.c > c.c end; return a.n < c.n end); table.insert(o, 1, p) end end end
  table.sort(o, function(a, c) return a.t > c.t end); o.want = {}; for id in pairs(want) do o.want[#o.want + 1] = id end; table.sort(o.want); cache, cacheKey, cacheAt = o, key, GetTime(); return o
end
-- added up per person, from the raids this copy was in, 30 days: {n, pulls, nights, c, c7, avg = a pull, night = a raid night, items = {{name, times, copper}}}
function T.conPeople()
  local by, l = {}, {}; for _, p in ipairs(T.conPulls()) do if now() - p.t < 30 * 86400 then
    local function get(n) local x = by[n]; if not x then x = {n = n, pulls = 0, nights = 0, c = 0, c7 = 0, at = {}, it = {}, items = {}}; by[n] = x; l[#l + 1] = x end; if not x.at[p.r] then x.at[p.r] = true; x.nights = x.nights + 1 end; return x end
    for n in pairs(p.seen) do local x = get(n); x.pulls = x.pulls + 1 end
    for _, y in ipairs(p.who) do local x = get(y.n); if not p.seen[y.n] then x.pulls = x.pulls + 1 end; x.c = x.c + y.c; if now() - p.t < 7 * 86400 then x.c7 = x.c7 + y.c end; for _, u in ipairs(y.used) do local z = x.it[u[1]]; if not z then z = {u[1], 0, 0}; x.it[u[1]] = z; x.items[#x.items + 1] = z end; z[2], z[3] = z[2] + u[2], z[3] + u[3] end end end end
  for _, x in ipairs(l) do x.avg, x.night = math.floor(x.c / math.max(1, x.pulls)), math.floor(x.c / math.max(1, x.nights)); table.sort(x.items, function(a, b) if a[3] ~= b[3] then return a[3] > b[3] end; if a[2] ~= b[2] then return a[2] > b[2] end; return a[1] < b[1] end) end
  table.sort(l, function(a, b) if a.avg ~= b.avg then return a.avg > b.avg end; return a.n < b.n end); return l, by
end
-- right now, the whole group, guests too: {n, far, on = {{name, copper}}, c, food, none = no flask and no elixir}
function T.conNow()
  local o = {}; for _, p in ipairs((T.buffCheck())) do local x = p.x; local y = {n = p.n, k = p.c, far = p.far, on = {}, c = 0, food = x and x.d, none = x and not x.f and #x.e == 0 or false}; if x then local l = {x.f}; for _, e in ipairs(x.e) do l[#l + 1] = e end; for _, name in ipairs(l) do local nm, _, price = T.useItem(name); y.on[#y.on + 1] = {nm, price or 0}; y.c = y.c + (price or 0) end end; o[#o + 1] = y end; return o
end
-- potions of people without the addon: only if the game lets us see what somebody else casts. Counted for the pull that is running, and it says on the Testing page if it was readable
local POT, potAt, seenPot = nil, -999, {}
local function pots() if POT and GetTime() - potAt < 600 then return POT end; POT, potAt = {}, GetTime(); local get = C_Item and C_Item.GetItemSpell or GetItemSpell; for name, id in pairs(ITEM) do local ok, _, spell = pcall(get or function() end, id); if ok and type(spell) == "number" and not isSecret(spell) and not name:find("Elixir") and not name:find("^Flask") then POT[spell] = name end end; return POT end
local f3 = CreateFrame("Frame"); pcall(f3.RegisterEvent, f3, "UNIT_SPELLCAST_SUCCEEDED"); f3:SetScript("OnEvent", function(_, _, unit, _, spell)
  if isSecret(unit) or type(unit) ~= "string" or not unit:find("^raid%d") or not T.pulling() then return end
  if isSecret(spell) then if GetTime() - (seenPot.hid or -999) > 60 then seenPot.hid = GetTime(); C.save("Potions of others", "hidden", "the spell") end; return end
  local name = pots()[spell]; if not name then return end; local n = C.short((GetRaidRosterInfo(tonumber(unit:match("%d+"))))); if not n then return end; C.save("Potions of others", "ok", "readable"); seenPot[n] = seenPot[n] or {}; seenPot[n][name] = (seenPot[n][name] or 0) + 1
end)
function T.potStart() seenPot = {hid = seenPot.hid} end
function T.potEnd(b) for n, l in pairs(seenPot) do if type(l) == "table" then local t = {}; for name, k in pairs(l) do t[#t + 1] = name .. ":" .. k end; table.sort(t); b.con = b.con or {}; local x = b.con[n] or {n = 0, no = true}; b.con[n] = x; x.q = table.concat(t, ","):sub(1, 200) end end; seenPot = {hid = seenPot.hid} end
