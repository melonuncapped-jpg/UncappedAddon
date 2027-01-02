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
  T.useNote(id, n, p)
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

---------------------------------------------------------------- comparing with the guild. Off until you press the button (db.useshare), and it goes both ways: who shares sees the others
-- "O;=FU;start;things 7 days;copper 7 days;things all;copper all;copper per pull;pulls;copper per raid night;nights" · "O;=FV;item.times.copper,..." the biggest ones · "O;=FU?" = show me yours · "O;=FU;-" = I stopped
local uTold, uAsked, uText, uWait = -999, -999, "", false
-- what one boss pull cost you in a guild raid: everything used since the pull before (half an hour at most), so the flask and food for it count too
-- u.pulls = {{b boss, k pull, ok, t when it ended, n things, c copper, i = {{item, times}}}}, the newest 60. Sent after the pull, only when you share: "O;=FX;when;pull;1 or 0;boss;copper;item.times,..."
local bag = {}
function T.useNote(id, n, p) bag[#bag + 1] = {id, n, p and p * n or 0, now()} end
function T.usePull(b, k)
  local name, ok, t = b.name, b.ok and true or nil, now(); if type(name) ~= "string" or isSecret(name) then return end
  C_Timer.After(7, function()                -- in some fights the bags are only readable afterwards
    local u = T.uses(); if not u then return end; local l, x = bag, {b = name, k = k, ok = ok, t = t, n = 0, c = 0, i = {}}; bag = {}; local at = {}
    for _, y in ipairs(l) do if y[4] > t - 1800 then x.n, x.c = x.n + y[2], x.c + y[3]; local z = at[y[1]]; if not z then z = {y[1], 0}; at[y[1]] = z; x.i[#x.i + 1] = z end; z[2] = z[2] + y[2] end end
    u.pulls = u.pulls or {}; table.insert(u.pulls, 1, x); u.pulls[61] = nil; T.usePullTell(x); C.refresh() end)
end
function T.usePullTell(x)
  if not C.db().useshare or x.n == 0 or not C.active() then return end; local a = ("O;=FX;%d;%d;%d;%s;%d;"):format(x.t, x.k, x.ok and 1 or 0, x.b:gsub("[;|~%c]", ""):sub(1, 40), x.c); local b = ""
  for _, y in ipairs(x.i) do local e = y[1] .. "." .. y[2]; if #a + #b + #e > 240 then break end; b = b .. (b == "" and "" or ",") .. e end
  C_Timer.After(2 + math.random() * 15, function() C.send("GUILD", a .. b) end)
end
-- your average: copper per pull, pulls, copper per raid night, nights. Every pull counts, also the ones where you used nothing
function T.useAvg()
  local u = T.uses(); local s, n, d, nights = 0, 0, {}, 0; for _, x in ipairs(u and u.pulls or {}) do s, n = s + x.c, n + 1; d[day(x.t)] = true end
  for _ in pairs(d) do nights = nights + 1 end; return n > 0 and math.floor(s / n) or 0, n, nights > 0 and math.floor(s / nights) or 0, nights
end
-- the last pulls with everybody who shares: {b, k, ok, t, who = {{name, copper, items}}, c = all together}, newest first. The same pull ends at the same moment for everybody, give or take a clock
function T.usePulls()
  local o = {}; if not C.db().useshare then return o end; local function add(n, x) for _, p in ipairs(o) do if p.b == x.b and math.abs(p.t - x.t) < 20 then p.who[#p.who + 1] = {n, x.c, x.i}; p.c = p.c + x.c; return end end; o[#o + 1] = {b = x.b, k = x.k, ok = x.ok, t = x.t, who = {{n, x.c, x.i}}, c = x.c} end
  local u = T.uses(); for _, x in ipairs(u and u.pulls or {}) do if x.n > 0 then add(C.me(), x) end end; for n, l in pairs(C.db().usep or {}) do for _, x in ipairs(l) do add(n, x) end end
  for _, p in ipairs(o) do table.sort(p.who, function(a, b) if a[2] ~= b[2] then return a[2] > b[2] end; return a[1] < b[1] end) end; table.sort(o, function(a, b) return a.t > b.t end); return o
end
function T.useTell(force)
  local db, u = C.db(), T.uses(); if not db.useshare or not u or not C.active() or GetTime() - uTold < (force and 30 or 600) then return end
  local n7, c7 = T.usedIn(7); local l, n, c = T.usedList(); if n == 0 then return end; local p, pn, r, rn = T.useAvg(); local a = ("O;=FU;%d;%d;%d;%d;%d;%d;%d;%d;%d"):format(u.start, n7, c7, n, c, p, pn, r, rn); if a == uText and not force then return end
  uTold, uText = GetTime(), a; local b = ""; for i, x in ipairs(l) do local e = ("%d.%d.%d"):format(x.id, x.n, x.c); if i > 12 or #b + #e > 225 then break end; b = b .. (b == "" and "" or ",") .. e end
  C.send("GUILD", a); C.send("GUILD", "O;=FV;" .. b)
end
function T.useAsk() if not C.db().useshare or GetTime() - uAsked < 300 then return end; uAsked = GetTime(); C.send("GUILD", "O;=FU?"); T.useTell() end
function T.useShare(on) local db = C.db(); db.useshare = on or nil; if on then uAsked = -999; T.useTell(true); T.useAsk() else db.useg, db.usep = nil, nil; C.send("GUILD", "O;=FU;-") end; C.refresh() end
function T.useHeard(who, rest)
  local db = C.db(); if not db.useshare or who == C.me() then return end; db.useg = db.useg or {}
  if rest == "=FU?" then if not uWait then uWait = true; C_Timer.After(math.max(0, 31 - (GetTime() - uTold)) + 1 + math.random() * 12, function() uWait = false; pcall(T.useTell, true) end) end; return end; if rest == "=FU;-" then db.useg[who] = nil; if db.usep then db.usep[who] = nil end; C.refresh(); return end
  local pt, pk, pok, pb, pc, pi = rest:match("^=FX;(%d+);(%d+);([01]);([^;|]+);(%d+);([%d%.,]+)$"); if pt then pt, pc = tonumber(pt), tonumber(pc); if math.abs(now() - pt) > 7200 or pc > 1e9 then return end; local i, n = {}, 0
    for id, k in pi:gmatch("(%d+)%.(%d+)") do if #i < 15 then i[#i + 1] = {tonumber(id), tonumber(k)}; n = n + tonumber(k) end end; db.usep = db.usep or {}; local l = db.usep[who] or {}; db.usep[who] = l; table.insert(l, 1, {b = pb, k = tonumber(pk), ok = pok == "1" or nil, t = pt, n = n, c = pc, i = i}); l[31] = nil; C.refresh(); return end
  local s, n7, c7, n, c, av, avn, ar, arn = rest:match("^=FU;(%d+);(%d+);(%d+);(%d+);(%d+);(%d+);(%d+);(%d+);(%d+)$"); if s then s, n7, c7, n, c = tonumber(s), tonumber(n7), tonumber(c7), tonumber(n), tonumber(c); if n > 1e6 or c > 1e10 or n7 > n then return end; local was = db.useg[who]; db.useg[who] = {at = now(), s = s, n7 = n7, c7 = c7, n = n, c = c, p = tonumber(av), pn = tonumber(avn), r = tonumber(ar), rn = tonumber(arn), top = was and was.top or {}}; C.refresh(); return end
  local t = rest:match("^=FV;([%d%.,]+)$"); local x = db.useg[who]; if not t or not x then return end; local top = {}; for id, k, g in t:gmatch("(%d+)%.(%d+)%.(%d+)") do if #top < 12 then top[#top + 1] = {id = tonumber(id), n = tonumber(k), c = tonumber(g)} end end; x.top = top; C.refresh()
end
-- one person: {s, n7, c7, n, c, top, at}. Only when you share yours
function T.useOf(n)
  if not C.db().useshare then return end; if n == C.me() then local u = T.uses(); local n7, c7 = T.usedIn(7); local l, k, c = T.usedList(); local p, pn, r, rn = T.useAvg(); return u and k > 0 and {p = p, pn = pn, r = r, rn = rn, s = u.start, n7 = n7, c7 = c7, n = k, c = c, top = l, at = now()} or nil end
  local x = (C.db().useg or {})[n]; if not x or now() - x.at > 30 * 86400 or not T.roster()[n] then return end; return x
end
-- everybody who shares, the most gold of the last 7 days first
function T.useRank()
  local o, me = {}, C.me(); if not C.db().useshare then return o end; local names = {[me] = true}; for n in pairs(C.db().useg or {}) do names[n] = true end
  for n in pairs(names) do local x = T.useOf(n); if x then o[#o + 1] = {n = n, n7 = now() - x.at < 7 * 86400 and x.n7 or 0, c7 = now() - x.at < 7 * 86400 and x.c7 or 0, k = x.n, c = x.c, p = (x.pn or 0) > 0 and x.p or nil, top = x.top[1]} end end
  table.sort(o, function(a, b) if a.c7 ~= b.c7 then return a.c7 > b.c7 end; if a.c ~= b.c then return a.c > b.c end; return a.n < b.n end); return o
end
C_Timer.After(240 + math.random(1, 120), function() pcall(T.useTell) end)
