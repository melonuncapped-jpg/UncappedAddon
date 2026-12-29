-- Uncapped Addon: the guild bank, open for everybody. Who put in what, and what happened with the disenchants of a raid.
-- The game's own bank log is read when somebody opens the guild bank. It only goes back 25 lines a tab, so it is kept here for 60 days.
-- Everybody sees deposits. What was taken out stays on the officer's PC who read it, and only officers see it. Your own gold is never read.
-- An officer can write a note on a line: where it came from, where it went. O;=TN;minute;in or out;name;item;count;when;note, notes about things taken out go to officers only
-- O;=T;minute:name:item:count,... = deposits (item 0 = gold in copper) · O;=T?;number = what I have. Only officers' copies are believed, and the page says how many of them saw it
local _, T = ...
local C = T.core
local now, isSecret = C.now, C.isSecret
local KEEP, MATS = 60 * 86400, {}
for _, id in ipairs(T.MATLIST) do MATS[id] = true end
local function book() local db = C.db(); db.gbank = db.gbank or {list = {}}; return db.gbank end
local function isIn(x) return x.k == "in" end
-- one line of the log. The game only says how long ago it was, so the same line may be off by an hour or two the next time
local function merge(lines, who)
  local b, used, new, more = book(), {}, {}, {}
  for _, x in ipairs(lines) do local best, gap
    for i, y in ipairs(b.list) do if not used[i] and y.k == x.k and y.n == x.n and y.i == x.i and y.c == x.c then local d = math.abs(y.t - x.t); if d <= math.max(7500, (now() - x.t) * .05) and (not gap or d < gap) then best, gap = i, d end end end
    if best then used[best] = true; local y = b.list[best]; y.by = y.by or {}; if not y.by[who] then y.by[who] = true; more[#more + 1] = y end else new[#new + 1] = {t = x.t, k = x.k, n = x.n, i = x.i, c = x.c, by = {[who] = true}} end end
  for _, x in ipairs(new) do b.list[#b.list + 1] = x end; for i = #b.list, 1, -1 do if now() - b.list[i].t > KEEP then table.remove(b.list, i) end end
  table.sort(b.list, function(p, q) if p.t ~= q.t then return p.t > q.t end; if p.n ~= q.n then return p.n < q.n end; if p.i ~= q.i then return p.i < q.i end; return p.c > q.c end); while #b.list > 800 do table.remove(b.list) end
  if #new + #more > 0 then C.refresh() end; for _, x in ipairs(more) do new[#new + 1] = x end; return new      -- new lines, and the ones this person confirms for the first time
end

---------------------------------------------------------------- telling the others
local line = {}
local function noteLine(x) return {to = isIn(x) and "GUILD" or "OFFICER", t = ("O;=TN;%d;%s;%s;%d;%d;%d;%s"):format(math.floor(x.t / 60), x.k, x.n:gsub("[:,;]", ""), x.i, x.c, x.note.at, x.note.t or "")} end
local function pump() local x = table.remove(line, 1); if not x then line.on = nil; return end; local s = C.send(x.to or "GUILD", x.t); if s ~= "ok" then x.n = (x.n or 0) + 1; if x.n < 6 then table.insert(line, 1, x) end end; C_Timer.After(s == "ok" and 2 or 20, pump) end
local function tell(list)
  if not C.isOfficer(C.me()) then return end; local text, n = "", 0; local function out() if text ~= "" then line[#line + 1] = {t = "O;=T;" .. text}; text = "" end end
  for _, x in ipairs(list) do if isIn(x) and n < 90 then n = n + 1; local e = ("%d:%s:%d:%d"):format(math.floor(x.t / 60), x.n:gsub("[:,;]", ""), x.i, x.c); if #text + #e > 235 then out() end; text = text .. (text == "" and "" or ",") .. e end end; out(); n = 0; for _, x in ipairs(list) do if isIn(x) and x.note and n < 40 then n = n + 1; line[#line + 1] = noteLine(x) end end
  if not line.on and line[1] then line.on = true; pump() end
end
local function deposits() local o = {}; for _, x in ipairs(book().list) do if isIn(x) and now() - x.t < 21 * 86400 then o[#o + 1] = x end end; return o end
local gave = -9999
local function count() local d, n = deposits(), 0; for _, x in ipairs(d) do if x.note then n = n + 1 end end; return #d + n end
local function trim(t) t = (t or ""):gsub("[|%c]", " "):gsub("^%s+", ""):gsub("%s+$", ""); while #t > 120 do t = t:sub(1, -2) end; t = t:gsub("[\192-\255]?[\128-\191]*$", function(e) local b = e:byte(); return b and b >= 192 and #e < (b >= 240 and 4 or b >= 224 and 3 or 2) and "" or e end); return t end      -- never half a letter
function T.bankNote(x, t)                    -- an officer writes, empty takes it away again
  if not C.isOfficer(C.me()) then return end; t = trim(t); if t == (x.note and x.note.t or "") then return end; x.note = {t = t ~= "" and t or nil, by = C.me(), at = now()}
  line[#line + 1] = noteLine(x); if not line.on then line.on = true; pump() end; C.refresh()
end
local function noteHeard(who, rest)
  local m, k, n, i, c, at, t = rest:match("^=TN;(%d+);(%a+);([^;]+);(%d+);(%d+);(%d+);(.*)$"); if not m or not C.isOfficer(who) then return end; m, i, c, at = tonumber(m) * 60, tonumber(i), tonumber(c), tonumber(at); n = n:gsub("|", "")
  if k ~= "in" and (k ~= "out" or not C.isOfficer(C.me())) or m > now() + 7200 or m < now() - KEEP or at > now() + 600 or c < 1 or c > 1e9 then return end
  local best, gap; for _, y in ipairs(book().list) do if y.k == k and y.n == n and y.i == i and y.c == c then local d = math.abs(y.t - m); if d <= math.max(7500, (now() - m) * .05) and (not gap or d < gap) then best, gap = y, d end end end
  if not best then merge({{t = m, k = k, n = n, i = i, c = c}}, who); for _, y in ipairs(book().list) do if y.k == k and y.n == n and y.i == i and y.c == c and y.t == m then best = y end end end
  if best and not (best.note and best.note.at >= at) then t = trim(t); best.note = {t = t ~= "" and t or nil, by = who, at = at}; C.refresh() end
end
function T.bankAsk() if C.active() then C.send("GUILD", "O;=T?;" .. count()) end end
function T.bankHeard(who, rest)
  if rest:sub(1, 4) == "=TN;" then return noteHeard(who, rest) end
  local n = tonumber(rest:match("^=T%?;(%d+)$"))
  if n then local mine = deposits(); if count() > n and C.isOfficer(C.me()) and GetTime() - gave > 600 then local at = GetTime(); C_Timer.After(math.random(5, 60), function() if gave < at then gave = GetTime(); tell(mine) end end) end; return end
  local t = rest:match("^=T;(.+)$"); if not t or not C.isOfficer(who) then return end; gave = GetTime(); local o = {}
  for m, name, i, c in t:gmatch("(%d+):([^:,]+):(%d+):(%d+)") do m, i, c = tonumber(m) * 60, tonumber(i), tonumber(c); if m < now() + 7200 and m > now() - KEEP and c > 0 and c < 1e9 then o[#o + 1] = {t = m, k = "in", n = name:gsub("|", ""), i = i, c = c} end end; merge(o, who)
end

---------------------------------------------------------------- reading the log while the bank is open
local open, want, seen = false, {}, 0
local function ago(y, m, d, h) y, m, d, h = tonumber(y) or 0, tonumber(m) or 0, tonumber(d) or 0, tonumber(h) or 0; return now() - ((y * 365 + m * 30 + d) * 24 + h) * 3600 end
local function person(n) if isSecret(n) or type(n) ~= "string" then return end; return C.short(n) end
function T.bankRead()
  if not open then return end; local o, hid = {}, 0; local me = C.me()
  for tab = 1, GetNumGuildBankTabs() or 0 do for i = 1, GetNumGuildBankTransactions(tab) or 0 do
    local kind, name, link, count, _, _, y, m, d, h = GetGuildBankTransaction(tab, i); if isSecret(kind) or isSecret(link) or isSecret(count) or isSecret(h) then hid = hid + 1 else
      local id = type(link) == "string" and tonumber(link:match("item:(%d+)")); name = person(name); if id and name and (kind == "deposit" or kind == "withdraw") then o[#o + 1] = {t = ago(y, m, d, h), k = kind == "deposit" and "in" or "out", n = name, i = id, c = tonumber(count) or 1} end end end end
  for i = 1, GetNumGuildBankMoneyTransactions() or 0 do
    local kind, name, amount, y, m, d, h = GetGuildBankMoneyTransaction(i); if isSecret(kind) or isSecret(amount) or isSecret(h) then hid = hid + 1 else
      name = person(name); amount = tonumber(amount); if name and amount and amount > 0 and (kind == "deposit" or kind == "withdraw" or kind == "repair") then o[#o + 1] = {t = ago(y, m, d, h), k = kind == "deposit" and "in" or "out", n = name, i = 0, c = amount} end end end
  seen = #o; local officer = C.isOfficer(me); if not officer then for i = #o, 1, -1 do if not isIn(o[i]) then table.remove(o, i) end end end
  C.save("Guild bank log", #o > 0 and "ok" or hid > 0 and "hidden" or "empty", seen .. " lines" .. (hid > 0 and ", " .. hid .. " hidden" or "")); if #o == 0 then return end
  local new = merge(o, me); book().at = now(); if #new > 0 then tell(new) end
end
local soon
local function later() if soon then return end; soon = true; C_Timer.After(1.2, function() soon = nil; local ok, err = pcall(T.bankRead); if not ok then C.save("Guild bank log", "error", C.clean(err)) end end) end
local function ask() if not open or not C.active() or not QueryGuildBankLog or not GetNumGuildBankTabs then return end; local n = 0
  for tab = 1, GetNumGuildBankTabs() or 0 do n = n + 1; C_Timer.After(n * 0.7, function() if open then pcall(QueryGuildBankLog, tab) end end) end; C_Timer.After((n + 1) * 0.7, function() if open then pcall(QueryGuildBankLog, (MAX_GUILDBANK_TABS or 8) + 1) end end); C_Timer.After((n + 1) * 0.7 + 2, later) end
local f = CreateFrame("Frame"); for _, e in ipairs({"GUILDBANKFRAME_OPENED", "GUILDBANKFRAME_CLOSED", "GUILDBANKLOG_UPDATE", "PLAYER_INTERACTION_MANAGER_FRAME_SHOW", "PLAYER_INTERACTION_MANAGER_FRAME_HIDE"}) do if not (C_EventUtils and C_EventUtils.IsEventValid) or C_EventUtils.IsEventValid(e) then pcall(f.RegisterEvent, f, e) end end
f:SetScript("OnEvent", function(_, event, kind)
  if not C.db() then return end; local bank = Enum and Enum.PlayerInteractionType and Enum.PlayerInteractionType.GuildBanker or 10
  if event == "GUILDBANKFRAME_OPENED" or event == "PLAYER_INTERACTION_MANAGER_FRAME_SHOW" and kind == bank then if not open then open = true; C_Timer.After(1, ask) end
  elseif event == "GUILDBANKFRAME_CLOSED" or event == "PLAYER_INTERACTION_MANAGER_FRAME_HIDE" and kind == bank then open = false
  elseif event == "GUILDBANKLOG_UPDATE" and open then later() end
end)
C_Timer.After(75, function() pcall(T.bankAsk) end)

---------------------------------------------------------------- for the page
function T.bankLog(officer) local o = {}; for _, x in ipairs(book().list) do if isIn(x) or officer then o[#o + 1] = x end end; return o, book().at end
function T.bankSeen(x) local n = 0; for _ in pairs(x.by or {}) do n = n + 1 end; return n end
-- a raid's disenchants next to what the same person put in the bank until the next raid, 7 days at most
function T.bankRaids()
  local runs, o = {}, {}; for _, x in ipairs(T.runs(true)) do if x.r then local p = T.pot(x.r); local by = {}; for _, y in ipairs(p.rows) do if y.by and #y.mats > 0 then local z = by[y.by] or {items = 0, mats = {}, guess = false}; by[y.by] = z; z.items = z.items + 1; z.guess = z.guess or y.guess; for _, m in ipairs(y.mats) do z.mats[m[1]] = (z.mats[m[1]] or 0) + m[2] end end end; if next(by) then runs[#runs + 1] = {raid = x.raid, start = x.start, by = by} end end end
  for i, r in ipairs(runs) do for n, z in pairs(r.by) do local stop = r.start + 7 * 86400; for k = i - 1, 1, -1 do if runs[k].by[n] then stop = math.min(stop, runs[k].start); break end end
    local put, gold = {}, 0; for _, x in ipairs(book().list) do if isIn(x) and x.n == n and x.t >= r.start - 3600 and x.t < stop then if x.i == 0 then gold = gold + x.c elseif MATS[x.i] then put[x.i] = (put[x.i] or 0) + x.c end end end
    o[#o + 1] = {raid = r.raid, start = r.start, n = n, items = z.items, mats = z.mats, guess = z.guess, put = put, gold = gold} end end
  table.sort(o, function(a, b) if a.start ~= b.start then return a.start > b.start end; return a.n < b.n end); return o
end
