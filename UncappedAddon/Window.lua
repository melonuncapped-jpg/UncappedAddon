-- Uncapped Addon: the window. Two looks, same pages. Simple is for everyone
-- Left: the menu, always there. Some menu points have a list in the middle (M.raids, ...), what you pick opens on the right.
-- A page is a list of parts (P.guild, P.runs, ...). Each look draws the same parts in its own way.
local ADDON, T = ...
local C = T.core
local GRAY, WHITE, GOOD, WARN, ACCENT, GOLD = C.GRAY, C.WHITE, C.GOOD, C.WARN, C.ACCENT, C.GOLD
local EPIC = "|cffb65cf5"
local U = {}; T.ui = U
local W, H = 1000, 640
local TOP, MENU, MID = 50, 172, 236           -- height of the bar on top, width of the menu, width of the list in the middle
local PW = W - MENU - 1                      -- width of the page right now
local PATH = "Interface\\AddOns\\" .. ADDON .. "\\"
local BG, CARD, FIELD, LINE, HOVER = {0.078, 0.071, 0.11}, {0.118, 0.102, 0.169}, {0.133, 0.118, 0.188}, {0.184, 0.161, 0.259}, {0.157, 0.137, 0.222}
local win, body, box, tab, q, off, lay, total = nil, nil, nil, "runs", nil, 0, {}, 0
local stack, sort = {}, {}                   -- pages opened on top of a menu point, and the column a table is sorted by
local hist, fwd = {}, {}                     -- where Back goes, and Forward after a Back
local mid = {off = 0, rows = {}, list = {}}  -- the list in the middle
local P, M = {}, {}
local pvp
local SIDE = {0.063, 0.055, 0.09}
local function simple() return C.db().map.egg ~= true end
local function date2(t) return date("%a, %b %d", t) end
local QUAL = {[0] = "|cff9d9d9d", [1] = "|cffffffff", [2] = "|cff1eff00", [3] = "|cff3d8eff", [5] = "|cffff8000"}
local function item(id, n)                   -- in the color of its quality. Terminal: the number of the item too, or only the number (the # button)
  local ok, q = pcall(C_Item.GetItemQualityByID, tonumber(id)); local c = ok and not C.isSecret(q) and QUAL[q] or EPIC; local ids = not simple() and (C.db().map.ids or "both")
  if ids == "only" then return c .. id .. "|r" end; return (ids == "both" and GRAY .. id .. "|r " or "") .. c .. n .. "|r" end
local function strip(t) return (t or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "") end

---------------------------------------------------------------- small drawing helpers
local function font(fs, face, size)
  local file = face == "term" and "Fonts\\ARIALN.TTF" or PATH .. "Inter-" .. face .. ".ttf"
  pcall(fs.SetFont, fs, file, size, ""); if not fs:GetFont() then fs:SetFont(STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF", size, "") end
end
local function text(f, face, size, side) local t = f:CreateFontString(nil, "OVERLAY"); font(t, face, size); t:SetJustifyH(side or "LEFT"); t:SetWordWrap(false); t:SetTextColor(0.925, 0.91, 0.961); return t end
local function put(r, f, x, y, w, h) r:ClearAllPoints(); r:SetPoint("TOPLEFT", f, "TOPLEFT", x, -y); if w then r:SetWidth(math.max(1, w)) end; if h then r:SetHeight(h) end end
local function fill(f, c, layer) local t = f:CreateTexture(nil, layer or "BACKGROUND"); t:SetColorTexture(c[1], c[2], c[3], 1); U.dyed[#U.dyed + 1] = function() t:SetColorTexture(c[1], c[2], c[3], 1) end; return t end
-- on the red side everything purple turns red: buttons, pills, lines. Only inside our window, pop-ups stay as they are
U.dyed = {}
function U.dye(c, f) if not pvp or c[3] <= c[1] or c[3] <= c[2] * 1.15 or c[3] > 0.7 then return c end; while f and f ~= win do f = f:GetParent() end; if not f then return c end; return {math.min(0.62, c[3] * 1.25), c[3] * 0.25, c[3] * 0.27} end
-- a box with round corners: four corner pictures and three plain strips. up / down = round at the top / bottom
local function rounded(f, layer)
  local b = {f = f, c = {}, s = {}}
  for i = 1, 4 do local t = f:CreateTexture(nil, layer or "BACKGROUND"); t:SetTexture(PATH .. "corner.tga"); t:SetTexCoord(i % 2 == 1 and 0 or 1, i % 2 == 1 and 1 or 0, i < 3 and 0 or 1, i < 3 and 1 or 0); b.c[i] = t end
  for i = 1, 3 do b.s[i] = f:CreateTexture(nil, layer or "BACKGROUND") end
  function b.set(x, y, w, h, r, up, down)
    local u, d = up == false and 0 or r, down == false and 0 or r
    for i = 1, 4 do local on = i < 3 and u > 0 or i > 2 and d > 0; b.c[i]:SetShown(on); if on then put(b.c[i], f, i % 2 == 1 and x or x + w - r, i < 3 and y or y + h - r, r, r) end end
    b.s[1]:SetShown(u > 0); if u > 0 then put(b.s[1], f, x + r, y, w - 2 * r, u) end; b.s[2]:SetShown(d > 0); if d > 0 then put(b.s[2], f, x + r, y + h - d, w - 2 * r, d) end; b.s[3]:SetShown(true); put(b.s[3], f, x, y + u, w, h - u - d)
  end
  U.dyed[#U.dyed + 1] = function() if b.k then b.color(b.k[1], b.k[2]) end end
  function b.color(c, c2)
    b.k = {c, c2}; c, c2 = U.dye(c, f), c2 and U.dye(c2, f)
    for i = 1, 4 do local k = c2 and i % 2 == 0 and c2 or c; b.c[i]:SetVertexColor(k[1], k[2], k[3], 1) end
    for i = 1, 3 do b.s[i]:SetColorTexture(c[1], c[2], c[3], 1); if c2 and b.s[i].SetGradient and CreateColor then b.s[i]:SetColorTexture(1, 1, 1, 1); pcall(b.s[i].SetGradient, b.s[i], "HORIZONTAL", CreateColor(c[1], c[2], c[3], 1), CreateColor(c2[1], c2[2], c2[3], 1)) end end
  end
  function b.show(on) for i = 1, 4 do if not on then b.c[i]:Hide() end end; for i = 1, 3 do if not on then b.s[i]:Hide() end end end
  return b
end
local function button(parent, size, fn)      -- the small round button of the Simple look
  local b = CreateFrame("Button", nil, parent); b.bg = rounded(b); b.t = text(b, "SemiBold", size or 12, "CENTER"); b.t:SetPoint("CENTER"); b:SetHeight(26)
  function b.label(t, w, c, tc) b.t:SetText(t); b:SetWidth(w); b.bg.set(0, 0, w, 26, 7); b.bg.color(c or {0.22, 0.157, 0.353}); b.c = c or {0.22, 0.157, 0.353}; b.t:SetTextColor(unpack(tc or {0.902, 0.827, 1})) end
  b:SetScript("OnClick", function(self) if self.fn then if win and win:IsShown() then T.tick("click") end; self.fn() end end); return b
end
-- what the small pop-ups are made of, the same look as the window
T.look = {button = button, text = text, put = put, rounded = rounded, item = item, logo = PATH .. "icon.tga",
  card = function(f) local a, b = rounded(f, "BACKGROUND"), rounded(f, "BORDER"); return function(w, h) a.set(0, 0, w, h, 16); a.color({0.255, 0.22, 0.36}); b.set(1, 1, w - 2, h - 2, 15); b.color(BG) end end,
  big = function(f, label, c, tc, fn) local b = CreateFrame("Button", nil, f); b:SetSize(160, 34); b:SetPoint("TOPLEFT", label == "Roll" and 16 or 184, -94); b.bg = rounded(b); b.bg.set(0, 0, 160, 34, 10); b.bg.color(c); b.t = text(b, "SemiBold", 13.5, "CENTER"); b.t:SetPoint("CENTER"); b.t:SetText(label); b.t:SetTextColor(unpack(tc))
    b:SetScript("OnEnter", function() b.bg.color({math.min(1, c[1] + 0.07), math.min(1, c[2] + 0.07), math.min(1, c[3] + 0.07)}) end); b:SetScript("OnLeave", function() b.bg.color(c) end); b:SetScript("OnClick", fn); return b end}
local function whisper(raw) local fn = ChatFrameUtil and ChatFrameUtil.SendTell or ChatFrame_SendTell; if fn then fn(raw) end end
local function hover(f, d)
  if d.dead then T.deadSound() end
  T.tipId = d.link and not (d.who and f.hot) and T.entry(tonumber(d.link:match("item:(%d+)")) or 0) and tonumber(d.link:match("item:(%d+)")) or nil
  if d.link or d.tip then GameTooltip:SetOwner(f, "ANCHOR_CURSOR"); GameTooltip:ClearLines(); if d.link then pcall(GameTooltip.SetHyperlink, GameTooltip, d.link:match("item:[%-%d:]+") or d.link) else for _, t in ipairs(d.tip) do T.tipLine(t) end end; GameTooltip:Show() end
end
---------------------------------------------------------------- links: from here into the chat box, and from the chat (or a bag) into here
local function chatBox() local ok, e = pcall(function() return ChatFrameUtil and ChatFrameUtil.GetActiveWindow and ChatFrameUtil.GetActiveWindow() or ChatEdit_GetActiveWindow and ChatEdit_GetActiveWindow() or nil end); return ok and e and e.Insert and e or nil end
local function typing() local e = chatBox(); if not e then return false end; if not e.HasFocus then return true end; local ok, on = pcall(e.HasFocus, e); return ok and on and true or false end      -- some chat styles always have an "active" line, even when nobody types
-- an open note takes the name of anything you shift-click, from the chat, a bag or this window. A chat line where you are typing goes first
function T.toNote(name) local f = win and win.noteBox; if not f or not f:IsShown() or typing() then return false end; if name and name ~= "" then f.e:Insert("[" .. name .. "] "); f.e:SetFocus() end; return true end
function T.toChat(id, tries)
  if T.toNote(T.name(id)) then return end
  local e = chatBox(); if not e then if not tries then C.say("Open a chat line first (Enter), then shift-click the item.") end; return end
  local _, full = (C_Item.GetItemInfo or GetItemInfo)(id); if full and not C.isSecret(full) then e:Insert(full) elseif (tries or 0) < 8 then pcall(C_Item.RequestLoadItemDataByID, id); C_Timer.After(0.25, function() T.toChat(id, (tries or 0) + 1) end) end
end
-- the name goes into the search box. Something the search doesn't know (a grey drop, say) opens its own page instead
function T.lookUp(link, name)
  if type(link) ~= "string" or C.isSecret(link) or not C.active() then return end; if not UncappedAddonWindow or not UncappedAddonWindow:IsShown() then T.toggle() end; if not UncappedAddonWindow or not UncappedAddonWindow:IsShown() then return end
  local id = tonumber(link:match("item:(%d+)")); if id then name = T.name(id) or name; box:ClearFocus()
    local ok, l = pcall(function() return name and name ~= "" and P.search(name) end); if ok and l and not l.none then U.ask(name) else box:SetText(""); q, stack = nil, {}; U.open(function() return P.ah(id) end) end
  elseif name and name ~= "" and (link:find("enchant:") or link:find("spell:") or link:find("^trade")) then box:ClearFocus(); U.ask((name:gsub("^[^:]+: ", ""))) end
end
local tookAt = -9
local function take2(link, name, always)
  if GetTime() ~= tookAt and (link:find("item:") or link:find("enchant:") or link:find("spell:")) and T.toNote(T.name(tonumber(link:match("item:(%d+)")) or 0) or name and (name:gsub("^[^:]+: ", "")) or nil) then tookAt = GetTime(); return end
  if not UncappedAddonWindow or not UncappedAddonWindow:IsShown() or GetTime() == tookAt or not always and typing() then return end; tookAt = GetTime(); T.lookUp(link, name) end
if hooksecurefunc then
  -- a link in the chat: shift + click = into the open chat line, or into this window when it is open and nobody is typing. Shift + right click = always into this window.
  -- The game has several ways a click can go, so all of them are listened to. Only the first one counts
  local function took(link, shown, b) if type(link) ~= "string" or C.isSecret(link) or C.isSecret(shown) or not IsShiftKeyDown() then return end; local ok, err = pcall(take2, link:match("|H(.-)|h") or link, (type(shown) == "string" and shown or link):match("%[(.-)%]"), b == "RightButton"); if not ok then C.save("Link from the chat", "error", C.clean(err)) end end
  if SetItemRef then hooksecurefunc("SetItemRef", took) end
  if HandleModifiedItemClick then hooksecurefunc("HandleModifiedItemClick", function(link) took(link) end) end
  if ChatFrameUtil and ChatFrameUtil.InsertLink then hooksecurefunc(ChatFrameUtil, "InsertLink", function(link) took(link) end) end
  for i = 1, 20 do local f = _G["ChatFrame" .. i]; if type(f) == "table" and f.HookScript then pcall(f.HookScript, f, "OnHyperlinkClick", function(_, link, shown, b) took(link, shown, b) end) end end
end
-- parts of the Overview somebody doesn't want: shift-click the title, or Settings. The weekly box also stops counting and sharing
local BITS = {{"sr", "Soft reserves (beta test)"}, {"check", "My raid check"}, {"parse", "Your parses"}, {"watch", "Watchlist"}, {"cds", "Cooldowns"}, {"week", "This week"}, {"beaten", "Places you beat"}, {"box", "Weekly box"}, {"used", "What I use up"}, {"loot", "My raid loot"}, {"ready", "Are you ready?"}, {"today", "Today in Uncapped"}}
local function hidden(k) local h = C.db().hide; return h and h[k] or false end
function T.hideBit(k) local db = C.db(); db.hide = db.hide or {}; db.hide[k] = not db.hide[k] or nil; local name = k; for _, x in ipairs(BITS) do if x[1] == k then name = x[2] end end
  C.say(db.hide[k] and "Hidden: " .. name .. "." .. (k == "box" and " Your boxes aren't written down or shared any more, and you don't see the others'." or k == "loot" and " Raid loot is still tracked for everyone, it's part of the loot rules." or "") .. " Settings brings it back." or name .. " is back."); if k == "box" then C.changed(); C_Timer.After(130, C.changed) end; U.draw() end
local function clicked(d)
  if d.hide and IsShiftKeyDown() then return T.hideBit(d.hide) end
  if d.link and IsShiftKeyDown() then local id = tonumber(d.link:match("item:(%d+)")); if id then T.toChat(id) end; return end
  if d.click then if not d.plain then T.tick("click") end; d.click() end
end

---------------------------------------------------------------- the pieces a page is made of, one pool per kind
local make, paint, pool, used = {}, {}, {}, {}
local function take(kind) local p = pool[kind]; if not p then p = {}; pool[kind] = p end; used[kind] = (used[kind] or 0) + 1; local f = p[used[kind]]
  if not f then f = CreateFrame("Frame", nil, body); f:EnableMouse(true); f:SetScript("OnMouseUp", function(self, b) if not (U.side and U.side(b)) and self.d then clicked(self.d) end end); f:SetScript("OnEnter", function(self) if self.d then hover(self, self.d); if self.light and (self.d.click or self.d.link) then self.light(true) end end end); f:SetScript("OnLeave", function(self) T.tipId = nil; GameTooltip:Hide(); if self.light then self.light(false) end end); make[kind](f); p[used[kind]] = f end; return f end

-- Simple: a line in a card
-- a small x at the end of a line, for lines you can take off
local function cross(f, d, x)
  if d.del and not f.del then local b = CreateFrame("Button", nil, f); f.del = b; b:SetSize(18, 18); b.t = text(b, "SemiBold", 13); b.t:SetPoint("CENTER"); b.t:SetText(GRAY .. "×|r"); b:SetFrameLevel(f:GetFrameLevel() + 5)
    b:SetScript("OnEnter", function(self) self.t:SetText(WARN .. "×|r"); f.light(true); GameTooltip:SetOwner(self, "ANCHOR_RIGHT"); GameTooltip:ClearLines(); GameTooltip:AddLine(f.d and f.d.delTip or "Remove"); GameTooltip:Show() end); b:SetScript("OnLeave", function(self) self.t:SetText(GRAY .. "×|r"); f.light(false); GameTooltip:Hide() end)
    b:SetScript("OnClick", function() GameTooltip:Hide(); if f.d and f.d.del then f.d.del() end end) end
  if f.del then f.del:SetShown(d.del ~= nil); f.del:ClearAllPoints(); f.del:SetPoint("RIGHT", f, "RIGHT", x, 0) end
end
function make.row(f)
  f.bg = rounded(f); f.sep = fill(f, LINE, "ARTWORK"); f.dot = f:CreateTexture(nil, "ARTWORK"); f.dot:SetTexture(PATH .. "dot.tga"); f.icon = f:CreateTexture(nil, "ARTWORK"); f.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
  f.a, f.b, f.r, f.s = text(f, "SemiBold", 13), text(f, "Regular", 11), text(f, "Regular", 12.5, "RIGHT"), text(f, "Regular", 11, "RIGHT"); f.go = text(f, "Regular", 17); f.go:SetText(GRAY .. "›|r"); f.btn = button(f); f.light = function(on) f.bg.color(on and HOVER or CARD) end
  local hot = CreateFrame("Frame", nil, f); f.hot = hot; hot:EnableMouse(true); hot:Hide(); hot:SetScript("OnMouseUp", function(_, b) if not (U.side and U.side(b)) and f.d then clicked(f.d) end end); hot:SetScript("OnLeave", function() GameTooltip:Hide(); f.light(false) end)
  hot:SetScript("OnEnter", function(self) if f.d and f.d.who then T.tipId = nil; f.light(true); GameTooltip:SetOwner(self, "ANCHOR_CURSOR"); GameTooltip:ClearLines(); T.whoTip(GameTooltip, f.d.who); GameTooltip:Show() end end)      -- the right side: who is ahead of you
end
function paint.row(f, d, w, h)
  f.bg.set(0, 0, w, h, 10, d.first or false, d.last or false); f.bg.color(CARD); f.sep:SetShown(not d.first); put(f.sep, f, 14, 0, w - 28, 1)
  local x = 14; f.dot:SetShown(d.dot ~= nil); if d.dot ~= nil then put(f.dot, f, x, h / 2 - 4, 8, 8); if d.dot then f.dot:SetVertexColor(0.373, 0.839, 0.545) else f.dot:SetVertexColor(0.29, 0.267, 0.376) end; x = x + 19 end
  f.icon:SetShown(d.icon ~= nil); if d.icon then f.icon:SetTexture(d.icon); put(f.icon, f, x, h / 2 - 12, 24, 24); x = x + 34 end
  local right = w - 14; f.go:SetShown(d.click ~= nil and not d.btn and not d.plain); if d.click and not d.btn and not d.plain then put(f.go, f, right - 6, h / 2 - 11, 12, 20); right = right - 16 end; cross(f, d, -8); if d.del then f.go:Hide(); right = w - 32 end
  f.btn:SetShown(d.btn ~= nil); if d.btn then f.btn.fn = d.btn[2]; f.btn.label(d.btn[1], 76); f.btn:ClearAllPoints(); f.btn:SetPoint("RIGHT", f, "RIGHT", -12, 0); right = right - 84 end
  local wide = d.r and d.r ~= "" and (d.wide or 150) or 0; f.r:SetShown(wide > 0); f.s:SetShown(wide > 0 and d.rsub ~= nil and d.rsub ~= "")
  if wide > 0 then f.r:SetText(d.r); f.s:SetText(GRAY .. (d.rsub or "") .. "|r"); put(f.r, f, right - wide, f.s:IsShown() and 6 or h / 2 - 8, wide, 16); put(f.s, f, right - wide, 23, wide, 14) end
  f.hot:SetShown(d.who ~= nil and wide > 0); if d.who and wide > 0 then put(f.hot, f, w - wide - 22, 1, wide + 22, h - 2) end
  f.a:SetText(d.name); f.b:SetText(GRAY .. (d.sub or "") .. "|r"); local sub = d.sub and d.sub ~= ""; f.b:SetShown(sub and true or false); put(f.a, f, x, sub and 6 or h / 2 - 8, right - wide - x - 8, 16); put(f.b, f, x, 23, right - wide - x - 8, 14)
end
function make.h2(f) f.a, f.r = text(f, "SemiBold", 11.5), text(f, "Regular", 11.5, "RIGHT") end
function paint.h2(f, d, w) f.a:SetText(GRAY .. d.title .. "|r"); f.r:SetText((d.click and ACCENT or GRAY) .. (d.right or "") .. "|r"); put(f.a, f, 4, 10, w * 0.6, 14); put(f.r, f, w * 0.6, 10, w * 0.4 - 4, 14) end
function make.hero(f) f.icon = f:CreateTexture(nil, "ARTWORK"); f.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92); f.a, f.b = text(f, "Bold", 21), text(f, "Regular", 12.5); f.btn = button(f); f.light = function(on) f.a:SetAlpha(on and f.d and f.d.click and 0.7 or 1) end end
function paint.hero(f, d, w) f.a:SetAlpha(1); local x = 4; f.icon:SetShown(d.icon ~= nil); if d.icon then f.icon:SetTexture(d.icon); put(f.icon, f, 4, 9, 42, 42); x = 62 end; f.a:SetText(d.title); f.b:SetText(GRAY .. (d.sub or "") .. "|r"); local bw = d.btn and (d.btn[3] or 80) + 10 or 4; put(f.a, f, x, 8, w - x - bw, 26); put(f.b, f, x, 35, w - x - bw, 16)
  f.btn:SetShown(d.btn ~= nil); if d.btn then f.btn.fn = d.btn[2]; f.btn.label(d.btn[1], d.btn[3] or 80); f.btn:ClearAllPoints(); f.btn:SetPoint("RIGHT", f, "RIGHT", -4, 0) end end
-- a number in its own box
function make.tile(f) f.bg = rounded(f); f.v, f.l = text(f, "Bold", 16), text(f, "Regular", 11); f.light = function(on) f.bg.color(on and f.d and f.d.click and HOVER or CARD) end end
function paint.tile(f, d, w, h) f.bg.set(0, 0, w, h, 9); f.bg.color(CARD); f.l:SetText(GRAY .. d[2] .. "|r"); f.v:SetText(d[1]); put(f.l, f, 11, 7, w - 18, 13); put(f.v, f, 11, 21, w - 18, 20) end
-- the price of an item, one bar per day it was scanned: from the cheapest to the dearest offer. Green = up since the scan before, red = down
function make.chart(f) f.bg = rounded(f); f.a, f.r = text(f, "SemiBold", 11.5), text(f, "SemiBold", 11.5, "RIGHT"); f.hi, f.lo, f.from, f.to = text(f, "Regular", 11, "RIGHT"), text(f, "Regular", 11, "RIGHT"), text(f, "Regular", 11), text(f, "Regular", 11, "RIGHT"); f.b = {}; for i = 1, 21 do f.b[i] = f:CreateTexture(nil, "ARTWORK") end; f.we = {}; for i = 1, 21 do f.we[i] = f:CreateTexture(nil, "BORDER"); f.we[i]:SetColorTexture(0.65, 0.45, 1, 0.17) end end
function paint.chart(f, d, w, h)
  f.bg.set(0, 0, w, h, 9); f.bg.color(CARD); local l, lo, hi = d.days, nil, nil; local mid = {}; for i, x in ipairs(l) do mid[i] = x.lo end; table.sort(mid); local cap = mid[math.ceil(#mid / 2)] * 1.5      -- one silly offer must not flatten the rest
  for _, x in ipairs(l) do lo, hi = math.min(lo or x.lo, x.lo), math.max(hi or 0, math.max(x.lo, math.min(x.hi, cap))) end; local span = math.max(1, hi - lo); local first, last = l[1], l[#l]; local all = math.max(1, last.day - first.day)
  local X, Y, bw, bh = 12, 28, w - 108, h - 52; local step = bw / (all + 1); local thick = math.max(3, math.min(14, step - 3))
  for i = 1, 21 do local t, wd = f.we[i], i <= all + 1 and date("%w", first.at + (i - 1) * 86400 + 43200); local on = wd == "0" or wd == "6"; t:SetShown(on); if on then put(t, f, X + (i - 1) * step, Y - 3, step, bh + 6) end end      -- Saturday and Sunday
  for i = 1, 21 do local t, x = f.b[i], l[i]; t:SetShown(x ~= nil); if x then local top = math.max(x.lo, math.min(x.hi, cap)); local y1, y2 = bh * (hi - top) / span, bh * (hi - x.lo) / span; if y2 - y1 < 3 then y1 = math.max(0, y2 - 3); y2 = y1 + 3 end; local p = l[i - 1]
    if not p or p.lo == x.lo then t:SetColorTexture(0.61, 0.58, 0.7, 1) elseif x.lo > p.lo then t:SetColorTexture(0.373, 0.839, 0.545, 1) else t:SetColorTexture(1, 0.478, 0.42, 1) end; put(t, f, X + (x.day - first.day) * step + (step - thick) / 2, Y + y1, thick, y2 - y1) end end
  local ch = math.floor((last.lo - first.lo) / first.lo * 100 + 0.5); f.a:SetText(GRAY .. "Your scans, " .. all + 1 .. " days   |r|cffb79cf0purple = weekend|r"); f.r:SetText(ch == 0 and WHITE .. "no change|r" or (ch > 0 and GOOD .. "+" or WARN) .. ch .. "%|r"); put(f.a, f, 11, 8, w * 0.6, 14); put(f.r, f, w * 0.6, 8, w * 0.4 - 11, 14)
  f.hi:SetText(GRAY .. T.gold(hi) .. "|r"); f.lo:SetText(GRAY .. T.gold(lo) .. "|r"); put(f.hi, f, w - 96, Y - 2, 85, 13); put(f.lo, f, w - 96, Y + bh - 11, 85, 13); f.from:SetText(GRAY .. date("%b %d", first.at) .. "|r"); f.to:SetText(GRAY .. date("%b %d", last.at) .. "|r"); put(f.from, f, X, h - 19, 100, 13); put(f.to, f, X + bw - 100, h - 19, 100, 13)
end
-- names in columns: a card with a title, and one line per name on top of it
function make.gbg(f) f:EnableMouse(false); f.bg = rounded(f); f.a = text(f, "SemiBold", 11.5) end
function paint.gbg(f, d, w, h) f.bg.set(0, 0, w, h, 9); f.bg.color(CARD); f.a:SetText(GRAY .. d.title .. "|r"); put(f.a, f, 11, 8, w - 18, 14) end
function make.gn(f) f:SetFrameLevel(body:GetFrameLevel() + 3); f.me = rounded(f);      -- above the box behind it, or the box takes the click
  f.dot = f:CreateTexture(nil, "ARTWORK"); f.dot:SetTexture(PATH .. "dot.tga"); f.a = text(f, "Regular", 12); f.light = function(on) f.a:SetAlpha(on and 0.7 or 1) end end
function paint.gn(f, d, w, h) f.me.show(false); if d.me then f.me.set(5, 0, w - 10, h, 5); f.me.color({0.29, 0.184, 0.5}) end; put(f.dot, f, 11, h / 2 - 3, 6, 6); if d.on then f.dot:SetVertexColor(0.373, 0.839, 0.545) else f.dot:SetVertexColor(0.29, 0.267, 0.376) end; f.a:SetText(d.name); put(f.a, f, 23, h / 2 - 8, w - 30, 16) end
function make.night(f) f.bg = rounded(f); f.more = text(f, "Regular", 11.5); f.s, f.a, f.b, f.m = text(f, "SemiBold", 11.5), text(f, "Bold", 24), text(f, "Regular", 12.5), text(f, "Regular", 11); f.x = {}; for i = 1, 3 do f.x[i] = text(f, "SemiBold", 13) end; f.btn = button(f) end
function paint.night(f, d, w, h)
  f.bg.set(0, 0, w, h, 13); f.bg.color({0.227, 0.145, 0.376}, {0.141, 0.106, 0.227}); f.s:SetText("|cffd5bcff" .. d.small .. "|r"); f.a:SetText(d.title); f.b:SetText("|cffc5bbdb" .. d.sub .. "|r"); put(f.s, f, 18, 14, w - 36, 14); put(f.a, f, 18, 30, w - 36, 29); put(f.b, f, 18, 61, w - 36, 16)
  f.m:SetText("|cffb5a8d0" .. d.mineTitle .. "|r"); put(f.m, f, 18, 86, 300, 14); for i = 1, 3 do local x = d.mine[i]; f.x[i]:SetShown(x ~= nil); if x then f.x[i]:SetText(x[1]); put(f.x[i], f, 18, 84 + i * 18, w - 190, 17) end end
  f.more:SetShown(#d.mine > 3); if #d.mine > 3 then f.more:SetText("|cffb5a8d0and " .. #d.mine - 3 .. " more|r"); put(f.more, f, 18, 157, 200, 14) end
  f.btn:SetShown(d.btn ~= nil); if d.btn then f.btn.fn = d.btn[2]; f.btn.label(d.btn[1], 104, {0.925, 0.89, 0.984}, {0.153, 0.102, 0.251}); f.btn:ClearAllPoints(); f.btn:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -18, 16) end
end
-- a row of small buttons to pick from
function make.pills(f) f.b = {}; for i = 1, 14 do f.b[i] = button(f, 11.5) end end
function paint.pills(f, d) for i = 1, 14 do local b, p = f.b[i], d.pills[i]; b:SetShown(p ~= nil); if p then b.fn = p.fn; b.label(p.t, p.w, p.on and {0.353, 0.227, 0.6} or CARD, p.on and {1, 1, 1} or {0.72, 0.68, 0.82}); b:ClearAllPoints(); b:SetPoint("TOPLEFT", f, "TOPLEFT", p.x, -p.y) end end end
local function layPills(p, w) local x, y = 0, 4; for _, b in ipairs(p.pills) do local n = 0; for _ in b.t:gmatch("[^\128-\191]") do n = n + 1 end; b.w = math.floor(n * 6.8 + 22); if x > 0 and x + b.w > w then x, y = 0, y + 31 end; b.x, b.y = x, y; x = x + b.w + 6 end; return y + 32 end
-- one line of a table in the Simple look
function make.ts(f) make.tr(f); for i = 1, 10 do font(f.c[i], "Regular", 12) end end
function make.ths(f) make.th(f); for i = 1, 10 do font(f.c[i], "SemiBold", 11) end end
-- the soft bar behind a name in a meter: {length 0 to 1, r, g, b, me = a bit stronger}
local function shade(f, b, x, w, h) f.bar:SetShown(b ~= nil); if b then f.bar:SetColorTexture(b[2], b[3], b[4], (b.me and 0.40 or 0.24) * (b[2] + b[3] + b[4] > 2.7 and 0.5 or 1)); put(f.bar, f, x, 1, math.max(2, w * math.min(1, b[1])), h - 2) end end
function make.sline(f) f.bg = rounded(f); f.bar = f:CreateTexture(nil, "ARTWORK"); f.a, f.r = text(f, "Regular", 12), text(f, "Regular", 12, "RIGHT"); f.t = {}; for i = 1, 4 do f.t[i] = text(f, "Regular", 12, "RIGHT") end; f.light = function(on) f.bg.color(on and HOVER or f.base or CARD) end end
-- place, share, per second and total each stand in their own column
local TRI = {{12 + 62 + 82, 44}, {12 + 62, 78}, {12, 58}}
function paint.sline(f, d, w, h) f.bg.set(0, 0, w, h, 8, d.first or false, d.last or false); f.base = d.boss and {0.173, 0.133, 0.275} or CARD; f.bg.color(f.base); shade(f, d.bar, 8, w - 16, h); font(f.a, d.boss and "SemiBold" or "Regular", 12); for i = 1, 4 do f.t[i]:SetShown(d.tri ~= nil and (i < 4 or d.rank ~= nil)) end
  if d.tri then for i, c in ipairs(TRI) do f.t[i]:SetText(d.tri[i]); put(f.t[i], f, w - c[1] - c[2], h / 2 - 8, c[2], 16) end; if d.rank then f.t[4]:SetText(d.rank); put(f.t[4], f, 6, h / 2 - 8, 20, 16) end; f.r:SetText(""); f.a:SetText(d.nm or d.a or ""); local x = d.rank and 34 or 12; put(f.a, f, x, h / 2 - 8, w - x - 212, 16); return end
  f.a:SetText(d.a or ""); f.r:SetText(d.r or ""); local r = 0; if d.r and d.r ~= "" then r = d.wide or 235; f.a:SetWidth(0); f.r:SetWidth(0); local aw, rw = f.a:GetStringWidth(), f.r:GetStringWidth(); if not d.wide and type(aw) == "number" and type(rw) == "number" and rw > 0 then r = math.min(math.ceil(rw) + 4, math.max(235, w - 36 - math.ceil(aw))) end end; put(f.a, f, 12, h / 2 - 8, w - 28 - r, 16); put(f.r, f, w - 12 - r, h / 2 - 8, r, 16) end
function make.note(f) f.a = text(f, "Regular", 12.5); f.a:SetWordWrap(true); f.a:SetJustifyV("TOP") end
-- one color after the other, never one inside another: the game only keeps a few open colors and then stops coloring
local function flat(s)
  local o, open, at = {}, {}, 1; local function put2(t) if t ~= "" then o[#o + 1] = open[#open] and open[#open] .. t .. "|r" or t end end
  while true do local a = s:find("|[cr]", at); if not a then put2(s:sub(at)); break end; put2(s:sub(at, a - 1)); if s:sub(a + 1, a + 1) == "r" then open[#open] = nil; at = a + 2 else open[#open + 1] = s:sub(a, a + 9); at = a + 10 end end
  return table.concat(o)
end
function paint.note(f, d, w, h) font(f.a, simple() and "Regular" or "term", simple() and 12.5 or 13); f.a:SetText(flat(GRAY .. d.note .. "|r")); put(f.a, f, simple() and 4 or 10, 8, w - 20, h - 8) end

-- Terminal
function make.bar(f) f.bg = fill(f, CARD); f.bg:SetAllPoints(); f.a, f.r = text(f, "term", 13), text(f, "term", 13, "RIGHT") end
function paint.bar(f, d, w) if d.live then f.bg:SetColorTexture(0.353, 0.145, 0.565, 1) else f.bg:SetColorTexture(0.173, 0.114, 0.267, 1) end; f.a:SetText((d.live and "|cffffffff" or pvp and "|cffffb3a8" or ACCENT) .. d.title .. "|r"); if pvp and not d.live then f.bg:SetColorTexture(0.33, 0.08, 0.09, 1) end; f.r:SetText((d.click and ACCENT or d.live and "|cffead9ff" or "|cffc3bbd6") .. (d.right or "") .. "|r"); put(f.a, f, 10, 5, w * 0.6 - 10, 15); put(f.r, f, w * 0.4, 5, w * 0.6 - 10, 15) end
local function cells(f, size) f.c = {}; for i = 1, 10 do f.c[i] = text(f, "term", size) end end
local function place(f, cols, w, y) local x = 0; for i = 1, 10 do local c = cols[i]; f.c[i]:SetShown(c ~= nil); if c then f.c[i]:SetJustifyH(c.right and "RIGHT" or "LEFT"); put(f.c[i], f, x + 10, y, c.w - (c.right and 20 or 12), 15); x = x + c.w end end end
function make.th(f) f.bg = fill(f, BG); f.bg:SetAllPoints(); f.line = fill(f, LINE, "ARTWORK"); cells(f, 12); f.hit = {}; for i = 1, 10 do local b = CreateFrame("Button", nil, f); b:SetHeight(20); b:SetScript("OnClick", function() if f.d and f.d.pick then f.d.pick(i) end end); f.hit[i] = b end end
function paint.th(f, d, w, h) place(f, d.cols, w, 4); put(f.line, f, 0, h - 1, w, 1); local x = 0; for i = 1, 10 do local c = d.cols[i]; f.hit[i]:SetShown(c ~= nil and d.pick ~= nil); if c then f.c[i]:SetText((d.by == i and ACCENT or "|cff8d86a3") .. c[1] .. "|r"); put(f.hit[i], f, x, 0, c.w); x = x + c.w end end end
function make.tr(f) f.bg = fill(f, CARD); f.bg:SetAllPoints(); f.bar = f:CreateTexture(nil, "ARTWORK"); cells(f, 13); f.dot = f:CreateTexture(nil, "ARTWORK"); f.dot:SetTexture(PATH .. "dot.tga"); f.light = function(on) if pvp then f.bg:SetColorTexture(on and 0.36 or f.odd and 0.16 or 0.2, on and 0.1 or 0.055, 0.06, 1) elseif on then f.bg:SetColorTexture(0.173, 0.137, 0.251, 1) elseif f.odd then f.bg:SetColorTexture(0.09, 0.078, 0.122, 1) else f.bg:SetColorTexture(0.118, 0.102, 0.169, 1) end end end
function paint.tr(f, d, w, h) f.odd = d.odd; f.light(false); cross(f, d, 2); shade(f, d.bar, 0, w, h or 21); place(f, d.cols, w, (h or 21) / 2 - 7.5); for i = 1, 10 do if d.cols[i] then f.c[i]:SetText(d.cells[i] or "") end end; f.dot:SetShown(d.dot ~= nil); if d.dot ~= nil then put(f.dot, f, 11, (h or 21) / 2 - 3.5, 7, 7); if d.dot then f.dot:SetVertexColor(0.608, 0.906, 0.659) else f.dot:SetVertexColor(0.4, 0.37, 0.48) end end end

---------------------------------------------------------------- from a page to pieces
local function add(kind, x, y, w, h, d) lay[#lay + 1] = {k = kind, x = x, y = y, w = w, h = h, d = d} end
local function sorted(p)
  if not p.key then return p.rows end; local by = sort[p.key]; if not by then return p.rows end; local o = {}; for i, r in ipairs(p.rows) do o[i] = r; r.at = i end
  table.sort(o, function(a, b) local x, y = a.s and a.s[by[1]], b.s and b.s[by[1]]; if x == nil or y == nil or type(x) ~= type(y) then if (x ~= nil) ~= (y ~= nil) then return x ~= nil end; return a.at < b.at end; if x ~= y then if by[2] then return x > y end; return x < y end; return a.at < b.at end); return o
end
paint.ts, paint.ths = paint.tr, paint.th
-- the columns of a table, as wide as the page is
local function fit(cols, w) local sum, o, x = 0, {}, 0; for _, c in ipairs(cols) do sum = sum + c.w end; for i, c in ipairs(cols) do local cw = i == #cols and w - x or math.floor(c.w * w / sum); if c[1] == "" and c.w <= 24 and i == 1 then cw = c.w end; o[i] = {c[1], w = cw, right = c.right}; x = x + cw end; return o end
local function tiles(p, x, y, w) local n = #p.nums; local per = n > 4 and 4 or n; local tw = math.floor((w - (per - 1) * 8) / per); for i, d in ipairs(p.nums) do local c, l = (i - 1) % per, math.floor((i - 1) / per); add("tile", x + c * (tw + 8), y + l * 54, tw, 46, d) end; return y + math.ceil(n / per) * 54 end
local function grid(p, x, y, w) local all = #p.groups; local per = math.min(4, all); local gw = math.floor((w - (per - 1) * 8) / per)        -- four next to each other, the rest below
  for from = 1, all, per do local most = 1; for i = from, math.min(all, from + per - 1) do most = math.max(most, #p.groups[i].rows) end; local h = 34 + most * 18
    for i = from, math.min(all, from + per - 1) do local g, gx = p.groups[i], x + (i - from) * (gw + 8); add("gbg", gx, y, gw, h, {title = g.title}); for k, d in ipairs(g.rows) do add("gn", gx, y + 26 + (k - 1) * 18, gw, 18, d) end end; y = y + h + 8 end; return y end
local function pickCol(p) return p.key and function(i) local s = sort[p.key]; sort[p.key] = s and s[1] == i and {i, not s[2]} or {i, p.cols[i].right or false}; U.draw() end end
local function drawSimple(parts, X, w, y)
  for _, p in ipairs(parts) do
    if p.t == "hero" then add("hero", X, y, w, 62, p); y = y + 64
    elseif p.t == "nums" then y = tiles(p, X, y, w)
    elseif p.t == "chart" then add("chart", X, y, w, 124, p); y = y + 132
    elseif p.t == "grid" then y = grid(p, X, y, w)
    elseif p.t == "cols" then local half, most = math.floor((w - 12) / #p), y; for i, c in ipairs(p) do most = math.max(most, drawSimple(c, X + (i - 1) * (half + 12), half, y)) end; y = most
    elseif p.t == "pills" then local h = layPills(p, w); add("pills", X, y, w, h, p); y = y + h
    elseif p.t == "note" then add("note", X, y, w, p.h or 40, p); y = y + (p.h or 40)
    elseif p.t == "night" then local h = p.btn and #p.mine < 2 and 134 or 98 + math.max(1, math.min(3, #p.mine)) * 18 + (#p.mine > 3 and 28 or 14); add("night", X, y + 6, w, h, p); y = y + h + 12
    elseif p.t == "list" and p.table then
      if p.title then add("h2", X, y, w, 28, p); y = y + 28 end; local cols, by = fit(p.cols, w), p.key and sort[p.key]; if p.cols[2][1] ~= "" then add("ths", X, y, w, 21, {cols = cols, by = by and by[1], pick = pickCol(p)}); y = y + 21 end
      for i, d in ipairs(sorted(p)) do add("ts", X, y, w, 23, {cols = cols, cells = d.cells, dot = d.dot, odd = i % 2 == 1, click = d.click or d.btn and d.btn[2], link = d.link, tip = d.tip}); y = y + 23 end; y = y + 6
    elseif p.t == "list" and not p.term then
      if p.title then add("h2", X, y, w, 28, p); y = y + 28 end; local n = p.few and math.min(p.few, #p.rows) or #p.rows
      for i = 1, n do local r = p.rows[i]; r.first, r.last = i == 1, i == n; local h = (r.sub and r.sub ~= "" or r.rsub and r.rsub ~= "") and 41 or r.btn and 34 or 29; add("row", X, y, w, h, r); y = y + h end; y = y + 6
    elseif p.t == "lines" then
      local n, open = #p.rows, false
      for i, r in ipairs(p.rows) do
        if r.head then if i > 1 then y = y + 4 end; add("h2", X, y, w, 28, {title = strip(r[1]), right = strip(r.right), click = r.click}); y = y + 28; open = false
        else local nxt = p.rows[i + 1]; if r.boss and open then y = y + 4; open = false end; add("sline", X, y, w, r.boss and 25 or 21, {boss = r.boss, a = r.stat and r[1] .. "   " .. r[2] or r[1], r = r.stat and r[3] .. (r[3] ~= "" and "   " or "") .. r[4] or r.right, first = not open, last = not nxt or nxt.head or nxt.boss or false, click = r.click, link = r.link, bar = r.bar, tri = r.tri, rank = r.rank, nm = r.nm}); y = y + (r.boss and 25 or 21); open = true end
      end; y = y + 6
    end
  end
  return y
end
local function drawTerm(parts, X, w, y)
  local function rows(x, w2, cols, list, y0) for i, r in ipairs(list) do add("tr", x, y0, w2, 21, {cols = cols, cells = r.cells or {r.name, r.sub, r.r}, dot = r.dot, odd = i % 2 == 1, click = r.click or r.btn and r.btn[2], link = r.link, tip = r.tip, del = r.del, delTip = r.delTip}); y0 = y0 + 21 end; return y0 end
  for _, p in ipairs(parts) do
    if p.t == "hero" then add("bar", X, y, w, 25, {title = strip(p.title), right = p.btn and strip(p.btn[1]):lower() .. "   " .. strip(p.sub) or strip(p.sub), click = p.btn and p.btn[2]}); y = y + 25
    elseif p.t == "nums" then y = tiles(p, X + 8, y + 8, w - 16)
    elseif p.t == "chart" then add("chart", X + 8, y, w - 16, 124, p); y = y + 132
    elseif p.t == "grid" then y = grid(p, X + 8, y + 4, w - 16)
    elseif p.t == "cols" then local half, most = math.floor((w - 1) / #p), y; for i, c in ipairs(p) do most = math.max(most, drawTerm(c, X + (i - 1) * (half + 1), half, y)) end; y = most
    elseif p.t == "pills" then local h = layPills(p, w - 16); add("pills", X + 8, y, w - 16, h, p); y = y + h
    elseif p.t == "note" then add("note", X, y, w, p.h or 40, p); y = y + (p.h or 40)
    elseif p.t == "night" then add("bar", X, y, w, 25, {title = (p.live and "NOW  " or "NEXT RAID  ") .. strip(p.title), right = strip(p.termSub or p.small), live = true}); y = y + 25 end
    if p.pair then                           -- two small tables side by side
      local half, most = math.floor(w / 2), 0
      for i, s in ipairs(p.pair) do local x, w2 = X + (i - 1) * half, i == 1 and half - 1 or w - half; local cols = {{s[1], w = w2 - 130}, {s[2] or "", w = 130, right = true}}; add("th", x, y, w2, 21, {cols = cols}); most = math.max(most, rows(x, w2, cols, s.rows, y + 21)) end; y = most
    end
    if p.t == "list" and not p.plain then
      if p.title then add("bar", X, y, w, 25, {title = strip(p.title), right = strip(p.right), click = p.click, hide = p.hide, tip = p.tip}); y = y + 25 end
      local cols = fit(p.cols or {{"", w = 330}, {"", w = 220}, {"", w = 208, right = true}}, w); if p.cols and p.cols[2][1] ~= "" then local by = p.key and sort[p.key]; add("th", X, y, w, 21, {cols = cols, by = by and by[1], pick = pickCol(p)}); y = y + 21 end
      y = rows(X, w, cols, sorted(p), y)
    elseif p.t == "lines" then
      for i, r in ipairs(p.rows) do if r.head then add("bar", X, y, w, 25, {title = strip(r[1]), right = strip(r.right), click = r.click}); y = y + 25 else add("tr", X, y, w, 21, {cols = fit(r.tri and {{"", w = 50}, {"", w = 408}, {"", w = 80, right = true}, {"", w = 110, right = true}, {"", w = 110, right = true}} or r.stat and {{"", w = 130}, {"", w = 240}, {"", w = 130}, {"", w = 258}} or {{"", w = 430}, {"", w = 328, right = true}}, w), cells = r.tri and {r.rank or "", r.nm or r[1], r.tri[1], r.tri[2], r.tri[3]} or r.stat and r or {r[1], r.right}, odd = i % 2 == 1, click = r.click, link = r.link, bar = r.bar}); y = y + 21 end end
    end
  end
  return y
end
local function view() return body:GetHeight() end
function U.paint()
  off = math.max(0, math.min(off, total - view())); for k in pairs(used) do used[k] = 0 end
  for _, x in ipairs(lay) do if x.y + x.h > off and x.y < off + view() then local f = take(x.k); f.d = x.d; f:ClearAllPoints(); f:SetPoint("TOPLEFT", body, "TOPLEFT", x.x, off - x.y); f:SetSize(x.w, x.h); paint[x.k](f, x.d, x.w, x.h); f:Show() end end
  for k, p in pairs(pool) do for i = (used[k] or 0) + 1, #p do p[i].d = nil; p[i]:Hide() end end
  local much = total > view(); win.bar:SetShown(much); if much then local h = math.max(24, view() * view() / total); win.bar.at, win.bar.h = (view() - h) * off / (total - view()), h; put(win.thumb, win, W - 6 - (win.bar.hot and 2 or 0), TOP + 6 + win.bar.at, win.bar.hot and 5 or 3, h) end; win.thumb:SetShown(much)
end
function U.page()
  local ok, parts
  if pvp and #stack == 0 and not q then ok, parts = pcall(P["pv_" .. pvp] or P.pv_room) elseif #stack > 0 then ok, parts = pcall(stack[#stack].fn) elseif q then ok, parts = pcall(P.search, q) else ok, parts = pcall(P[tab] or P.empty) end
  if not ok then C.save("Window: " .. (q and "search" or pvp and "pvp " .. pvp or tab), "error", C.clean(parts)); parts = {{t = "note", h = 60, note = WARN .. "This page has a problem: " .. C.clean(parts) .. "|r\nType /uncapped old for the old window."}} end; return parts
end
local function split() return M[tab] ~= nil and not q and not pvp end
-- the list in the middle. The first line opens by itself
local function midList()
  mid.list, mid.on = {}, split(); if not mid.on then return end
  local ok, l = pcall(M[tab]); if not ok then C.save("Window: list " .. tab, "error", C.clean(l)); l = {} end; local y = 6
  local shut, hide, seen = C.db().map.shut or {}, false, {}; for _, d in ipairs(l) do if d.head then d.key = tab .. "/" .. strip(d.head); d.shut = shut[d.key]; hide = d.shut end; if d.head or not hide then seen[#seen + 1] = d end end; l = seen      -- raids fold, what is closed stays closed
  for i, d in ipairs(l) do d.gap = d.head and i > 1 and 10 or 0; d.y, d.h = y, d.head and 34 + d.gap or 41; y = y + d.h; mid.list[#mid.list + 1] = d; if not d.head then d.k = strip(d.name) .. strip(d.sub) end end; mid.total = y + 6
  if #stack == 0 then for _, d in ipairs(l) do if d.click and not d.head then mid.sel = d.k; mid.quiet = true; pcall(d.click); mid.quiet = false; break end end end
end
function U.draw()
  if not win or not win:IsShown() or mid.quiet then return end; local clock = debugprofilestop; local from = clock and clock()
  if T.outside() then return T.drawOutside() end                -- not in our guild: the links and nothing else, whatever was asked for
  if tab ~= "mybis" or q or #stack > 0 then win.drop:Hide() end; midList(); PW = W - MENU - 1 - (mid.on and MID or 0); lay = {}; T.onPage = nil; local parts = U.page(); local live = q and #stack == 0; local make = T.onPage and T.onPage:find("^make"); T.pageSound(T.onPage, T.noVoice or live and T.onPage and (T.onPage:find("^who") or make and T.madeSaid)); if not q then T.madeSaid = nil elseif live and make then T.madeSaid = true end; total = 6 + (simple() and drawSimple(parts, 16, PW - 32, 6) or drawTerm(parts, 0, PW - 2, 0)); mid.title = parts[1] and parts[1].t == "hero" and parts[1].title or nil; U.chrome(); U.paint(); U.paintMid(); pcall(T.corner, win, T.onPage == "me" and simple() and total <= H - TOP - 9 - 112); if from and T.took then pcall(T.took, q and "search" or pvp and "pvp " .. pvp or tab .. (#stack > 1 and ", inside" or ""), clock() - from) end
end
function T.outside() return C.member() ~= true end
function T.drawOutside()
  U.leave(); tab, q, stack, off, hist, fwd = "link", nil, {}, 0, {}, {}; mid.sel, mid.list, mid.on = nil, {}, false; box:SetText(""); box:ClearFocus(); win.drop:Hide(); if win.noteBox then win.noteBox:Hide() end
  PW = W - MENU - 1; lay = {}; local parts = P.link(); total = 6 + (simple() and drawSimple(parts, 16, PW - 32, 6) or drawTerm(parts, 0, PW - 2, 0)); mid.title = "Links"; U.chrome(); U.paint(); U.paintMid()
end
local waiting
function U.refresh() if win and win:IsShown() and not waiting then waiting = true; C_Timer.After(1, function() waiting = false; U.draw() end) end end
function U.shown() return win ~= nil and win:IsShown() end
function U.redraw() if U.shown() and #stack > 0 and stack[#stack].run then U.draw() end end
-- Back goes to the page before, like in a browser
local function here() local s = {}; for i, x in ipairs(stack) do s[i] = x end; return {tab = tab, q = q, stack = s, off = off, sel = mid.sel, moff = mid.off, pvp = pvp} end
local function keep() if mid.quiet then return end; fwd = {}; hist[#hist + 1] = here(); if #hist > 40 then table.remove(hist, 1) end end
function U.go(t) if win then U.leave() end; if win and (t ~= tab or q or #stack > 0 and not M[tab] or #stack > 1) then keep() end; if t ~= tab then mid.off = 0 end; tab, q, stack, off, mid.sel = t, nil, {}, 0, nil; box:SetText(""); box:ClearFocus(); U.draw() end
function U.open(fn, run) if not mid.quiet and not mid.pick then keep() end; stack[#stack + 1] = {fn = fn, run = run}; off = 0; U.draw() end
function U.back()
  local h = table.remove(hist); if not h then stack, q, off = {}, nil, 0; box:SetText(""); U.draw(); return end; fwd[#fwd + 1] = here(); U.show(h)
end
function U.forward() local h = #fwd > 0 and table.remove(fwd); if not h then return end; hist[#hist + 1] = here(); U.show(h) end
-- the side buttons of the mouse, like in a browser: button 4 = back, button 5 = forward. Only while the mouse is over this window
local sideAt = -9
function U.side(b) if b ~= "Button4" and b ~= "Button5" then return false end; if GetTime() == sideAt or not win or not win:IsShown() then return true end; sideAt = GetTime(); if b == "Button5" then U.forward() elseif #hist > 0 then U.back() end; return true end
function U.show(h)
  U.red(h.pvp)
  tab, q, stack, off, mid.sel, mid.off = h.tab, h.q, h.stack, h.off, h.sel, h.moff; box:SetText(q or ""); box:ClearFocus(); T.noVoice = true; local ok, e = pcall(U.draw); T.noVoice = nil; if not ok then error(e, 0) end
end
function U.ask(t) keep(); stack, off = {}, 0; q = t; box:SetText(t); U.draw() end
-- a raid as text for uncapped.win (Loot Log, Add a raid). The same things the site reads from the file, nothing else: no damage, healing, deaths or potions
local function lua(v) local t = type(v); if t == "table" then local o = {}; for k, x in pairs(v) do local e = lua(x); if e then o[#o + 1] = (type(k) == "number" and "[" .. k .. "]" or '["' .. tostring(k) .. '"]') .. "=" .. e end end; return "{" .. table.concat(o, ",") .. "}" elseif t == "number" or t == "boolean" then return tostring(v) elseif t == "string" then return '"' .. v:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|H(item:%d+)[^|]*|h(%[.-%])|h", "%1:%2"):gsub("|r", ""):gsub("|", ""):gsub("[\\\"]", "\\%1"):gsub("%c", " ") .. '"' end end
local function some(x, keys) local o = {}; for k in keys:gmatch("%a+") do o[k] = x[k] end; return o end
function T.oneForSite(r)
  local m = some(r, "raid lockout size start"); m.bosses, m.loot, m.trail, m.lists = {}, {}, {}, r.lists; local function loot(l) local o = {}; for i, x in ipairs(l or {}) do o[i] = some(x, "i w r k h") end; return o end
  for i, b in ipairs(r.bosses or {}) do local x = some(b, "e name ok t len m"); x.here, x.loot = {}, loot(b.loot); for k, h in ipairs(b.here or {}) do x.here[k] = type(h) == "table" and some(h, "n c r") or h end; m.bosses[i] = x end
  m.loot = loot(r.loot); for i, x in ipairs(r.trail or {}) do m.trail[i] = some(x, "i f w de t") end; return m
end
function T.siteText(...) local o = {}; for i, r in ipairs({...}) do o[i] = T.oneForSite(r) end; return "UncappedAddonDB = " .. lua({raids = o}) end
-- my own copies of guild raids that the website doesn't have, or has with fewer bosses down. The addon only knows the site as of the last text an officer pasted
function T.notOnSite()
  local o, db = {}, C.db(); if not C.isOfficer(C.me()) then return o end
  for _, r in ipairs(db.raids or {}) do if r ~= C.rec() and not r.from and not r.practice and r.lockout and (r.guild or 0) >= 5 and #r.bosses > 0 and r.start > C.now() - 21 * 86400 then
    local x = db.site and db.site[C.raidKey(r.raid) .. r.lockout]; local ok, y = pcall(C.unpackRaid, x); y = x and ok and y or nil
    if not y or C.downOf(r) > C.downOf(y) then o[#o + 1] = {r = r, more = y and C.downOf(r) - C.downOf(y) or nil} end end end
  table.sort(o, function(a, b) return a.r.start > b.r.start end); return o
end
local function mineRaid(r) if r.from then return false end; for _, x in ipairs(C.db().raids or {}) do if x == r then return true end end; return false end
-- one run opens on the right
function U.run(r, boss)
  if not U.shown() then return false end; T.setView(r, boss)
  local function page() T.setView(r); local nums, rest = {}, {}; for _, d in ipairs(T.lines()) do if d.stat and #rest == 0 then for i = 1, 3, 2 do if d[i] ~= "" then nums[#nums + 1] = {d[i + 1], strip(d[i])} end end else rest[#rest + 1] = d end end
    local parts = {{t = "hero", title = r.raid, sub = date("%a, %b %d, %H:%M", r.start) .. (r.from and ", from " .. r.from or ""), btn = mineRaid(r) and {"Copy for the website", function() T.link(T.siteText(r), "Press Ctrl+C. Then uncapped.win, the yellow button Addon to Website, and paste it there. Esc closes this.") end, 158} or nil}}; if #nums > 0 then parts[2] = {t = "nums", nums = nums} end; if r.lockout and #(r.bosses or {}) > 0 and r ~= C.rec() then parts[#parts + 1] = {t = "list", rows = {{name = "Score card", sub = "the raid in short, and who was on top", r = ACCENT .. "open|r", click = function() U.open(function() return P.score(r) end) end, cells = {WHITE .. "Score card|r", GRAY .. "the raid in short, and who was on top|r", ACCENT .. "open|r"}}}} end; parts[#parts + 1] = {t = "lines", rows = rest}; return parts end
  U.open(page, true); return true
end

---------------------------------------------------------------- pages
local function online() local g, n, all = T.roster(), 0, 0; for _, x in pairs(g) do all = all + 1; if x.on then n = n + 1 end end; return n, all end
-- the guild rank, officers in gold
local function rankOf(x) return x.title and x.title ~= "" and ((x.rank or 99) <= 2 and GOLD or GRAY) .. x.title:gsub("|", "") .. "|r" or "" end
-- the addon sign stands in front of the name: behind it, the game cut it off together with a long name. Nobody's sign = an empty piece of the same size
function P.bolt(v) return "|T" .. PATH .. "icon.tga:12:12:0:0" .. (v and "" or ":64:64:0:1:0:1") .. "|t " end
function T.young(x) return x and (x.level or 0) > 0 and x.level < 60 or false end
local function personRow(n, g, btn)
  local me, x = C.me(), g[n] or {}; local c = n == me and C.unpackCard(C.myCard()) or C.db().mates[n] or {}; local on = x.on or n == me; local spec = T.specOf(n) or ""; if (x.level or 60) < 60 and x.level and x.level > 0 then spec = "Level " .. x.level end; local young = T.young(x)      -- under 60: no enchants and no weekly yet
  local jobs, long = {}, {}; for _, j in ipairs(T.jobsOf(n)) do jobs[#jobs + 1] = j[1]; long[#long + 1] = j[1] .. (j[2] and " " .. j[2] or "") end
  local lo = T.lockOf(n, c); local miss, saved = not young and T.bareN(c) or nil, lo and lo:gsub(",", ", "):gsub(":", " "):gsub(" Summit", ""):gsub(" Deeps", ""):gsub("'s Lair", "") or ""; local seen = on and "online" or T.ago(x.ago); local wk, part = T.wkOf(n, c, x.level)
  if young then wk = nil end; local week = young and "" or wk == "done" and GOOD .. "done|r" or wk == "has" and GOLD .. part .. "|r" or wk == "no" and WARN .. "no|r" or GRAY .. "?|r"
  return {n = n, dot = on and true or false, name = P.bolt(c.v) .. C.classed(n, x.c or c.c), sub = #jobs > 0 and table.concat(jobs, ", ") or on and x.zone or "", r = x.title and rankOf(x) or spec, rsub = (x.title and spec ~= "" and spec .. ((c.il or not on and x.ago) and ", " or "") or "") .. (c.il and "ilvl " .. math.floor(tonumber(c.il) or 0) or not on and x.ago and T.ago(x.ago) or ""), click = function() U.open(function() return P.person(n) end) end,
    cells = {"", P.bolt(c.v) .. C.classed(n, x.c or c.c), rankOf(x), WHITE .. spec .. "|r", c.il and GOLD .. ("%.0f"):format(tonumber(c.il) or 0) .. "|r" or "", miss and (miss > 0 and WARN .. "-" .. miss or GOOD .. "ok") .. "|r" or "", WHITE .. table.concat(long, ", ") .. "|r", saved ~= "" and WHITE .. saved .. "|r" or GRAY .. (c.v and "none" or "?") .. "|r", week, on and GOOD .. "online|r" or GRAY .. seen .. "|r"},
    s = {on and 0 or 1, n, x.rank or 99, spec, tonumber(c.il) or -1, miss or 99, table.concat(long, ", "), saved, wk == "done" and 9 or wk == "has" and 1 + (tonumber(part:match("^%d")) or 0) or wk == "no" and 0 or young and -2 or -1, on and -1 or x.ago or 99999}, tip = (c.v or lo or next(T.withUs(n))) and T.tip(n, c) or nil, on = on}
end
local GCOLS = {{"", w = 24}, {"Raider", w = 132}, {"Rank", w = 88}, {"Spec", w = 64}, {"ilvl", w = 44, right = true}, {"Ench", w = 50, right = true}, {"Professions", w = 138}, {"Saved", w = 100}, {T.wkIcon(15), w = 48}, {"Seen", w = 70, right = true}}      -- the blue swirl = the weekly dungeon quest
local HAS, OFFI = "\1has", "\1off"          -- Guild Master, Co-GM and Officer share one button
local lootList, myLoot, weekInfo
local pick                                  -- the rank picked on the Guild tab, nil = everybody
function P.guild()
  local g, names, on, offl, all = T.roster(), {}, {}, {}, {}; for n in pairs(g) do names[#names + 1] = n end; if #names == 0 then for n in pairs(C.db().mates) do names[#names + 1] = n end; names[#names + 1] = C.me() end; table.sort(names)
  local ranks, seen = {}, {}; for _, x in pairs(g) do if x.title and x.title ~= "" and (x.rank or 99) > 2 and not seen[x.title] then seen[x.title] = true; ranks[#ranks + 1] = x end end; table.sort(ranks, function(a, b) return a.rank < b.rank end); if pick and pick ~= HAS and pick ~= OFFI and not seen[pick] then pick = nil end; local function has(n) return n == C.me() or C.db().mates[n] ~= nil end
  local pills = {{t = "Everyone", on = not pick, fn = function() pick = nil; off = 0; U.draw() end}, {t = "Officers", on = pick == OFFI, fn = function() pick = pick ~= OFFI and OFFI or nil; off = 0; U.draw() end}}; for _, x in ipairs(ranks) do if #pills < 14 then local t = x.title; pills[#pills + 1] = {t = t:gsub("|", ""), on = pick == t, fn = function() pick = pick ~= t and t or nil; off = 0; U.draw() end} end end
  local with, old = 0, 0; for _, n in ipairs(names) do if has(n) then with = with + 1; local c = C.db().mates[n]; if c and T.verNum(c.tv or c.v) < T.verNum(C.VERSION) then old = old + 1 end end end; table.insert(pills, 2, {t = "Pumpers", fn = function() U.open(function() return P.pumpers() end) end}); table.insert(pills, 3, {t = "PvP", fn = function() U.redGo("room") end}); table.insert(pills, 4, {t = "Attunement", fn = function() U.open(T.attPage) end}); table.insert(pills, 5, {t = "Weekly", fn = function() U.open(P.weekly) end}); table.insert(pills, 6, {t = "Has the addon", on = pick == HAS, fn = function() pick = pick ~= HAS and HAS or nil; off = 0; U.draw() end})
  local total2 = 0; for _, n in ipairs(names) do if not pick or pick == HAS and has(n) or pick == OFFI and g[n] and (g[n].rank or 99) <= 2 or g[n] and g[n].title == pick then total2 = total2 + 1; local r = personRow(n, g); if r.on then on[#on + 1] = r else offl[#offl + 1] = r end end end; for _, r in ipairs(on) do all[#all + 1] = r end; for _, r in ipairs(offl) do all[#all + 1] = r end
  local parts = {}; if #ranks > 0 then parts[1] = {t = "pills", pills = pills} end
  if pick == HAS then parts[#parts + 1] = {t = "note", h = 30, note = with .. " of " .. #names .. " characters have the addon" .. (C.isOfficer(C.me()) and old > 0 and ", " .. old .. " with an older version" or "") .. ". Seen while you were online, in the last 14 days."} end
  parts[#parts + 1] = {t = "list", table = true, key = "guild", title = #on .. " of " .. total2 .. " online", right = "click a column to sort, a name to open it", cols = GCOLS, rows = all}; return parts
end
local function gear(c) local o, by = {}, T.bis(); for slot, id, ench in (c.ge or ""):gmatch("(%d+):(%d+):?(%d*)") do slot, id = tonumber(slot), tonumber(id); if slot ~= 4 then local n = T.name(id); if not n then pcall(C_Item.RequestLoadItemDataByID, id) end
    o[#o + 1] = {icon = T.itemIcon(id), name = n and item(id, n) or GRAY .. "item " .. id .. "|r", r = GRAY .. T.slot(id) .. "|r", link = "item:" .. id, cells = {"|T" .. T.itemIcon(id) .. ":14:14:0:0:64:64:5:59:5:59|t " .. (n and item(id, n) or GRAY .. "item " .. id .. "|r"), GRAY .. T.slot(id) .. "|r", ench ~= "" and ench ~= "0" and GOOD .. "enchanted|r" or ""}} end end; return o end
-- raid loot of one person: the same list for officers and for the person
local LCOLS = {{"Item", w = 230}, {"From", w = 200}, {"Where it is now", w = 218}, {"Won", w = 110, right = true}}
local TIERS = {b = GOLD .. "BiS|r", s = ACCENT .. "Strong|r", g = GRAY .. "Side|r"}
function lootList(n, few)
  local l, rows = T.wonBy(n), {}
  for i, w in ipairs(l) do if i <= few then local x = w.x; local t, mood = T.stateOf(n, w); local tier = (x.sr and GOOD .. "SR|r " or "") .. (TIERS[x.tier or ""] or ""); local name = item(x.id, x.name) .. (tier ~= "" and "  " .. tier or "")
    t = (mood == "good" and GOOD or mood == "warn" and WARN or GRAY) .. t .. "|r"; local from = x.boss and x.boss ~= "Trash" and x.boss or w.g.raid; local day = date("%b %d", w.g.start)
    rows[#rows + 1] = {icon = T.itemIcon(x.id), name = name, sub = from .. ", " .. day, r = t, wide = 230, link = "item:" .. x.id, cells = {name, GRAY .. from .. "|r", t, GRAY .. day .. "|r"}} end end
  if #l > few then rows[#rows + 1] = {name = ACCENT .. "See all|r", r = GRAY .. #l .. "|r", click = function() U.open(function() return P.lootOf(n) end) end, cells = {ACCENT .. "see all " .. #l .. "|r"}} end
  return {t = "list", title = "Raid loot", cols = LCOLS, rows = rows}
end
function P.lootOf(n)
  local me = n == C.me(); if not me and not T.deSee() then return {{t = "note", h = 44, note = "Only officers and raid leaders see somebody else's raid loot."}} end
  local l = lootList(n, 400); l.title = #l.rows .. (#l.rows == 1 and " item" or " items"); if #l.rows == 0 then l.rows[1] = {name = "Nothing yet", plain = true, cells = {GRAY .. "nothing yet|r"}} end
  return {{t = "hero", title = me and "My raid loot" or C.classed(n, C.classOf(n)), sub = me and "What you won in our guild raids. Officers see the same list, other raiders don't." or "Raid loot. This person sees the same list in their own Overview."}, l, {t = "note", h = 44, note = "Only items from our own guild raids. Sold, traded or disenchanted after the raid is only seen when the person has the addon. Anything from a pug never counts."}}
end
function myLoot(few) local l = lootList(C.me(), few); l.title = "My raid loot"; l.right = "from our raids. You see yours, officers see everyone's"; if #l.rows == 0 then l.rows[1] = {name = "Nothing yet", sub = "What you win in our guild raids shows up here", plain = true, cells = {GRAY .. "nothing yet|r"}} end; return l end
---------------------------------------------------------------- the Command center
local room = "loot"
local SECRET = "Only officers and raid leaders see this page."
local ROOMS = {{"loot", "Loot"}, {"audit", "Audit"}, {"come", "Attendance"}, {"perf", "Performance"}, {"parse", "Parses"}, {"pot", "Disenchants"}, {"door", "Joined and left"}}
local MATS2 = {[20725] = "Nexus Crystal", [274030] = "Malleable Essence of Nature", [14344] = "Large Brilliant Shard"}
local function who(n, c) return C.classed(n, c or C.classOf(n)) end
local function officerPage(fn) return function() U.open(function() return T.deSee() and fn() or {{t = "note", h = 44, note = SECRET}} end) end end
local function openLoot(n) return officerPage(function() return P.lootOf(n) end) end
local function pc(a, b, bad) if b == 0 then return GRAY .. "-|r", -1 end; local v = a / b * 100; return (bad and bad(v) and WARN or WHITE) .. ("%.0f"):format(v) .. "%|r", v end
local function firsts(l, max) local o = {}; for i, p in ipairs(l) do if i <= max then o[i] = who(p.n, p.c) end end; return table.concat(o, GRAY .. ", |r") .. (#l > max and GRAY .. " +" .. #l - max .. "|r" or "") end
local function matLine(m) local o = {}; for id, n in pairs(m) do o[#o + 1] = {n, T.name(id) or MATS2[id] or "item " .. id} end; table.sort(o, function(a, b) if a[1] ~= b[1] then return a[1] > b[1] end; return a[2] < b[2] end); for i, x in ipairs(o) do o[i] = x[1] .. " " .. x[2] end; return table.concat(o, ", ") end
local function roomLoot(parts)
  local runs = T.guildRuns(); local g = runs[1]; if not g then parts[#parts + 1] = {t = "note", h = 44, note = "No guild raids on this PC yet."}; return end
  local rows = {}; for _, p in ipairs((T.wins(g))) do if p.open + p.sr > 0 then local st = p.full and p.sr >= p.srMax and WARN .. "at both limits|r" or p.full and WARN .. "had an open win|r" or p.near and GOLD .. "close, " .. p.sr .. " of " .. p.srMax .. " SR|r" or GOOD .. "free|r"
    rows[#rows + 1] = {name = who(p.n, p.c), sub = p.sr .. " of " .. p.srMax .. " on a reserve, " .. p.open .. " of 1 open win, " .. p.all .. (p.all == 1 and " item" or " items") .. " in all", r = st, wide = 180, click = openLoot(p.n), cells = {who(p.n, p.c), WHITE .. p.sr .. " of " .. p.srMax .. "|r", (p.full and WARN or WHITE) .. p.open .. " of 1|r", GRAY .. p.all .. "|r", st}} end end
  if #rows == 0 then rows[1] = {name = "Nobody won an item from their list yet", plain = true, cells = {GRAY .. "nobody won an item from their list yet|r"}} end
  parts[#parts + 1] = {t = "list", title = (g.live and "Win limits, live: " or "Win limits: ") .. g.raid .. ", " .. date("%b %d", g.start), right = "per raid: 2 SR (Onyxia 1) and 1 open win", cols = {{"Raider", w = 210}, {"On a reserve", w = 120}, {"Open win", w = 120}, {"Items", w = 90}, {"", w = 218, right = true}}, rows = rows}
  T.lineParts(parts, g, item)
  local rr = {}; for i, x in ipairs(runs) do if i <= 12 then local s = T.tally(x); local nx, rest = s.mats[20725] or 0, {}; for id, n in pairs(s.mats) do if id ~= 20725 then rest[id] = n end end; local other, nb = matLine(rest), #s.boe
    rr[#rr + 1] = {name = x.raid, sub = date("%a, %b %d", x.start) .. ", " .. s.drops .. " drops, " .. s.de .. " disenchanted", r = WHITE .. nx .. " Nexus|r" .. GRAY .. ", " .. nb .. (nb == 1 and " BoE" or " BoEs") .. "|r", rsub = other, wide = 260, click = officerPage(function() return P.raidLoot(x.key) end), cells = {WHITE .. x.raid .. "|r", GRAY .. date("%b %d", x.start) .. "|r", WHITE .. s.drops .. "|r", WHITE .. s.de .. "|r", WHITE .. nx .. "|r", GRAY .. other .. "|r", WHITE .. nb .. "|r"}} end end
  parts[#parts + 1] = {t = "list", title = "Raid by raid", right = "click one for crystals, BoEs and greens", cols = {{"Raid", w = 170}, {"Date", w = 80}, {"Drops", w = 64, right = true}, {"DE", w = 50, right = true}, {"Nexus", w = 64, right = true}, {"Other mats", w = 250}, {"BoEs", w = 80, right = true}}, rows = rr}
  local ros, names = T.roster(), {}; for n in pairs(ros) do names[n] = true end; local by = T.wonAll(); for n in pairs(by) do names[n] = names[n] or false end
  local all = {}; for n, inn in pairs(names) do local got, bis, sr, last = 0, 0, 0, nil; for _, w in ipairs(by[n] or {}) do got = got + 1; if w.x.tier == "b" then bis = bis + 1 end; if w.x.sr then sr = sr + 1 end; last = last or w end
    if inn or got > 0 then local c, spec = ros[n] and ros[n].c, T.specOf(n) or ""; all[#all + 1] = {name = who(n, c), click = openLoot(n), cells = {who(n, c), GRAY .. spec .. "|r", (got > 0 and WHITE or GRAY) .. got .. "|r", (bis > 0 and GOLD or GRAY) .. bis .. "|r", (sr > 0 and GOOD or GRAY) .. sr .. "|r", last and item(last.x.id, last.x.name) or GRAY .. "nothing yet|r", last and GRAY .. date("%b %d", last.g.start) .. "|r" or ""}, s = {n, spec, got, bis, sr, last and last.x.name or "", last and last.g.start or 0}} end end
  table.sort(all, function(a, b) return a.s[1] < b.s[1] end); parts[#parts + 1] = {t = "list", table = true, key = "room", title = "Who got what", right = "click a name, or type it in the search box", cols = {{"Raider", w = 150}, {"Spec", w = 80}, {"Items", w = 60, right = true}, {"BiS", w = 50, right = true}, {"On SR", w = 60, right = true}, {"Last item", w = 268}, {"When", w = 90, right = true}}, rows = all}
end
function P.raidLoot(key)
  if not T.deSee() then return {{t = "note", h = 44, note = SECRET}} end; local g; for _, x in ipairs(T.guildRuns()) do if x.key == key then g = x end end; if not g then return {{t = "note", note = "This raid is not here any more."}} end
  local s, parts = T.tally(g), {}; parts[1] = {t = "hero", title = g.raid, sub = date("%a, %b %d", g.start) .. ", " .. s.drops .. " drops, " .. s.de .. " disenchanted. " .. SECRET}
  local m, rows = {}, {}; for id, n in pairs(s.mats) do m[#m + 1] = {id, n} end; table.sort(m, function(a, b) return a[2] > b[2] end); for i, x in ipairs(m) do local name = item(x[1], T.name(x[1]) or MATS2[x[1]] or "item " .. x[1]); rows[i] = {icon = T.itemIcon(x[1]), name = name, r = WHITE .. x[2] .. "|r", link = "item:" .. x[1], cells = {name, "", WHITE .. x[2] .. "|r"}} end
  if #rows == 0 then rows[1] = {name = "None seen", plain = true, cells = {GRAY .. "none seen|r"}} end; parts[2] = {t = "list", title = "Crystals and materials", cols = {{"What", w = 330}, {"", w = 270}, {"", w = 158, right = true}}, rows = rows}
  local bank = {}; for _, x in ipairs(T.bankRaids()) do if math.abs(x.start - g.start) < 60 then local put = matLine(x.put); if x.gold > 0 then put = put .. (put ~= "" and ", " or "") .. T.gold(x.gold) end; local got = put ~= "" and GOOD .. put .. "|r" or WARN .. "nothing seen yet|r"; bank[#bank + 1] = {name = who(x.n), sub = "Got " .. matLine(x.mats) .. (x.guess and " (partly a guess)" or ""), r = got, wide = 240, plain = true, cells = {who(x.n), WHITE .. matLine(x.mats) .. "|r", got}} end end
  if #bank > 0 then parts[#parts + 1] = {t = "list", title = "Who had the materials", right = "and what they put in the guild bank after", cols = {{"Who", w = 180}, {"Got", w = 300}, {"Into the bank", w = 278, right = true}}, rows = bank} end
  local function list(title, l) if #l == 0 then return end; local r = {}; for i, x in ipairs(l) do local st = x.de and "disenchanted" or x.sold and "sold for the guild" or x.now and (T.stateOf(x.now, {x = x, g = g, fate = T.fateOf(x.now, x.id, g.start)})) or "not seen"; local n = x.now and who(x.now) or GRAY .. "?|r"; r[i] = {icon = T.itemIcon(x.id), name = item(x.id, x.name), sub = (x.boss or "") .. ", " .. st, r = n, link = "item:" .. x.id, cells = {item(x.id, x.name), GRAY .. (x.boss or "") .. "|r", GRAY .. st .. "|r", n}} end; parts[#parts + 1] = {t = "list", title = title, right = tostring(#l), cols = {{"Item", w = 230}, {"Boss", w = 190}, {"Now", w = 178}, {"Who", w = 160, right = true}}, rows = r} end
  local boe, rest = {}, {}; for _, y in ipairs(s.boe) do boe[y] = true end; for _, x in ipairs(T.lootRows(g)) do if not x.mat and not boe[x] then rest[#rest + 1] = x end end; list("BoEs", s.boe); list("Everything else", rest)
  local small, r2 = {}, {}; for _, p in pairs(s.small) do small[#small + 1] = p end; table.sort(small, function(a, b) if a.g + a.b ~= b.g + b.b then return a.g + a.b > b.g + b.b end; return a.n < b.n end)
  for i, p in ipairs(small) do local tip = {who(p.n)}; for k, x in ipairs(p.list) do if k <= 20 then tip[#tip + 1] = (x.i:gsub("|h%[(.-)%]|h", "|h%1|h")) end end; r2[i] = {name = who(p.n), r = WHITE .. p.g .. "|r" .. GRAY .. " green, |r" .. WHITE .. p.b .. "|r" .. GRAY .. " blue|r", wide = 180, tip = tip, plain = true, cells = {who(p.n), GOOD .. p.g .. "|r", "|cff0070dd" .. p.b .. "|r"}} end
  if #r2 > 0 then parts[#parts + 1] = {t = "list", title = "Who picked up greens and blues", right = "point at a name for the items", cols = {{"Who", w = 330}, {"Greens", w = 214, right = true}, {"Blues", w = 214, right = true}}, rows = r2} elseif not s.hasSmall then parts[#parts + 1] = {t = "note", h = 44, note = "Greens and blues: only the addon of somebody who was there has them, and yours doesn't."} end
  if s.late then C_Timer.After(1.5, function() C.refresh() end) end; return parts
end
local function roomAudit(parts)
  local l, all = T.audit(150); parts[#parts + 1] = {t = "note", h = 44, note = "Raid loot from our own guild raids, nothing else. Settings tells everybody that we do this, and everybody sees their own list in Overview. After the raid it only works for people with the addon."}
  local WORD, flags, rows = {v = "sold to a vendor", d = "disenchanted", t = "traded"}, 0, {}
  for i, x in ipairs(l) do if x.flag then flags = flags + 1 end; local w = WORD[x.k] .. (x.k == "t" and x.to and " to " .. x.to or "") .. (x.after and ", later" or ""); local note = x.flag and WARN .. (x.k == "d" and not x.after and "wasn't picked to DE" or "please ask") .. "|r" or x.unsure and GRAY .. "picks not known|r" or GRAY .. "ok|r"; local when = date("%b %d, %H:%M", x.t)
    rows[i] = {icon = T.itemIcon(x.id), name = item(x.id, x.name), sub = x.who .. ", " .. w .. ", " .. x.raid, r = note, rsub = when, wide = 170, link = "item:" .. x.id, click = openLoot(x.who), s = {x.t, x.who, x.name, w, x.raid, x.flag and 0 or 1}, cells = {GRAY .. when .. "|r", who(x.who), item(x.id, x.name), (x.k == "v" and WARN or WHITE) .. w .. "|r", GRAY .. x.raid .. "|r", note}} end
  if #rows == 0 then parts[#parts + 1] = {t = "note", h = 30, note = "Nothing traded, sold or disenchanted yet."}; return end
  parts[#parts + 1] = {t = "list", table = true, key = "audit", title = all .. (all == 1 and " entry" or " entries") .. (flags > 0 and ", " .. flags .. " to ask about" or ""), right = "click a column to sort", cols = {{"When", w = 100}, {"Who", w = 110}, {"Item", w = 160}, {"What happened", w = 178}, {"Raid", w = 80}, {"", w = 130, right = true}}, rows = rows}
end
-- who came to our raids. A raid counts once per week, whichever raid ID you were in
local function comeOf(n)
  local a = T.attendance(); local p; for _, x in ipairs(a.list) do if x.n == n then p = x end end; if not p then return {{t = "note", note = "Never seen in our raids."}} end; local rows = {}
  for _, e in ipairs(p.log) do local st = e.there and GOOD .. "there|r" or e.ok and GOLD .. "excused|r" or WARN .. "missed|r"; local fn = not e.there and C.isOfficer(C.me()) and function() T.excuse(n, e.key, not e.ok) end or nil; local sub = date("week of %b %d", e.week) .. (e.alt and ", on " .. e.alt or "") .. (e.ok and e.by and ", excused by " .. e.by or "")
    rows[#rows + 1] = {name = e.raid, sub = sub, r = not fn and st or nil, plain = true, btn = fn and {e.ok and "Undo" or "Excuse", fn} or nil, cells = {WHITE .. e.raid .. "|r", GRAY .. sub .. "|r", st .. (fn and GRAY .. "  " .. (e.ok and "undo" or "click to excuse") .. "|r" or "")}} end
  return {{t = "hero", title = who(n, p.c), sub = p.came .. " of " .. p.all .. " raids" .. (p.excused > 0 and ", " .. p.excused .. " excused" or "") .. ". " .. SECRET}, {t = "list", title = "Raid by raid", right = "the last 10 weeks, from the first raid with us", cols = {{"Raid", w = 220}, {"", w = 310}, {"", w = 228, right = true}}, rows = rows}}
end
-- who joined and who left. Officers only, the raid leader of a night doesn't see it
function P.door(parts)
  local l, g, rows, came, went = T.goneList(), T.roster(), {}, 0, 0; local month = C.now() - 30 * 86400
  for i, x in ipairs(l) do local out = x.k ~= "join"; if x.t > month then if out then went = went + 1 else came = came + 1 end end
    local long; if out then for j = i + 1, #l do if l[j].n == x.n and l[j].k == "join" then long = math.floor((x.t - l[j].t) / 86400); break end end end
    local what = x.k == "join" and GOOD .. "+ joined|r" or x.k == "kick" and WARN .. "- removed|r" or WARN .. "- left|r"; local how = x.by and (x.k == "join" and "invited by " or "by ") .. x.by or x.rough and "seen in the guild list" or ""; if long then how = how .. (how ~= "" and ", " or "") .. (long < 1 and "here less than a day" or "here " .. long .. (long == 1 and " day" or " days")) end
    if x.k == "join" and not g[x.n] then how = how .. (how ~= "" and ", " or "") .. "not in the guild any more" end; local when = date(x.h and "%b %d, about %I %p" or "%b %d, %I:%M %p", x.t):gsub(" 0", " ")
    rows[i] = {name = C.classed(x.n, T.classThen(x)), sub = how, r = what, rsub = when, wide = 170, plain = not g[x.n], click = g[x.n] and function() U.open(function() return P.person(x.n) end) end or nil, s = {x.n, out and 1 or 0, how, x.t}, cells = {C.classed(x.n, T.classThen(x)), what, GRAY .. how .. "|r", WHITE .. when .. "|r"}} end
  parts[#parts + 1] = {t = "note", h = 44, note = "From the game's own guild log and the guild list. The game only keeps the newest ones, this page keeps what it has seen. It stays on officers' PCs."}
  if #rows == 0 then parts[#parts + 1] = {t = "note", h = 30, note = "Nothing yet. It looks every ten minutes, and each time you open this page."}; return end
  parts[#parts + 1] = {t = "list", table = true, key = "door", title = "Last 30 days: " .. GOOD .. "+" .. came .. "|r " .. GRAY .. "joined,|r " .. WARN .. "-" .. went .. "|r " .. GRAY .. "left|r", right = "click a column to sort", cols = {{"Who", w = 190}, {"What", w = 110}, {"How", w = 300}, {"When", w = 158, right = true}}, rows = rows}
end
local function roomCome(parts)
  local a = T.attendance(); parts[#parts + 1] = {t = "note", h = 60, note = "Counted from our raid records: at least 5 guild members = a guild run. Hyjal, Barrow and Onyxia count once a week each, whichever raid ID somebody was in. It starts with a person's first raid with us and looks back 10 weeks. A bench or a good excuse is not a miss: click the name, then Excuse."}
  local rows, wait = {}, 0; for _, p in ipairs(a.list) do local v, num2 = pc(p.came, p.all - p.excused, function(x) return x < 90 end); if p.new then wait = wait + 1 end; local miss = p.all - p.came - p.excused; local lastT = p.last and date("%b %d", p.last) or ""
    rows[#rows + 1] = {name = who(p.n, p.c), click = officerPage(function() return comeOf(p.n) end), s = {p.n, num2, p.came, miss, p.excused, p.streak, p.last or 0}, cells = {who(p.n, p.c), v, WHITE .. p.came .. "|r" .. GRAY .. " of " .. p.all .. "|r", (miss > 0 and WARN or GRAY) .. miss .. "|r", GRAY .. p.excused .. "|r", (p.streak > 1 and WARN or GRAY) .. p.streak .. "|r", GRAY .. lastT .. "|r"}} end
  if #rows == 0 then parts[#parts + 1] = {t = "note", h = 30, note = "No guild raids on this PC yet."}; return end
  parts[#parts + 1] = {t = "list", table = true, key = "come", title = #rows .. " raiders, " .. a.weeks .. (a.weeks == 1 and " week" or " weeks") .. " of raids", right = "click a column to sort, a name to see the misses", cols = {{"Raider", w = 180}, {"Came", w = 80, right = true}, {"Raids", w = 110, right = true}, {"Missed", w = 84, right = true}, {"Excused", w = 90, right = true}, {"Missed in a row", w = 124, right = true}, {"Last raid", w = 90, right = true}}, rows = rows}
end
-- one line per raid: what was missing before a pull
local CHECK = {{"Raid", w = 120}, {"Date", w = 60}, {"Flask or elixir", w = 100, right = true}, {"Food", w = 80, right = true}, {"Missing", w = 398}}
local function checkRows(n, few, click)
  local rows = {}; for _, g in ipairs(T.guildRuns()) do local x = #rows < few and T.lacked(g.r, n); if x then local a, b = x.a .. " of " .. x.k, x.d .. " of " .. x.k; local t = x.text or "Nothing, ready on every pull"
    rows[#rows + 1] = {name = g.raid .. GRAY .. "  " .. date("%b %d", g.start) .. "|r", sub = t, r = (x.a < x.k and WARN or GOOD) .. a .. "|r" .. GRAY .. " flask, |r" .. (x.d < x.k and WARN or GOOD) .. b .. "|r" .. GRAY .. " food|r", wide = 190, plain = not click, click = click, tip = {WHITE .. g.raid .. "|r", GRAY .. t .. "|r"}, cells = {WHITE .. g.raid .. "|r", GRAY .. date("%b %d", g.start) .. "|r", (x.a < x.k and WARN or GOOD) .. a .. "|r", (x.d < x.k and WARN or GOOD) .. b .. "|r", (x.text and WHITE or GRAY) .. t .. "|r"}} end end; return rows
end
local function perfOf(n)
  local p; for _, x in ipairs(T.perf()) do if x.n == n then p = x end end; local parts = {{t = "hero", title = who(n, p and p.c), sub = (select(2, T.specOf(n)) or "") .. ". " .. SECRET}}
  if p then parts[2] = {t = "nums", nums = {{p.avg and T.parseColor(p.avg) .. ("%.0f"):format(p.avg) .. "|r" or "-", "Average parse, " .. p.nights .. (p.nights == 1 and " night" or " nights")}, {(pc(p.role == "HEALER" and p.h or p.d, p.role == "HEALER" and p.hn or p.dn)), "of kills in the lowest quarter"}, {(pc(p.died, p.k)), "of kills died"}, {(pc(p.flask, p.look)), "of pulls with flask or elixir"}}} end
  local con = checkRows(n, 99); if #con > 0 then parts[#parts + 1] = {t = "list", title = "Flask and food, raid by raid", right = "before each pull", cols = CHECK, rows = con} end
  local come = comeOf(n); if come[2] then parts[#parts + 1] = come[2]; come[2].title = "Attendance"; come[2].right = strip(come[1].sub):match("^[^.]+") .. ", the last 10 weeks" end; local won = lootList(n, 6); if #won.rows > 0 then parts[#parts + 1] = won end
  for _, x in ipairs(T.parsesOf(n)) do local rows = {}; for i, y in ipairs(x.list) do local v = T.parseColor(y.p) .. y.p .. "|r"; rows[i] = {name = y.boss, r = v, plain = true, cells = {WHITE .. y.boss .. "|r", GRAY .. (y.h and "healing" or y.t and "tank" or "damage") .. "|r", v}} end; parts[#parts + 1] = {t = "list", title = x.raid .. ", " .. date("%b %d", x.start), right = "average " .. x.avg, cols = {{"Boss", w = 330}, {"", w = 270}, {"Parse", w = 158, right = true}}, rows = rows} end
  return parts
end
-- the same page about yourself, for everybody. Officers see nothing about you that isn't on it
function P.mine() T.onPage = "check"; local l = perfOf(C.me()); l[1] = {t = "hero", title = "What officers see about me", sub = "The same page officers open about you. Other raiders can't see it."}; if #l == 1 then l[2] = {t = "note", h = 30, note = "Nothing yet. It fills up with your first guild raid."} end; return l end
function T.myCheck() local go = function() U.open(P.mine) end; local rows = checkRows(C.me(), 3, go); rows[#rows + 1] = {name = ACCENT .. "What officers see about me|r", sub = "Parses, deaths, flask and food, attendance and raid loot", click = go, cells = {ACCENT .. "what officers see|r", "", "", "", GRAY .. "parses, deaths, attendance and loot|r"}}; return {t = "list", title = "My raid check", right = "only you and officers see this", cols = CHECK, rows = rows} end
-- the three steps from a log to the addon
function P.logs()
  local due, rows = T.logsDue(), {}; for i, x in ipairs(due) do rows[i] = {name = x.raid, r = GRAY .. date("%a, %b %d", x.start) .. "|r", plain = true, cells = {WHITE .. x.raid .. "|r", "", GRAY .. date("%a, %b %d", x.start) .. "|r"}} end; if #due == 0 then rows[1] = {name = "All in", plain = true, cells = {GOOD .. "all in|r"}} end
  local function step(i, a, b, btn) return {name = i .. ". " .. a, sub = b, plain = true, btn = btn, cells = {WHITE .. i .. ". " .. a .. "|r", GRAY .. b .. "|r", btn and ACCENT .. "copy link|r" or ""}} end; local cols = {{"", w = 200}, {"", w = 448}, {"", w = 110, right = true}}
  return {{t = "hero", title = "Bring the logs in", sub = "The game can't read Warcraft Logs, so one of us carries the parses over. Everybody else gets them from the addon."}, {t = "list", title = "Not in the addon yet", cols = cols, rows = rows},
    {t = "list", title = "Three steps", cols = cols, rows = {step(1, "Upload the log", "To our guild on Warcraft Logs, as Public", {"Copy link", function() T.link("forever.warcraftlogs.com/guild/reports-list/842697") end}), step(2, "Copy the parses", "On uncapped.win, about half an hour after the upload", {"Copy link", function() T.link("uncapped.win/#parses") end}), step(3, "Paste them here", "Click the search box at the top of this window and press Ctrl+V")}}}
end
function T.openLogs() if not UncappedAddonWindow or not UncappedAddonWindow:IsShown() then T.toggle() end; U.open(P.logs) end
local function openPerf(n) return officerPage(function() return perfOf(n) end) end
local function roomPerf(parts)
  parts[#parts + 1] = {t = "note", h = 60, note = "Compared inside a role, boss kills only. Nobody is called low after one bad night: it takes 2 raids and 6 kills. Tanks and off-tanks are left out, and a healer isn't judged on fights where they did damage. Deaths are how often. The addon can't see from what, the logs can."}
  local function low(title, kind, unit) local l = T.lowest4(kind); if #l == 0 then return false end; local rows = {}; for i, x in ipairs(l) do local p = x.p; local v = kind:sub(1, 1) == "p" and T.parseColor(p.avg) .. ("%.0f"):format(p.avg) .. "|r" .. GRAY .. " average|r" or WARN .. ("%.0f"):format(x.v) .. "%|r"; local t = kind:sub(1, 1) == "p" and p.pn .. " parses, lowest " .. p.worst or unit:format(x.n); rows[i] = {name = who(p.n, p.c), sub = t, r = v, click = openPerf(p.n), cells = {who(p.n, p.c), GRAY .. t .. "|r", v}} end
    return {t = "list", title = title, cols = {{"", w = 130}, {"", w = 150}, {"", w = 90, right = true}}, rows = rows} end
  local A = {}; for _, x in ipairs({low("Lowest parses, damage", "pd"), low("Lowest parses, healers", "ph"), low("Lowest damage", "d", "in the lowest quarter, of %d kills"), low("Lowest healing", "h", "in the lowest quarter, of %d kills"), low("Dies the most", "died", "of %d kills"), low("No flask or elixir", "flask", "of %d pulls without")}) do if x then A[#A + 1] = x end end
  for i = 1, #A, 2 do if A[i + 1] then parts[#parts + 1] = {t = "cols", {A[i]}, {A[i + 1]}} else parts[#parts + 1] = A[i] end end
  if #A == 0 then parts[#parts + 1] = {t = "note", h = 30, note = "Nobody is consistently low, or there aren't enough raids yet."} end
  local tanks, shut = {}, not C.db().map.tanks; for _, p in ipairs(T.perf()) do if p.role == "TANK" then local st = p.avg and T.parseColor(p.avg) .. ("%.0f"):format(p.avg) .. "|r" .. GRAY .. " average|r" or GRAY .. "no parses|r"; local dd = pc(p.died, p.k); tanks[#tanks + 1] = {name = who(p.n, p.c), sub = p.k > 0 and "died on " .. strip(dd) .. " of kills" or "no kills with numbers", r = st, click = openPerf(p.n), cells = {who(p.n, p.c), GRAY .. (p.k > 0 and "died on " .. strip(dd) .. " of kills" or "no kills with numbers") .. "|r", st}} end end
  if #tanks > 0 then parts[#parts + 1] = {t = "list", title = "Tanks and off-tanks (" .. #tanks .. ")", right = shut and "Show" or "Hide", click = function() C.db().map.tanks = not C.db().map.tanks or nil; U.draw() end, cols = {{"", w = 250}, {"", w = 330}, {"", w = 178, right = true}}, rows = shut and {} or tanks} end
  local ROLE, rows = {TANK = "Tank", HEALER = "Healer", DAMAGER = "Damage"}, {}; local function few(v) return v < 75 end
  for _, p in ipairs(T.perf()) do local heal = p.role == "HEALER"; local q, qv = pc(heal and p.h or p.d, heal and p.hn or p.dn, function(v) return v >= 40 end); local d, dv = pc(p.died, p.k, function(v) return v >= 15 end); local fl, fv = pc(p.flask, p.look, few); local fo, fov = pc(p.food, p.look, few)
    rows[#rows + 1] = {name = who(p.n, p.c), click = openPerf(p.n), s = {p.n, p.role or "", p.nr, p.avg or -1, p.worst or -1, qv, dv, fv, fov}, cells = {who(p.n, p.c), GRAY .. (p.role == "DAMAGER" and ({M = "Melee", R = "Ranged", X = "Damage"})[T.farOrNear(p.n)] or ROLE[p.role or ""] or "") .. (p.role == "HEALER" and p.off > 0 and "*" or "") .. "|r", WHITE .. p.nr .. "|r", p.avg and T.parseColor(p.avg) .. ("%.0f"):format(p.avg) .. "|r" or GRAY .. "-|r", p.worst and T.parseColor(p.worst) .. p.worst .. "|r" or GRAY .. "-|r", q, d, fl, fo}} end
  if #rows > 0 then parts[#parts + 1] = {t = "list", table = true, key = "perf", title = "Everybody", right = "* = did damage on some fights. Click to sort", cols = {{"Raider", w = 140}, {"Role", w = 74}, {"Raids", w = 60, right = true}, {"Parse", w = 66, right = true}, {"Lowest", w = 70, right = true}, {"Low quarter", w = 96, right = true}, {"Died", w = 72, right = true}, {"Flask", w = 90, right = true}, {"Food", w = 90, right = true}}, rows = rows} end
end
local function parseNight(x)      -- in four parts, by what somebody did that night. Healed on some bosses and did damage on others = in both, each with its own parses
  local G, count = {T = {}, H = {}, M = {}, R = {}, X = {}}, 0
  for n, l in pairs(x.by) do count = count + 1; local part = {}; for _, y in ipairs(l) do local k = y.t and "T" or y.h and "H" or T.farOrNear(n); part[k] = part[k] or {}; table.insert(part[k], y) end
    for k, l2 in pairs(part) do local s2, lo, hi = 0, nil, nil; for _, y in ipairs(l2) do s2 = s2 + y.p; if not lo or y.p < lo.p then lo = y end; if not hi or y.p > hi.p then hi = y end end; local avg = s2 / #l2; local function one(y) return T.parseColor(y.p) .. y.p .. "|r" .. GRAY .. "  " .. y.boss .. "|r" end
      local spec = T.specOf(n) or ""; table.insert(G[k], {name = who(n), click = openPerf(n), s = {n, spec, avg, hi.p, lo.p, #l2}, cells = {who(n), GRAY .. spec .. "|r", T.parseColor(avg) .. ("%.0f"):format(avg) .. "|r", one(hi), one(lo), (#l2 < #l and GOLD or WHITE) .. #l2 .. "|r"}}) end end
  local parts = {{t = "hero", title = x.raid, sub = date("%a, %b %d", x.start) .. ", " .. count .. " raiders. " .. SECRET}}
  local NOTE = {T = "against tanks only. Off-tanks run low", H = "healing", M = "damage", R = "damage", X = "damage"}
  for _, k in ipairs({"T", "H", "M", "R", "X"}) do local rows = G[k]; if #rows > 0 then table.sort(rows, function(a, b) if a.s[3] ~= b.s[3] then return a.s[3] > b.s[3] end; return a.s[1] < b.s[1] end)
    parts[#parts + 1] = {t = "list", table = true, key = "night" .. k, title = ({T = "Tanks", H = "Healers", M = "Melee", R = "Ranged", X = "Damage, spec not known"})[k] .. "  " .. #rows, right = NOTE[k], cols = {{"Raider", w = 150}, {"Spec", w = 84}, {"Average", w = 72, right = true}, {"Best", w = 194}, {"Lowest", w = 194}, {"Bosses", w = 64, right = true}}, rows = rows} end end
  return parts
end
local function roomParse(parts)
  local due = T.logsDue(); if #due > 0 then local t = #due .. (#due == 1 and " raid has" or " raids have") .. " no parses here yet"; parts[#parts + 1] = {t = "list", rows = {{name = WARN .. t .. "|r", sub = "See the three steps", click = function() U.open(P.logs) end, cells = {WARN .. t .. "|r", GRAY .. "see the three steps|r"}}}} end
  local rows = {}; for i, x in ipairs(T.parseNights()) do local n, s, k = 0, 0, 0; for _, l in pairs(x.by) do n = n + 1; for _, y in ipairs(l) do s, k = s + y.p, k + 1 end end; local v = T.parseColor(s / k) .. ("%.0f"):format(s / k) .. "|r"; rows[i] = {name = x.raid, sub = date("%a, %b %d", x.start) .. ", " .. n .. " raiders", r = v .. GRAY .. " average|r", click = officerPage(function() return parseNight(x) end), cells = {WHITE .. x.raid .. "|r", GRAY .. date("%b %d", x.start) .. "|r", GRAY .. n .. " raiders|r", v}} end
  if #rows == 0 then parts[#parts + 1] = {t = "note", h = 44, note = "No parses yet. They come from Warcraft Logs with the button on uncapped.win."}; return end
  parts[#parts + 1] = {t = "list", title = "Raid nights", right = "click one for everybody's parses", cols = {{"Raid", w = 300}, {"Date", w = 150}, {"", w = 150}, {"Average", w = 158, right = true}}, rows = rows}
end
function P.room()
  if not T.deSee() then return {{t = "note", h = 60, note = SECRET}} end
  local officer = C.isOfficer(C.me()); if room == "door" and not officer then room = "loot" end; local pills = {}; for i, x in ipairs(ROOMS) do if x[1] ~= "door" or officer then pills[i] = {t = x[2], on = room == x[1], fn = function() room = x[1]; off = 0; if room == "door" then T.goneAsk() end; U.draw() end} end end; local parts = {{t = "pills", pills = pills}, {t = "note", h = 26, note = GOLD .. (room == "door" and "Only officers see this page." or SECRET) .. "|r"}}; if room == "audit" then T.onPage = "audit" end
  if room == "pot" then for _, x in ipairs(P.pot()) do parts[#parts + 1] = x end elseif room == "door" then P.door(parts) else (room == "audit" and roomAudit or room == "come" and roomCome or room == "perf" and roomPerf or room == "parse" and roomParse or roomLoot)(parts) end; return parts
end
function T.openRoom(x) room = x or "loot"; U.go("room") end
function P.person(n, job)          -- job = opened from that profession, so its recipes come along
  T.onPage = "who " .. n
  local g = T.roster(); local x, me = g[n] or {}, C.me(); local c = n == me and C.unpackCard(C.myCard()) or C.db().mates[n] or {}; local on = x.on or n == me; local _, full = T.specOf(n); local parts = {}
  parts[1] = {t = "hero", title = C.classed(n, x.c or c.c), sub = (x.title and strip(x.title) .. ", " or "") .. (full and T.nick(full) .. ", " or "") .. (T.plays(n) and "plays " .. T.plays(n) .. " " .. select(2, T.plays(n)) .. ", " or "") .. (c.il and "ilvl " .. c.il .. ", " or "") .. (on and "online" .. (x.zone and ", " .. x.zone or "") or x.ago and "last seen " .. T.ago(x.ago) .. " ago" or "offline"), btn = on and n ~= me and {"Whisper", function() whisper(x.raw or n) end} or nil}
  local main = T.raiderOf(n, c); if main then parts[#parts + 1] = {t = "list", title = "Their raider", rows = {personRow(main, g)}, cols = GCOLS, table = true} end
  local jobs = {}; for _, j in ipairs(T.jobsOf(n)) do local letter; for k, v in pairs(T.LETTER) do if v == j[1] then letter = k end end; local r = letter and C.db().recipes[n .. "/" .. letter]; local many = 0; if r then for _ in r.ids:gmatch("[^%.]+") do many = many + 1 end end
    jobs[#jobs + 1] = {name = j[1], sub = r and many .. " recipes" or letter and "Recipes not shared yet" or "Gathering", r = j[2] and tostring(j[2]) or "", cells = {WHITE .. j[1] .. "|r", GRAY .. (r and many .. " recipes" or letter and "recipes not shared yet" or "gathering") .. "|r", GOLD .. (j[2] or "") .. "|r"}, click = r and function() U.open(function() return P.recipes(n, letter) end) end or nil} end
  if #jobs > 0 then parts[#parts + 1] = {t = "list", title = "Professions", rows = jobs} end
  local rec = job and P.recipes(n, job)[2]; if rec and #rec.rows > 0 then local all, few = #rec.rows, {}; for i = 1, math.min(8, all) do few[i] = rec.rows[i] end
    if all > 8 then few[9] = {name = ACCENT .. "See all " .. all .. " recipes|r", click = function() U.open(function() return P.recipes(n, job) end) end, cells = {ACCENT .. "see all " .. all .. " recipes|r", "", ""}} end; parts[#parts + 1] = {t = "list", title = T.LETTER[job], right = all .. (all == 1 and " recipe" or " recipes"), rows = few} end
  local lock = {}; for name, k in (T.lockOf(n, c) or ""):gmatch("([^:,]+):([%d/]+)") do lock[#lock + 1] = {name = name, r = k, cells = {WHITE .. name .. "|r", "", WHITE .. k .. "|r"}} end; if #lock > 0 then parts[#parts + 1] = {t = "list", title = "Saved to", rows = lock} end
  local items = gear(c); if #items > 0 then parts[#parts + 1] = {t = "list", title = "Gear", right = T.young(x) and "" or (T.bareN(c) or 0) > 0 and "no enchant: " .. table.concat(T.bare(c), ", ") or "all enchanted", rows = items} end
  parts[#parts + 1] = T.parseRows(n, 5)
  local us = select(2, T.conPeople())[n]; if us and us.pulls > 0 then parts[#parts + 1] = {t = "list", title = "Consumables in our raids", right = "click to compare", rows = {{name = "A boss pull, on average", r = WHITE .. T.gold(us.avg) .. "|r", click = T.usedOpen(n), cells = {WHITE .. "A boss pull, on average|r", "", WHITE .. T.gold(us.avg) .. "|r"}}, {name = "A raid night, on average", r = WHITE .. T.gold(us.night) .. "|r", click = T.usedOpen(n), cells = {WHITE .. "A raid night, on average|r", "", WHITE .. T.gold(us.night) .. "|r"}}}} end
  local st, _, wl, wk = T.wkParts(n, c); if st == "has" and wl then local r = {}; for i, x in ipairs(wl) do local t = x[2] and GOOD .. "done|r" or WARN .. "needs it|r"; r[i] = {name = x[1], r = t, plain = true, cells = {WHITE .. x[1] .. "|r", "", t}} end; parts[#parts + 1] = {t = "list", title = T.wkIcon(14) .. " Weekly: " .. wk.name, rows = r} end
  if T.deSee() or n == me then local l = lootList(n, 6); if #l.rows > 0 then l.right = n == me and "only officers and you see this" or "only officers and this raider see this"; parts[#parts + 1] = l end end
  local f = P.found(n, 12); if f then parts[#parts + 1] = f end
  local odd = T.funOdd(n); if #odd > 0 then for i, x in ipairs(odd) do odd[i] = {name = x[1], r = WHITE .. x[2] .. "|r", plain = true, cells = {WHITE .. x[1] .. "|r", "", WHITE .. x[2] .. "|r"}} end; parts[#parts + 1] = {t = "list", title = "Also known for", rows = odd} end
  if c.v then local cv = c.tv or c.v; parts[#parts + 1] = {t = "note", h = 26, note = "Addon version " .. cv .. (T.verNum(cv) < T.verNum(C.VERSION) and " (older than yours)" or T.verNum(cv) > T.verNum(C.VERSION) and " (newer than yours)" or "")} end
  if not c.v and #jobs == 0 then parts[#parts + 1] = {t = "note", note = "Doesn't have the addon yet, so there is not much to see here."} end
  return parts
end
function P.recipes(n, letter)
  local rows = {}; for id, m in pairs(T.makers()) do if m.p == letter then for _, x in ipairs(m) do if x == n then local name = T.recipeName(id); if name then rows[#rows + 1] = {name = name, icon = T.recipeIcon(id), cells = {WHITE .. name .. "|r", "", GRAY .. #m .. (#m == 1 and " person" or " people") .. "|r"}, r = GRAY .. #m .. (#m == 1 and " person" or " people") .. "|r", click = function() U.ask(name) end} end end end end end
  table.sort(rows, function(a, b) return a.name < b.name end); return {{t = "hero", title = n .. ", " .. T.LETTER[letter], sub = #rows .. (#rows == 1 and " recipe" or " recipes") .. ". Click one for what it needs and who else makes it.", btn = {"Profile", function() U.open(function() return P.person(n) end) end}}, {t = "list", rows = rows}}
end

-- what happened in the runs this copy knows. The rows come from the same search as before
function P.found(q2, few)
  local all, rows, more = T.find(q2), {}, 0
  for i = 2, #all do local d = all[i]; if d.click or d.link then if #rows < few then local link, click = d.link, d.click; rows[#rows + 1] = {name = d[1], sub = strip(d[3]) .. ", " .. strip(d[4]):gsub("  ", ", "), r = d[2], wide = 190, click = click, link = link, plain = false, cells = {d[1], d[2], d[3], d[4]}} else more = more + 1 end end end
  if #rows == 0 then return end
  if more > 0 then rows[#rows + 1] = {name = ACCENT .. "See all|r", r = GRAY .. more .. " more|r", click = function() U.open(function() return {P.found(q2, 300) or {t = "note", note = "Nothing."}} end) end, cells = {ACCENT .. "see all|r", GRAY .. more .. " more|r"}} end
  return {t = "list", title = "In our runs", cols = {{"What", w = 270}, {"Who has it", w = 170}, {"Boss", w = 160}, {"Run", w = 158}}, rows = rows}
end
local MCOLS = {{"", w = 24}, {"Who", w = 180}, {"Where", w = 270}, {"Skill", w = 124, right = true}, {"", w = 160, right = true}}
local function crafterRows(id, p) local o = {}
  for _, x in ipairs(T.crafters(id)) do local skill, me = T.skill(x.n, p), x.n == C.me(); local g = T.roster()[x.n]; o[#o + 1] = {dot = x.on and true or false, name = C.classed(x.n, g and g.c or C.classOf(x.n)), sub = me and "That's you" or x.on and "Online" .. (x.zone and ", " .. x.zone or "") or x.ago and "Last seen " .. T.ago(x.ago) .. " ago" or "Offline", btn = x.on and not me and {"Whisper", function() whisper(x.raw) end} or nil, r = not x.on and GRAY .. "Offline|r" or nil,
    cells = {"", C.classed(x.n, g and g.c or C.classOf(x.n)), x.on and WHITE .. (x.zone or "online") .. "|r" or GRAY .. (x.ago and "last seen " .. T.ago(x.ago) .. " ago" or "offline") .. "|r", WHITE .. (skill > 0 and skill or "") .. "|r", me and GRAY .. "you|r" or x.on and ACCENT .. "whisper|r" or GRAY .. "offline|r"}} end; return o end
-- the same "why" as on My Spec on the website: which stats count, and what the idea is
local function whyParts(spec)
  local w = T.WHY and T.WHY[spec]; if not w then return end; local db = C.db(); local shut = db.map.nowhy
  local head = {t = "list", title = "Why this list", right = shut and "Show" or "Hide", click = function() db.map.nowhy = not db.map.nowhy or nil; U.draw() end, rows = {}}; if shut then return {head} end
  local s = WHITE .. "Stats, best first: |r" .. GOLD .. w.order:gsub(" > ", "|r  ›  " .. GOLD) .. "|r"; if w.from then s = s .. "\nThe order is from " .. w.from .. ". Gear has far more healing on it than mp5, so big healing pieces still win." end
  s = s .. "\n" .. w.why; if w.sim then s = s .. "\n" .. WHITE .. "Second simulation: |r" .. w.sim end; if w.two then s = s .. "\n" .. WHITE .. "Two ways to see it|r"; for i, x in ipairs(w.two) do s = s .. "\n" .. ("AB"):sub(i, i) .. ". " .. x end end
  s = s .. "\nA guideline, not a loot rule."; local lines = 0; for one in (strip(s) .. "\n"):gmatch("(.-)\n") do lines = lines + math.max(1, math.ceil(#one / ((PW - 40) / (simple() and 6.7 or 6)))) end
  return {head, {t = "note", h = math.ceil(lines * (simple() and 15.5 or 14.5)) + 14, note = s}}
end
-- the best enchant for every slot. own = the spec is mine, so it also says which slots have none
T.DOES = {["Arcanum of Focus"] = "8 spell damage or healing, from the libram quest in Dire Maul", ["Arcanum of Rapidity"] = "1% haste, from the libram quest in Dire Maul", ["Lesser Arcane Amalgamation"] = "one item, several versions, check the stat first", ["Mystic Rugged Armor Kit"] = "6 spell damage or healing and 40 armor", ["Forceful Rugged Armor Kit"] = "10 attack power and 40 armor", ["SAF-T Ultra Precision Scope"] = "2% ranged crit",
  ["Chest - Major Intellect"] = "10 Intellect", ["Bracer - Healing Power"] = "24 healing", ["Necklace - Healing Power"] = "11 healing", ["Necklace - Spell Power"] = "6 spell damage", ["Bracer - Greater Spellpower"] = "16 spell damage", ["2H Weapon - Spellblasting"] = "65 spell damage", ["2H Weapon - Mighty Healing Power"] = "100 healing", ["Off-Hand - Wisdom"] = "6 Intellect and 5 Spirit", ["Gloves - Minor Haste"] = "1% casting speed", ["Boots - Spirit"] = "5 Spirit",
  ["Gloves - Arcane Power"] = "20 Arcane damage", ["Gloves - Natural Power"] = "20 Nature damage", ["Gloves - Holy Power"] = "20 Holy damage", ["Weapon - Insight"] = "doubles your Spirit for 10 seconds when it goes off", ["Weapon - Revelation"] = "a spell that doesn't crit can make the next one a sure crit"}
T.SLOTBARE = {Head = "Head", Neck = "Neck", Back = "Cloak", Chest = "Chest", Wrist = "Bracers", Hands = "Gloves", Legs = "Legs", Feet = "Boots", Weapon = "Weapon", ["Off hand"] = "Off hand"}
function T.enchFor(spec, slot) for _, x in ipairs(T.ENCH[spec] or {}) do if x[1] == slot then return x[2] end end end
function T.enchPage(spec, own)
  local l = T.ENCH[spec]; if not l then return {{t = "note", h = 44, note = "We don't know your spec yet, so we can't say which enchants fit. It comes from the roster on uncapped.win."}} end
  local rows, bare, c = {}, {}, own and C.unpackCard(C.myCard()) or nil; for _, n in ipairs(c and T.bare(c) or {}) do bare[n] = true end
  for i, x in ipairs(l) do local first = x[2]:match("^(.-) or ") or x[2]; local key = first:match("^(.-), the one") or first; if x[2]:find("8 Agility or") then key, first = "Lesser Arcane Amalgamation", x[2] end; local does = T.DOES[key] or ""; if key == "Lesser Arcane Amalgamation" then does = x[2]:match("the one with (.+)$") .. ". Several versions have the same name, so check the stat" end
    local miss = T.SLOTBARE[x[1]] and bare[T.SLOTBARE[x[1]]]; local name = key == "Lesser Arcane Amalgamation" and key or x[2]; local find = key:find(" %- ") and "Enchant " .. key or key:find("Kit") and key or nil
    rows[i] = {name = name, sub = does, r = GRAY .. x[1] .. "|r", rsub = miss and WARN .. "you have none|r" or nil, wide = 110, plain = not find, click = find and function() U.ask(find) end or nil, tip = find and {WHITE .. name .. "|r", GRAY .. "Click for who in the guild can make it.|r"} or nil, cells = {GRAY .. x[1] .. "|r", WHITE .. name .. "|r", GRAY .. does .. "|r", miss and WARN .. "none|r" or ""}} end
  return {{t = "hero", title = "Best enchants", sub = spec .. ", by SixtySim" .. (T.HEALS[spec] and ", healing a group" or "") .. ", " .. T.ENCHDAY}, {t = "list", title = "Slot by slot", right = "click one for who can make it", cols = {{"Slot", w = 80}, {"Enchant", w = 330}, {"What it does", w = 278}, {"You", w = 70, right = true}}, rows = rows},
    {t = "note", h = 44, note = "\"Or\" means they are so close that it doesn't matter. The weapon line fits the weapon in the sim's best set. Shoulders have no enchant in the sim's sets."}}
end
T.HEALS = {["Holy Paladin"] = true, ["Holy Priest"] = true, ["Discipline Priest"] = true, ["Restoration Shaman"] = true, ["Restoration Druid"] = true}
local function bisRow(x, spec) local n, got = T.name(x.id), T.haveText(x.id); local where = x.place[1] .. (x.place[2] ~= "" and ", " .. x.place[2] or ""); return {icon = T.itemIcon(x.id), name = n and item(x.id, n) or GRAY .. "item " .. x.id .. "|r", sub = where, r = GRAY .. x.slot .. "|r", rsub = got and GOOD .. got .. "|r" or nil, link = "item:" .. x.id, plain = true, click = n and function() U.ask(n) end or nil, cells = {GRAY .. x.slot .. "|r", n and item(x.id, n) or GRAY .. "item " .. x.id .. "|r", WHITE .. where .. "|r", got and GOOD .. got .. "|r" or ""}} end
function P.bis(spec)
  local parts = {{t = "hero", title = T.nickFull(spec), sub = "BiS list from " .. date("%b %d", T.bis().made) .. ", the same as on uncapped.win"}}
  local got, all = T.haveOf(spec); parts[2] = {t = "note", h = 26, note = "You have " .. got .. " of " .. all .. " BiS items. Only you can see that."}
  local _, mine = T.specOf(C.me()); local own = spec == mine; local none = own and T.bareN(C.unpackCard(C.myCard())) or 0
  parts[#parts + 1] = {t = "list", title = "Enchants", rows = {{name = "Best enchants for this spec", sub = "Every slot, and who in the guild can make it", r = none > 0 and WARN .. none .. " missing|r" or ACCENT .. "open|r", click = function() U.open(function() return T.enchPage(spec, own) end) end, cells = {WHITE .. "Best enchants for this spec|r", GRAY .. "every slot, and who can make it|r", none > 0 and WARN .. none .. " missing|r" or ACCENT .. "open|r"}}}}
  for _, x in ipairs(whyParts(spec) or {}) do parts[#parts + 1] = x end
  for _, k in ipairs({"b", "s", "g", "p"}) do local rows = {}; for i, x in ipairs(T.bisFor(spec, k)) do rows[i] = bisRow(x) end; if #rows > 0 then parts[#parts + 1] = {t = "list", table = true, title = T.TIER[k], right = tostring(#rows), cols = {{"Slot", w = 90}, {"Item", w = 270}, {"From", w = 288}, {"You", w = 110, right = true}}, rows = rows} end end
  return parts
end
local function noBis() local got, all = T.coming(); return got and "The BiS list is on its way: " .. math.floor(got / all * 100) .. "%." or "No BiS list yet. An officer copies it from uncapped.win and pastes it in this search box." end
function P.item(id)                          -- one item: which specs, and who that is in the guild
  local x, w, n = T.entry(id), T.wantedBy(id), T.name(id) or "Item " .. id; local parts = {{t = "hero", title = n, link = "item:" .. id, icon = T.itemIcon(id), sub = (T.slot(id) ~= "" and T.slot(id) .. ", " or "") .. (x and x.place[1] ~= "" and x.place[1] .. (x.place[2] ~= "" and ", " .. x.place[2] or "") or "")}}
  local known
  for _, k in ipairs({"b", "s", "g", "p"}) do local rows = {}; for i, l in ipairs(w[k]) do local names = {}; for j, p in ipairs(l.names) do names[j] = p.has and GRAY .. p.n .. " (has it)|r" or C.classed(p.n, C.classOf(p.n)) end
      local text = #names > 0 and table.concat(names, ", ") or GRAY .. "nobody in the raid roster|r"; local why = T.whyFor(id, l.spec); why = why and why:sub(1, 1):upper() .. why:sub(2); rows[i] = {name = T.nickFull(l.spec), sub = why or text, r = why and text or nil, wide = 330, plain = true, cells = {WHITE .. T.nickFull(l.spec) .. "|r", text, GRAY .. (why or "") .. "|r"}}; known = known or why ~= nil end
    if #rows > 0 then parts[#parts + 1] = {t = "list", title = T.TIER[k] .. " for", cols = {{"Spec", w = 150}, {"Who", w = 210}, {"Why", w = 398}}, rows = rows} end end
  local _, mine = T.specOf(C.me()); local at = ({Cloak = "Back", ["One-hand"] = "Weapon", ["Main hand"] = "Weapon", ["Two-hand"] = "Weapon", Shield = "Off hand"})[T.slot(id)] or T.slot(id); local best = mine and T.enchFor(mine, at)
  if best then parts[#parts + 1] = {t = "list", title = "Your best enchant for it", rows = {{name = best, sub = mine .. ", by SixtySim", r = ACCENT .. "all slots|r", click = function() U.open(function() return T.enchPage(mine, true) end) end, cells = {WHITE .. best .. "|r", GRAY .. mine .. ", by SixtySim|r", ACCENT .. "all slots|r"}}}} end
  T.itemLine(parts, id); T.pityPart(parts, id)
  if known then parts[#parts + 1] = {t = "note", h = 80, note = "How our list works: 3 of 5 sites = BiS, 2 = Strong, 1 = Side grade. Both sims pick the same item = BiS. Healers go by SixtySim, healing a group. One website alone never makes it BiS. The list is made before the raid and doesn't change during it, for anybody. Think it's wrong? Post it in Discord after the raid, with your link."} end
  if T.KEEP[id] then table.insert(parts, 2, {t = "note", h = 34, note = GOLD .. T.KEEP[id] .. "|r"}) end
  if T.nobody(id) then table.insert(parts, 2, {t = "hero", title = WARN .. "NOBODY'S LIST|r", sub = "Not BiS, not Strong, not Side grade for any spec. If nobody reserves it, it gets disenchanted."})
  elseif #parts == 1 then parts[2] = {t = "note", note = "Not on the list of any spec on uncapped.win."} end; return parts
end
-- one item: what everyone's Auctionator says
local function dayText(d) return not d and "age unknown" or d <= 0 and "today" or d == 1 and "yesterday" or d .. " days ago" end
local HOW = {q = "quest reward", r = "rare spawn", t = "trash"}
function P.origin(id, n, sell, quality, isGear)
  local rows, parts = {}, {}
  for i, x in ipairs(T.dropsFrom(id)) do if i <= 8 then local how = HOW[x[3]] or "drop"; rows[#rows + 1] = {name = x[2], sub = x[1], r = GRAY .. how .. "|r", plain = true, cells = {WHITE .. x[2] .. "|r", GRAY .. x[1] .. "|r", GRAY .. how .. "|r"}} end end
  local rec = n and T.recipes(n)[1]; if rec and rec.n == n then local on = 0; for _, c in ipairs(T.crafters(rec.id)) do if c.on then on = on + 1 end end; local many = #rec.m .. (#rec.m == 1 and " person" or " people"); rows[#rows + 1] = {name = "Made with " .. T.LETTER[rec.m.p], sub = many .. " in the guild, " .. on .. " online", r = GRAY .. "crafted|r", click = function() U.ask(n) end, cells = {WHITE .. "Made with " .. T.LETTER[rec.m.p] .. "|r", GRAY .. many .. " in the guild, " .. on .. " online|r", GRAY .. "crafted|r"}} end
  local seen, last = T.seenDrops(id); if seen > 0 then local at = (last.boss and last.boss .. ", " or "") .. last.raid .. ", " .. date2(last.at); rows[#rows + 1] = {name = "Dropped in our runs", sub = "Last: " .. at, r = WHITE .. seen .. (seen == 1 and " time|r" or " times|r"), plain = true, cells = {WHITE .. "Dropped in our runs|r", GRAY .. "last: " .. at .. "|r", WHITE .. seen .. "x|r"}} end
  local known = #rows; if #rows > 0 then parts[1] = {t = "list", title = "Where it comes from", right = known > 0 and T.hasJournal() and "drops from the addon Dungeon Journal" or nil, cols = {{"", w = 250}, {"", w = 380}, {"", w = 128, right = true}}, rows = rows} end
  if known == 0 then table.insert(parts, 1, {t = "note", h = 44, note = (isGear and quality == 2 and "No boss is known for it. Green gear like this mostly drops anywhere in the world, from mobs around its level." or "We don't know where it comes from yet.") .. (T.hasJournal() and "" or " Dungeon drops show up when somebody online has the addon Dungeon Journal.")}) end
  return parts
end
function T.pricesIn(id) if U.shown() and T.onPage == "price " .. id and #T.prices(id) > 0 then T.snd("done") end end
function P.ah(id)
  T.onPage = "price " .. id
  T.askPrice(id); T.askSpot(id); local n = T.name(id); local what, sell, quality, isGear = T.about(id); if not n then pcall(C_Item.RequestLoadItemDataByID, id) end; local l, lo, hi = T.prices(id); local wait = T.asking(id)
  local parts = {{t = "hero", title = n or "Item " .. id, link = "item:" .. id, icon = T.itemIcon(id), sub = (what and what .. (sell > 0 and (what ~= "" and ", " or "") .. "a vendor pays " .. T.gold(sell) or "") or T.ahAlone() and "Your own auction scans" or "Auction prices from the guild") .. (wait and ", asking the guild for prices..." or ""), btn = {T.watched(id) and "Stop watching" or "Watch", function() T.watch(id); U.draw() end, 112}}}
  if #l == 0 then parts[2] = {t = "note", h = 60, note = wait and "Give it a few seconds." or T.ahAlone() and "None of your own scans has this. You don't share auction prices, so you don't see the guild's. Settings turns it on." or "Nobody online has a price for this. They need Auctionator, this version of the addon, and a scan where the item was up."}; for _, x in ipairs(P.origin(id, n, sell, quality, isGear)) do parts[#parts + 1] = x end; return parts end
  local top = l[1]; parts[2] = {t = "nums", nums = {{GOLD .. T.gold(top.p) .. "|r" .. (top.up and "  " .. GRAY .. top.up .. " up|r" or ""), "Newest scan, " .. dayText(top.d)}, {lo and WHITE .. T.gold(lo) .. "|r" or GRAY .. "-|r", "Lowest, 7 days"}, {hi and WHITE .. T.gold(hi) .. "|r" or GRAY .. "-|r", "Highest, 7 days"}, {WHITE .. #l .. "|r", #l == 1 and "Person with scans" or "People with scans"}}}; local days = T.scanDays(id); if #days > 1 then parts[#parts + 1] = {t = "chart", days = days} end
  local rows = {}; for i, x in ipairs(l) do if i <= 25 then local week = x.lo and (x.lo == x.hi and T.gold(x.lo) or T.gold(x.lo) .. " to " .. T.gold(x.hi)) or "no scan this week"; local me = x.n == C.me()
    rows[i] = {name = C.classed(x.n, C.classOf(x.n)) .. (me and GRAY .. " (you)|r" or ""), sub = "7 days: " .. week, r = GOLD .. T.gold(x.p) .. "|r", rsub = (x.up and x.up .. " up, " or "") .. dayText(x.d), plain = true, cells = {C.classed(x.n, C.classOf(x.n)), GOLD .. T.gold(x.p) .. "|r" .. (x.up and GRAY .. "  " .. x.up .. " up|r" or ""), WHITE .. dayText(x.d) .. "|r", GRAY .. week .. "|r"}} end end
  if sell and sell > 0 and top.p < sell then parts[#parts + 1] = {t = "note", h = 28, note = GOOD .. "Cheaper than what a vendor pays for it (" .. T.gold(sell) .. ").|r Check that the price is still up."} end
  for _, x in ipairs(P.origin(id, n, sell, quality, isGear)) do parts[#parts + 1] = x end
  parts[#parts + 1] = {t = "list", title = "By person", right = "cheapest offer, and the most up that day", cols = {{"Who", w = 220}, {"Price", w = 140}, {"Scanned", w = 140}, {"Last 7 days", w = 258, right = true}}, rows = rows}; return parts
end
-- what a recipe needs, and buy or craft. The answer first, then the ingredients
function P.mats(id)
  local c = T.craft(id); if not c then return {{t = "note", h = 26, note = T.askingMats(id) and "Asking the guild what it needs..." or "What it needs isn't known yet. It comes when somebody who can make it opens their profession window with this version."}} end
  local parts, rows, one = {}, {}, c.made > 1 and " for one" or ""
  local cost = c.missing == 0 and GOLD .. T.gold(c.cost) .. "|r" or GRAY .. "-|r"; local mats = {cost, "Mats" .. one .. (c.missing > 0 and ", a price is missing" or "")}
  if c.out then
    local big, small = GRAY .. "Can't say yet|r", not c.price and "No price for the finished one" or "A mat has no price"
    if c.say == "make" then T.onPage = "make " .. id end
    if c.say == "buy" then big, small = WARN .. "Don't craft, -" .. T.gold(c.gap) .. "|r", "Need one? Buying wins" elseif c.say == "make" then big, small = GOOD .. "Craft it, +" .. T.gold(c.gap) .. "|r", "Need one? Crafting wins" elseif c.say == "same" then big, small = WHITE .. "About the same|r", "Need one? Take what's easier" end
    local win, pct = c.win, c.win and c.cost > 0 and math.floor(math.abs(c.win) / c.cost * 100 + 0.5) or 0; local sell = win and (math.abs(win) < math.max(100, c.price * 0.01) and WHITE .. "Break even|r" or (win > 0 and GOOD .. "Profit, +" or WARN .. "Loss, -") .. T.gold(math.abs(win)) .. " (" .. pct .. "%)|r")
    parts[1] = {t = "nums", nums = {{big, small}, {sell or GRAY .. "Can't say yet|r", "Sell it? Each, after the 5% cut"}, mats, {c.price and GOLD .. T.gold(c.price) .. "|r" or GRAY .. "-|r", "Finished, " .. (c.price and dayText(c.day) or "no price"), click = function() U.open(function() return P.ah(c.out) end) end, link = "item:" .. c.out}}}
    local say = {}; if c.say == "buy" then say[1] = c.raw > c.price and "Have the mats already? Sell them and buy the finished one." or "Have the mats already? Then crafting is fine." end
    if c.say and c.old > 2 then say[#say + 1] = WARN .. "Some prices are " .. c.old .. " days old, check the auction house first.|r" end
    if #say > 0 then parts[2] = {t = "note", h = 26, note = table.concat(say, " ")} end
  else parts[1] = {t = "nums", nums = {mats}} end
  for i, x in ipairs(c.list) do local n = T.name(x.id); if not n then pcall(C_Item.RequestLoadItemDataByID, x.id) end; local from = x.shop and "from a vendor" or x.p and "auction house, " .. dayText(x.d) or T.askingList() and "asking the guild..." or "no price yet"
    local all = x.p and GOLD .. T.gold(x.p * x.n) .. "|r" or GRAY .. "-|r"; local each = x.p and x.n > 1 and T.gold(x.p) .. " each" or ""
    rows[i] = {name = WHITE .. x.n .. "x |r" .. item(x.id, n or "item " .. x.id), icon = T.itemIcon(x.id), sub = from, r = all, rsub = each, link = "item:" .. x.id, click = function() U.open(function() return P.ah(x.id) end) end, cells = {WHITE .. x.n .. "x |r" .. item(x.id, n or "item " .. x.id), GRAY .. from .. "|r", GRAY .. each .. "|r", all}} end
  parts[#parts + 1] = {t = "list", title = "What it needs", right = c.made > 1 and "makes " .. c.made or nil, cols = {{"Item", w = 300}, {"From", w = 210}, {"Each", w = 124, right = true}, {"All", w = 124, right = true}}, rows = rows}; return parts
end
local function ahRows(t, want)
  local f, rows = T.ahFind(t, 8), {}; local l = {all = f.all or 0}; for i, x in ipairs(f) do l[i] = x end
  if want then local x = T.ahFind(want, 1)[1]; if x and x.n == want then for i = #l, 1, -1 do if l[i].id == x.id then table.remove(l, i); l.all = l.all - 1 end end; table.insert(l, 1, x); l.all = l.all + 1; while #l > 8 do table.remove(l) end end end      -- the item the page is about comes first
  for i, x in ipairs(l) do local p, own, who = T.scan(x.id), true, nil; if not p then own = false; p, _, who = T.newest(x.id) end; rows[i] = {name = item(x.id, x.n), icon = T.itemIcon(x.id), sub = "Prices, and where it comes from", r = p and GOLD .. T.gold(p) .. "|r" or "", rsub = p and (own and "your scan" or who) or nil, link = "item:" .. x.id, click = function() U.open(function() return P.ah(x.id) end) end, cells = {item(x.id, x.n), GRAY .. (T.ahAlone() and "your own scans" or "see everyone's prices") .. "|r", p and GOLD .. T.gold(p) .. "|r" or ""}} end
  return #rows > 0 and {t = "list", title = "Auction house", right = l.all > #rows and l.all - #rows .. " more, type a bit more" or nil, cols = {{"Item", w = 330}, {"", w = 270}, {"Newest price", w = 158, right = true}}, rows = rows} or nil
end
-- recipes that somebody can still find, and where
function P.recipeItems(q, exact, title)
  local rows, l = {}, T.recipeItems(q, exact); for i, x in ipairs(l) do if i <= 10 then rows[i] = {name = x.id and T.name(x.id) and item(x.id, x.n) or WHITE .. x.n .. "|r", icon = x.id and T.itemIcon(x.id) or nil, sub = x.where, r = GRAY .. x.job .. "|r", link = x.id and "item:" .. x.id or nil, plain = not x.id, click = x.id and function() U.open(function() return P.ah(x.id) end) end or nil, cells = {WHITE .. x.n .. "|r", GRAY .. x.where .. "|r", GRAY .. x.job .. "|r"}} end end
  return #rows > 0 and {t = "list", title = title, right = #l > 10 and #l - 10 .. " more, type a bit more" or nil, cols = {{"Recipe", w = 300}, {"Where", w = 328}, {"", w = 130, right = true}}, rows = rows} or nil
end
local function searchFor(t)
  T.preload(); local low, parts = t:lower(), {}
  local rec = T.recipes(t); local top = rec[1]; local ah = ahRows(t, top and top.n)
  -- the price comes right under who can make it
  if top then
    local people = crafterRows(top.id, top.m.p); local on = 0; for _, r in ipairs(people) do if r.dot then on = on + 1 end end
    parts[1] = {t = "hero", title = top.n, icon = T.recipeIcon(top.id), sub = #people .. (#people == 1 and " person" or " people") .. " can do this. " .. (on == 0 and "Nobody is" or on == 1 and "1 is" or on .. " are") .. " online."}; local made = T.craft(top.id); if made and made.out then local id = made.out; parts[1].link = "item:" .. id; parts[1].click = function() U.open(function() return P.ah(id) end) end; parts[1].sub = parts[1].sub .. " Click the name for prices." end; for _, x in ipairs(P.mats(top.id)) do parts[#parts + 1] = x end; parts[#parts + 1] = {t = "list", title = "Who can make it", cols = MCOLS, rows = people}; if ah then parts[#parts + 1] = ah end; local maybe = P.silent(4, top.m.p); if maybe then parts[#parts + 1] = maybe end
    local also = {}; local miss = T.without(top.id, top.m.p); if #miss > 0 then also[1] = {name = "Still need the recipe", sub = T.LETTER[top.m.p], r = WHITE .. #miss .. (#miss == 1 and " person|r" or " people|r"), tip = miss, plain = true, cells = {WHITE .. "Still need the recipe|r", GRAY .. T.LETTER[top.m.p] .. "|r", WHITE .. table.concat(miss, ", ", 1, math.min(3, #miss)) .. (#miss > 3 and " +" .. #miss - 3 or "") .. "|r"}} end
    for i = 2, math.min(#rec, 9) do local r = rec[i]; also[#also + 1] = {name = r.n, icon = T.recipeIcon(r.id), r = GRAY .. #r.m .. (#r.m == 1 and " person|r" or " people|r"), click = function() U.ask(r.n) end, cells = {WHITE .. r.n .. "|r", GRAY .. T.LETTER[r.m.p] .. "|r", GRAY .. #r.m .. (#r.m == 1 and " person|r" or " people|r")}} end
    if #also > 0 then parts[#parts + 1] = {t = "list", title = #rec > 1 and "Also found" or "Recipe", right = #rec > 9 and #rec - 9 .. " more, type a bit more" or nil, rows = also} end
  end
  if top then local learn = P.recipeItems(top.n, true, "Where to learn it"); if learn then parts[#parts + 1] = learn end end
  if ah and not top then parts[#parts + 1] = ah end
  local find = P.recipeItems(t, nil, "Recipes to find, and where"); if find and not (top and #find.rows == 1 and T.recipeItems(top.n, true)[1] and T.recipeItems(t)[1].thing == top.n) then parts[#parts + 1] = find end
  local g, who, names = T.roster(), {}, {}; for n in pairs(g) do names[n] = true end; for n in pairs(C.db().mates) do names[n] = true end; for n in pairs(names) do if T.match(low, n) then who[#who + 1] = personRow(n, g) end end
  table.sort(who, function(a, b) if a.on ~= b.on then return a.on end; return a.n < b.n end); while #who > 8 do table.remove(who) end
  if #who > 0 then table.insert(parts, 1, {t = "list", table = true, title = "People", cols = GCOLS, rows = who}) end
  local specs = {}; for _, s in ipairs(T.specs(t)) do specs[#specs + 1] = {name = T.nickFull(s), sub = "BiS list", r = GRAY .. #T.bisFor(s, "b") .. " BiS|r", click = function() U.open(function() return P.bis(s) end) end, cells = {WHITE .. T.nickFull(s) .. "|r", GRAY .. "BiS list|r", GRAY .. #T.bisFor(s, "b") .. " BiS|r"}} end
  if #specs > 0 then table.insert(parts, #who > 0 and 2 or 1, {t = "list", title = "BiS lists", rows = specs}) end
  local items, worn = {}, {}; local b = T.bis()
  for id in pairs(b and b.items or {}) do local n = T.name(id); if n and T.match(low, n) then local by, x, mine = T.bisLine(id); local text = (#by.b > 0 and "BiS for " .. table.concat(by.b, ", ") or "") .. (#by.b > 0 and #by.s > 0 and ". " or "") .. (#by.s > 0 and "Strong for " .. table.concat(by.s, ", ") or "") .. (#by.b + #by.s == 0 and (#by.g > 0 and "Side grade for " .. table.concat(by.g, ", ") or #by.p > 0 and "Pre-raid for " .. table.concat(by.p, ", ") or T.nobody(id) and WARN .. "NOBODY'S LIST|r" or T.KEEP[id] or "On nobody's list") or "")
    local got = T.haveText(id); if got then text = GOOD .. "You have it, " .. got .. ".|r " .. text end
    items[#items + 1] = {n = n, icon = T.itemIcon(id), name = item(id, n), sub = text, r = mine and GOLD .. T.TIER[mine] .. " for you|r" or GRAY .. (x.place[2] ~= "" and x.place[2] or x.place[1]) .. "|r", rsub = mine and x.place[2] or x.place[2] ~= "" and x.place[1] or nil, link = "item:" .. id, click = function() U.open(function() return P.item(id) end) end, cells = {item(id, n), WHITE .. (x.place[2] ~= "" and x.place[2] or x.place[1]) .. "|r", (mine and GOLD or WHITE) .. text .. "|r"}} end end
  table.sort(items, function(a, c) return a.n < c.n end); while #items > 12 do table.remove(items) end; if #items > 0 then parts[#parts + 1] = {t = "list", title = "BiS list", right = "from " .. date("%b %d", b.made), cols = {{"Item", w = 230}, {"From", w = 160}, {"Good for", w = 368}}, rows = items} end
  local me, wear = C.me(), {}; for n, c in pairs(C.db().mates) do wear[n] = c end; if me then wear[me] = C.unpackCard(C.myCard()) end
  for n, c in pairs(wear) do for id in (c.ge or ""):gmatch("%d+:(%d+)") do local name = T.name(tonumber(id)); if name and T.match(low, name) then worn[#worn + 1] = {n = n, icon = T.itemIcon(tonumber(id)), name = item(id, name), r = C.classed(n, c.c), rsub = n == me and "you, worn now" or "worn now", link = "item:" .. id, cells = {item(id, name), C.classed(n, c.c), GRAY .. "worn now|r"}} end end end
  table.sort(worn, function(a, c) return a.n < c.n end); while #worn > 10 do table.remove(worn) end; if #worn > 0 then parts[#parts + 1] = {t = "list", title = "Who wears it", rows = worn} end
  local met = T.metList(t); if #met > 0 then parts[#parts + 1] = P.metRows(met, 6, "People you ran with") end
  local f = P.found(t, 15); if f then parts[#parts + 1] = f end
  if #parts > 0 and not top and not ah then
    local many, n2 = {}, 0; for key in pairs(C.db().recipes) do local n = key:match("^(.*)/"); if not many[n] then many[n] = true; n2 = n2 + 1 end end
    parts[#parts + 1] = {t = "note", h = 60, note = "Nobody is known to make \"" .. t .. "\". " .. (n2 == 0 and "Nobody has shared recipes yet" or n2 == 1 and "1 person has shared recipes so far" or n2 .. " people have shared recipes so far") .. ". It happens by itself when they open their profession window once with version 0.16 or newer." .. (b and "" or "\n" .. noBis())}
  end
  if #parts == 0 then parts.none = true; parts[1] = {t = "note", h = 80, note = "Nothing found for \"" .. t .. "\"." .. (next(C.db().recipes) and "" or "\nRecipes show up once people with the addon open their profession window.") .. (T.ahLearning() and "\nStill learning the names of auction items, " .. T.ahLearning() .. "% done. This page fills in by itself." or T.hasAuctionator() and "\nLooking for a price? Drag the item into the search box." or T.askingName(t) and "\nAsking the guild for prices..." or T.ahAlone() and "\nYou don't share auction prices, so only your own scans show up. Settings turns it on." or "\nNobody online has a price for that name.") .. (b and "" or "\n" .. noBis())} end
  if not top and not ah and #who == 0 and #met == 0 then local s = P.silent(4); if s then parts[#parts + 1] = s end end
  return parts
end
-- first exactly what was typed. Only when there is nothing, once more with typos allowed
-- typing "weekly", "rotation", "satchel" and so on: the four quests and what the box can hold
local WORDS = "weekly dungeon quest rewards rotation rotations in demand pix xizzix booty bay undermine satchel weekly box loot gold nugget huge quartz gem silver necklace gold ring titan relics plague records blackrock legal records ancient elven curiosities"
function weekInfo()
  local wk = T.wkNow(); local rows = {}; for i, x in ipairs(T.wkSets()) do local d = {}; for k, p in ipairs(x[2]) do d[k] = p[1] end; local on = wk and wk.name:lower() == x[1]:lower(); d = table.concat(d, ", "); rows[i] = {name = x[1], sub = d, r = on and GOLD .. "this week|r" or "", plain = true, cells = {(on and GOLD or WHITE) .. x[1] .. "|r", GRAY .. d .. "|r", on and GOLD .. "this week|r" or ""}} end
  local ours, all = {0, 0, 0, 0}, 0; for _, x in ipairs(T.boxBoard()) do for k = 1, 4 do ours[k] = ours[k] + x.count[k]; all = all + x.count[k] end end
  local PART = {"about 49%", "about 19%", "about 10%", "about 4%"}; local r2 = {}; for k = 4, 1, -1 do local x = T.TREASURE[k]; local sub = "Sell it to any vendor" .. (all > 0 and ". Our guild so far: " .. ours[k] or ""); r2[#r2 + 1] = {name = x[1], sub = sub, r = GOLD .. x[2] .. T.COIN .. "|r", rsub = PART[k] .. " of boxes", plain = true, cells = {WHITE .. x[1] .. "|r", GRAY .. sub .. "|r", GOLD .. x[2] .. T.COIN .. "|r" .. GRAY .. "  " .. PART[k] .. "|r"}} end
  local cols = {{"", w = 200}, {"", w = 408}, {"", w = 150, right = true}}
  return {{t = "list", title = T.wkIcon(14) .. " Weekly dungeon quest, the four versions", right = "no fixed order known", cols = cols, rows = rows}, {t = "list", title = "What is in the box", right = "one treasure at most, plus materials", cols = cols, rows = r2},
    {t = "note", h = 60, note = "Materials, about 3% each: Arcane Crystal, Azerothian Diamond, 2 to 4 Pitchblende, or 4 to 6 Truesilver Ore, Essence of Water, Essence of Fire, Demonsage or Blindweed, and more like that. About one box in five has no treasure. Counted by Wowhead's addon in over 3,200 boxes, December 2026."}}
end
T.weekInfo = weekInfo
function P.search(t)
  local low = t:lower(); if low == "pvp" or low == "bg" or low == "battleground" or low == "battlegrounds" or low == "honor" then return P.pv_room() end; if low == "enchant" or low == "enchants" or low == "best enchants" or low == "bis enchants" then local _, full = T.specOf(C.me()); if full and T.ENCH[full] then return T.enchPage(full, true) end end
  if T.attAsk(low) then local parts = T.attPage(); local ok, more = pcall(searchFor, t); if ok and not more.none then for _, x in ipairs(more) do parts[#parts + 1] = x end end; return parts end; if low == "points" or low == "pity" or low == "soft reserves" then return P.lock() end
  if #low >= 4 and WORDS:find(low, 1, true) then T.fuzzy = nil; local parts = weekInfo(); local ok, more = pcall(searchFor, t); if ok and not more.none then for _, x in ipairs(more) do parts[#parts + 1] = x end end; return parts end
  T.fuzzy = nil; local ok, said = pcall(T.answer, t, P, U, searchFor); if ok and said then return said end; if not ok then C.save("Window: question", "error", C.clean(said)) end
  local parts = searchFor(t); if not parts.none or #t < 4 then return parts end
  T.fuzzy = true; local ok, near = pcall(searchFor, t); T.fuzzy = nil; if not ok or near.none then return parts end
  table.insert(near, 1, {t = "note", h = 26, note = "Nothing is called \"" .. t .. "\". This is close:"}); return near
end

local function wasIn(r) if not r then return false end; if mineRaid(r) then return true end; for _, p in ipairs(C.people(r)) do if p.n == C.me() then return true end end; return false end
local function runRow(x, raid)
  local open = x.r and function() T.show(x.site and not x.live and x.r.from and x.site or x.r) end or nil
  return {name = x.raid .. (x.live and "  " .. GOLD .. "now|r" or x.practice and "  " .. GOLD .. "practice|r" or ""), sub = (raid and date2(x.start) or date("%Y%m%d", x.start) == date("%Y%m%d") and "Today" or date2(x.start)) .. (x.from and x.from ~= "uncapped.win" and ", from " .. x.from or ""), r = WHITE .. x.down .. (x.down == 1 and " boss" or " bosses") .. "|r", rsub = raid and x.drops .. " drops" or C.clock(x.len), click = open, plain = not open, mine = raid and wasIn(x.r) or nil,
    cells = raid and {(x.r and WHITE or GRAY) .. x.raid .. "|r" .. (x.live and GOLD .. "  now|r" or ""), GRAY .. date("%a %m/%d", x.start) .. "|r", WHITE .. (x.size or "") .. "|r", GOOD .. x.down .. "|r", (x.wipes > 0 and WARN or GRAY) .. x.wipes .. "|r", WHITE .. x.drops .. "|r", x.len > 43200 and GRAY .. "2 nights|r" or WHITE .. C.clock(x.len) .. "|r"}
      or {(x.r and WHITE or GRAY) .. x.raid .. "|r" .. (x.live and GOLD .. "  now|r" or ""), GRAY .. date("%m/%d", x.start) .. "|r", GOOD .. x.down .. "|r", (x.wipes > 0 and WARN or GRAY) .. x.wipes .. "|r", ((x.deaths or 0) > 0 and WARN or GRAY) .. (x.deaths or 0) .. "|r", WHITE .. x.drops .. "|r", WHITE .. C.clock(x.len) .. "|r"},
    s = raid and {x.raid, x.start, x.size or 0, x.down, x.wipes, x.drops, x.len} or {x.raid, x.start, x.down, x.wipes, x.deaths or 0, x.drops, x.len}}
end
local RCOLS = {{"Raid", w = 270}, {"Date", w = 104}, {"Size", w = 60, right = true}, {"Down", w = 66, right = true}, {"Wipes", w = 70, right = true}, {"Drops", w = 70, right = true}, {"Time", w = 118, right = true}}
local DCOLS = {{"Dungeon", w = 270}, {"Date", w = 104}, {"Down", w = 66, right = true}, {"Wipes", w = 70, right = true}, {"Deaths", w = 70, right = true}, {"Drops", w = 70, right = true}, {"Time", w = 108, right = true}}
local function runList(raid, few)
  local all, rows = T.runs(raid), {}; for i, x in ipairs(all) do if i <= few then rows[i] = runRow(x, raid) end end
  local more = #all > few and function() U.open(function() return {{t = "hero", title = raid and "All raids" or "All your dungeons", sub = #all .. " runs. The newest ones open with every detail."}, runList(raid, 5000)} end) end or nil
  if more then rows[#rows + 1] = {name = ACCENT .. "See all|r", r = GRAY .. #all .. (raid and " raids|r" or " dungeons|r"), click = more, cells = {ACCENT .. "see all " .. #all .. "|r"}} end
  return {t = "list", title = few < 5000 and (raid and "Past raids" or "Your dungeons") or nil, right = few < 5000 and tostring(#all) or nil, cols = raid and RCOLS or DCOLS, key = few >= 5000 and (raid and "raids" or "dungeons") or nil, rows = rows}
end
-- a page of the older tables (soft reserves, rolls, consumables), in either look
local function table3(kind, title, cols) return function() local l = C.build[kind](); local rows, sub = {}, nil
  for i, d in ipairs(l) do if d.head then sub = strip(d[1]) .. (d[2] and d[2] ~= "" and ", " .. strip(d[2]) or "") .. (d[3] and d[3] ~= "" and ", " .. strip(d[3]) or "") else d[1] = C.pretty(d[1] or ""); rows[#rows + 1] = {name = d[1], sub = strip(d[3] or "") .. ((d[3] or "") ~= "" and (d[2] or "") ~= "" and "   " or "") .. (d[2] or "") .. (d[4] and d[4] ~= "" and "   " .. d[4] or ""), link = d.link, click = d.click, cells = {d[1], d[2], d[3], d[4]}} end end
  return {{t = "hero", title = title, sub = sub}, {t = "list", cols = cols, rows = rows}} end end
local srPage = table3("sr", "Soft reserves", {{"Item", w = 270}, {"BiS goes first", w = 250}, {"Reserved by", w = 238}})
function P.specs()
  local l, off, known = {}, 0, 0; for i = 1, GetNumGroupMembers() do local n = IsInRaid() and C.short((GetRaidRosterInfo(i))) or i == GetNumGroupMembers() and C.me() or C.short(UnitName("party" .. i)); if n then local b = T.bis(); local full, s, p, how = b and b.who[n], T.plays(n); local bad = T.otherSpec(n); if s then known = known + 1 end; if bad then off = off + 1 end
    l[#l + 1] = {n = n, o = bad and 0 or s and not full and 1 or not s and 2 or 3, full = full, s = s, p = p, how = how, bad = bad} end end
  table.sort(l, function(a, b) if a.o ~= b.o then return a.o < b.o end; return a.n < b.n end)
  for i, x in ipairs(l) do local name = C.classed(x.n, C.classOf(x.n)); local plays = x.s and (x.bad and WARN or GOOD) .. x.s .. "|r" .. GRAY .. "  " .. x.p .. (x.how == "inspect" and ", looked at" or "") .. "|r" or GRAY .. "not known yet|r"; local ros = x.full or "not on the roster"; l[i] = {name = name, sub = "Roster: " .. ros, r = plays, wide = 330, click = function() U.open(function() return P.person(x.n) end) end, cells = {name, GRAY .. ros .. "|r", plays}} end
  return {{t = "hero", title = "Who plays what", sub = known .. " of " .. #l .. " known" .. (off > 0 and ", " .. off .. " not like the roster" or "")}, {t = "note", h = 62, note = "From talent points: people with the addon share theirs, the others are looked at like with Inspect, when they stand close and nobody fights. It never changes the roster or who gets loot. If it doesn't match, ask, and an officer fixes the roster on uncapped.win."}, {t = "list", title = "Everybody here", cols = {{"Raider", w = 180}, {"Roster", w = 230}, {"Plays now", w = 348}}, rows = l}}
end
-- the roll window in real raids, in testing. Try.lua
function P.try()
  local rows = {}; local l = C.db().tries or {}; for i = #l, math.max(1, #l - 14), -1 do local x = l[i]; local who = x.who and C.classed(x.who, C.classOf(x.who)) or GRAY .. "nobody|r"; local tip = {x.n}; for _, y in ipairs(x.log or {}) do tip[#tip + 1] = {GOLD .. y.p .. "|r"}; for _, r in ipairs(y.r) do tip[#tip + 1] = {WHITE .. r .. "|r"} end end; if #x.none > 0 then tip[#tip + 1] = {WARN .. "No window: " .. table.concat(x.none, ", ") .. "|r"} end
    rows[#rows + 1] = {name = x.n, icon = T.itemIcon(x.i), sub = x.text .. ", window for " .. x.got .. " of " .. x.here, r = who, plain = true, tip = tip, cells = {WHITE .. x.n .. "|r", who, GRAY .. x.text .. "|r", x.got .. " of " .. x.here}} end
  if #rows == 0 then rows[1] = {name = "Nothing yet", plain = true, cells = {GRAY .. "nothing yet|r", "", "", ""}} end; local who = T.unknown()
  local go = T.tryAll; local names = #who == 0 and "everybody here has a spec on the roster" or table.concat(who, ", ")
  return {{t = "hero", title = "Roll window, in testing", sub = T.trying() and "On until you leave the group. Open a body, whoever is in line gets asked." or "Off. The loot master turns it on for tonight.", btn = {T.trying() and "Turn off" or "Turn on", function() T.trySet(not T.trying()); U.draw() end, 100}},
    {t = "note", h = 44, note = "The highest place in our loot order gets Roll and Pass. All pass = the next place. It stops at the name: you give the item by hand. Without the window, people can type /roll when it's their turn."},
    {t = "list", title = "Before the first pull", cols = {{"What", w = 230}, {"", w = 428}, {"", w = 100, right = true}}, rows = {{name = ACCENT .. "Try it now|r", sub = "everybody gets the window with a pretend Votive Ring, nobody gets anything", r = ACCENT .. "send|r", click = go, cells = {ACCENT .. "try it now|r", GRAY .. "everybody gets the window with a pretend Votive Ring, nobody gets anything|r", ACCENT .. "send|r"}},
      {name = "No spec on the roster", sub = names, r = (#who == 0 and GOOD or WARN) .. #who .. "|r", plain = true, tip = #who > 0 and {"Never in line until they are on uncapped.win", {GRAY .. names .. "|r"}} or nil, cells = {WHITE .. "No spec on the roster|r", GRAY .. names .. "|r", (#who == 0 and GOOD or WARN) .. #who .. "|r"}}}},
    {t = "list", title = "What happened", right = "point at one to see every roll", cols = {{"Item", w = 230}, {"Who", w = 150}, {"Why", w = 278}, {"Window", w = 100, right = true}}, rows = rows}}
end
function P.buffs()
  local l, bless = T.buffCheck(); local rows, fine, far = {}, 0, 0
  for i, p in ipairs(l) do if p.far then far = far + 1 elseif #p.no == 0 then fine = fine + 1 end; local miss = {}; for k, w in ipairs(p.no) do miss[k] = w == "Blessing" and (bless > 1 and "Blessing (" .. p.bless .. " of " .. bless .. ")" or "Blessing") or w end
    local v = p.far and GRAY .. "too far away or dead|r" or #miss == 0 and GOOD .. "all there|r" or WARN .. table.concat(miss, ", ") .. "|r"; local name = C.classed(p.n, p.c); rows[i] = {name = name, r = v, wide = 480, click = function() U.open(function() return P.person(p.n) end) end, cells = {name, v}} end
  if #rows == 0 then rows[1] = {name = "Nobody here yet", plain = true, cells = {GRAY .. "nobody here yet|r", ""}} end
  return {{t = "hero", title = "Raid buffs", sub = fine .. " of " .. #l - far .. " have everything" .. (far > 0 and ", " .. far .. " too far away or dead" or "") .. ". It looks between fights.", btn = {"Tell the raid", T.tellBuffs, 110}},
    {t = "note", h = 44, note = "The button writes the missing buffs in " .. (IsInRaid() and "raid" or "party") .. " chat, so everybody sees them. It only asks for what the classes here can give. One blessing per paladin, two are enough."}, {t = "list", title = "Who misses what", cols = {{"Raider", w = 200}, {"Missing", w = 558}}, rows = rows}}
end
local rollPage = table3("roll", "Rolls", {{"Item", w = 270}, {"Reserved by", w = 200}, {"Rolls", w = 288}})
-- bosses and their loot: what is BiS for you, what you have, who reserved it
local GEM = "|TInterface\\TargetingFrame\\UI-RaidTargetingIcon_3:13:13:0:0|t "      -- Strong. The star is BiS
local MOON, SILVER = "|TInterface\\TargetingFrame\\UI-RaidTargetingIcon_5:13:13:0:0|t ", "|cffb9c6dc"      -- Side grade
local STAR, BOLT = "|TInterface\\TargetingFrame\\UI-RaidTargetingIcon_1:13:13:0:0|t ", " |T" .. PATH .. "icon.tga:12:12:0:0|t"
local function reserved(raid, id) local l = T.current(); return l and T.sameRaid(l.raid, raid) and l.sr[id] or {} end
function P.boss(raid, o)
  local rows, me, cards = {}, C.me(), {}
  for _, id in ipairs(o.ids) do local t, have = T.forMe(id); local x, sr, by, mineSR = T.entry(id) or {s = {}}, reserved(raid, id), {b = {}, s = {}, g = {}, p = {}}, false; for s, k in pairs(x.s) do table.insert(by[k], T.nick(s)) end; for _, n in ipairs(sr) do mineSR = mineSR or n == me end
    local n = T.name(id); if not n then pcall(C_Item.RequestLoadItemDataByID, id) end; local slot = T.slot(id); local first = {}; for i, w in ipairs(sr) do first[i] = i <= 3 and w:match("^%S+") or nil end
    local mark = t == "b" and STAR .. GOLD .. "BiS for you|r" or t == "s" and GEM .. ACCENT .. "Strong for you|r" or t == "g" and MOON .. SILVER .. "Side grade for you|r" or ""; local ot = T.forOff(id); if ot and mark == "" then mark = GRAY .. T.TIER[ot] .. ", off-spec|r" end; local note = have and GOOD .. "you have it|r" or mineSR and GOOD .. "you reserved it|r" or ""
    if t and note == "" then local w = T.rivals(id, cards); if t ~= "b" and w.up > 0 then note = GRAY .. w.up .. " ahead of you|r" elseif t == "b" and #w.b > 0 then note = GRAY .. "and for " .. #w.b .. (#w.b == 1 and " other|r" or " others|r") end end
    local list, room = {}, 4; for _, k in ipairs({"b", "s", "g"}) do local l = by[k]; table.sort(l); if #l > 0 and room > 0 then local m = math.min(#l, room, 3); list[#list + 1] = (k == "g" and "Side" or T.TIER[k]) .. ": " .. table.concat(l, ", ", 1, m) .. (#l > m and " +" .. #l - m or ""); room = room - m end end
    local more = #sr > 0 and "SR: " .. table.concat(first, ", ") .. (#sr > 3 and " +" .. #sr - 3 or "") or T.KEEP[id] or table.concat(list, "  ·  ")
    rows[#rows + 1] = {o = (t == "b" and 0 or t == "s" and 1 or t == "g" and 2 or #by.b > 0 and 3 or 4) + (have and 0.5 or 0), n = n or "zz", name = (n and item(id, n) or GRAY .. "loading item " .. id .. "|r"), icon = T.itemIcon(id), sub = (slot ~= "" and slot .. (more ~= "" and "  ·  " or "") or "") .. more, r = mark ~= "" and mark or note, rsub = mark ~= "" and note or "", link = "item:" .. id, wide = 130, who = (mark ~= "" or note ~= "") and id or nil,
      cells = {"|T" .. T.itemIcon(id) .. ":14:14:0:0:64:64:5:59:5:59|t " .. (n and item(id, n) or GRAY .. "item " .. id .. "|r"), GRAY .. slot .. "|r", GRAY .. more .. "|r", mark ~= "" and mark or note}} end
  table.sort(rows, function(p, q) if p.o ~= q.o then return p.o < q.o end; return p.n < q.n end)
  local n, own, strong = T.countBis(o.ids); return {{t = "hero", title = o.n, sub = raid .. ", " .. #o.ids .. " drops" .. (n > 0 and ", " .. n .. " BiS for you" .. (own > 0 and " (you have " .. own .. ")" or "") or "") .. (strong > 0 and ", " .. strong .. " Strong" or "")}, {t = "list", cols = {{"Drop", w = 250}, {"Slot", w = 80}, {"For", w = 298}, {"", w = 130, right = true}}, rows = rows}}
end
function P.bosses(raid)
  local rows, all, own = {}, 0, 0; local run, dungeon = C.rec(); run = run and not dungeon and T.sameRaid(run.raid, raid) and run or nil
  for _, o in ipairs(T.journal(raid)) do local n, have, strong = T.countBis(o.ids); all, own = all + n, own + have; local down = false; for _, k in ipairs(run and run.bosses or {}) do if k.ok and T.sameBoss(o.n, k.name) then down = true end end
    local sr = 0; for _, id in ipairs(o.ids) do for _, w in ipairs(reserved(raid, id)) do if w == C.me() then sr = sr + 1 end end end
    local left = n - have; local bis = left > 0 and STAR .. GOLD .. left .. " BiS|r" or n > 0 and GOOD .. "you have it|r" or ""; local good = strong > 0 and GEM .. ACCENT .. strong .. " Strong|r" or ""; local sub = (down and GOOD .. "down|r, " or "") .. #o.ids .. (#o.ids == 1 and " drop" or " drops") .. (sr > 0 and ", " .. sr .. " reserved by you" or "")
    rows[#rows + 1] = {name = o.n, sub = sub, r = bis ~= "" and bis or good, rsub = bis ~= "" and good or "", cells = {WHITE .. o.n .. "|r", GRAY .. sub .. "|r", bis, good}, click = function() U.open(function() return P.boss(raid, o) end) end} end
  return {{t = "hero", title = raid, sub = all > 0 and "You still need " .. all - own .. " of your " .. all .. " BiS items from here" or "Your main spec is not on the BiS list yet"}, {t = "list", cols = {{"Boss", w = 270}, {"", w = 228}, {"BiS for you", w = 140, right = true}, {"Strong", w = 120, right = true}}, rows = rows}}
end
local function bossList(only)
  local rows = {}; for _, raid in ipairs(T.RAIDS) do if not only or T.sameRaid(only, raid) then local j = T.journal(raid); if #j > 0 then local n, own, strong = 0, 0, 0; for _, o in ipairs(j) do local a, b, c = T.countBis(o.ids); n, own, strong = n + a, own + b, strong + c end; local good = strong > 0 and GEM .. ACCENT .. strong .. " Strong|r" or ""
    local left = n - own; local r = left > 0 and STAR .. GOLD .. left .. " BiS left|r" or n > 0 and GOOD .. "all done|r" or ""; rows[#rows + 1] = {name = raid, sub = "Bosses and loot", r = r ~= "" and r or good, rsub = r ~= "" and good or "", cells = {WHITE .. raid .. "|r", good ~= "" and good or GRAY .. "bosses and loot|r", r}, click = function() U.open(function() return P.bosses(raid) end) end} end end end
  return #rows > 0 and {t = "list", title = "Bosses and your BiS", cols = {{"Bosses and your BiS", w = 330}, {"", w = 228}, {"", w = 200, right = true}}, rows = rows} or nil
end
-- the other raids tonight, a few seconds after every pull
local function ago(t) local m = math.floor((C.now() - t) / 60); return m < 1 and "just now" or m < 60 and m .. " min ago" or math.floor(m / 60) .. "h " .. m % 60 .. "m ago" end
local function awayText(x) local known = math.max(x.down or 0, #x.kills); local card, at = T.cardDown(x); local down = math.max(known, card or 0); local all = x.raid and T.bossCount(x.raid) or 0; local l = x.last
  return (x.lead:match("^%S+") or x.lead) .. "'s " .. (x.raid or "raid"), down .. (all >= down and all > 0 and " of " .. all or "") .. " down", down > known and "Count from " .. date("%H:%M", at) or l and (l.ok and l.n .. " is down" or "Wiped on " .. l.n) .. ((l.pull or 0) > 1 and ", pull " .. l.pull or "") .. ", " .. ago(l.t) or "" end
-- the same raid as somebody in it shared it: there it says who has what. Matched by raid, time and the leader being in it
function T.awayRun(x)
  local best; for _, s in pairs(C.db().shared or {}) do if T.sameRaid(s.raid or "", x.raid or "-") and math.abs((s.start or 0) - x.start) < 4 * 3600 and (not best or s.n > best.n) then local ok, r = pcall(C.unpackRaid, s); if ok and r then local here = false; for _, p in ipairs(C.people(r)) do here = here or p.n == x.lead or p.n == x.from end; if here then best = {n = s.n, r = r} end end end end; return best and best.r
end
function P.away(x)
  local run = T.awayRun(x); local has = {}; for _, y in ipairs(run and T.lootRows({loot = run, r = run, raid = run.raid, start = run.start}) or {}) do local l = has[y.id] or {}; has[y.id] = l; l[#l + 1] = y end      -- newest boss first below, so taken from the end
  local function whoHas(id, boss) local l = has[id]; if not l then return GRAY .. "not shared yet|r" end; for i = #l, 1, -1 do if l[i].boss == boss then local y = table.remove(l, i); return y.de and ACCENT .. "disenchanted|r" or y.now and C.classed(y.now, C.classOf(y.now)) or GRAY .. "not seen yet|r" end end; return GRAY .. "not shared yet|r" end
  local title, down, last = awayText(x); local parts, others = {}, T.awayRaids()
  if #others > 1 then local p = {}; for i, y in ipairs(others) do p[i] = {t = (y.lead:match("^%S+") or y.lead) .. "'s", on = y == x or y.lead == x.lead and y.start == x.start, fn = function() stack[#stack] = {fn = function() return P.away(y) end}; off = 0; U.draw() end} end; parts[1] = {t = "pills", pills = p} end
  local quiet = C.now() - math.max(x.at or 0, x.last and x.last.t or 0) > 2400
  parts[#parts + 1] = {t = "hero", title = title, sub = (quiet and GRAY .. "Quiet for a while|r  " or GOOD .. "Live|r  ") .. down .. (last ~= "" and ". " .. last or ""), btn = run and {"Score so far", function() U.open(function() return P.score(run, true) end) end, 110} or nil}
  local epics, kills, drops, fresh, names = 0, {}, {}, {}, {}; local k0 = x.kills[#x.kills]
  for i = #x.kills, 1, -1 do local k = x.kills[i]; names[#names + 1] = k.n; local sub = C.clock(k.len or 0) .. ((k.pull or 0) > 1 and ", pull " .. k.pull or ", first pull"); kills[#kills + 1] = {name = k.n, sub = sub, r = GRAY .. date("%H:%M", k.t) .. "|r", plain = true, cells = {WHITE .. k.n .. "|r", GRAY .. sub .. "|r", GRAY .. date("%H:%M", k.t) .. "|r"}}
    for id in (k.ids or ""):gmatch("%d+") do epics = epics + 1; id = tonumber(id); local n = T.name(id); if not n then pcall(C_Item.RequestLoadItemDataByID, id) end; n = n and item(id, n) or GRAY .. "loading item " .. id .. "|r"; local w = whoHas(id, k.n); local new = k == k0 and C.now() - k.t < 1200
      local row = {name = n, icon = T.itemIcon(id), sub = k.n, r = w, wide = 160, link = "item:" .. id, click = function() U.open(function() return P.item(id) end) end, cells = {n, GRAY .. k.n .. "|r", w}}; if new then fresh[#fresh + 1] = row else drops[#drops + 1] = row end end end
  for _, b in ipairs(run and run.bosses or {}) do if b.ok then names[#names + 1] = b.name end end
  local wipes = x.wipes or 0; if run then local n = 0; for _, b in ipairs(run.bosses) do if not b.ok then n = n + 1 end end; wipes = math.max(wipes, n) end
  parts[#parts + 1] = {t = "nums", nums = {{GOOD .. (down:gsub(" down$", "")) .. "|r", "Bosses down"}, {WHITE .. wipes .. "|r", wipes == 1 and "Wipe" or "Wipes"}, {WHITE .. T.wait(C.now() - x.start) .. "|r", "Since the start"}, {GOLD .. epics .. "|r", "Epics"}}}
  if #fresh > 0 then parts[#parts + 1] = {t = "list", title = "Just dropped", right = k0.n .. ", " .. ago(k0.t), cols = {{"Drop", w = 330}, {"Boss", w = 250}, {"Who", w = 178, right = true}}, rows = fresh} end
  local left = x.raid and P.bossesLeft(x.raid, names, false); local right; if #drops > 0 then local all = #drops; local rows = P.half(drops, 1, 8); if all > 8 then local t = ACCENT .. "See all " .. all .. "|r"; rows[#rows + 1] = {name = t, click = function() U.open(function() return {{t = "hero", title = title, sub = "Who got what"}, {t = "list", cols = {{"Drop", w = 330}, {"Boss", w = 250}, {"Who", w = 178, right = true}}, rows = drops}} end) end, cells = {t, ""}} end; right = {t = "list", title = "Who got what", right = P.n(all, "item", "items"), cols = P.HALF, rows = rows} end
  local dead = #kills > 0 and {t = "list", title = "Down", cols = {{"Boss", w = 330}, {"", w = 228}, {"", w = 200, right = true}}, rows = kills} or nil; if left and not right and dead then for _, y in ipairs(kills) do y.cells = {y.cells[1], y.cells[3]} end; dead.cols = P.HALF; right, dead = dead, nil end
  if left and right then parts[#parts + 1] = {t = "cols", {left}, {right}} elseif left or right then parts[#parts + 1] = left or right end; if dead then parts[#parts + 1] = dead end
  local in2 = run and T.whoWasIn(run); if in2 then parts[#parts + 1] = in2[1]; parts[#parts + 1] = in2[2] end
  local card = T.cardDown(x); local miss = (card or 0) - #x.kills; if miss > 0 then parts[#parts + 1] = {t = "note", h = 30, note = miss .. (miss == 1 and " more boss is down, but its kill message" or " more bosses are down, but their kill messages") .. " didn't get here."} end
  parts[#parts + 1] = {t = "note", h = 44, note = "Comes from " .. (x.from or x.lead) .. "'s addon and fills in by itself, a few seconds after every boss. Who has an item comes a bit later, and with master loot the loot master often holds things first."}; return parts
end
local function awayList() local rows = {}; for _, x in ipairs(T.awayRaids()) do local title, down, last = awayText(x); local wipes = (x.wipes or 0) > 0 and x.wipes .. (x.wipes == 1 and " wipe" or " wipes") or ""; rows[#rows + 1] = {name = title, sub = last, r = GOOD .. down .. "|r", rsub = wipes, cells = {WHITE .. title .. "|r", GRAY .. last .. "|r", GOOD .. down .. "|r"}, click = function() U.open(function() return P.away(x) end) end} end
  return #rows > 0 and {t = "list", title = "Raiding right now", cols = {{"Raiding right now", w = 270}, {"", w = 348}, {"", w = 140, right = true}}, rows = rows} or nil end
-- one raid that is coming up: who signed up, by role, and who is online right now
-- what is left for you in a raid, best first by boss
local function wants(raid) local o = {}; for _, name in ipairs(T.RAIDS) do if T.sameRaid(name, raid) or (raid or ""):find(name:match("^%w+"), 1, true) then for _, b in ipairs(T.journal(name)) do for _, id in ipairs(b.ids) do local t, have = T.forMe(id); if t == "b" and not have then o[#o + 1] = {id = id, boss = b.n, raid = name, o = b} end end end end end; return o end
local function readyRows()
  local c, rows = C.unpackCard(C.myCard()), {}; local function a(name, v, sub) rows[#rows + 1] = {name = name, sub = sub, r = v, plain = true, cells = {WHITE .. name .. "|r", GRAY .. (sub or "") .. "|r", v}} end
  local miss, du = T.bareN(c), tonumber(c.du); a("Enchants", not miss and GRAY .. "?|r" or miss > 0 and WARN .. miss .. " missing|r" or GOOD .. "all done|r", miss and miss > 0 and table.concat(T.bare(c), ", ") or nil); do local _, full = T.specOf(C.me()); if full and T.ENCH[full] then local r = rows[#rows]; r.plain, r.click = nil, function() U.open(function() return T.enchPage(full, true) end) end end end; a("Durability", not du and GRAY .. "?|r" or (du < 40 and WARN or du < 90 and WHITE or GOOD) .. du .. "%|r"); if c.il then a("Item level", WHITE .. c.il .. "|r") end
  a("This addon", C.newer() and WARN .. C.newer() .. " is out|r" or GOOD .. "newest|r"); if T.needLink() then a("Discord", WARN .. "not connected|r") end; local due = T.logsDue(); if #due > 0 then a("Logs", WARN .. #due .. " to bring in|r"); rows[#rows].plain = nil; rows[#rows].click = function() T.openLogs() end end; return rows
end
-- pointing at a name on the sign-up list: the spec on the roster, the off-spec isn't known here, and what they really play when it's not that
function T.signTip(p, x)
  local spec, full = T.specOf(p.n); local o = {C.classed(p.n, x and x.c or p.c)}; o[2] = full and WHITE .. T.nick(full) .. "|r" or GRAY .. "Spec not known, not on the roster of uncapped.win|r"
  local other = T.otherSpec and T.otherSpec(p.n); if other then o[#o + 1] = GOLD .. "Plays " .. tostring(other) .. " right now|r" end; if p.s == "l" or p.s == "t" then o[#o + 1] = GRAY .. (p.s == "l" and "Comes late" or "Not sure yet") .. "|r" end
  local c = p.n == C.me() and C.unpackCard(C.myCard()) or C.db().mates[p.n] or {}; if c.il then o[#o + 1] = GRAY .. "Item level |r" .. WHITE .. c.il .. "|r" end; o[#o + 1] = GRAY .. (x and "Click for gear and more.|r" or "Click for the profile.|r"); return o
end
local function raidParts(r)
  local g, me, left = T.roster(), T.mySpot(r), T.inTime(r.pull); local want = wants(r.raid ~= "" and r.raid or r.title)
  local groups, on, all = {}, 0, 0; for _, k in ipairs({"T", "H", "M", "R", "X", "B"}) do local rows = {}; for _, p in ipairs(r.who) do if (k == "B") == (p.s == "b") and (k == "B" or p.r == k) then
      local x = g[p.n]; local here = p.n == C.me() or x and x.on; all = all + 1; if here then on = on + 1 end; rows[#rows + 1] = {name = C.classed(p.n, x and x.c or p.c) .. (p.s == "l" and GRAY .. " late|r" or p.s == "t" and GRAY .. " maybe|r" or ""), on = here, me = p.n == C.me(), tip = T.signTip(p, x), click = function() U.open(function() return P.person(p.n) end) end} end end
    if #rows > 0 then groups[#groups + 1] = {title = ({T = "Tanks", H = "Healers", M = "Melee", R = "Ranged", X = "DPS, class not known", B = "Bench"})[k] .. "  " .. #rows, rows = rows} end end
  local parts = {{t = "hero", title = r.title, sub = T.raidDay(r.pull) .. (r.raid ~= "" and r.raid ~= r.title and ", " .. r.raid or "") .. (r.lead ~= "" and ", led by " .. r.lead or ""), btn = {me and "Change it on Discord" or "Sign up on Discord", function() T.link("discord.gg/Yc4UFgWdTS") end, 158}},
    {t = "note", h = 28, note = "Sign-ups are on our Discord, not in the addon. This page only shows who signed up there."},
    {t = "nums", nums = {{me and GOOD .. T.ROLE[me.r] .. (me.s == "l" and ", late" or me.s == "t" and ", maybe" or me.s == "b" and ", bench" or "") .. "|r" or GRAY .. "not signed up|r", "You"}, {r.n .. (r.size > 0 and " of " .. r.size or ""), "Signed up"}, {tostring(on), "Online now"}, {left ~= "" and left:gsub("^in ", "") or date("%a, %b %d", r.pull), left == "running" and "Raid" or "Starts"}}}}
  do local who = {}; for _, p in ipairs(r.who) do if p.s ~= "b" then who[#who + 1] = {n = p.n, c = g[p.n] and g[p.n].c or p.c} end end; parts[#parts + 1] = T.attPart(r.raid ~= "" and r.raid or r.title, who) end
  if #groups > 0 then parts[#parts + 1] = {t = "grid", groups = groups} else parts[#parts + 1] = {t = "note", h = 30, note = "Nobody signed up yet."} end
  local rows = {}; for i, x in ipairs(want) do if i <= 7 then local n = T.name(x.id); if not n then pcall(C_Item.RequestLoadItemDataByID, x.id) end; local nm = n and item(x.id, n) or GRAY .. "loading|r"; rows[i] = {icon = T.itemIcon(x.id), name = nm, r = GRAY .. x.boss .. "|r", link = "item:" .. x.id, plain = true, click = function() U.open(function() return P.boss(x.raid, x.o) end) end, cells = {nm, "", GRAY .. x.boss .. "|r"}} end end
  if #want > 7 then rows[8] = {name = ACCENT .. "All " .. #want .. "|r", click = function() U.go("bosses") end, cells = {ACCENT .. "all " .. #want .. "|r"}} end; if #rows == 0 then local _, full = T.specOf(C.me()); rows[1] = {name = GRAY .. (T.bis() and full and "Nothing left in there for you" or "No BiS list for you yet") .. "|r", cells = {GRAY .. "nothing left in there for you|r"}} end
  parts[#parts + 1] = {t = "cols", {{t = "list", title = "Your BiS in there", right = #want > 0 and #want .. " left" or nil, rows = rows}}, {{t = "list", title = "Are you ready?", rows = readyRows()}}}
  if not me then parts[#parts + 1] = {t = "note", h = 30, note = "Signed up on Discord but not on here? Log in on uncapped.win once and pick your character. New sign-ups show after an officer updates the list."} end; return parts
end
P.raid = raidParts
function T.openRaid(r) if not win or not win:IsShown() then T.toggle() end; if win and win:IsShown() then if tab ~= "runs" or #stack > 0 or q then U.go("runs") end; U.open(function() return P.raid(r) end) end end
local function nextParts(parts, skip)
  local list, made = T.nextRaids(); local r = list[1]
  if r and not skip then for _, x in ipairs(raidParts(r)) do parts[#parts + 1] = x end elseif not skip then parts[#parts + 1] = {t = "hero", title = "No raid planned", sub = "The next raid shows up here when an officer adds it."} end
  local rows = {}; for i, x in ipairs(list) do if (i > 1 or skip and x.pull > C.now()) and (not skip or x.pull > C.now()) and #rows < 5 then local me = T.mySpot(x); local many = x.n .. (x.size > 0 and " of " .. x.size or "") .. " in"
    rows[#rows + 1] = {name = x.title, sub = T.raidDay(x.pull) .. (x.raid ~= "" and ", " .. x.raid or ""), r = many, rsub = me and "you: " .. T.ROLE[me.r] or "", cells = {WHITE .. x.title .. "|r", GRAY .. T.raidDay(x.pull) .. "|r", WHITE .. many .. "|r"}, click = function() U.open(function() return P.raid(x) end) end} end end
  if #rows > 0 then parts[#parts + 1] = {t = "list", title = "Coming up", cols = {{"Coming up", w = 330}, {"When", w = 228}, {"", w = 200, right = true}}, rows = rows} end
  if C.isOfficer(C.me()) and (not made or C.now() - made > 86400) then parts[#parts + 1] = {t = "note", h = 46, note = made and "The raid times are from " .. date("%a, %I:%M %p", made):gsub(" 0", " ") .. ". Copy new ones on uncapped.win, Loot Log." or "No raid times yet. Copy everything for the addon on uncapped.win, Loot Log, and paste it in the search box."} end
  return #list
end
-- the drops of the raid that runs right now, newest first, and who has each one (a trade moves it). Only for somebody who opens this page, never a chat line
-- the button of a drop. Something for the list of whoever holds it: Confirm. Nobody's: For DE. Only drops where it isn't clear, so held by me or by a disenchanter
function T.dropBtn(x)
  if x.kept or x.fd then return T.canKeep(x) and {"Undo", function() T.markDE(x.id, x.now, false); U.draw() end} or nil end; if not T.canMark(x) then return nil end
  if T.tierFor(x.now, x.id) then return {"Confirm", function() T.markDE(x.id, x.now, 2); U.draw() end} end; return {"For DE", function() T.markDE(x.id, x.now, true); U.draw() end}
end
-- one drop, for officers and the raid leader: who keeps it, or for disenchant
function T.dropPage(id, who)
  local run, live = T.lastRaid(); local x; for _, y in ipairs(run and T.lootRows({loot = run, r = run, raid = run.raid, start = run.start, live = live}) or {}) do if y.id == id and y.now == who then x = y; break end end
  if not x or x.de then return {{t = "note", h = 34, note = "This one isn't there any more: traded on or disenchanted."}} end; local n = C.classed(who, C.classOf(who))
  local function row(name, sub, on, v) return {name = name, sub = sub, r = on and GOOD .. "yes|r" or nil, btn = {on and "Undo" or "Yes", function() T.markDE(id, who, not on and v or false); U.draw() end}, cells = {WHITE .. name .. "|r", GRAY .. sub .. "|r", on and GOOD .. "yes, undo|r" or ACCENT .. "yes|r"}} end
  return {{t = "hero", title = x.name, link = x.link, icon = T.itemIcon(id), sub = x.boss .. ", now with " .. who .. ", " .. (T.fitText(who, id) or "")}, {t = "list", title = "What happens with it", rows = {
    row(who .. " keeps it", "A win for " .. who .. (x.kept and ", confirmed by " .. x.kept or ""), x.kept ~= nil, 2), row("For disenchant", who .. " only holds it, no win" .. (x.fd and ", marked by " .. x.fd or ""), x.fd ~= nil, 1)}},
    {t = "note", h = 44, note = "Everybody in the raid sees it. Trades are seen by themselves: when it goes to somebody else, the name changes and you can confirm again."}}
end
function T.gotRows(run)
  local all, o = T.lootRows({loot = run, r = run, raid = run.raid, start = run.start, live = run == C.rec()}), {}
  for i, x in ipairs(all) do if not x.mat then x.at = i; o[#o + 1] = x end end; table.sort(o, function(a, b) if a.t ~= b.t then return a.t > b.t end; return a.at < b.at end)
  for i, x in ipairs(o) do local name, who = C.icon(x.link) .. C.pretty(x.link), x.de and ACCENT .. "disenchanted|r" or x.fd and ACCENT .. "for disenchant|r" or x.now and C.classed(x.now, C.classOf(x.now)) or GRAY .. "not seen yet|r"
    o[i] = {name = name, sub = x.boss, link = x.link, r = who, rsub = x.fd and x.now and "with " .. x.now or not x.de and x.now and (x.kept and GOOD .. "confirmed|r" .. GRAY .. ", " or "") .. (x.sr and GOOD .. "reserved|r" .. GRAY .. ", " or "") .. (T.fitText(x.now, x.id) or "") or nil, wide = 210, btn = T.dropBtn(x), click = T.canKeep(x) and function() U.open(function() return T.dropPage(x.id, x.now) end) end or nil, cells = {name, GRAY .. x.boss .. "|r", who .. (x.kept and GOOD .. " ✓|r" or "") .. (T.dropBtn(x) and ACCENT .. " " .. T.dropBtn(x)[1]:lower() .. "|r" or "")}} end
  return o
end
function T.smallRows(run)
  local rows = {}; for q = 3, 2, -1 do for i = #(run.small or {}), 1, -1 do local x = run.small[i]; if x.q == q then local name, who = C.icon(x.i) .. C.pretty(x.i), x.w and C.classed(x.w, C.classOf(x.w)) or GRAY .. "not seen|r"; rows[#rows + 1] = {name = name, link = x.i, r = who, wide = 180, cells = {name, "", who}} end end end
  return #rows > 0 and {t = "list", title = "Greens and blues", right = "blues first", cols = {{"Item", w = 330}, {"", w = 250}, {"Who", w = 178, right = true}}, rows = rows} or nil
end
function T.tonightPage()
  local run, live = T.lastRaid(); local rows = run and T.gotRows(run) or {}; local left = run and T.leftWithMe() or {}
  if #left > 1 then local n = {}; for i, x in ipairs(left) do n[i] = x.name end; table.insert(rows, 1, {name = ACCENT .. #left .. " you hold that nobody there needs|r", sub = "Going by our list, main specs. Undo works on each one", wide = 170, tip = {WHITE .. "All of these get marked|r", unpack(n)}, btn = {"All for DE", function() for _, x in ipairs(left) do T.markDE(x.id, x.now, true) end; U.draw() end}, cells = {ACCENT .. #left .. " you hold, nobody needs them|r", "", ACCENT .. "all for DE|r"}}) end
  if #rows == 0 then return {{t = "note", h = 34, note = "Nothing has dropped yet."}} end
  return {{t = "hero", title = "Who got what", sub = run.raid .. (live and ", so far. Seen" or ", " .. date("%a, %b %d", run.start) .. ". Seen by your addon, trades included." .. (T.deSee() and " Click a drop to confirm who keeps it, or that it goes to disenchant." or ""))}, {t = "list", title = "Newest first", cols = {{"Item", w = 330}, {"Boss", w = 250}, {"Who", w = 178, right = true}}, rows = rows}, T.smallRows(run)}
end
-- the two ways to the website, officers only, on top of Next raid and Past raids
function P.fromSite()
  local function step(i, a, b, btn) return {name = i .. ". " .. a, sub = b, plain = true, btn = btn, cells = {WHITE .. i .. ". " .. a .. "|r", GRAY .. b .. "|r", btn and ACCENT .. "copy link|r" or ""}} end; local cols = {{"", w = 230}, {"", w = 418}, {"", w = 110, right = true}}
  return {{t = "hero", title = "Website to addon", sub = "Parses, soft reserves, BiS list and raid times, all with one paste. The guild gets it from you"}, {t = "list", title = "Three steps", cols = cols, rows = {step(1, "Open uncapped.win", "log in with Discord", {"Copy link", function() T.link("uncapped.win") end}), step(2, "Press \"Website to Addon\"", "the yellow button at the top of every page"), step(3, "Paste it here", "click the search box at the top of this window and press Ctrl+V")}},
    {t = "note", h = 44, note = "New parses are on the website about half an hour after somebody uploads the log to our guild on Warcraft Logs."}}
end
function T.siteRows()
  if not C.isOfficer(C.me()) then return {} end; local up, bn, o = #T.notOnSite(), T.bankNew(), {}; local w = {}; if up > 0 then w[1] = up .. (up == 1 and " raid" or " raids") end; if bn > 0 then w[#w + 1] = "new lines in the guild bank" end; if T.crewNew() then w[#w + 1] = "raiders" end; local n = T.parseNights()[1]; local b = T.bis()
  local a, c = #w > 0 and "New for it: " .. table.concat(w, ", ") or "Everything is there", "Parses, soft reserves, BiS list. " .. (n and "Newest parses: " .. n.raid .. ", " .. date("%b %d", n.start) or "No parses yet") .. (b and ". List from " .. date("%b %d", b.made) or "")
  o[1] = {name = "Addon to website", sub = a, r = #w > 0 and GOLD .. "copy|r" or GOOD .. "all there|r", click = function() U.open(P.toSite) end, cells = {WHITE .. "Addon to website|r", GRAY .. a .. "|r", #w > 0 and GOLD .. "copy|r" or GOOD .. "all there|r"}}
  o[2] = {name = "Website to addon", sub = c, r = ACCENT .. "how|r", click = function() U.open(P.fromSite) end, cells = {WHITE .. "Website to addon|r", GRAY .. c .. "|r", ACCENT .. "how|r"}}; return o
end
function T.siteCard() local r = T.siteRows(); return #r > 0 and {t = "list", title = "Website", right = "officers", cols = {{"Website", w = 210}, {"", w = 438}, {"", w = 110, right = true}}, rows = r} or nil end
-- who was in a guild raid, by what they do. The spec is what they play by their talents, else the roster on uncapped.win. More healing than damage = healer
function T.roleOf(n, c, d, h, r)      -- r = the role they had in the raid group
  local plays, _, full = T.plays(n), T.specOf(n); full = type(plays) == "string" and plays ~= "" and plays or full; c = c or C.classOf(n) or ""; local s = (full or ""):lower(); local role
  if s:find("protection") or s:find("feral tank") then role = "T" elseif s:find("holy") or s:find("disc") or s:find("resto") then role = "H" elseif s:find("shadow") or s:find("balance") or s:find("elemental") then role = "R" elseif s ~= "" then local k = (tostring(c) .. " " .. s):lower(); role = (k:find("mage") or k:find("warlock") or k:find("hunter")) and "R" or "M" end
  if h and d and h > d * 1.5 and role ~= "T" then role = "H" elseif role == "H" and d and h and d > h * 2 then role = nil end
  if r == "TANK" then role = "T" elseif r == "HEALER" and not (d and h and d > h * 2) then role = "H" end
  if not role then local k = tostring(c):lower(); role = (k:find("mage") or k:find("warlock") or k:find("hunter")) and "R" or k:find("rogue") and "M" or "X" end; return role, full
end
function T.whoWasIn(run)
  local sum, got, by, all = {}, {}, {T = {}, H = {}, M = {}, R = {}, X = {}}, 0; local g, me = T.roster(), C.me()
  for _, b in ipairs(run.bosses) do for n, x in pairs(b.dm or {}) do local s = sum[n] or {d = 0, h = 0}; sum[n] = s; s.d, s.h = s.d + (x.d or 0), s.h + (x.h or 0) end end
  for _, y in ipairs(T.lootRows({loot = run, r = run, raid = run.raid, start = run.start})) do if y.now and not y.de and not y.fd and not y.mat then got[y.now] = got[y.now] or {}; table.insert(got[y.now], item(y.id, T.name(y.id) or y.name)) end end
  -- not in our guild list = a pug. Our own raids write it down once, so somebody who leaves the guild later doesn't turn into one
  local pug, pugs = run.pug, 0; if not pug and next(g) then pug = {}; for _, p in ipairs(C.people(run)) do if not g[p.n] and p.n ~= me then pug[p.n] = 1 end end; if run.stop and not run.from and C.now() - run.start < 7 * 86400 then run.pug = pug end end
  for _, p in ipairs(C.people(run)) do local n = p.n; local met = T.met()[n]; local c = p.c or C.classOf(n) or met and met.c; if pug and pug[n] then pugs = pugs + 1 end; local s = sum[n]; local role, full = T.roleOf(n, c, s and s.d, s and s.h, p.r); all = all + 1; local x = g[n]; local tip = {C.classed(n, c), {full and WHITE .. full .. "|r" or GRAY .. "spec not known|r"}}
    for i, l in ipairs(got[n] or {}) do if i <= 8 then tip[#tip + 1] = {l} end end; if #(got[n] or {}) > 8 then tip[#tip + 1] = {GRAY .. "and " .. #got[n] - 8 .. " more|r"} end
    table.insert(by[role], {n = n, name = C.classed(n, c) .. (got[n] and GOLD .. "  " .. #got[n] .. "|r" or "") .. (pug and pug[n] and "|cff6f6884  pug|r" or ""), on = n == me or x and x.on or false, me = n == me, tip = tip, click = function() U.open(function() return P.person(n) end) end}) end
  local o = {}; for _, k in ipairs({{"T", "Tanks"}, {"H", "Healers"}, {"M", "Melee"}, {"R", "Ranged"}, {"X", "Spec not known"}}) do local l = by[k[1]]; if #l > 0 then table.sort(l, function(a, b) return a.n < b.n end); o[#o + 1] = {title = k[2] .. "  " .. #l, rows = l} end end
  return all > 0 and {{t = "list", title = "Who was there, " .. all .. (pugs > 0 and " · " .. pugs .. (pugs == 1 and " pug" or " pugs") or ""), right = "gold = items they have. Point at a name for spec and loot", plain = true, rows = {}}, {t = "grid", groups = o}} or nil
end
-- the score card of one guild raid. Never who was last at something
function P.score(run, other) run = T.addNums(run)      -- other = I am not in it: no "You", and the caller has its own list of drops
  local kills, wipes, fight, pulls, tough, quick = {}, 0, 0, {}, nil, nil
  for _, b in ipairs(run.bosses) do local k = b.e or b.name; pulls[k] = (pulls[k] or 0) + 1; fight = fight + (b.len or 0); if b.ok then kills[#kills + 1] = {b = b, n = pulls[k]} else wipes = wipes + 1 end end
  for _, x in ipairs(kills) do if not tough or x.n > tough.n then tough = x end; if (x.b.len or 0) > 0 and (not quick or x.b.len < quick.b.len) then quick = x end end
  local down, all, got, me = C.downOf(run), math.max(T.bossCount(run.raid), C.downOf(run)), T.gotRows(run), C.me(); local mine = {}; for _, y in ipairs(T.lootRows({loot = run, r = run, raid = run.raid, start = run.start})) do if y.now == me and not y.fd and not y.de then mine[#mine + 1] = item(y.id, T.name(y.id) or "item " .. y.id) end end
  local parts = {{t = "hero", title = down >= all and "Raid completed!" or "Score card", sub = run.raid .. ", " .. date("%a, %b %d", run.bosses[#run.bosses] and run.bosses[#run.bosses].t or run.start), btn = {"Every pull", function() U.run(run) end, 100}}, {t = "nums", nums = {{(down >= all and GOOD or WHITE) .. down .. " of " .. all .. "|r", "Bosses down"}, {WHITE .. wipes .. "|r", wipes == 1 and "Wipe" or "Wipes"}, {WHITE .. C.clock(fight) .. "|r", "Fighting bosses"}, {GOLD .. #got .. "|r", "Epics"}}}}
  local best, you = {}, {}; local function row(t, a, b, c, fn) t[#t + 1] = {name = a, sub = b, r = c, click = fn, plain = not fn, wide = 150, cells = {WHITE .. a .. "|r", b, c or ""}} end
  for _, k in ipairs({{"d", "damage", "h"}, {"h", "healing", "d"}}) do local l, m, place = T.tops(run, k[1]); local three = {}; for i = 1, math.min(3, #l) do if l[i].p >= l[1].p * 0.15 then three[i] = C.classed(l[i].n, C.classOf(l[i].n)) .. " " .. WHITE .. C.num(l[i].p) .. "|r" end end; if #three > 0 then row(best, "Top " .. k[2], table.concat(three, GRAY .. ", |r"), GRAY .. "per second|r") end
    local _, o = T.tops(run, k[3]); if m and m.v > (o and o.v or 0) then row(you, "Your " .. k[2], WHITE .. C.num(m.p) .. "|r" .. GRAY .. " per second, " .. C.num(m.v) .. " all together|r", WHITE .. "#" .. place .. "|r") end end
  if tough and tough.n > 1 then row(best, "Hardest boss", tough.b.name, WHITE .. "pull " .. tough.n .. "|r") end; if quick then row(best, "Fastest kill", quick.b.name, WHITE .. C.clock(quick.b.len) .. "|r") end
  if not other then row(you, "Your loot", #mine > 0 and table.concat(mine, GRAY .. ", |r") or GRAY .. "nothing this time|r", #mine > 0 and WHITE .. #mine .. "|r" or "") end
  local cols = {{"", w = 150}, {"", w = 478}, {"", w = 130, right = true}}; if #best > 0 then parts[#parts + 1] = {t = "list", title = "Best of the raid", cols = cols, rows = best} end; local in2 = T.whoWasIn(run); if in2 then parts[#parts + 1] = in2[1]; parts[#parts + 1] = in2[2] end; if other then return parts end; parts[#parts + 1] = {t = "list", title = "You", cols = cols, rows = you}
  local rows = {}; for i, x in ipairs(kills) do local s = C.clock(x.b.len or 0); rows[i] = {name = x.b.name, sub = x.n == 1 and "first pull" or "pull " .. x.n, r = WHITE .. s .. "|r", plain = true, cells = {WHITE .. x.b.name .. "|r", GRAY .. (x.n == 1 and "first pull" or "pull " .. x.n) .. "|r", WHITE .. s .. "|r"}} end; if #rows > 0 then parts[#parts + 1] = {t = "list", title = "Bosses", cols = {{"", w = 330}, {"", w = 298}, {"", w = 130, right = true}}, rows = rows} end
  if #got > 0 then parts[#parts + 1] = {t = "list", title = "Who got what", right = tostring(#got), cols = {{"Item", w = 330}, {"Boss", w = 250}, {"Who", w = 178, right = true}}, rows = got} end; return parts
end
function T.openScore(run) if not UncappedAddonWindow or not UncappedAddonWindow:IsShown() then T.toggle() end; U.open(function() return P.score(run) end) end
-- the little checks of a raid that runs: buffs, flasks, roll window and so on
function P.readyNow(run, l, have, live)
  local ready, me = {rows = {}}, C.me(); local function add2(a, b, fn, tip) ready.rows[#ready.rows + 1] = {cells = {WHITE .. a .. "|r", b}, click = fn, tip = tip} end
      if C.isOfficer(me) or T.deSee() then local bad = 0; for _, p in ipairs((T.buffCheck())) do for _, w in ipairs(p.no) do if w ~= "Food" and w ~= "Flask" then bad = bad + 1; break end end end; local off2, known = 0, 0; for i = 1, GetNumGroupMembers() do local n = IsInRaid() and C.short((GetRaidRosterInfo(i))) or nil; if n then if T.plays(n) then known = known + 1 end; if T.otherSpec(n) then off2 = off2 + 1 end end end; add2("Specs", off2 > 0 and WARN .. off2 .. " not like the roster|r" or WHITE .. known .. " known|r", function() U.open(P.specs) end); add2("Roll window", T.trying() and GOOD .. "on|r" or GRAY .. "off|r", function() U.open(P.try) end); add2("Raid buffs", bad == 0 and GOOD .. "all there|r" or WARN .. bad .. (bad == 1 and " raider misses some|r" or " raiders miss some|r"), function() U.open(P.buffs) end) end
      local seen, fl, food, miss, only, el = 0, 0, 0, {}, 0, 0; for i = 1, GetNumGroupMembers() do local n = IsInRaid() and C.short((GetRaidRosterInfo(i))) or i == GetNumGroupMembers() and me or C.short(UnitName("party" .. i)); if n then local x = T.ate[n]; if x then seen = seen + 1; if x.f then only = only + 1 end; if #x.e > 0 then el = el + 1 end; if x.f or #x.e > 0 then fl = fl + 1 end; if x.d then food = food + 1 end end; if l and not have[n] then miss[#miss + 1] = n end end end
      if C.isOfficer(me) then add2("Flask / elixirs", WHITE .. only .. " / " .. el .. "|r" .. (fl < seen and WARN .. "   " .. seen - fl .. " neither|r" or ""), function() T.usedTab = "now"; U.open(T.usedPage) end); add2("Food", WHITE .. food .. " of " .. seen .. "|r", function() T.usedTab = "now"; U.open(T.usedPage) end) else local x = T.ate[me]; add2("Your flask or elixir", x and (x.f and GOOD .. "flask|r" or #x.e > 0 and GOOD .. (#x.e == 1 and "1 elixir|r" or #x.e .. " elixirs|r") or WARN .. "no|r") or GRAY .. "?|r"); add2("Your food", x and (x.d and GOOD .. "yes|r" or WARN .. "no|r") or GRAY .. "?|r") end
      do local i, d = T.doorOf(run and run.raid); if i and not d.own then local l2 = {}; for k = 1, GetNumGroupMembers() do local n = IsInRaid() and C.short((GetRaidRosterInfo(k))) or nil; if n and T.door(n, i) == 1 then l2[#l2 + 1] = n end end; if #l2 > 0 then add2("Prison door", GOOD .. l2[1]:match("^%S+") .. (#l2 > 1 and " +" .. #l2 - 1 or "") .. " has the Brooch|r", function() U.open(T.attPage) end, l2) end end end
      if live and run then add2("Tonight in numbers", GRAY .. "damage, healing, deaths|r", function() U.run(run) end); local nights = T.parseNights(); add2("Parses", nights[1] and GRAY .. "newest: " .. nights[1].raid .. ", " .. date2(nights[1].start) .. "|r" or GRAY .. "none yet|r", function() if T.deSee() then T.openRoom("parse") else U.open(P.parses) end end) end
      if l and C.isOfficer(me) then add2("No soft reserves", #miss == 0 and GOOD .. "nobody|r" or WARN .. #miss .. (#miss == 1 and " raider|r" or " raiders|r"), nil, #miss > 0 and miss or nil) end
  return ready.rows
end
function P.night()
  local parts, l, run, dungeon, me = {}, T.current(), nil, nil, C.me(); run, dungeon = C.rec(); local live = run and not dungeon or T.on()
  if l and (not live and l.pull < C.now() - 6 * 3600 or l.id:sub(1, 1) ~= "t" and not next(l.sr)) then l = nil end      -- old, or nobody reserved anything
  local over = T.raidOver(); if l and not live and over and l.id:sub(1, 1) ~= "t" and T.sameRaid(over.raid, l.raid) and over.bosses[#over.bosses].t > l.pull then l = nil end      -- everything is down, so it isn't the next raid any more
  if l and not live and l.id:sub(1, 1) == "t" then for _, d in ipairs(C.db().dungeons) do if d.practice == l.id and C.now() - (d.last or 0) > 1200 then l = nil; break end end end      -- a practice run that is over
  if l or live then
    local mine, ids, have, others = {}, {}, {}, {}; for id, who in pairs(l and l.sr or {}) do for _, n in ipairs(who) do have[n] = true; if n == me then ids[#ids + 1] = id; others[id] = #who - 1 end end end; table.sort(ids); local picked = 0; for _ in pairs(have) do picked = picked + 1 end
    for i, id in ipairs(ids) do mine[i] = {item(id, T.name(id) or "item " .. id) .. (T.have(id) and GRAY .. "  you have it|r" or ""), others[id], id}; if not T.name(id) then pcall(C_Item.RequestLoadItemDataByID, id) end end
    local when = l and (date("%Y%m%d", l.pull) == date("%Y%m%d", C.now()) and "Tonight" or date2(l.pull)) .. ", " .. date("%I:%M %p", l.pull):gsub("^0", "") or ""
    local left = {"Your reserves", "Others on it", rows = {}}; for _, m in ipairs(mine) do left.rows[#left.rows + 1] = {cells = {m[1], m[2] == 0 and GOOD .. "only you|r" or WHITE .. m[2] .. "|r"}, link = "item:" .. m[3]} end; if #mine == 0 then left.rows[1] = {cells = {GRAY .. (l and "nothing reserved|r" or "no list loaded|r")}} end; left.rows[#left.rows + 1] = {cells = {ACCENT .. "see everyone|r"}, click = function() U.open(srPage) end}
    local ready = {"Ready check", "", rows = T.watching() and P.readyNow(run, l, have, live) or {}}; local function add2(a, b, fn, tip) ready.rows[#ready.rows + 1] = {cells = {WHITE .. a .. "|r", b}, click = fn, tip = tip} end
    if not T.watching() then add2("Raiders with reserves", WHITE .. picked .. "|r"); add2("Check code", GOLD .. (l and l.sum or "-") .. "|r"); add2("Flasks and food", GRAY .. "shows in the raid|r") end
    parts[#parts + 1] = {t = "night", live = live, small = live and "Live now" .. (run and #run.bosses > 0 and ", " .. C.downOf(run) .. " down" or "") or when, title = run and live and run.raid or l.raid, sub = l and "Soft reserves are loaded. " .. picked .. (picked == 1 and " raider" or " raiders") .. " picked." or "Recording this raid.", termSub = (live and "live" or when) .. (l and ", SR loaded, " .. picked .. " picked" or ", no SR list"), mineTitle = "Your reserves", mine = #mine > 0 and mine or {{GRAY .. (l and (T.locked(l) and "None|r" or "None yet|r") or "-|r")}}, btn = l and {"See everyone", function() U.open(srPage) end} or nil, pair = {left, ready}}
    local none = l and T.noReserve(l); if none then parts[#parts + 1] = {t = "note", h = 34, note = WARN .. none .. "|r"} end
    if live then local al = awayList(); if al then parts[#parts + 1] = al end end
    if live then
      local a, b = {}, {}; if run then for _, name in ipairs(T.RAIDS) do if T.sameRaid(run.raid, name) and #T.journal(name) > 0 then local x = P.bosses(name)[2]; x.title = "Bosses and your BiS here"; x.cols = {{"Boss", w = 200}, {"", w = 130}, {"BiS", w = 90, right = true}, {"Strong", w = 90, right = true}}; a[1] = x end end end
      if simple() then local rows = {}; for i, r in ipairs(ready.rows) do rows[i] = {name = strip(r.cells[1]), r = r.cells[2], click = r.click, tip = r.tip} end; b[1] = {t = "list", title = "Ready check", rows = rows} end
      if run then local rows = {}
        for _, k in ipairs({{"d", "Damage"}, {"h", "Healing"}}) do local l, mine, place = T.tops(run, k[1]); local l2, m2 = T.tops(run, k[1], true); local three, now2 = {}, l2[1]
          for i = 1, math.min(3, #l) do three[i] = C.classed(l[i].n:match("^%S+") or l[i].n, C.classOf(l[i].n)) .. " " .. WHITE .. C.num(l[i].p) .. "|r" end
          if #three > 0 then rows[#rows + 1] = {name = "Top " .. k[2]:lower(), sub = table.concat(three, GRAY .. ", |r"), r = now2 and C.classed(now2.n, C.classOf(now2.n)) or nil, rsub = now2 and "last pull " .. C.num(now2.p) .. "/s" or nil, wide = 140, click = function() U.run(run) end, cells = {"Top " .. k[2]:lower(), table.concat(three, GRAY .. ", |r"), ""}} end
          local _, other = T.tops(run, k[1] == "d" and "h" or "d"); if mine and mine.v > (other and other.v or 0) then rows[#rows + 1] = {name = "You, " .. k[2]:lower(), sub = "#" .. place .. " tonight", r = WHITE .. C.num(mine.p) .. "/s|r", rsub = m2 and "last pull " .. C.num(m2.p) .. "/s" or nil, mine = true, wide = 140, click = function() U.run(run) end, cells = {"You, " .. k[2]:lower(), WHITE .. C.num(mine.p) .. "/s|r" .. GRAY .. ", #" .. place .. " tonight|r", ""}} end end
        if #rows > 0 then b[#b + 1] = {t = "list", title = "Tonight's tops", right = "per second, all pulls", cols = {{"", w = 110}, {"", w = 330}, {"", w = 20}}, rows = rows} end end
      local got = run and T.gotRows(run) or {}; if #got > 0 then local few = {}; for i = 1, math.min(#got, 12) do few[i] = got[i] end; local small = #(run.small or {}); if #got > 12 or small > 0 then local more = ACCENT .. (#got > 12 and "See all " .. #got .. (small > 0 and ", and " .. small .. " greens and blues" or "") or "See " .. small .. (small == 1 and " green or blue" or " greens and blues")) .. "|r"; few[#few + 1] = {name = more, click = function() U.open(T.tonightPage) end, cells = {more, "", ""}} end
        b[#b + 1] = {t = "list", title = "Who got what", right = #got .. (#got == 1 and " item" or " items"), cols = {{"Item", w = 190}, {"Boss", w = 110}, {"Who", w = 160, right = true}}, rows = few} end
      parts[#parts + 1] = #a > 0 and {t = "cols", a, b} or b[1]; if #a == 0 then parts[#parts + 1] = b[2] end
    end
  end
  local was, on2 = T.lastRaid(); if was and not on2 and not live then local n, left = #T.gotRows(was), #T.leftWithMe()
    parts[#parts + 1] = {t = "list", title = over and "Raid completed!" or "Your last raid", cols = {{over and "Raid completed!" or "Your last raid", w = 270}, {"", w = 348}, {"", w = 140, right = true}}, rows = {{name = "Score card", sub = was.raid .. ", " .. C.downOf(was) .. " down", r = ACCENT .. "open|r", click = function() U.open(function() return P.score(was) end) end, cells = {WHITE .. "Score card|r", was.raid .. ", " .. C.downOf(was) .. " down", ACCENT .. "open|r"}}, {name = "Who got what", sub = was.raid .. ", " .. n .. " items", r = left > 0 and GOLD .. left .. " to mark for DE|r" or ACCENT .. "open|r", click = function() U.open(T.tonightPage) end, cells = {WHITE .. "Who got what|r", was.raid .. ", " .. n .. " items", left > 0 and GOLD .. left .. " to mark for DE|r" or ACCENT .. "open|r"}}}} end
  if not live then local sc = T.siteCard(); if sc then parts[#parts + 1] = sc end end; if not live then local al = awayList(); if al then parts[#parts + 1] = al end end; if not T.justAlt() then parts[#parts + 1] = T.lockPart() end; nextParts(parts, live); return parts
end
function P.n(n, one, many) return n .. " " .. (n == 1 and one or many) end
-- where I stand for a drop, by our loot order
function T.standing(id, o)
  if T.KEEP[id] then return GOLD .. "ask an officer|r" end; local me, ahead = C.me(), 0; local function is(l) for _, n in ipairs(l) do if n == me then return true end end end
  for _, s in ipairs(T.lineup(id, o)) do if is(s.go) then return ahead > 0 and WHITE .. ahead .. " ahead of you|r" or #s.go == 1 and GOOD .. "you're first|r" or GOLD .. "you roll, with " .. P.n(#s.go - 1, "other", "others") .. "|r" end; ahead = ahead + #s.go; if is(s.wait) then return WHITE .. ahead .. " ahead of you|r" end; ahead = ahead + #s.wait end
  return GRAY .. "not on your list|r"
end
function T.firstHere(id, o) local s = T.lineup(id, o)[1]; if not s then return GRAY .. "nobody here has it on their list|r" end; local l = {}; for i, n in ipairs(s.go) do if i <= 3 then l[i] = C.classed(n:match("^%S+") or n, C.classOf(n)) end end; return s.name .. ": " .. table.concat(l, ", ") .. (#s.go > 3 and " +" .. #s.go - 3 or "") end
-- bosses that are still up. down = names that are dead. mine = say what I want there
function P.bossesLeft(raid, down, mine)
  local rows, sr = {}, mine and T.srNow() or nil; for _, name in ipairs(T.RAIDS) do if T.sameRaid(name, raid) then for at, o in ipairs(T.journal(name)) do local dead = o.n == "Trash" or o.n == "Boss not known yet"; for _, n in ipairs(down) do dead = dead or T.sameBoss(o.n, n) end
    if not dead then local n, own, strong = T.countBis(o.ids); local left, res = n - own, 0; for _, id in ipairs(o.ids) do for _, w in ipairs(sr and sr[id] or {}) do if w == C.me() then res = res + 1 end end end
      local a = {}; if res > 0 then a[1] = res .. " reserved" end; if left > 0 then a[#a + 1] = left .. " BiS" end; local text = not mine and GRAY .. P.n(#o.ids, "drop", "drops") .. "|r" or #a > 0 and (res > 0 and GOLD or GOOD) .. table.concat(a, ", ") .. "|r" or strong > 0 and ACCENT .. strong .. " Strong|r" or GRAY .. "nothing for you|r"
      rows[#rows + 1] = {v = mine and res * 100 + left * 10 + strong or 0, at = at, name = o.n, sub = mine and #a > 0 and strong > 0 and "and " .. strong .. " Strong" or "", r = text, click = function() U.open(function() return P.boss(name, o) end) end, cells = {WHITE .. o.n .. "|r", text}} end end end end
  table.sort(rows, function(a, b) if a.v ~= b.v then return a.v > b.v end; return a.at < b.at end); if #rows > 9 then local t = ACCENT .. "See all " .. #rows .. "|r"; for i = #rows, 9, -1 do rows[i] = nil end; for _, name in ipairs(T.RAIDS) do if T.sameRaid(name, raid) then rows[9] = {name = t, click = function() U.open(function() return P.bosses(name) end) end, cells = {t, ""}} end end end; return #rows > 0 and {t = "list", title = "Bosses left", right = mine and "what you want" or nil, cols = {{"Boss", w = 220}, {"", w = 150, right = true}}, rows = rows} or nil
end
P.HALF = {{"Item", w = 230}, {"Who", w = 140, right = true}}
function P.half(l, from, max) local o = {}; for i = from, math.min(#l, from + max - 1) do local x = l[i]; local y = {}; for k, v in pairs(x) do y[k] = v end; y.r = (x.r or ""):gsub("^(|c%x%x%x%x%x%x%x%x%a[^%s|]*) [^|%s]+|r$", "%1|r"); if x.btn then y.wide, y.rsub = 74, nil else y.wide = 110 end; y.cells = {x.name, x.r}; o[#o + 1] = y end; return o end
-- a raid of ours that runs right now
function P.live(run)
  local me, l, sr = C.me(), T.current(), T.srNow(); if l and not T.sameRaid(l.raid, run.raid) then l = nil end; local g = {loot = run, r = run, raid = run.raid, start = run.start, live = true}
  local down, all, wipes = C.downOf(run), T.bossCount(run.raid) or 0, 0; for _, b in ipairs(run.bosses) do if not b.ok then wipes = wipes + 1 end end; local list = sr or l and l.sr or nil
  local parts = {{t = "hero", title = run.raid, sub = GOOD .. "Live|r  " .. down .. (all >= down and all > 0 and " of " .. all or "") .. " down, " .. T.wait(C.now() - run.start) .. (wipes > 0 and ", " .. P.n(wipes, "wipe", "wipes") or ""), btn = #run.bosses > 0 and {"Score so far", function() U.open(function() return P.score(run) end) end, 110} or nil}}
  local ids, have = {}, {}; for id, who in pairs(list or {}) do for _, n in ipairs(who) do have[n] = true; if n == me then ids[#ids + 1] = id end end end; table.sort(ids)
  local boss = T.lootMaster and T.lootMaster() == true; local open = 0; for _, y in ipairs(T.lootRows(g)) do if y.now == me and y.tier and not y.sr and not y.mat and not y.de and not y.fd and (not boss or y.kept or y.roll) then open = open + 1 end end; local x = T.ate[me]; local eat = {}; if x then if x.f then eat[1] = "flask" elseif #x.e > 0 then eat[1] = #x.e == 1 and "1 elixir" or #x.e .. " elixirs" end; if x.d then eat[#eat + 1] = "food" end end
  local miss = {}; local mb = T.myBuffs(); for _, b in ipairs(mb or {}) do if b ~= "Food" and b ~= "Flask" then miss[#miss + 1] = b end end
  parts[2] = {t = "nums", nums = {{#ids > 0 and GOLD .. #ids .. " reserved|r" or GRAY .. (list and "none" or "no list yet") .. "|r", "Your soft reserves"}, {open > 0 and GRAY .. "used|r" or GOOD .. "still open|r", "Your open win"}, {not x and GRAY .. "?|r" or #eat > 0 and (#eat > 1 and GOOD or GOLD) .. table.concat(eat, ", ") .. "|r" or WARN .. "no flask, no food|r", "You have"}, {not mb and GRAY .. "after the fight|r" or #miss == 0 and GOOD .. "nothing|r" or WARN .. miss[1] .. (#miss > 1 and " +" .. #miss - 1 or "") .. "|r", "Buff you miss"}}}
  local none = l and T.noReserve(l); if none then parts[#parts + 1] = {t = "note", h = 34, note = WARN .. none .. "|r"} end
  -- what the last boss dropped
  local last; for i = #run.bosses, 1, -1 do local b = run.bosses[i]; if b.ok then if #(b.loot or {}) > 0 and C.now() - b.t < 1200 then last = b end; break end end
  if last then local rows, opens = {}, {}; for n, w in pairs((select(2, T.wins(g)))) do opens[n] = w.open end      -- whoever holds these right now hasn't won them yet
    local function new(y) return not y.mat and y.boss == last.name and y.t == last.t end; for _, y in ipairs(T.lootRows(g)) do if new(y) and y.now and y.tier and not y.sr and not y.kept and not y.de and not y.fd then opens[y.now] = math.max(0, (opens[y.now] or 0) - 1) end end
    for _, y in ipairs(T.lootRows(g)) do if new(y) then local how = {drop = y, sr = sr or false, opens = opens}; local n, st, first = item(y.id, T.name(y.id) or y.name), T.standing(y.id, how), T.firstHere(y.id, how); local who = y.de and "disenchanted" or y.fd and "for disenchant" or y.now and y.now .. " has it" or nil
      rows[#rows + 1] = {name = n, icon = T.itemIcon(y.id), sub = first, r = st, rsub = who, wide = 190, link = "item:" .. y.id, click = function() U.open(function() return P.item(y.id) end) end, cells = {n, first, st}} end end
    if #rows > 0 then parts[#parts + 1] = {t = "list", title = "Just dropped", right = last.name .. ", " .. ago(last.t), cols = {{"Item", w = 270}, {"First in line", w = 318}, {"You", w = 170, right = true}}, rows = rows} end end
  if #ids > 0 then local rows = {}; for i, id in ipairs(ids) do local n = T.name(id); if not n then pcall(C_Item.RequestLoadItemDataByID, id) end; n = item(id, n or "item " .. id); local o, plus = #list[id] - 1, T.plusOf(id, me); local t = T.have(id) and GRAY .. "you have it|r" or o == 0 and GOOD .. "only you|r" or WHITE .. P.n(o, "other", "others") .. " too|r"; local p2 = plus > 0 and GOLD .. "+" .. plus .. " on your roll|r" or ""
      rows[i] = {name = n, icon = T.itemIcon(id), sub = p2, r = t, link = "item:" .. id, click = function() U.open(function() return P.item(id) end) end, cells = {n, p2, t}} end
    rows[#rows + 1] = {name = ACCENT .. "See everyone's|r", click = function() U.open(srPage) end, cells = {ACCENT .. "see everyone's|r", "", ""}}; parts[#parts + 1] = {t = "list", title = "Your reserves", cols = {{"Item", w = 330}, {"", w = 228}, {"", w = 200, right = true}}, rows = rows} end
  local names = {}; for _, b in ipairs(run.bosses) do if b.ok then names[#names + 1] = b.name end end; local left, got = P.bossesLeft(run.raid, names, true), T.gotRows(run); local right
  if #got > 0 then local rows = P.half(got, 1, 8); local small = #(run.small or {}); if #got > 8 or small > 0 then local t = ACCENT .. (#got > 8 and "See all " .. #got or "Greens and blues") .. "|r"; rows[#rows + 1] = {name = t, click = function() U.open(T.tonightPage) end, cells = {t, ""}} end; right = {t = "list", title = "Who got what", right = P.n(#got, "item", "items"), cols = P.HALF, rows = rows} end
  if left and right then parts[#parts + 1] = {t = "cols", {left}, {right}} elseif left or right then parts[#parts + 1] = left or right end
  local ready, rows = P.readyNow(run, l, have, true), {}; for _, y in ipairs(ready) do if not strip(y.cells[1]):find("^Your ") then rows[#rows + 1] = {name = strip(y.cells[1]), r = y.cells[2], click = y.click, plain = not y.click, tip = y.tip, cells = y.cells} end end
  local off2 = C.isOfficer(me) or T.deSee(); rows[#rows + 1] = {name = "Home", sub = "the guild today, and who is on", r = ACCENT .. "open|r", click = function() U.open(P.home) end, cells = {WHITE .. "Home|r", ACCENT .. "open|r"}}
  parts[#parts + 1] = {t = "list", title = off2 and "Officers" or "More", right = off2 and "buffs, flasks and the roll window: only officers" or nil, cols = {{"", w = 300}, {"", w = 458, right = true}}, rows = rows}
  local al = awayList(); if al then parts[#parts + 1] = al end; return parts
end
-- the first page: what comes next, what waits for you, what the guild is up to
function P.home()
  local me, main = C.me(), T.mainOf(); local function spot(r) local mine = T.mySpot(r); if mine then return mine end; for _, p in ipairs(main and r.who or {}) do if p.n == main then return p end end end
  local parts, al = {}, awayList(); if al then al.title, al.right = "Live now", "click one to follow along"; for _, x in ipairs(al.rows) do x.rsub = ACCENT .. "watch|r" .. (x.rsub ~= "" and x.rsub and GRAY .. ", " .. x.rsub .. "|r" or "") end; parts[1] = al end
  local over, was, on2 = T.raidOver(), T.lastRaid(); if was and not on2 then local n, left = #T.gotRows(was), #T.leftWithMe(); local sub = was.raid .. ", " .. C.downOf(was) .. " down"
    parts[#parts + 1] = {t = "list", title = over and "Raid completed!" or "Your last raid", cols = {{"", w = 270}, {"", w = 348}, {"", w = 140, right = true}}, rows = {{name = "Score card", sub = sub, r = ACCENT .. "open|r", click = function() U.open(function() return P.score(was) end) end, cells = {WHITE .. "Score card|r", sub, ACCENT .. "open|r"}}, {name = "Who got what", sub = P.n(n, "item", "items"), r = left > 0 and GOLD .. left .. " to mark for DE|r" or ACCENT .. "open|r", click = function() U.open(T.tonightPage) end, cells = {WHITE .. "Who got what|r", P.n(n, "item", "items"), left > 0 and GOLD .. left .. " to mark for DE|r" or ACCENT .. "open|r"}}}} end
  local list, made = T.nextRaids(); local first; for _, r in ipairs(list) do if not first and r.pull > C.now() - 3 * 3600 and spot(r) then first = r end end; first = first or list[1]
  if first then local s = spot(first); local r = first; local you = not s and "you're not in" or s.s == "b" and "you're on the bench" or (s.n ~= me and s.n .. " is in" or "you're in") .. (s.s == "l" and ", late" or s.s == "t" and ", maybe" or "")
    parts[#parts + 1] = {t = "hero", title = r.title, sub = T.raidDay(r.pull) .. (r.raid ~= "" and r.raid ~= r.title and ", " .. r.raid or "") .. ".  " .. r.n .. " signed up, " .. (s and GOOD or GRAY) .. you .. "|r", btn = {"See the raid", function() U.open(function() return P.raid(r) end) end, 110}}
  else parts[#parts + 1] = {t = "hero", title = "No raid planned", sub = "The next raid shows up here when an officer adds it."} end
  local more = {}; for _, r in ipairs(list) do if r ~= first and #more < 4 then local s = spot(r); local t = s and GOOD .. (s.s == "b" and "bench" or "you're in") .. "|r" or WHITE .. r.n .. (r.size > 0 and " of " .. r.size or "") .. " in|r"; more[#more + 1] = {name = r.title, sub = T.raidDay(r.pull), r = t, click = function() U.open(function() return P.raid(r) end) end, cells = {WHITE .. r.title .. "|r", t}} end end
  local two = {{"", w = 240}, {"", w = 130, right = true}}; local needs = {t = "list", title = "Needs you", right = "only what's open", cols = two, rows = P.needs()}
  if #more > 0 then parts[#parts + 1] = {t = "cols", {{t = "list", title = "More raids", cols = two, rows = more}}, {needs}} else needs.cols = {{"", w = 520}, {"", w = 238, right = true}}; parts[#parts + 1] = needs end
  local l = T.current(); if l and l.id:sub(1, 1) ~= "t" and next(l.sr) and l.pull > C.now() - 6 * 3600 and not (over and T.sameRaid(over.raid, l.raid) and over.bosses[#over.bosses].t > l.pull) then local n, seen = 0, {}; for _, who in pairs(l.sr) do for _, x in ipairs(who) do if not seen[x] then seen[x] = true; n = n + 1 end end end; local sub = l.raid .. ", " .. P.n(n, "raider", "raiders") .. " picked, check code " .. l.sum
    parts[#parts + 1] = {t = "list", title = "Soft reserves are loaded", cols = {{"", w = 200}, {"", w = 438}, {"", w = 120, right = true}}, rows = {{name = "See everyone's", sub = sub, r = ACCENT .. "open|r", click = function() U.open(srPage) end, cells = {WHITE .. "See everyone's|r", GRAY .. sub .. "|r", ACCENT .. "open|r"}}}}; local none = T.noReserve(l); if none then parts[#parts + 1] = {t = "note", h = 34, note = WARN .. none .. "|r"} end end
  local td = not hidden("today") and P.today(); if td then parts[#parts + 1] = td end
  -- who is on, by place. The game's own guild list knows that
  local g, by, order, n = T.roster(), {}, {}, 0; for name, x in pairs(g) do if x.on or name == me then local z = name == me and GetRealZoneText and GetRealZoneText() or x.zone; z = not C.isSecret(z) and z and z ~= "" and z or "Somewhere"; if not by[z] then by[z] = {}; order[#order + 1] = z end; table.insert(by[z], name); n = n + 1 end end
  if n > 0 then table.sort(order, function(a, b) if #by[a] ~= #by[b] then return #by[a] > #by[b] end; return a < b end); local groups, rest = {}, {}; for i, z in ipairs(order) do if i <= 3 and (#by[z] > 1 or #order <= 4) then groups[#groups + 1] = {z, by[z]} else for _, x in ipairs(by[z]) do rest[#rest + 1] = x end end end; if #rest > 0 then groups[#groups + 1] = {#groups > 0 and "Everywhere else" or "Around the world", rest} end
    for i, x in ipairs(groups) do table.sort(x[2]); local rows = {}; for k, name in ipairs(x[2]) do if k <= 7 then local y = g[name] or {}; rows[k] = {name = C.classed(name, y.c or C.classOf(name)), on = true, me = name == me, tip = T.tip(name, name == me and C.unpackCard(C.myCard()) or C.db().mates[name] or {}), click = function() U.open(function() return P.person(name) end) end} end end; if #x[2] > 7 then rows[8] = {name = ACCENT .. "+" .. #x[2] - 7 .. " more|r", on = false, click = function() U.go("guild") end} end; groups[i] = {title = x[1] .. "  " .. #x[2], rows = rows} end
    parts[#parts + 1] = {t = "list", title = "Who's on, and where", right = n .. " online", plain = true, rows = {}}; parts[#parts + 1] = {t = "grid", groups = groups} end
  local sc = T.siteCard(); if sc then sc.title, sc.right = "Website", "only officers see this"; parts[#parts + 1] = sc; if not made or C.now() - made > 86400 then parts[#parts + 1] = {t = "note", h = 34, note = made and "The raid times are from " .. date("%a, %I:%M %p", made):gsub(" 0", " ") .. ". Website to addon brings new ones." or "No raid times yet. Website to addon brings them."} end end
  return parts
end
-- which one is it right now?
function P.runs()
  local run, dungeon = C.rec(); if run and not dungeon then return P.live(run) end; local l = T.current(); local test = l and l.id:sub(1, 1) == "t"
  if test then for _, d in ipairs(C.db().dungeons) do if d.practice == l.id and C.now() - (d.last or 0) > 1200 then test = false; break end end end; return (T.on() or test) and P.night() or P.home()
end
-- Testing: officers only. A practice run from start to end: is everything ready, open the rolls, and does the loot end up with the winner
function P.testing()
  T.onPage = "testing"
  if not C.isOfficer(C.me()) and not T.on() then return {{t = "note", h = 60, note = "Only officers see this page, and the loot master during a practice run."}} end
  local l, run, dungeon = nil, C.rec(); if T.on() then l = T.list() end; local db = C.db()
  if not l then for _, x in pairs(db.lists) do if x.id:sub(1, 1) == "t" and (not l or x.made > l.made) then l = x end end end
  local r = run and dungeon and run or nil; if not (r and r.practice) then for i = #db.dungeons, 1, -1 do if db.dungeons[i].practice and (not l or db.dungeons[i].practice == l.id) then r = r or db.dungeons[i]; break end end end
  local rows = {}; local function check(ok, name, sub, tip) local t = ok == nil and GRAY .. "later|r" or ok and GOOD .. "ready|r" or WARN .. "not yet|r"; rows[#rows + 1] = {dot = ok == true, name = name, sub = sub, r = t, tip = tip, plain = true, cells = {"", WHITE .. name .. "|r", GRAY .. sub .. "|r", t}} end
  local n, items, picks = GetNumGroupMembers(), 0, 0; if C.isSecret(n) then n = 0 end; for _, who in pairs(l and l.sr or {}) do items = items + 1; picks = picks + #who end
  check(l ~= nil, "1. SR list pasted", l and (l.title ~= "" and l.title or l.raid) .. ", " .. picks .. " reserves on " .. items .. " items, check code " .. l.sum or "Lock the run on uncapped.win (Testing), copy the list, paste it in the search box")
  local group, inGuild, addon, code = {}, 0, 0, 0; local units = n > 0 and T.others() or {}; if n > 0 then units[#units + 1] = "player" end; for _, u in ipairs(units) do local name = u == "player" and C.me() or C.short(UnitName(u)); if name then group[#group + 1] = name; if u == "player" or T.inGuild(u) then inGuild = inGuild + 1 end; local m = db.mates[name]; if u == "player" or m then addon = addon + 1 end; if l and (u == "player" or T.sameList(l.id)[name] == l.made .. ":" .. l.sum) then code = code + 1 end end end
  check(n >= 2 and n <= 10 and inGuild == n, "2. Group from the guild", n < 2 and "2 to 10 guild members" or inGuild .. " of " .. n .. " are in the guild, " .. addon .. " have the addon")
  check(l ~= nil and n >= 2 and code == n, "3. Everybody has the same list", n < 2 and "shows when you are in a group" or code .. " of " .. n .. " have it")
  local m = T.method(); check(m == "master" or m == "masterlooter", "4. Master loot", "Now: " .. m)
  check(T.on() and true or false, "5. In the dungeon", T.on() and run.raid .. ", recording, " .. C.downOf(run) .. (C.downOf(run) == 1 and " boss down" or " bosses down") or l and "Enter " .. l.raid or "The one from the list")
  local parts = {{t = "hero", title = "Testing", sub = "Practice run. Only officers see this page."}, {t = "list", title = "Before you start", cols = {{"", w = 24}, {"", w = 210}, {"", w = 424}, {"", w = 100, right = true}}, rows = rows}}
  local p = rollPage(); p[2].title = "Drops and rolls"; p[2].right = T.on() and "click a drop to open the roll" or p[1].sub; parts[#parts + 1] = p[2]
  -- the report: who won, did somebody roll who wasn't on the list, and who holds it now
  if r and r.open and #r.open > 0 then
    local rep, used, good = {}, {}, 0; local function find(id) for _, b in ipairs(r.bosses) do for _, x in ipairs(b.loot) do if tonumber(x.i:match("item:(%d+)")) == id then return x end end end; for _, x in ipairs(r.loot) do if tonumber(x.i:match("item:(%d+)")) == id then return x end end end
    for k0, v in ipairs(r.open) do local again = v.tie; if not v.w then for k1 = k0 + 1, #r.open do if r.open[k1].i == v.i then again = true end end end; if not again then local x = find(v.i); local who, _, de = nil, nil, nil; if x then who, _, de = C.whereNow(r, x, used) end; local fine = v.w and who == v.w or not v.w and de; if fine then good = good + 1 end; local out = {}; for k, q3 in pairs(v.out or {}) do out[#out + 1] = k .. " " .. q3 end; table.sort(out)
      local a = v.ml and "loot master gave it to " .. v.w or v.w and v.w .. " won" .. (v.all and " (open for everybody)" or "") or "nobody rolled"; local b = de and "disenchanted" or who and "with " .. who or "not seen yet"
      rep[#rep + 1] = {name = "|cff66aaff" .. v.n .. "|r", link = "item:" .. v.i, sub = a .. (fine and "" or ", " .. b) .. (#out > 0 and ". Ignored: " .. table.concat(out, ", ") or ""), r = fine and GOOD .. "matches|r" or WARN .. "check|r", plain = true, cells = {"|cff66aaff" .. v.n .. "|r", WHITE .. a .. "|r", (#out > 0 and WARN .. "ignored: " .. table.concat(out, ", ") .. "|r  " or "") .. GRAY .. b .. "|r", fine and GOOD .. "matches|r" or WARN .. "check|r"}} end end
    parts[#parts + 1] = {t = "list", title = "Report", right = good .. " of " .. #rep .. " went to the winner", cols = {{"Item", w = 230}, {"Result", w = 190}, {"Who has it", w = 238}, {"", w = 100, right = true}}, rows = rep}
  end
  -- the newest pages: did they work in the real game yet?
  local new, seenDE, seenAH = {}, 0, 0; local function try(ok, name, how, good) local t = ok and GOOD .. "works|r" or WARN .. "not seen yet|r"; new[#new + 1] = {dot = ok and true or false, name = name, sub = ok and good or how, r = t, plain = true, cells = {"", WHITE .. name .. "|r", GRAY .. (ok and good or how) .. "|r", t}} end
  for _, x in ipairs(db.raids) do for _, y in ipairs(x.trail or {}) do if y.de and y.m then seenDE = seenDE + 1 end end end; seenAH = T.heardPrices(); local bank = #T.bankLog(true); local mine = C.unpackCard(C.myCard()).ge or ""; local ring = tonumber(mine:match("%d+:(%d+)")); local _, full = T.specOf(C.me()); local pts = ring and full and T.power(ring, full)
  try(T.hasAuctionator(), "Auctionator", "Not found on this character. Prices come from it", "Found, its prices can be read"); try(seenAH > 0, "Auction prices from guildmates", "Search an item and open it, while somebody else with this version is online", seenAH .. (seenAH == 1 and " answer" or " answers") .. " so far")
  try(seenDE > 0, "What came out of a disenchant", "Disenchant one raid drop during a raid", seenDE .. (seenDE == 1 and " disenchant" or " disenchants") .. " with the mats seen"); try(bank > 0, "Guild bank log", "Open the guild bank and wait about 10 seconds", bank .. " lines read"); try(pts and pts > 0, "Item stats for Spend the gold", "Open this page again in a moment", "Your first item is worth " .. ("%.0f"):format(pts or 0) .. " points")
  parts[#parts + 1] = {t = "list", title = "New things to check", right = "turns green when it worked on your PC", cols = {{"", w = 24}, {"", w = 210}, {"", w = 424}, {"", w = 100, right = true}}, rows = new}
  parts[#parts + 1] = {t = "note", h = 44, note = "Reserved items: only the people who reserved them can roll. Not reserved: the loot master gives it to somebody or lets everybody roll. A /roll by hand is written down but doesn't count. Afterwards /reload and add your file on uncapped.win, Testing."}
  parts[#parts + 1] = {t = "list", title = "More", rows = {{name = "Rolls start by themselves", sub = "When you are the loot master and open the loot", r = ACCENT .. (db.map.noauto and "off" or "on") .. "|r", plain = true, click = function() db.map.noauto = not db.map.noauto or nil; U.draw() end, cells = {WHITE .. "Rolls start by themselves|r", GRAY .. "when you are the loot master and open the loot|r", ACCENT .. (db.map.noauto and "off" or "on") .. "|r"}}, {name = "Items go to the winner", sub = "You are the loot master and the loot is open", r = ACCENT .. (db.map.nogive and "by hand" or "by itself") .. "|r", plain = true, click = function() db.map.nogive = not db.map.nogive or nil; U.draw() end, cells = {WHITE .. "Items go to the winner|r", GRAY .. "you are the loot master and the loot is open|r", ACCENT .. (db.map.nogive and "by hand" or "by itself") .. "|r"}}, {name = "Technical test page", sub = "What the game lets the addon read", click = function() win:Hide(); T.oldTest() end, cells = {WHITE .. "Technical test page|r", GRAY .. "what the game lets the addon read|r", ACCENT .. "open|r"}}, {name = "Old window", sub = "The one from 0.15", click = function() win:Hide(); T.oldWindow() end, cells = {WHITE .. "Old window|r", GRAY .. "the one from 0.15|r", ACCENT .. "open|r"}}}}
  return parts
end
local function settings()
  local db, me = C.db(), C.me(); local rows = {}
  local function s(name, sub, value, fn) rows[#rows + 1] = {name = name, sub = sub, r = ACCENT .. value .. "|r", click = function() fn(); U.draw() end, plain = true, cells = {WHITE .. name .. "|r", GRAY .. sub .. "|r", ACCENT .. value .. "|r"}} end
s("Big window", "Shows more at once. Drag the corner at the bottom right to zoom", C.db().map.big and "on" or "off", function() U.big(not C.db().map.big) end)
  s("BiS on item tooltips", "Point at an item to see who it is BiS for", db.map.notip and "off" or "on", function() db.map.notip = not db.map.notip or nil end)
  s("My missing buffs", "at a ready check in a raid. Only you see it", db.map.nobuff and "off" or "on", function() db.map.nobuff = not db.map.nobuff or nil end)
  s("Repair line", "says if you or the guild bank paid. Only you see it", db.map.norepair and "off" or "on", function() db.map.norepair = not db.map.norepair or nil end)
  s("How often I was here", "one line in your own chat when you enter a dungeon or raid", db.map.novisit and "off" or "on", function() db.map.novisit = not db.map.novisit or nil end)
  s("Our chat lines go to", "Click for the next chat tab", T.chatName(), T.chatNext)
  s("Raid alerts", "1 hour and 15 minutes before a raid you signed up for", db.map.noalert and "off" or "on", function() db.map.noalert = not db.map.noalert or nil end)
  s("Who a drop is BiS for", "A pop-up in your own raid when a boss is looted", db.nodrops and "off" or "on", function() db.nodrops = not db.nodrops or nil end)
  s("Boss kills", "One chat line when another guild raid kills a boss", db.nokills and "off" or "on", function() db.nokills = not db.nokills or nil end)
  s("What they dropped", "Adds the drops to that line, and the pop-up", (db.nokills or db.nonews) and "off" or "on", function() if db.nokills or db.nonews then db.nokills, db.nonews = nil, nil else db.nonews = true end end)
  s("Kill pop-up", "When another guild raid kills a boss. Never while you're in a raid or dungeon", T.killMuted() or "on", T.killSwitch)
  s("Cooldown ready", "A sound and a chat line when a crafting cooldown of any of your characters is ready", db.map.nocd and "off" or "on", function() db.map.nocd = not db.map.nocd or nil; if not db.map.nocd then T.snd("cool") end end)
  s("Fun sounds", "Rolls, very rare drops and our biggest kills", db.map.nofunsnd and "off" or "on", function() db.map.nofunsnd = not db.map.nofunsnd or nil end)
  s("Menu sounds", "Clicks, pages and voices in this window", db.map.nosnd and "off" or "on", function() db.map.nosnd = not db.map.nosnd or nil end)
  s("PvP pop-ups", "Somebody wants the same as you, a duel tournament opens, your duel is up", db.map.nopvppop and "off" or "on", function() db.map.nopvppop = not db.map.nopvppop or nil end)
  s("Weekly quest", "A reminder when you don't have it, and who in your group is missing it", db.noweek and "off" or "on", function() db.noweek = not db.noweek or nil end)
  s("Share my attunement", "Onyxia amulet, UBRS seal and Barrow brooch. Nothing else in your bags", db.att and "on" or "off", function() T.attSet(not db.att) end)
  s("Share my auction prices", db.noah and "Off: you only see your own scans" or "You share your scans, the guild shares theirs. Off = only your own", db.noah and "off" or "on", T.ahShare)
  s("Map icon", "The round button at the minimap", db.map.off and "off" or "on", function() db.map.off = not db.map.off or nil; T.mini() end)
  s("This character", "Records and shares. Off = it does nothing at all", db.on[me] and "on" or "off", function() if db.on[me] then db.off[me] = true; db.on[me] = nil else db.off[me] = nil; db.on[me] = true; pcall(T.wake) end end)
  local mine = db.alt and db.alt[me]; local function whose() note(me, {}, GRAY .. "Is |r" .. WHITE .. me .. "|r" .. GRAY .. " an alt? Type your raider's name. The guild sees it. Empty = off.|r", mine, function(t) local ok, why = T.altOf(t); if not ok then C.say(why) end end) end
  rows[#rows + 1] = {name = "This is my alt", sub = "Shows the guild who your raider is. Off unless you fill it in", r = ACCENT .. (mine or "off") .. "|r", click = whose, plain = true, cells = {WHITE .. "This is my alt|r", GRAY .. "shows the guild who your raider is, off unless you fill it in|r", ACCENT .. (mine or "off") .. "|r"}}
  local jv = T.jeevesNote and T.jeevesNote(); if jv then rows[#rows + 1] = {name = "Jeeves", sub = jv, plain = true, cells = {WHITE .. "Jeeves|r", GRAY .. jv .. "|r"}} end
  rows[#rows + 1] = {name = "What it saves and shares", sub = "Everything, in plain words", click = function() U.open(P.about) end, cells = {WHITE .. "What it saves and shares|r", GRAY .. "everything, in plain words|r", ACCENT .. "read|r"}}
  if C.isOfficer(me) and T.quiet() and not C.newer() then local sure = T.sure and GetTime() - T.sure < 8; s("Send " .. C.VERSION .. " to everyone", "Test version. Nobody is told about it until you press this", sure and "press again" or "send", function() if sure then T.sure = nil; T.push() else T.sure = GetTime() end end) end
  if C.isOfficer(me) and T.behind() > 0 and not C.newer() then rows[#rows + 1] = {name = "Ask people to update", sub = T.behind() .. " have an older version", click = T.remind, cells = {WHITE .. "Ask people to update|r", GRAY .. T.behind() .. " have an older version|r", ACCENT .. "ask|r"}} end
  rows[#rows + 1] = {name = "How it used to look!", sub = "Melon's first version, still in here", click = function() win:Hide(); T.oldWindow() end, cells = {WHITE .. "How it used to look!|r", GRAY .. "Melon's first version, still in here|r", ACCENT .. "open|r"}}
  rows[#rows + 1] = {name = "Statistics", sub = "Nothing useful in here", r = ACCENT .. "open|r", click = function() U.open(function() return P.fun() end) end, cells = {WHITE .. "Statistics|r", GRAY .. "nothing useful in here|r", ACCENT .. "open|r"}}
  return {t = "list", cols = {{"", w = 200}, {"", w = 448}, {"", w = 110, right = true}}, rows = rows}
end
function P.settings()
  local rows = {}; for i, x in ipairs(BITS) do local on = not hidden(x[1]); local sub = x[1] == "box" and "Off = yours isn't written down or shared, and you don't see the others'" or x[1] == "loot" and "Off only hides it here, raid loot is tracked for everyone" or "Shown in your Overview"; rows[i] = {name = x[2], sub = sub, r = ACCENT .. (on and "on" or "off") .. "|r", plain = true, click = function() T.hideBit(x[1]) end, cells = {WHITE .. x[2] .. "|r", GRAY .. sub .. "|r", ACCENT .. (on and "on" or "off") .. "|r"}} end
  return {{t = "hero", title = "Settings", sub = "Uncapped Addon " .. C.VERSION}, settings(), {t = "list", title = "Your Overview", right = "or shift-click a title there", cols = {{"", w = 200}, {"", w = 458}, {"", w = 100, right = true}}, rows = rows}, {t = "list", rows = {{name = GRAY .. "Made by |r|cff40ff40<Uncapped>|r" .. GRAY .. (T.signed and ", by Melon Melon, 100% vibe coded." or "") .. "|r", sub = T.signed and "|T" .. PATH .. "sig.tga:16:64:0:0|t" or nil, plain = true, click = function() T.snd("name"); T.signed = not T.signed or nil; U.draw() end, cells = {GRAY .. "Made by |r|cff40ff40<Uncapped>|r" .. GRAY .. (T.signed and ", by Melon Melon, 100% vibe coded.|r  |T" .. PATH .. "sig.tga:14:56:0:0|t" or "") .. "|r"}}}}}
end
local function linkRow(name, sub, to, label) return {name = name, sub = sub, r = ACCENT .. (label or "Copy the link") .. "|r", click = function() T.link(to) end, cells = {WHITE .. name .. "|r", GRAY .. sub .. "|r", ACCENT .. (label or "copy the link") .. "|r"}} end
function P.link()
  local out = T.outside(); local need, cols = not out and T.needLink(), {{"", w = 260}, {"", w = 340}, {"", w = 158, right = true}}; local parts = {{t = "hero", title = need and "Connect your Discord" or "Links", sub = need and "You need it to pick your soft reserves. Two steps, once." or "Click one, then Ctrl+C and paste it in your browser."}}; if out then parts[2] = {t = "note", h = 26, note = C.member() == nil and "Waiting for the game to say which guild you are in..." or WARN .. "This addon only works in <Uncapped>.|r"} end
  if need then parts[2] = {t = "list", title = "Connect", cols = cols, rows = {linkRow("1. Join our Discord", "Skip this if you are in there already", "discord.gg/Yc4UFgWdTS"), linkRow("2. Connect on uncapped.win", "Log in with Discord and pick your character. An officer approves it", "uncapped.win/#me"), P.connect().rows[2], P.altRow()}} end
  local rows = {linkRow("Our website", "uncapped.win: BiS list, loot log, roster, rules", "uncapped.win"), linkRow("This addon on CurseForge", "Updates by itself with the CurseForge app", "www.curseforge.com/wow/addons/uncapped")}; if not need then table.insert(rows, 1, linkRow("Our Discord", "Raid sign-ups, news and voice", "discord.gg/Yc4UFgWdTS")) end
  parts[#parts + 1] = {t = "list", title = need and "More links" or nil, cols = cols, rows = rows}
  if not out and not need and (T.mainOf() or not (T.bis() and T.bis().who[C.me()])) then parts[#parts + 1] = {t = "list", title = T.mainOf() and "This character is an alt" or "Is this an alt?", right = (C.db().altHere or {})[C.me()] and "only on this PC" or nil, cols = cols, rows = {P.altRow()}} end
  local function send(name, sub, text) return {name = name, sub = sub, r = ACCENT .. "Copy the message|r", click = function() T.link(text, "Press Ctrl+C, then paste it to your friend with Ctrl+V: whisper, guild chat or Discord. Esc closes this.") end, cells = {WHITE .. name .. "|r", GRAY .. sub .. "|r", ACCENT .. "copy the message|r"}} end
  if not out then local n = T.newbie(); local name, what = n and "Welcome " .. n or "Welcome somebody new", "Writes one line in guild chat: our Discord, and the addon on CurseForge and GitHub"
    parts[#parts + 1] = {t = "list", title = "New in the guild", right = n and "just joined" or nil, cols = cols, rows = {{name = name, sub = what, r = ACCENT .. "Write it|r", click = T.welcome, cells = {WHITE .. name .. "|r", GRAY .. "our Discord and the addon, in guild chat|r", ACCENT .. "write it|r"}}}} end
  if not out then parts[#parts + 1] = {t = "list", title = "Send it to a friend", cols = cols, rows = {      -- one chat line each, 255 letters at most
    send("Invite to the guild", "Raid nights, Discord and website in one message", "Come raid with <Uncapped>! Tue and Wed, 8 PM server time. Discord: https://discord.gg/Yc4UFgWdTS  Website: https://uncapped.win"),
    send("Get the addon", "For guildies who don't have it yet", "Our guild addon: next raid, BiS list, who can craft what. Get it here: https://www.curseforge.com/wow/addons/uncapped")}} end
  parts[#parts + 1] = {t = "note", h = 60, note = WHITE .. "Stay safe: |r" .. GRAY .. "only get this addon from CurseForge or our GitHub. Never install a zip somebody sends you. It has no installer, and it never asks for your password.|r"}; return parts
end
-- the lists in the middle: a head, or a line with name, sub, r and click
local function lines(l, list, why) for _, x in ipairs(list and list.rows or {}) do l[#l + 1] = {name = x.name, sub = strip(x.sub) .. (why and x.rsub and ", " .. strip(x.rsub) or ""), r = strip(x.r or ""), click = x.click, mine = x.mine} end end
function P.toSite()
  local o, all, bn = T.notOnSite(), {}, T.bankNew(); local ct, _, cn = T.crewText(); local crew = ct and T.crewNew(); for i, x in ipairs(o) do all[i] = x.r end; if #o + bn == 0 and not crew then return {{t = "hero", title = "The website has them all", sub = "Raids of the last 3 weeks, the guild bank and the raiders are on uncapped.win, as far as this addon knows"}} end
  local how = "Press Ctrl+C. Then uncapped.win, the yellow button Addon to Website, and paste it there. Esc closes this."; local function go() T.link((#all > 0 and T.siteText(unpack(all)) or "") .. (ct and "@@@" .. ct or "") .. (bn > 0 and "@@@" .. T.bankText() or ""), how); if ct then T.crewCopied() end; if bn > 0 then T.bankCopied() end end
  local rows = {}; for i, x in ipairs(o) do local r, n = x.r, 0; for _, b in ipairs(r.bosses) do n = n + #b.loot end; local why = x.more and x.more .. (x.more == 1 and " more boss" or " more bosses") .. " than there" or "not there yet"
    rows[i] = {name = r.raid, sub = date("%a, %b %d", r.start) .. ", " .. C.downOf(r) .. " down, " .. n .. (n == 1 and " drop" or " drops"), r = GOLD .. why .. "|r", rsub = "copy only this one", wide = 200, click = function() T.link(T.siteText(r), how) end, cells = {WHITE .. r.raid .. "|r", GRAY .. date("%a, %b %d", r.start) .. "|r", WHITE .. C.downOf(r) .. " down, " .. n .. (n == 1 and " drop|r" or " drops|r"), GOLD .. why .. "|r", ACCENT .. "copy only this one|r"}} end
  if bn > 0 then rows[#rows + 1] = {name = "Guild bank", sub = "The archive there keeps every line, from day one", r = GOLD .. bn .. " new|r", rsub = "copy only this one", wide = 200, click = function() T.link(T.bankText(), how); T.bankCopied() end, cells = {WHITE .. "Guild bank|r", GRAY .. "every line|r", "", GOLD .. bn .. " new|r", ACCENT .. "copy only this one|r"}} end
  if crew then local s = cn .. " people at level 60: who has the addon, spec, item level, professions"; rows[#rows + 1] = {name = "Raiders", sub = s, r = GOLD .. "changed|r", rsub = "copy only this", wide = 200, click = function() T.link(ct, how); T.crewCopied() end, cells = {WHITE .. "Raiders|r", GRAY .. "specs, addon|r", WHITE .. cn .. " people|r", GOLD .. "changed|r", ACCENT .. "copy only this one|r"}} end
  local title = #o == 0 and (bn > 0 and "Guild bank for the website" or "Raiders for the website") or (#o == 1 and "1 raid" or #o .. " raids") .. (bn > 0 and " and the bank" or " for the website")
  return {{t = "hero", title = title, sub = "The game can't send them by itself. Only officers see this", btn = {#rows == 1 and "Copy it" or "Copy all " .. #rows, go, 158}},
    {t = "list", title = "What's missing there", right = "as far as the addon knows", cols = {{"Raid", w = 190}, {"Date", w = 120}, {"", w = 150}, {"", w = 140}, {"", w = 158, right = true}}, rows = rows},
    {t = "note", h = 96, note = WHITE .. "1.|r " .. GRAY .. "Press the button, then Ctrl+C.|r\n" .. WHITE .. "2.|r " .. GRAY .. "On uncapped.win: the yellow button Addon to Website, paste it in the box.|r\n" .. WHITE .. "3.|r " .. GRAY .. "Use this raid, check who got what, Publish for everyone. Once for each raid. The bank and the raiders go in by themselves.|r\n" .. WHITE .. "4.|r " .. GRAY .. "Website to Addon up there, paste it in the search box here. Then this list is empty.|r"}}
end
function M.raids() local l, al, up, bn = {}, awayList(), #T.notOnSite(), T.bankNew(); local sr = T.siteRows(); if #sr > 0 then l[1] = {head = "Website"}; lines(l, {rows = sr}); if not al then l[#l + 1] = {head = "Past raids"} end end; if al then l[#l + 1] = {head = "Raiding right now"}; lines(l, al); l[#l + 1] = {head = "Past raids"} end; lines(l, runList(true, 5000), true); return l end
function M.mine() local l = {}; lines(l, runList(false, 5000), true); return l end
function M.met() local l = {}; for _, x in ipairs(T.metList()) do local n, m = x.n, x.m; l[#l + 1] = {name = C.classed(n, m.c), sub = m.note or (m.w or "") .. ", " .. date2(m.at), r = strip(T.metWord(m) or ""), click = function() U.open(function() return P.metOne(n) end) end} end; return l end
function M.bosses() local l = {}; for _, raid in ipairs(T.RAIDS) do local j = T.journal(raid); if #j > 0 then local p = P.bosses(raid); local left, more = 0, 0; for _, o in ipairs(j) do local n, own, strong = T.countBis(o.ids); left, more = left + n - own, more + strong end
    l[#l + 1] = {head = raid, right = (left > 0 and STAR .. GOLD .. left .. "|r" or "") .. (left > 0 and more > 0 and "  " or "") .. (more > 0 and GEM .. ACCENT .. more .. "|r" or "")}; for i, x in ipairs(p[2].rows) do local n, own, strong, side = T.countBis(j[i].ids); local a, b = n - own > 0 and STAR .. GOLD .. n - own .. "|r" or n > 0 and strong == 0 and GOOD .. "done|r" or "", strong > 0 and GEM .. ACCENT .. strong .. "|r" or ""; if b == "" and side > 0 and n == own then a, b = "", MOON .. SILVER .. side .. "|r" end; l[#l + 1] = {name = x.name, sub = strip(x.sub), r = a .. (a ~= "" and b ~= "" and "  " or "") .. b, rw = a ~= "" and b ~= "" and 66 or 36, click = x.click} end end end; return l end
local function jobPeople() local by, all = {}, T.roster(); local names = {}; for n in pairs(all) do names[n] = true end; for n in pairs(C.db().mates) do names[n] = true end; if C.me() then names[C.me()] = true end
  for n in pairs(names) do for _, j in ipairs(T.jobsOf(n)) do local x = all[n]; local o = by[j[1]]; if not o then o = {}; by[j[1]] = o end; o[#o + 1] = {n = n, skill = tonumber(j[2]) or 0, on = n == C.me() or x and x.on or false, x = x or {}} end end; return by end
local function letterOf(job) for k, v in pairs(T.LETTER) do if v == job then return k end end end
function P.craft(job)
  local l, letter = jobPeople()[job] or {}, letterOf(job); table.sort(l, function(a, b) if a.on ~= b.on then return a.on end; if a.skill ~= b.skill then return a.skill > b.skill end; return a.n < b.n end); local rows, on, know = {}, 0, {}
  for i, p in ipairs(l) do if p.on then on = on + 1 end; local many = 0; local rec = letter and C.db().recipes[p.n .. "/" .. letter]; if rec then for _ in rec.ids:gmatch("[^%.]+") do many = many + 1 end end; local n = p.n
    rows[i] = {dot = p.on and true or false, click = function() U.open(function() return P.person(n, letter) end) end, cells = {"", C.classed(n, p.x.c or C.classOf(n)), p.skill > 0 and WHITE .. p.skill .. "|r" or "", many > 0 and ACCENT .. many .. " recipes|r" or GRAY .. "not shared yet|r", p.on and GOOD .. (n == C.me() and "you" or "online") .. "|r" or GRAY .. (p.x.ago and T.ago(p.x.ago) or "offline") .. "|r"}} end
  if letter then for id, m in pairs(T.makers()) do if m.p == letter then local name = T.recipeName(id); if name then know[#know + 1] = {n = name, icon = T.recipeIcon(id), many = #m} end end end end; table.sort(know, function(a, b) return a.n < b.n end)
  local rec = {}; for i, x in ipairs(know) do local c = x.many .. (x.many == 1 and " person" or " people"); rec[i] = {name = x.n, icon = x.icon, r = GRAY .. c .. "|r", click = function() U.ask(x.n) end, cells = {WHITE .. x.n .. "|r", "", GRAY .. c .. "|r"}} end
  local parts = {{t = "hero", title = job, sub = "Click a name for their profile and recipes, or a recipe for who makes it."}, {t = "nums", nums = {{tostring(#l), "People"}, {tostring(on), "Online now"}, {tostring(#know), "Recipes we know"}}}, {t = "list", table = true, title = "Who has it", cols = {{"", w = 24}, {"Who", w = 170}, {"Skill", w = 60, right = true}, {"Recipes", w = 130}, {"Seen", w = 90, right = true}}, rows = rows}}
  if #rec > 0 then parts[#parts + 1] = {t = "list", title = "Recipes", rows = rec} end; return parts
end
function M.craft() local l, by, names = {}, jobPeople(), {}; for j in pairs(by) do names[#names + 1] = j end; table.sort(names); for _, j in ipairs(names) do local on = 0; for _, p in ipairs(by[j]) do if p.on then on = on + 1 end end; l[#l + 1] = {name = j, sub = #by[j] .. (#by[j] == 1 and " person" or " people"), r = on > 0 and GOOD .. on .. " online|r" or "", click = function() U.open(function() return P.craft(j) end) end} end; return l end
-- when there is nothing to pick from
-- the guild bank: who put in what, who took out what and why. The same for everybody, only officers can write the notes
local MATNAME = {[20725] = "Nexus Crystal", [274030] = "Malleable Essence of Nature", [14344] = "Large Brilliant Shard"}
local function matText(l) local o = {}; for id, n in pairs(l) do o[#o + 1] = {n, T.name(id) or MATNAME[id] or "item " .. id} end; table.sort(o, function(a, b) if a[1] ~= b[1] then return a[1] > b[1] end; return a[2] < b[2] end); for i, x in ipairs(o) do o[i] = x[1] .. " " .. x[2] end; return table.concat(o, ", ") end
function P.bank()
  T.onPage = "bank"
  local officer = C.isOfficer(C.me()); local l, at = T.bankLog(); local parts = {{t = "hero", title = "Guild bank", sub = "What went in, what went out and why. Everyone in the guild sees the same" .. (at and ". You read it " .. date("%b %d, %H:%M", at) or ""), btn = officer and #l > 0 and {"Copy to the website", function() T.link(T.bankText(), "Press Ctrl+C. Then uncapped.win, Loot Log, Guild bank, and paste it there. Esc closes this."); T.bankCopied() end, 170} or nil}}
  local rows = {}; for i, x in ipairs(T.bankRaids()) do if i <= 12 then local put = matText(x.put); if x.gold > 0 then put = put .. (put ~= "" and ", " or "") .. T.gold(x.gold) end; local got = put ~= "" and GOOD .. put .. "|r" or GRAY .. "nothing seen yet|r"; local who = C.classed(x.n, C.classOf(x.n)); local out = matText(x.mats) .. (x.guess and " (partly a guess)" or "")
    rows[#rows + 1] = {name = who .. GRAY .. ", " .. x.raid .. ", " .. date("%b %d", x.start) .. "|r", sub = "Disenchanted " .. x.items .. (x.items == 1 and " item: " or " items: ") .. out, r = got, rsub = "into the bank after", wide = 230, plain = true, cells = {who, GRAY .. x.raid .. ", " .. date("%b %d", x.start) .. "|r", WHITE .. out .. "|r", got}} end end
  if #rows > 0 then parts[#parts + 1] = {t = "list", title = "Raid disenchants", right = "came out, and put in the bank after", cols = {{"Who", w = 150}, {"Raid", w = 168}, {"Came out", w = 220}, {"Into the bank after", w = 220, right = true}}, rows = rows} end
  local view, whose = T.bankView or "all", T.bankWho; local function pill(k, name) return {t = name, on = view == k and not whose, fn = function() T.bankView, T.bankWho = k, nil; off = 0; U.draw() end} end
  local pills = {pill("all", "Everything"), pill("in", "Put in"), pill("out", "Taken out"), pill("by", "By person")}; if whose then pills[5] = {t = whose .. "  ×", on = true, fn = function() T.bankWho = nil; off = 0; U.draw() end} end
  if #l > 0 then table.insert(parts, 2, {t = "pills", pills = pills}) end
  if view == "by" and not whose and #l > 0 then
    local function m(v, c) return v > 0 and (c or WHITE) .. T.gold(v) .. "|r" or GRAY .. "-|r" end; local function k(v) return v > 0 and WHITE .. v .. "|r" or GRAY .. "-|r" end; local all, un = {}, 0
    for i, p in ipairs(T.bankBy()) do un = un + p.un; local who = C.classed(p.n, C.classOf(p.n)); local pin, pout = p.gin + p.vin, p.gout + p.vout
      all[i] = {name = who, click = function() T.bankView, T.bankWho = "all", p.n; off = 0; U.draw() end, cells = {who, m(pin, GOOD), m(p.gin), k(p.nin), m(pout, WARN), m(p.gout), k(p.nout), m(p.fix)}, s = {p.n, pin, p.gin, p.nin, pout, p.gout, p.nout, p.fix}} end
    table.insert(parts, 3, {t = "list", table = true, key = "bankby", title = "By person, since " .. date("%b %d", l[#l].t), right = "click a column to sort, a name for the lines", cols = {{"Raider", w = 158}, {"Put in", w = 96, right = true}, {"Gold", w = 84, right = true}, {"Items", w = 64, right = true}, {"Took out", w = 96, right = true}, {"Gold", w = 84, right = true}, {"Items", w = 64, right = true}, {"Repairs", w = 84, right = true}}, rows = all})
    table.insert(parts, 4, {t = "note", h = 62, note = "Put in and Took out = gold plus what the items are worth at the auction house right now" .. (un > 0 and ", " .. un .. (un == 1 and " item has" or " items have") .. " no price and " .. (un == 1 and "isn't" or "aren't") .. " counted" or "") .. ". Taking out a lot isn't bad: whoever sells for the guild takes out the most. The notes say what it was for."}); return parts end
  if whose or view ~= "all" then local keep2 = {}; for _, x in ipairs(l) do if whose and x.n == whose or not whose and (x.k == "in") == (view == "in") then keep2[#keep2 + 1] = x end end; l = keep2; for i = #parts, 3, -1 do table.remove(parts, i) end end
  local days, any = {}, false; local most = T.bankMost or 100; for i, x in ipairs(l) do if i <= most then any = true; local n = x.i > 0 and (T.name(x.i) or MATNAME[x.i]); if x.i > 0 and not n then pcall(C_Item.RequestLoadItemDataByID, x.i); n = "item " .. x.i end; local what = x.i == 0 and GOLD .. T.gold(x.c) .. "|r" or (x.c > 1 and WHITE .. x.c .. "x |r" or "") .. item(x.i, n); local seen = T.bankSeen(x); local who = C.classed(x.n, C.classOf(x.n)); local out = x.k ~= "in"; local nt = T.noteOf(x); local took = x.k == "fix" and WARN .. "- repair |r" or out and WARN .. "- took out |r" or GOOD .. "+ put in |r"; local why = nt and WHITE .. nt.t .. "|r" or officer and ACCENT .. "add a note|r" or x.k == "out" and GRAY .. "no note yet|r" or ""; local when = date("%a, %b %d", x.t); local say = seen .. (seen == 1 and " log" or " logs")
    days[#days + 1] = {name = who, icon = x.i > 0 and T.itemIcon(x.i) or 133784, sub = (nt and WHITE .. nt.t .. "|r" .. GRAY .. " (" .. ((nt.by or ""):match("^%S+") or "?") .. "), " or "") .. when .. (out and "" or ", seen in " .. say), click = officer and function() U.note(x) end or function() U.open(function() return P.person(x.n) end) end, r = took .. what, rsub = officer and (nt and "change the note" or "add a note") or not nt and x.k == "out" and "no note yet" or nil, wide = 250, link = x.i > 0 and "item:" .. x.i or nil, plain = officer or nil, cells = {GRAY .. when .. "|r", who, took .. what, why}} end end
  if #l > most then days[#days + 1] = {name = ACCENT .. "Show older ones|r", r = GRAY .. #l - most .. " more|r", plain = true, click = function() T.bankMost = most + 200; U.draw() end, cells = {ACCENT .. "older|r", ACCENT .. "show older ones|r", GRAY .. #l - most .. " more|r", ""}} end
  if any then parts[#parts + 1] = {t = "list", title = whose or view == "in" and "Put in" or view == "out" and "Taken out" or "In and out", right = "newest first", cols = {{"When", w = 90}, {"Who", w = 140}, {"What", w = 228}, {"Note", w = 300}}, rows = days}
  else parts[#parts + 1] = {t = "note", h = 60, note = "Nothing here yet. The log is read when somebody opens the guild bank in game. When an officer does it, everyone with the addon gets it."} end
  parts[#parts + 1] = {t = "note", h = 96, note = "This is the game's own bank log. Nothing gets deleted here. The whole archive is on uncapped.win, Loot Log, Guild bank, for logged-in raiders. The game itself only keeps the last 25 lines of each tab, so an officer should open the bank every day or two." .. (officer and " Click a line to write where it came from or what it was for. Everyone sees it. Notes on things taken out from before version 0.57 stay with officers until you write them again." or " Officers write the notes.") .. " Times can be off by an hour or two. \"Seen in 2 logs\" means two copies read the same line in the game."}
  return parts
end
-- what is the best use of the gold: officers and the raid leader only
local budget, fair = nil, false
function P.plan(r)
  if not T.deSee() then return {{t = "note", h = 60, note = "Only officers and the raid leader see this page."}} end
  T.askPrices(T.planIds()); local people, from = T.planPeople(r); local opts, gone, wait = T.options(people); local pot = r and math.floor(T.pot(r).sum / 3) or 0; local gold = budget or pot > 0 and pot or 1000000
  local parts = {{t = "hero", title = "Spend the gold", sub = #people .. (#people == 1 and " raider" or " raiders") .. " from " .. from .. (T.askingList() and ", asking the guild for prices..." or "")}}
  local pills = {}; if pot > 0 then pills[1] = {t = "Upgrade share " .. T.gold(pot), on = budget == nil, fn = function() budget = nil; U.draw() end} end; for _, g in ipairs({50, 100, 250, 500, 1000}) do pills[#pills + 1] = {t = g .. "g", on = gold == g * 10000 and (budget ~= nil or pot == 0), fn = function() budget = g * 10000; U.draw() end} end
  pills[#pills + 1] = {t = "Most power", on = not fair, fn = function() fair = false; U.draw() end}; pills[#pills + 1] = {t = "One each first", on = fair, fn = function() fair = true; U.draw() end}; parts[2] = {t = "pills", pills = pills}
  if #opts == 0 then parts[3] = {t = "note", h = 60, note = T.askingList() and "Give it a few seconds." or wait > 0 and "Still loading item info. Open this page again in a moment." or "Nothing to buy found. It needs prices from Auctionator scans, and raiders with the addon."}; return parts end
  local function per(g, c) return c > 0 and ("%.1f"):format(g / (c / 10000) * 10) .. " points for 10g" or "" end
  local all, one = T.twoWays(opts); local buy, spent, sum = T.spend(opts, gold, fair)
  local ways = {}; if all.n > 0 then ways[1] = {name = "Librams for everyone who misses one", icon = T.itemIcon(18333), sub = all.n .. " librams, +" .. ("%.0f"):format(all.gain) .. " points together", r = GOLD .. T.gold(all.cost) .. "|r", rsub = per(all.gain, all.cost), cells = {WHITE .. "Librams for everyone|r", GRAY .. all.n .. " librams, +" .. ("%.0f"):format(all.gain) .. "|r", GOLD .. T.gold(all.cost) .. "|r", WHITE .. per(all.gain, all.cost) .. "|r"}} end
  if one then ways[#ways + 1] = {name = "The biggest single upgrade", icon = T.itemIcon(one.id), sub = one.name .. " for " .. one.who .. ", +" .. ("%.0f"):format(one.gain) .. " points", r = GOLD .. T.gold(one.cost) .. "|r", rsub = per(one.gain, one.cost), link = "item:" .. one.id, cells = {WHITE .. "Biggest single upgrade|r", GRAY .. one.name .. ", " .. one.who .. "|r", GOLD .. T.gold(one.cost) .. "|r", WHITE .. per(one.gain, one.cost) .. "|r"}} end
  parts[3] = {t = "list", title = "Two ways to go", right = #ways == 2 and (all.gain / all.cost > one.gain / one.cost and "librams give more for the gold" or "the item gives more for the gold") or nil, cols = {{"", w = 220}, {"", w = 260}, {"Cost", w = 110, right = true}, {"", w = 168, right = true}}, rows = ways}
  local function row(x) local gain = "+" .. ("%.0f"):format(x.gain); return {name = x.lib and GOOD .. x.name .. "|r" or item(x.id, x.name), icon = T.itemIcon(x.id), sub = x.who .. ", " .. x.what .. (x.more and ", has an effect that isn't counted" or ""), r = GOLD .. T.gold(x.cost) .. "|r", rsub = gain .. " points", wide = 130, link = "item:" .. x.id, cells = {x.lib and GOOD .. x.name .. "|r" or item(x.id, x.name), C.classed(x.who, C.classOf(x.who)), GRAY .. x.what .. "|r", GOLD .. T.gold(x.cost) .. "|r", WHITE .. gain .. "|r"}} end
  local COLS2 = {{"What", w = 230}, {"For", w = 150}, {"", w = 178}, {"Cost", w = 100, right = true}, {"Points", w = 100, right = true}}
  local rows, text = {}, {}; for i, x in ipairs(buy) do if i <= 20 then rows[i] = row(x) end; text[#text + 1] = x.name .. " for " .. x.who .. ", " .. T.goldText(x.cost) end; if #buy > 20 then rows[21] = {name = GRAY .. "and " .. #buy - 20 .. " more|r", cells = {GRAY .. "and " .. #buy - 20 .. " more|r"}} end
  if #rows > 0 then parts[#parts + 1] = {t = "list", title = "A plan for " .. T.gold(gold), right = "costs " .. T.gold(spent) .. ", +" .. ("%.0f"):format(sum) .. " points", cols = COLS2, rows = rows}
    parts[1].btn = {"Copy the plan", function() T.link("Plan for " .. T.goldText(gold) .. ": " .. table.concat(text, ". ") .. ". Together " .. T.goldText(spent) .. ".", "Press Ctrl+C, then paste it where the officers talk. Esc closes this.") end, 130}
  else parts[#parts + 1] = {t = "note", h = 28, note = "Nothing fits in " .. T.gold(gold) .. ". Pick a bigger amount."} end
  local big = {}; for _, x in ipairs(opts) do if not x.lib and #big < 15 then big[#big + 1] = row(x) end end; if #big > 0 then parts[#parts + 1] = {t = "list", title = "Items gold can buy", right = "best for the gold first", cols = COLS2, rows = big} end
  local bring; for _, x in ipairs(opts) do bring = bring or x.bring end
  parts[#parts + 1] = {t = "note", h = 80, note = "Points are a rough guide: 1 point is about 1 Strength, Agility or Intellect the spec can use. Set bonuses, effects and hit caps are not counted, so look at big items yourself." .. (bring and " Librams: " .. bring .. " has no price, so the raider brings that." or "") .. (#gone > 0 and " Not counted, no addon or no spec: " .. table.concat(gone, ", ", 1, math.min(6, #gone)) .. (#gone > 6 and " +" .. #gone - 6 or "") .. "." or "")}
  return parts
end
-- disenchants of a raid: what came out, what it is worth, and the three shares. Officers and the raid leader only
function P.pot(r0)
  local run, dungeon = C.rec(); local live = run and (not dungeon or T.on()) and run or nil; local all = T.runs(true); local r = r0 or live; if not r then for _, x in ipairs(all) do if x.r then r = x.r; break end end end
  if not T.deSee() then return {{t = "note", h = 60, note = "Only officers and the raid leader see this page."}} end
  T.askWeek(); local parts = {}; local wrows, used = {}, {[20725] = true}
  if r then local p = T.pot(r); local lo, hi = 0, 0; for _, x in ipairs(p.rows) do for _, y in ipairs(x.mats) do used[y[1]] = true; local a, b = T.week7(y[1]); if a and lo then lo, hi = lo + a * y[2], hi + b * y[2] else lo = nil end end end; local range = lo and lo > 0 and hi > lo and "Worth, " .. T.gold(lo) .. " to " .. T.gold(hi) or "Worth together"
    local third = p.sum / 3; local low, n = T.lowest(r, 3); local size = n > 0 and n or 1
    parts[1] = {t = "hero", title = "Disenchants", sub = r.raid .. ", " .. (r == live and "live now" or date("%a, %b %d", r.start)) .. ", " .. #p.rows .. (#p.rows == 1 and " item" or " items"), btn = {"Spend the gold", function() U.open(function() return P.plan(r) end) end, 130}}
    parts[2] = {t = "nums", nums = {{GOLD .. T.gold(p.sum) .. "|r", range}, {WHITE .. T.gold(third) .. "|r", "Guild bank"}, {WHITE .. T.gold(third) .. "|r", "Raid, " .. T.gold(third / size) .. " each"}, {WHITE .. T.gold(third) .. "|r", "Upgrades"}}}
    local why = {}; if p.open > 0 then why[1] = p.open .. (p.open == 1 and " item has" or " items have") .. " no price yet: nobody with Auctionator scanned it" end; if p.guess > 0 then why[#why + 1] = p.guess .. " counted as one Nexus Crystal, because what came out wasn't seen" end; if p.own > 0 then why[#why + 1] = p.own .. " with your own scan, because the disenchanter's isn't here" end
    parts[3] = {t = "note", h = #why > 1 and 44 or 28, note = #why > 0 and table.concat(why, ". ") .. "." or "Prices are the last Auctionator scan of the person who disenchanted it. Before the auction house cut."}
    local rows = {}; for _, x in ipairs(p.rows) do local name = T.name(x.id); if not name then pcall(C_Item.RequestLoadItemDataByID, x.id) end; name = name and item(x.id, name) or GRAY .. "loading item " .. x.id .. "|r"; local m = {}; for i, y in ipairs(x.mats) do m[i] = y[2] .. " " .. (T.name(y[1]) or (y[1] == 20725 and "Nexus Crystal" or "item " .. y[1])) end; local mats = #m > 0 and table.concat(m, ", ") .. (x.guess and " (probably)" or "") or "not seen"; local sum = x.sum and GOLD .. T.gold(x.sum) .. "|r" or GRAY .. "no price|r"
      rows[#rows + 1] = {icon = T.itemIcon(x.id), name = name, sub = mats .. (x.by and ", by " .. x.by or ""), r = sum, link = "item:" .. x.id, cells = {name, x.by and C.classed(x.by, C.classOf(x.by, r)) or GRAY .. "?|r", GRAY .. mats .. "|r", sum}} end
    if #rows == 0 then rows[1] = {name = GRAY .. "Nothing disenchanted in this raid|r", cells = {GRAY .. "nothing disenchanted in this raid|r"}} end
    parts[#parts + 1] = {t = "list", title = "Disenchanted", cols = {{"Item", w = 260}, {"By", w = 160}, {"Got", w = 218}, {"Worth", w = 120, right = true}}, rows = rows}
    if #low > 0 then local l = {}; for i, x in ipairs(low) do l[i] = {name = C.classed(x.n, x.c), sub = select(2, T.specOf(x.n)) or "", r = WHITE .. "ilvl " .. ("%.0f"):format(x.il) .. "|r", click = function() U.open(function() return P.person(x.n) end) end, cells = {C.classed(x.n, x.c), GRAY .. (select(2, T.specOf(x.n)) or "") .. "|r", WHITE .. ("%.0f"):format(x.il) .. "|r"}} end
      parts[#parts + 1] = {t = "list", title = "Could use the upgrades most", right = "lowest item level worn, only officers see this", cols = {{"Raider", w = 300}, {"Spec", w = 300}, {"ilvl", w = 158, right = true}}, rows = l} end
  else parts[1] = {t = "hero", title = "Disenchants", sub = "Shows up after the first guild raid this copy recorded.", btn = {"Spend the gold", function() U.open(function() return P.plan() end) end, 130}} end
  for _, id in ipairs(T.MATLIST) do local lo, hi, n = T.week7(id); if lo and (used[id] or #wrows < 4) then local name = T.name(id) or id == 20725 and "Nexus Crystal"; if not name then pcall(C_Item.RequestLoadItemDataByID, id); name = "item " .. id end; local people = n .. (n == 1 and " person's scans" or " people's scans"); local span = GOLD .. (lo == hi and T.gold(lo) or T.gold(lo) .. " to " .. T.gold(hi)) .. "|r"
    wrows[#wrows + 1] = {icon = T.itemIcon(id), name = item(id, name), sub = people, r = span, wide = 200, link = "item:" .. id, cells = {item(id, name), GRAY .. people .. "|r", GOOD .. T.gold(lo) .. "|r", WARN .. T.gold(hi) .. "|r"}} end end
  if #wrows > 0 then parts[#parts + 1] = {t = "list", title = "Prices in the last 7 days", right = "cheapest offer, lowest to highest", cols = {{"Mat", w = 260}, {"From", w = 218}, {"Lowest", w = 140, right = true}, {"Highest", w = 140, right = true}}, rows = wrows} end
  if not r0 then local job, group, picks = jobPeople().Enchanting or {}, IsInGroup() and true or false, {}; for _, n in ipairs(T.deers()) do picks[n] = true end; local seen, l = {}, {}
    for _, x in ipairs(job) do seen[x.n] = true; if picks[x.n] or not group or x.n == C.me() or T.member(x.n) then l[#l + 1] = x end end; for n in pairs(picks) do if not seen[n] then l[#l + 1] = {n = n, skill = 0, x = {}} end end
    table.sort(l, function(a, b) if (picks[a.n] or false) ~= (picks[b.n] or false) then return picks[a.n] and true or false end; if a.skill ~= b.skill then return a.skill > b.skill end; return a.n < b.n end); while #l > 12 do table.remove(l) end
    local rows = {}; for i, x in ipairs(l) do local pr, d, whose = T.matPrice(r or {}, x.n, 20725); local scan = whose == x.n and "Nexus " .. T.gold(pr) .. (d and (d == 0 and ", scanned today" or ", scanned " .. d .. (d == 1 and " day ago" or " days ago")) or "") or "no scan seen yet"; local name = C.classed(x.n, x.x.c or C.classOf(x.n)); local fn = function() T.pickDE(x.n) end
      rows[i] = {name = (picks[x.n] and STAR or "") .. name, sub = (x.skill > 0 and "Enchanting " .. x.skill .. ", " or "") .. scan, plain = true, btn = {picks[x.n] and "Remove" or "Pick", fn}, click = nil, cells = {(picks[x.n] and STAR or "") .. name, WHITE .. (x.skill > 0 and x.skill or "") .. "|r", GRAY .. scan .. "|r", ACCENT .. (picks[x.n] and "remove" or "pick") .. "|r"}}; if not simple() then rows[i].click = fn end end
    if #rows > 0 then table.insert(parts, #parts > 3 and 4 or #parts + 1, {t = "list", title = "Who disenchants", right = "the next one is whoever had the fewest", cols = {{"Enchanter", w = 220}, {"Skill", w = 80}, {"Last scan", w = 300}, {"", w = 158, right = true}}, rows = rows}) end
    local old = {}; for _, x in ipairs(all) do if x.r and x.r ~= r and #old < 6 then local p = T.pot(x.r); if #p.rows > 0 then old[#old + 1] = {name = x.raid, sub = date("%a, %b %d", x.start) .. ", " .. #p.rows .. (#p.rows == 1 and " item" or " items"), r = GOLD .. T.gold(p.sum) .. "|r", click = function() U.open(function() return P.pot(x.r) end) end, cells = {WHITE .. x.raid .. "|r", GRAY .. date("%a, %b %d", x.start) .. "|r", GOLD .. T.gold(p.sum) .. "|r"}} end end end
    if #old > 0 then parts[#parts + 1] = {t = "list", title = "Earlier raids", cols = {{"Raid", w = 300}, {"", w = 300}, {"", w = 158, right = true}}, rows = old} end end
  return parts
end
local EMPTY = {raids = "No raids yet. The guild's raids show up here a few minutes after you log in.", mine = "No dungeons yet. Walk into one and it starts by itself.", met = "Nobody yet. Everyone in your next dungeon shows up here.", craft = "No professions known yet. They come from people who have the addon."}
function P.empty() return {{t = "note", h = 60, note = tab == "bosses" and noBis() or EMPTY[tab] or "Nothing here yet."}} end
-- My BiS: a drop-down with every spec, your own class first. It opens on the one you looked at last
local function pickSpec(x) local m, me = C.db().map, C.me(); m.seen = m.seen or {}; m.seen[me] = x; if not T.onRoster() then for _, k in ipairs(T.mySpecs()) do if k == x then m.spec = m.spec or {}; m.spec[me] = x end end end; win.drop:Hide(); off = 0; U.draw() end
local function dropDown()
  local f = win.drop; if f:IsShown() then f:Hide(); return end; local mine, l, now = {}, {}, f.now; for _, x in ipairs(T.mySpecs()) do mine[x] = true end; for _, x in ipairs(T.bis().specs or {}) do l[#l + 1] = x end
  local function class(x) return x:match("(%a+)$") or x end; table.sort(l, function(a, b) if (mine[a] or false) ~= (mine[b] or false) then return mine[a] or false end; if class(a) ~= class(b) then return class(a) < class(b) end; return a < b end)
  local per = math.ceil(#l / 3); f:SetSize(3 * 176 + 12, per * 27 + 12); f.edge.set(0, 0, 3 * 176 + 12, per * 27 + 12, 10); f.edge.color({0.353, 0.29, 0.52}); f.bg.set(1, 1, 3 * 176 + 10, per * 27 + 10, 9); f.bg.color(FIELD)
  for i = 1, math.max(#l, #f.rows) do local b, x = f.rows[i], l[i]; if x and not b then b = CreateFrame("Button", nil, f); b.bg = rounded(b); b.t = text(b, "Regular", 12); put(b.t, b, 10, 5, 158, 16); f.rows[i] = b; b:SetScript("OnClick", function(self) pickSpec(self.x) end); b:SetScript("OnEnter", function(self) self.bg.show(true); self.bg.set(0, 0, 172, 25, 6); self.bg.color({0.235, 0.153, 0.4}) end); b:SetScript("OnLeave", function(self) if not self.on then self.bg.show(false) end end) end
    if b then b:SetShown(x ~= nil); if x then b.x, b.on = x, x == now; put(b, f, 7 + math.floor((i - 1) / per) * 176, 7 + ((i - 1) % per) * 27, 172, 25); b.bg.show(b.on); if b.on then b.bg.set(0, 0, 172, 25, 6); b.bg.color({0.353, 0.227, 0.6}) end; font(b.t, simple() and (mine[x] and "SemiBold" or "Regular") or "term", 12); b.t:SetText((b.on and WHITE or mine[x] and ACCENT or "|cffc6bfdb") .. T.nickFull(x) .. "|r") end end end
  f:Show()
end
function P.mybis()
  if not T.bis() then return {{t = "note", h = 60, note = noBis()}} end; local all, _, full = T.bis().specs or {}, T.specOf(C.me()); local last = (C.db().map.seen or {})[C.me() or ""]; local now; for _, x in ipairs(all) do if x == last then now = x end end
  now = now or full or T.mySpecs()[1] or all[1]; if not now then return {{t = "note", h = 60, note = noBis()}} end; win.drop.now = now
  local parts = P.bis(now); parts[1].btn = {"Change spec", dropDown, 112}; local off2 = T.offOf(C.me()); if off2 and off2 ~= now and now == full then local got, all2 = T.haveOf(off2); table.insert(parts, 3, {t = "list", rows = {{name = "Your off-spec: " .. T.nick(off2), sub = "its own BiS list", r = WHITE .. got .. " of " .. all2 .. "|r", click = function() U.open(function() return P.bis(off2) end) end, cells = {WHITE .. "Your off-spec: " .. T.nick(off2) .. "|r", GRAY .. "its own BiS list|r", WHITE .. got .. " of " .. all2 .. "|r"}}}}) end; if now ~= full then for _, x in ipairs(T.mySpecs()) do if x == now then full = x end end; if now ~= full then table.remove(parts, 2) end end; return parts
end
-- shows until your Discord is connected on uncapped.win
function P.connect()
  if not T.needLink() then return end; local ask = function() C.db().map.linked = C.now(); C.say("Thanks! An officer approves it once, then you are set."); U.draw() end
  return {t = "list", title = "Connect your Discord", right = "for soft reserves", cols = {{"", w = 260}, {"", w = 340}, {"", w = 158, right = true}}, rows = {
    {name = "Sign up on uncapped.win", sub = "Once. An officer approves your character", r = ACCENT .. "Copy the link|r", click = T.copySite, cells = {WHITE .. "Sign up on uncapped.win|r", GRAY .. "once, an officer approves your character|r", ACCENT .. "copy the link|r"}},
    {name = "Done already?", sub = "Stops the reminder. The links stay here", r = ACCENT .. "I did it|r", click = ask, cells = {WHITE .. "Done already?|r", GRAY .. "stops the reminder, the links stay here|r", ACCENT .. "I did it|r"}},
    P.altRow()}}
end
-- an alt says who its raider is, so it isn't asked about Discord and soft reserves
function P.altRow()
  local main = T.mainOf(); local name = main and "Your raider: " .. main or "This is an alt"; local sub = main and "So this alt doesn't ask about Discord and soft reserves" or "Say who your raider is. Stays on this PC, nobody sees it"; local r = ACCENT .. (main and "Change" or "Set it") .. "|r"
  return {name = name, sub = sub, r = r, click = function() T.altAsk() end, cells = {WHITE .. name .. "|r", GRAY .. sub .. "|r", r}}
end
-- people from your dungeons, with your own mark and note. Only on this PC
local function note(n, m, ask, now, done)
  local f = win.noteBox; if not f then
    f = CreateFrame("Frame", "UncappedAddonNote", UIParent, "BackdropTemplate"); win.noteBox = f; f:SetSize(430, 78); local at = C.db().notepos; if at then f:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", at.x, at.y) else f:SetPoint("CENTER", 0, 120) end; f:SetFrameStrata("DIALOG")
    f:SetMovable(true); f:SetClampedToScreen(true); f:EnableMouse(true); f:RegisterForDrag("LeftButton"); f:SetScript("OnDragStart", f.StartMoving); f:SetScript("OnDragStop", function() f:StopMovingOrSizing(); local x, y = f:GetLeft(), f:GetTop(); if x and y then C.db().notepos = {x = math.floor(x), y = math.floor(y)} end end); T.flat(f, 0.078, 0.071, 0.11, 0.98); tinsert(UISpecialFrames, "UncappedAddonNote")
    f.t = text(f, "Regular", 12); f.t:SetPoint("TOPLEFT", 14, -12); local e = CreateFrame("EditBox", nil, f, "BackdropTemplate"); e:SetHeight(28); e:SetPoint("BOTTOMLEFT", 14, 14); e:SetPoint("BOTTOMRIGHT", -14, 14); T.flat(e, 0.169, 0.129, 0.251, 1); font(e, "Regular", 13); e:SetTextInsets(8, 8, 0, 0); e:SetAutoFocus(false); e:SetMaxLetters(80); f.e = e
    e:SetScript("OnEscapePressed", function() f:Hide() end); e:SetScript("OnEnterPressed", function() local t = e:GetText():gsub("[|%c]", " "):gsub("^%s+", ""):gsub("%s+$", ""); f:Hide(); if f.done then f.done(t) else f.m.note = t ~= "" and t or nil end; U.draw() end)
  end
  f.m, f.done = m, done; f.e:SetMaxLetters(done and 100 or 160); f.t:SetText(ask or GRAY .. "Your note about |r" .. n .. GRAY .. ". Enter saves it. Only you see it.|r"); f:SetWidth(math.max(430, math.min(720, (f.t:GetStringWidth() or 0) + 30))); f.e:SetText(done and (now or "") or m.note or ""); f:Show(); f.e:SetFocus()
end
function T.altAsk() note(C.me(), {}, GRAY .. "Who is your raider? Only on this PC, nobody sees it. Empty = this is not an alt.|r", (C.db().altHere or {})[C.me()], function(t) local ok, why = T.mainSet(t); if not ok then C.say(why) end; U.draw() end) end
-- a note on a line of the guild bank
function U.note(x) local what = x.i == 0 and T.gold(x.c) or (x.c > 1 and x.c .. "x " or "") .. (T.name(x.i) or "item " .. x.i); note(x.n, x, GRAY .. (x.k == "in" and "Where did it come from? |r" or "What was it for? |r") .. WHITE .. x.n .. ", " .. what .. "|r" .. GRAY .. ". Everyone sees it.|r", x.note and x.note.t, function(t) T.bankNote(x, t) end) end
function T.metShow(n) if not win or not win:IsShown() then T.toggle() end; if win and win:IsShown() and T.met()[n] then U.go("met"); U.open(function() return P.metOne(n) end) end end
function P.metOne(n)
  local m = T.met()[n]; if not m then return {{t = "note", note = n .. " is not in your list anymore."}} end
  local function row(name, sub, r, fn) return {name = name, sub = sub, r = r, click = function() fn(); U.draw() end, plain = true, cells = {WHITE .. name .. "|r", GRAY .. sub .. "|r", r}} end; local on = GOOD .. "yes|r"
  return {{t = "hero", title = C.classed(n, m.c), sub = m.k .. (m.k == 1 and " run" or " runs") .. " together, last " .. (m.w or "?") .. ", " .. date2(m.at) .. (m.g and ", guild" or "")}, {t = "list", title = "Only you see this", rows = {
    row("Cool", "Would run with them again", m.mark == "good" and on or "", function() m.mark = m.mark ~= "good" and "good" or nil end), row("Avoid", "You get a line in your chat when you group with them", m.mark == "bad" and on or "", function() m.mark = m.mark ~= "bad" and "bad" or nil end), row("Ninja looter", "A pop-up with a sound when they are in your group", m.mark == "ninja" and WARN .. "yes|r" or "", function() m.mark = m.mark ~= "ninja" and "ninja" or nil end),
    row("Note", m.note or "Nothing written yet", ACCENT .. (m.note and "change|r" or "write|r"), function() note(n, m) end), row("Forget", "Takes them off your list", ACCENT .. "forget|r", function() T.met()[n] = nil; stack, mid.sel = {}, nil end)}}}
end
function P.metRows(l, few, title)
  local rows = {}; for i = 1, math.min(few, #l) do local n, m = l[i].n, l[i].m; rows[i] = {name = C.classed(n, m.c), sub = m.note or (m.w or "") .. (m.g and ", guild" or ""), r = T.metWord(m), rsub = date2(m.at), click = function() U.open(function() return P.metOne(n) end) end, cells = {C.classed(n, m.c), T.metWord(m), WHITE .. (m.note or "") .. "|r", GRAY .. (m.w or "") .. "|r", GRAY .. date("%m/%d", m.at) .. "|r"}} end
  if #l > few then rows[#rows + 1] = {name = ACCENT .. "See all|r", r = GRAY .. #l .. " people|r", click = function() U.open(function() return P.metAll() end) end, cells = {ACCENT .. "see all " .. #l .. "|r"}} end
  return {t = "list", title = title, right = "only you see this", cols = {{"Who", w = 190}, {"Mark", w = 70}, {"Your note", w = 240}, {"Last run", w = 170}, {"Date", w = 88, right = true}}, rows = rows}
end
function P.metAll()
  local l, marked, rest = T.metList(), {}, {}; for _, x in ipairs(l) do if x.m.mark or x.m.note then marked[#marked + 1] = x else rest[#rest + 1] = x end end
  local parts = {{t = "hero", title = "People you ran with", sub = #l .. (#l == 1 and " person" or " people") .. " from your dungeons. Only on your PC, never shared."}}
  if #marked > 0 then parts[#parts + 1] = P.metRows(marked, 5000, "Marked by you") end; if #rest > 0 then parts[#parts + 1] = P.metRows(rest, 5000, "Everyone else") end; if #l == 0 then parts[2] = {t = "note", note = "Nobody yet. Everyone in your next dungeon shows up here."} end; return parts
end
-- potions, flasks, food and what they cost
function T.usedRow()
  local l, n, c = T.usedList(); local n1, c1 = T.usedIn(1); local n7, c7 = T.usedIn(7); local go = function() U.open(T.usedPage) end
  local function row(name, k, gold) return {name = name, sub = k .. (k == 1 and " used" or " used"), r = WHITE .. T.gold(gold) .. "|r", click = go, cells = {WHITE .. name .. "|r", k .. " used", WHITE .. T.gold(gold) .. "|r"}} end
  local rows = n == 0 and {{name = "Nothing yet", sub = "Counts from now on: potions, flasks, food, oils", plain = true, cells = {GRAY .. "nothing yet, counts from now on|r"}}} or {row("Tonight", n1, c1), row("Last 7 days", n7, c7), row("All together", n, c)}
  if l[1] then local x = l[1]; local name = item(x.id, T.name(x.id) or "item " .. x.id); rows[#rows + 1] = {icon = T.itemIcon(x.id), name = name, sub = "your biggest one, " .. x.n .. "x", r = WHITE .. T.gold(x.c) .. "|r", click = go, cells = {name, x.n .. "x, your biggest one", WHITE .. T.gold(x.c) .. "|r"}} end
  return {t = "list", title = "What I use up", right = "only on your PC", rows = rows}
end
-- the raid's side of it: everybody's, from this copy's own raid records
function T.usedPills() local p, l = {}, {{"Me"}, {"Our raiders", "guild"}, {"Boss pulls", "pulls"}}; if T.watching() then l[4] = {"Right now", "now"} elseif T.usedTab == "now" then T.usedTab = nil end
  for i, x in ipairs(l) do p[i] = {t = x[1], on = T.usedTab == x[2], fn = function() T.usedTab = x[2]; U.draw() end} end; return {t = "pills", pills = p} end
function T.usedText(l, most) local o = {}; for i, y in ipairs(l) do if i <= most then o[i] = (y[2] > 1 and y[2] .. "x " or "") .. y[1] end end; return table.concat(o, ", ") .. (#l > most and " and " .. #l - most .. " more" or "") end
function T.usedName(n, c) local g = T.roster(); return C.classed(n, C.classOf(n) or c) .. (n == C.me() and GRAY .. " (you)|r" or next(g) and not g[n] and GRAY .. "  pug|r" or "") end
function T.usedOpen(n) return function() U.open(function() return T.usedPerson(n) end) end end
function T.usedItem(id) return id and function() U.open(function() return P.ah(id) end) end or nil end      -- the item's own page: price, chart, where it comes from
function T.usedOn(n)
  if not T.watching() then return end; for _, x in ipairs(T.conNow()) do if x.n == n then local rows = {}; local function row(a, r, id) rows[#rows + 1] = {name = a, r = r, icon = id and T.itemIcon(id) or nil, link = id and "item:" .. id or nil, click = T.usedItem(id), plain = not id or nil, cells = {WHITE .. a .. "|r", "", r}} end
    if x.far then row("Too far away or dead", GRAY .. "?|r") else for _, y in ipairs(x.on) do row(y[1], y[2] > 0 and WHITE .. T.gold(y[2]) .. "|r" or GRAY .. "no price|r", select(2, T.useItem(y[1]))) end; if x.none then row("Flask or elixir", WARN .. "none|r") end; row("Food", x.food and GOOD .. "yes|r" or WARN .. "none|r") end
    return {t = "list", title = "On right now", rows = rows} end end
end
function T.usedPerson(n)
  T.onPage = "used"; local _, by = T.conPeople(); local my = by[C.me()] and C.me() or T.mainOf() or C.me(); local x, m = by[n], n ~= my and by[my] or nil; if not x or x.pulls == 0 then return {{t = "hero", title = T.usedName(n), sub = "No boss pull with you in the last 30 days"}, T.usedOn(n)} end; local rows, mine = {}, {}; for _, y in ipairs(m and m.items or {}) do mine[y[1]] = y[2] end
  for i, y in ipairs(x.items) do if i <= 20 then local you = m and (mine[y[1]] and "you " .. mine[y[1]] .. "x" or "you none") or ""; local _, id = T.useItem(y[1]); local r = y[3] > 0 and WHITE .. T.gold(y[3]) .. "|r" or GRAY .. "no price|r"; rows[i] = {icon = id and T.itemIcon(id) or nil, name = WHITE .. y[1] .. "|r", sub = y[2] .. "x" .. (you ~= "" and ", " .. you or ""), r = r, link = id and "item:" .. id or nil, click = T.usedItem(id), plain = not id or nil, cells = {WHITE .. y[1] .. "|r", y[2] .. "x", GRAY .. you .. "|r", r}} end end
  local function num2(k, w) return {WHITE .. T.gold(x[k]) .. "|r", w .. (m and ", you " .. T.gold(m[k]) or "")} end
  return {{t = "hero", title = T.usedName(n), sub = x.pulls .. (x.pulls == 1 and " boss pull" or " boss pulls") .. " on " .. x.nights .. (x.nights == 1 and " raid night" or " raid nights") .. " with you", btn = T.roster()[n] and {"Profile", function() U.open(function() return P.person(n) end) end, 90} or nil}, {t = "nums", nums = {num2("avg", "A boss pull"), num2("night", "A raid night"), num2("c7", "Last 7 days")}}, T.usedOn(n) or {t = "note", h = 4, note = ""},
    #rows > 0 and {t = "list", title = "What they used", right = "30 days, at today's auction prices", cols = {{"What", w = 320}, {"How often", w = 120}, {"", w = 160}, {"", w = 158, right = true}}, rows = rows} or nil}
end
function T.usedPull(t)
  T.onPage = "used"; local p; for _, x in ipairs(T.conPulls()) do if x.t == t then p = x end end; if not p then return {{t = "note", h = 40, note = "This pull isn't here any more."}} end; local rows, n = {}, 0
  for i, x in ipairs(p.who) do if #x.used > 0 then n = n + 1 end; local nm = T.usedName(x.n); local s = T.usedText(x.used, 5) .. (#x.on > 0 and (#x.used > 0 and ", " or "") .. "still on: " .. table.concat(x.on, ", ") or ""); local r = x.c > 0 and WHITE .. T.gold(x.c) .. "|r" or GRAY .. (#x.used > 0 and "no price" or "nothing new") .. "|r"; rows[i] = {name = nm, sub = s, r = r, wide = 120, tip = {nm, s}, click = T.usedOpen(x.n), cells = {nm, GRAY .. s .. "|r", r}} end
  return {{t = "hero", title = p.b, sub = "Pull " .. p.k .. (p.ok and ", killed" or ", wipe") .. ". " .. date2(p.t) .. ", " .. date("%H:%M", p.t)}, {t = "nums", nums = {{WHITE .. T.gold(p.c) .. "|r", "Everybody together"}, {WHITE .. n .. "|r", "used something new"}, {WHITE .. T.gold(math.floor(p.c / math.max(1, #p.who))) .. "|r", "Each, on average"}}},
    {t = "list", title = "Who used what", right = "at today's auction prices", cols = {{"Who", w = 190}, {"", w = 450}, {"", w = 118, right = true}}, rows = rows}, {t = "note", h = 60, note = "A flask costs once in two hours, an elixir once in half an hour. Potions, runes and tea of people without the addon are usually hidden from us, their flask and elixirs aren't."}}
end
function T.usedPulls()
  local l, rows = T.conPulls(), {}; if #l.want > 0 then T.askPrices(l.want) end; for i, p in ipairs(l) do if i <= 30 then local s = "Pull " .. p.k .. (p.ok and ", killed, " or ", wipe, ") .. date2(p.t) .. ", " .. date("%H:%M", p.t); local w, r = #p.who .. " people", WHITE .. T.gold(p.c) .. "|r"; local nm = (p.ok and GOOD or WHITE) .. p.b .. "|r"; rows[i] = {name = nm, sub = s, r = r, rsub = w, click = function() U.open(function() return T.usedPull(p.t) end) end, cells = {nm, GRAY .. s .. "|r", GRAY .. w .. "|r", r}} end end
  return {{t = "hero", title = "What we use up", sub = "Every boss pull you were in, with what people used and what it cost"}, T.usedPills(), #rows > 0 and {t = "list", title = "The last boss pulls", right = "click one to see who used what", cols = {{"Boss", w = 220}, {"", w = 290}, {"", w = 120}, {"", w = 128, right = true}}, rows = rows} or {t = "note", h = 44, note = "Nothing yet. It starts with your next guild raid."}}
end
function T.usedGuild()
  local all, g, l, rows, place = T.conPeople(), T.roster(), {}, {}, nil; for _, x in ipairs(all) do if g[x.n] and x.pulls >= 5 then l[#l + 1] = x end end; for i, x in ipairs(l) do if x.n == C.me() then place = i end; if i <= 10 then local nm = GOLD .. i .. "|r  " .. T.usedName(x.n); local s, p = x.items[1] and "most on " .. x.items[1][1] or "", T.gold(x.night) .. " a night"; local r = WHITE .. T.gold(x.avg) .. "|r" .. GRAY .. " a pull|r"; rows[i] = {name = nm, sub = s, r = r, rsub = p, wide = 190, click = T.usedOpen(x.n), cells = {nm, GRAY .. s .. "|r", GRAY .. p .. "|r", r}} end end
  return {{t = "hero", title = "What we use up", sub = "On average, in the raids you were in" .. (place and ". You're number " .. place or "")}, T.usedPills(), #rows > 0 and {t = "list", title = "Top 10, gold per boss pull", right = "click one to compare", cols = {{"Who", w = 220}, {"", w = 260}, {"A raid night", w = 139, right = true}, {"", w = 139, right = true}}, rows = rows} or {t = "note", h = 44, note = "Nothing yet. It takes five boss pulls in a guild raid."},
    {t = "note", h = 60, note = "Looking for somebody else? Open their profile, or a boss pull. Mana users need more, so compare with your own class. Bragging rights only, it has nothing to do with loot."}}
end
function T.usedNow()
  T.onPage = "used"; local see, l, rows, ready, far = T.deSee(), T.conNow(), {}, 0, 0; for _, x in ipairs(l) do if x.far then far = far + 1 elseif not x.none and x.food then ready = ready + 1 end end; table.sort(l, function(a, b) if see then local p, q = a.far and 9 or a.none and 0 or not a.food and 1 or 2, b.far and 9 or b.none and 0 or not b.food and 1 or 2; if p ~= q then return p < q end; if a.c ~= b.c then return a.c > b.c end end; return a.n < b.n end)
  for _, x in ipairs(l) do do local o = {}; for i, y in ipairs(x.on) do o[i] = y[1] .. (y[2] > 0 and " " .. T.gold(y[2]) or "") end; if x.food then o[#o + 1] = "food" end; local s = x.far and "too far away or dead" or #o > 0 and table.concat(o, ", ") or (see or x.n == C.me()) and "nothing on right now" or "click to look"; local open2 = see or x.n == C.me(); local r = x.far and GRAY .. "?|r" or open2 and x.none and WARN .. "no flask or elixir|r" or open2 and not x.food and WARN .. "no food|r" or x.c > 0 and WHITE .. T.gold(x.c) .. "|r" or ""; local nm = T.usedName(x.n, x.k); rows[#rows + 1] = {name = nm, sub = s, r = r, wide = 150, click = T.usedOpen(x.n), cells = {nm, GRAY .. s .. "|r", r}} end end
  return {{t = "hero", title = "What's on us right now", sub = see and ready .. " of " .. #l - far .. " have a flask or elixir and food" .. (far > 0 and ", " .. far .. " too far away or dead" or "") or "Flasks, elixirs and food, from A to Z, with today's auction price", btn = see and {"Tell the raid", T.tellBuffs, 110} or nil}, T.usedPills(), {t = "list", title = "Everybody here, guests too", right = "it looks between fights, a few people per second", cols = {{"Who", w = 200}, {"", w = 420}, {"", w = 138, right = true}}, rows = rows}, see and {t = "note", h = 30, note = "Everybody in the raid can look up anybody, one by one. Officers and the raid leader get it sorted, with who misses something on top."} or nil}
end
function T.usedPage()
  if T.usedTab == "now" and T.watching() then return T.usedNow() elseif T.usedTab == "guild" then T.onPage = "used"; return T.usedGuild() elseif T.usedTab == "pulls" then T.onPage = "used"; return T.usedPulls() end; local my = select(2, T.conPeople())[C.me()]
  T.onPage = "used"; local want = T.usedFill(); if #want > 0 then T.askPrices(want) end; local asking = #want > 0 and not T.ahAlone() and T.askingList()
  local l, n, c, no = T.usedList(); local rows = {}; local function gold(v, late) return (late and "~" or "") .. T.gold(v) end; local any = false
  for i, x in ipairs(l) do any = any or x.g; local name = item(x.id, T.name(x.id) or "item " .. x.id); local r = x.c > 0 and WHITE .. gold(x.c, x.g) .. "|r" or GRAY .. (asking and "asking..." or "no price yet") .. "|r"; rows[i] = {icon = T.itemIcon(x.id), name = name, sub = "used " .. x.n .. (x.n == 1 and " time" or " times") .. ", last " .. date2(x.t), r = r, link = "item:" .. x.id, click = T.usedItem(x.id), cells = {name, x.n .. "x", GRAY .. date2(x.t) .. "|r", r}} end
  if #rows == 0 then return {{t = "hero", title = "What I use up", sub = "Nothing yet. It counts from now on."}, T.usedPills()} end; local n1, c1, g1 = T.usedIn(1); local n7, c7, g7 = T.usedIn(7)
  local why = no == 0 and "" or asking and " Asking the guild for the missing prices, give it a few seconds." or T.ahAlone() and " " .. no .. " have no price yet. You don't share auction prices (Settings), so the guild can't help with theirs." or " " .. no .. " have no price yet. It asks the guild again every time you open this page. Things you can't sell stay without one."
  return {{t = "hero", title = "What I use up", sub = "Since " .. date2(T.uses().start) .. ". Everything, also outside of raids. This page is only on your PC"}, T.usedPills(), {t = "nums", nums = {{gold(c1, g1), "tonight"}, {gold(c7, g7), "last 7 days"}, my and my.pulls > 0 and {T.gold(my.night), "a raid night, on average"} or {gold(c, any), "all together"}, my and my.pulls > 0 and {T.gold(my.avg), "a boss pull, on average"} or {tostring(n), "things used"}}}, {t = "list", title = "Most expensive first", right = "auction price when you used it" .. (any and ", ~ = a later price" or ""), cols = {{"What", w = 330}, {"How often", w = 120}, {"Last", w = 150}, {"", w = 158, right = true}}, rows = rows},
    {t = "note", h = 60, note = GRAY .. "Prices come from your own auction house scan, or a guildie's. You don't need anything extra for it. What you made or got for free counts at that price too." .. why .. "|r"}}
end
-- the two lists that are only yours
function P.yours()
  local _, full = T.specOf(C.me()); local rows, n = {}, #T.metList(); if full and T.bis() then local got, all = T.haveOf(full); rows[1] = {name = "Your BiS list", sub = full, r = WHITE .. got .. " of " .. all .. "|r", click = function() U.open(function() return P.bis(full) end) end, cells = {WHITE .. "Your BiS list|r", GRAY .. full .. "|r", GOLD .. got .. " of " .. all .. "|r"}} end
  rows[#rows + 1] = {name = "People you ran with", sub = "Mark them cool, avoid or ninja looter, and write a note", r = WHITE .. n .. "|r", click = function() U.open(P.metAll) end, cells = {WHITE .. "People you ran with|r", GRAY .. "mark them cool or avoid, and write a note|r", GOLD .. n .. "|r"}}
  return {t = "list", title = "Only you see this", rows = rows}
end
-- crafters whose recipes are not known yet, so a search can't find them
function P.silent(few, letter)
  local l, rows = T.silent(letter), {}; if #l == 0 then return end
  for i = 1, math.min(few, #l) do local x = l[i]; rows[i] = {dot = x.on and true or false, name = C.classed(x.n, x.c), sub = x.job .. ", " .. x.why, plain = true, btn = x.on and x.n ~= C.me() and {"Whisper", function() whisper(x.raw or x.n) end} or nil, cells = {"", C.classed(x.n, x.c), WHITE .. x.job .. "|r", GRAY .. x.why .. "|r", x.on and x.n ~= C.me() and ACCENT .. "whisper|r" or ""}} end
  if #l > few then rows[#rows + 1] = {name = ACCENT .. "See all|r", r = GRAY .. #l .. "|r", click = function() U.open(function() return {{t = "hero", title = "Recipes not shared yet", sub = "They need version 0.16 or newer, and have to open their profession window once."}, P.silent(5000, letter)} end) end, cells = {"", ACCENT .. "see all " .. #l .. "|r"}} end
  return {t = "list", title = letter and "Might know it too" or "Recipes not shared yet", right = letter and "recipes not shared yet" or "the search can't find these", cols = {{"", w = 24}, {"Who", w = 180}, {"Profession", w = 140}, {"Why", w = 270}, {"", w = 144, right = true}}, rows = rows}
end
local ABOUT = {
  {"Everybody in the guild with the addon sees",
    {"Your character", "class, spec and talent points per tree, level, item level (now and your best), gear, enchants, durability, professions, the recipes you know and what they need, raid lockouts, how often you killed each boss, and which addon version you have"},
    {"Your weekly", "the weekly dungeon quest, which of its dungeons you did, and what came out of your weekly box and what it was worth at the auction house. Turn the box off and you don't see the others' either"},
    {"Our raids", "bosses, who was there, who got which drop, trades and disenchants of raid drops, damage, healing and deaths. While a raid is running: bosses down and wipes"},
    {"Auction prices", "your last Auctionator price, how many were up and the last 7 days, for one item at a time when somebody asks. Turn it off and you only see your own"},
    {"Parses", "they come from our public Warcraft Logs, pasted by one of us. You see your own, and the orange and pink ones of everybody"},
    {"Guild bank", "what went in and what was taken out, repairs too: who, what and how much, from the game's own bank log, with the officers' notes. Read when an officer opens the guild bank. It isn't deleted, and officers copy it to the archive on uncapped.win, where only logged-in raiders see it"},
    {"Pointless numbers", "from your Statistics page, plus steps, jumps, emotes and conjured waters you trade away, counted here, and a few small surprises you ran into. You can stop sharing on that page"},
    {"Best parses", "on a person's page everybody in the guild sees their best parse per boss in our raids. It comes from our public Warcraft Logs"},
    {"PvP", "your PvP rank and when you reached it, today's honorable kills and the place with the most of them, today's battlegrounds and wins, which weekly PvP quest you're on, and which guildmates are in your group when you queue for a battleground or play one, so people see who plays together. Together with the pointless numbers and off with the same button. When you pick something in Want company?, your guildmates see that for two hours at most, or until you log out"},
    {"Duel tournaments", "the ones you host: name, prize, who plays, and the results. When you stand close to a duel of a tournament, your copy tells who won. For your own duels also how long it took, how much health you had left, and engineering, potions or bandages that the host doesn't allow (yours and your opponent's), only to the host"},
    {"Attunement", "only if you say yes: if the Drakefire Amulet (Onyxia), the Seal of Ascension (UBRS) and the Brooch of the Wardens (Barrow Deeps) are with you, in your bank or neither. Off until you turn it on, on the Attunement page or in Settings"},
    {"Soft reserves", "that you are locked in, and for which raid. Never what you picked. That shows after the lock, with the final list"},
    {"Level 60", "that you reached it, for one day"},
    {"The weekly dungeon quest", "that you finished its dungeons, when, and which guildmates were in your group. For one day. Off with Weekly quest in Settings"},
    {"If you fill it in", "who your raider is, when you play an alt. It never fills itself in"},
    {"When you search", "the item goes to the guild's copies, to ask for its price, where it drops or what a recipe needs. They don't see why you ask"}},
  {"Only officers and raid leaders see (the Command center)",
    {"What they see about you", "you see the same page: Overview, My raid check. Nobody but you and officers can open it"},
    {"Everybody added up", "most of the raid numbers are in our public Warcraft Logs too, one raid at a time. Officers see them added up over many raids, for everybody, next to flasks, attendance and loot. The logs alone don't show it like that"},
    {"For disenchant", "when an officer or the raid leader marks a raid drop for disenchant, or confirms who keeps it, the raid's copies hear which item and who holds it. After the raid it goes to the guild's copies instead. For disenchant doesn't count as a win for that person"},
    {"Raid loot afterwards", "if something you won in our raids was later traded, sold to a vendor or disenchanted. Your copy tells an officer's copy. Only items from our own raids, never from a pug. You see your own list in Overview"},
    {"Performance", "who is often at the bottom in damage, healing or parses, who dies a lot, and who often has no flask. It needs several raids, one bad night never shows"},
    {"Attendance", "who came to our raids in the last 10 weeks, and which misses an officer excused"},
    {"Who plays what", "in a guild raid, officers' and the raid leader's copies look at the talents of people without the addon, like with Inspect. It stays on their PC until they log out. It's only there to notice a wrong spec on the roster"},
    {"Roll window (in testing)", "when the loot master turns it on for a raid, your copy tells the raid that the window opened, and if you pass. A roll is the game's own and only happens when you press it. The loot master's copy keeps who was asked, rolls and passes. It never hands an item over"},
    {"Your soft reserve picks (beta test)", "what you paste with Copy my picks stays on your PC. Your addon compares it with the final list from the website"},
    {"Soft reserve bonus", "+20 for every time somebody else got your reserved item. The website counts it from our raids, it comes with the soft reserve list and the raid times. Everybody in the guild sees who has how much on which item"},
    {"Soft reserve test", "when soft reserves are tried out for a real raid, only officers' copies get that list. They see what would have been different. It changes nobody's place in line"},
    {"Raid buffs", "who has Fortitude, Mark of the Wild, Intellect, Spirit and blessings on right now. Anybody in the raid can see that in the game too. It isn't saved"},
    {"Flasks and food", "added up over the raids: who had none before a pull. Everybody can see the same about themselves, and in the raid what everybody has on right now"},
    {"Who joined and who left", "from the game's own guild log and the guild list: who, when, who invited or removed them. It stays on the officer's PC, nothing is sent"},
    {"The guild list", "an officer's copy saves it from the game for the website: name, rank, level, class, last online, professions. No notes, no zones"}},
  {"Why we look at raid loot after the raid",
    {"The short answer", "raid is a team sport, not a personal farming device"},
    {"The long answer", "when you win an item, somebody else didn't. A whole raid gave up its evening for that drop. If it goes to a vendor for a few gold, or turns into a crystal you sell, the person who would have worn it went home without it"},
    {"What we look for", "loot handed to a friend after the raid, and loot that was only won to sell or disenchant it. The same goes for officers"},
    {"What we don't care about", "you got an upgrade and disenchanted the old piece. That's normal. If something looks odd, an officer asks you first"}},
  {"Your raid gets",
    {"After a boss", "which potions and runes you used, and if your weapon had an oil or stone. Together with the flasks, elixirs and food that everybody in the raid can see on everybody, guests too, this makes What I use up, Boss pulls: who used what, and today's auction price for it. The same stands in our public Warcraft Logs. When you disenchant a raid drop: what came out, and your last Auctionator price for it"}},
  {"Only on your PC, never sent",
    {"Your dungeons", "bosses, loot, rolls, damage and healing, and who was in the group. Only practice runs are shared"},
    {"People you ran with", "their names, your marks (cool, avoid, ninja looter), and your notes"},
    {"Raid details", "every /roll (only the winning one is shared with the drop), and who looted which green or blue"},
    {"What you use up", "your potions, flasks, food and oils: how often, and what they cost at the auction house. For a missing price it asks the guild about the item, not how many you used"},
    {"The rest", "your watchlist, your crafting cooldowns, who your raider is when you say so on Connect Discord, and which items from the BiS list are in your bags or bank"}},
  {"Good to know",
    {"Your bags", "it looks for five things: items from the BiS list, loot from our raids, potions you used on a boss, what came out of the weekly box, and the three attunement items. Nothing else in there is saved or sent"},
    {"Never", "your whispers, what people write in chat, or your mail. It only reads the game's own lines about loot and /roll"},
    {"Test results", "what the game lets the addon read, like the name of a creature you target or what killed you, and which pages open slowly. Mostly on officers' copies. Gone with every new version"},
    {"Small things", "your settings, and when some of the sounds last played. Only on your PC"},
    {"It doesn't act for you", "no clicking, trading or writing in chat by itself. Four exceptions: in a practice run the loot master's copy gives the item to whoever won the roll, and when an officer or the raid leader presses Tell the raid, the missing buffs go to raid chat, and when you press Welcome on the Links page, one line with our links goes to guild chat, and when you press Ask the guild in the search, your question does"},
    {"No locks on files", "the pages decide who sees what. But somebody who opens their own addon file on their PC could also find more of it, like flasks of others"},
    {"The website", "gets nothing from this addon by itself, only what somebody uploads there by hand: bosses, who was there, drops who has them, the guild bank log, and for guild members at level 60: class, rank, addon version, spec, item level and professions. Never who is online or when, never alts. Officers see there when a spec doesn't match the roster. The site also reads Blizzard's armory and our public Warcraft Logs, those are open to everybody"},
    {"Turn it all off", "Settings, This character. Then it saves nothing and sends nothing"}},
}
function P.about()
  local rows = {{t = "hero", title = "What it saves and shares", sub = "All of it, version " .. C.VERSION}}
  for _, g in ipairs(ABOUT) do rows[#rows + 1] = {t = "note", h = 30, note = ACCENT .. g[1] .. "|r"}; for i = 2, #g do local x = g[i]; rows[#rows + 1] = {t = "note", h = 12 + 17 * math.ceil((#x[1] + #x[2] + 3) / 118), note = WHITE .. x[1] .. ": |r" .. GRAY .. x[2] .. ".|r"} end end; return rows
end
-- items you farm or want to buy, with the guild's newest price
function P.watch(few)
  local l, rows = C.db().watch or {}, {}; if #l > 0 then T.askPrices(l) end
  for i, id in ipairs(l) do if i <= few then local n = T.name(id); if not n then pcall(C_Item.RequestLoadItemDataByID, id) end; local all, lo, hi = T.prices(id); local x = all[1]
    local cheap, dear = x and lo and hi > lo * 1.1 and x.p <= lo * 1.05, x and lo and hi > lo * 1.1 and x.p >= hi * 0.95; local week = lo and (lo == hi and T.gold(lo) or T.gold(lo) .. " to " .. T.gold(hi)) or nil
    local price = x and GOLD .. T.gold(x.p) .. "|r" or GRAY .. (T.askingList() and "asking..." or "no price yet") .. "|r"; local when = x and dayText(x.d) .. (x.n ~= C.me() and ", " .. x.n or ", you") or ""; local word = cheap and GOOD .. "low this week|r" or dear and WARN .. "high this week|r" or ""
    rows[i] = {name = item(id, n or "item " .. id), icon = T.itemIcon(id), sub = week and "7 days: " .. week or "No prices from this week", r = price .. (word ~= "" and "  " .. word or ""), rsub = when, wide = 250, link = "item:" .. id, del = function() T.watch(id); C.say((n or "Item " .. id) .. " is off your watchlist."); U.draw() end, delTip = "Take it off your watchlist", click = function() U.open(function() return P.ah(id) end) end, cells = {item(id, n or "item " .. id), price, word, GRAY .. (week or "") .. "|r", GRAY .. when .. "|r"}} end end
  if #l > few then rows[#rows + 1] = {name = ACCENT .. "See all|r", r = GRAY .. #l .. "|r", click = function() U.open(function() return {{t = "hero", title = "Watchlist", sub = "Items you farm or want to buy. Only you see it."}, P.watch(40)} end) end, cells = {ACCENT .. "see all " .. #l .. "|r"}} end
  if #l == 0 then rows[1] = {name = "Nothing yet", sub = "Search an item, open its price and press Watch. For things you farm or want to buy", plain = true, cells = {GRAY .. "search an item, open its price and press Watch|r"}} end
  if #l > 0 and few < 40 then rows[#rows + 1] = {name = ACCENT .. "+ Add an item|r", r = GRAY .. "search it, open its price, press Watch|r", wide = 300, plain = true, click = function() box:SetFocus() end, cells = {ACCENT .. "+ add an item|r"}} end
  return {t = "list", title = "Watchlist", right = "newest guild price, only you see this list", cols = {{"Item", w = 210}, {"Price", w = 90}, {"", w = 110}, {"7 days", w = 170}, {"Scanned", w = 178, right = true}}, rows = rows}
end
-- your own parses. Everybody sees only their own here
local function word(p) return p >= 99 and "wow" or p >= 95 and "amazing" or p >= 75 and "great" or p >= 50 and "better than most" or p >= 25 and "okay" or "room to grow" end
function P.parses()
  local who = T.parseWho(); local l, parts = T.parsesOf(who), {{t = "hero", title = "Your parses", sub = (who ~= C.me() and who .. ". " or "") .. "From Warcraft Logs, our guild raids. Others see your best one per boss."}}
  parts[2] = {t = "note", h = 44, note = "A parse compares you with everybody who plays your spec on that boss. 50 is the middle, 99 is the very top. Healers get healing parses, damage gets damage parses. Tanks get damage parses too, but only against other tanks of their spec."}
  for _, x in ipairs(l) do local rows = {}; table.sort(x.list, function(a, b) if a.p ~= b.p then return a.p > b.p end; return a.boss < b.boss end); for i, y in ipairs(x.list) do local v = T.parseColor(y.p) .. y.p .. "|r"; rows[i] = {name = y.boss, r = v .. GRAY .. "  " .. word(y.p) .. "|r", plain = true, cells = {WHITE .. y.boss .. "|r", GRAY .. word(y.p) .. "|r", v}} end
    parts[#parts + 1] = {t = "list", title = x.raid .. ", " .. date2(x.start), right = "average " .. x.avg, cols = {{"Boss", w = 330}, {"", w = 270}, {"Parse", w = 158, right = true}}, rows = rows} end
  if #l == 0 then parts[#parts + 1] = {t = "note", h = 60, note = "No parses for " .. who .. " yet. They show up after a raider pastes the code from uncapped.win. On an alt, tell the addon who your raider is: Settings, This is my alt."} end; return parts
end
local function parseRow() local l = T.parsesOf(T.parseWho()); local rows = {}
  for i = 1, math.min(3, #l) do local x = l[i]; local v = T.parseColor(x.avg) .. x.avg .. "|r"; rows[i] = {name = x.raid, sub = date2(x.start) .. ", best: " .. x.best.boss .. " " .. x.best.p, r = v .. GRAY .. " average|r", click = function() U.open(P.parses) end, cells = {WHITE .. x.raid .. "|r", GRAY .. date2(x.start) .. "|r", GRAY .. "best: " .. x.best.boss .. "|r " .. T.parseColor(x.best.p) .. x.best.p .. "|r", v}} end
  return #rows > 0 and {t = "list", title = "Your parses", right = "from Warcraft Logs, only you see this", cols = {{"Raid", w = 200}, {"", w = 120}, {"", w = 320}, {"Average", w = 118, right = true}}, rows = rows} or nil end
local weekRows
-- the weekly quest: its name, the three dungeons, and a button when somebody in the group could use it
local function openWeek() U.open(P.weekly) end
function T.wkOpen() if not UncappedAddonWindow or not UncappedAddonWindow:IsShown() then T.toggle() end; openWeek() end
-- Undermine Satchel: what was in yours
local VAL = {[0] = GRAY, GRAY, WHITE, ACCENT, GOLD}
local function mats(l) local o = {}; for _, y in ipairs(l) do local n = T.name(y[1]) or y[3]; if not n then pcall(C_Item.RequestLoadItemDataByID, y[1]) end; o[#o + 1] = y[2] .. " " .. (n or "item " .. y[1]) end; return table.concat(o, ", ") end
local function scoreText(n) local o = {}; for i, x in ipairs(T.TREASURE) do o[i] = (n[i] > 0 and VAL[i] or GRAY) .. n[i] .. "x " .. x[1] .. "|r" end; return table.concat(o, GRAY .. "  ·  |r") end
local function boxList()
  local l, rows = T.boxes(), {}; for i = 1, math.min(5, #l) do local x = l[i]; local tr, rest = T.TREASURE[x.k], {}; local id; for _, y in ipairs(x.i) do if (y[3] or ""):lower() == tr[1]:lower() then id = y[1] else rest[#rest + 1] = y end end; local with, day = mats(rest), date("%a, %b %d", x.t)
    rows[i] = {icon = id and T.itemIcon(id) or nil, name = VAL[x.k] .. tr[1] .. "|r", sub = day .. (with ~= "" and ", with " .. with or ""), r = GOLD .. tr[2] .. T.COIN .. "|r", tip = T.boxTip(x.k), click = function() U.open(P.box) end, cells = {VAL[x.k] .. tr[1] .. "|r", GRAY .. day .. "|r", GRAY .. with .. "|r", GOLD .. tr[2] .. T.COIN .. "|r"}} end
  if #l == 0 then rows[1] = {name = "Nothing yet", sub = "Open your next Undermine Satchel and it shows up here by itself", tip = T.boxTip(), click = function() U.open(P.box) end, cells = {GRAY .. "nothing yet|r", "", GRAY .. "open your next Undermine Satchel and it shows up here|r", ""}}
  else rows[#rows + 1] = {name = "Your score", sub = scoreText(T.boxCount(l)), r = GRAY .. #l .. (#l == 1 and " box|r" or " boxes|r"), tip = T.boxTip(), click = function() U.open(P.box) end, cells = {WHITE .. "Your score|r", GRAY .. #l .. (#l == 1 and " box|r" or " boxes|r"), scoreText(T.boxCount(l)), ACCENT .. "scoreboard|r"}} end
  return {t = "list", title = "Weekly box", right = "point at one to see who got what this week", cols = {{"Treasure", w = 150}, {"Opened", w = 96}, {"", w = 422}, {"", w = 90, right = true}}, rows = rows}
end
local BCOLS = {{"Raider", w = 134}, {"Nugget", w = 58, right = true}, {"Quartz", w = 56, right = true}, {"Necklace", w = 68, right = true}, {"Ring", w = 42, right = true}, {"Treasure", w = 70, right = true}, {"Bonus", w = 74, right = true}, {"All", w = 76, right = true}, {"Last five", w = 184, right = true}}
local SHORT = {[0] = "0g", "10g", "20g", "40g", "100g"}
function P.box()
  local b = T.boxBoard(); local all, parts = {0, 0, 0, 0}, {}; for _, x in ipairs(b) do for i = 1, 4 do all[i] = all[i] + x.count[i] end end
  parts[1] = {t = "hero", title = "Weekly box", sub = "What came out of everybody's Undermine Satchel. The addon writes it down, nobody can type it in."}; if #b == 0 or hidden("box") then parts[2] = {t = "note", h = 44, note = hidden("box") and "You turned this off, so yours isn't shared and you don't see the others'. Settings turns it on." or "Nobody opened one with this version yet. Boxes from before can't be seen."}; return parts end
  parts[2] = {t = "nums", nums = {{tostring(all[4]), "Gold Rings, 100g"}, {tostring(all[3]), "Silver Necklaces, 40g"}, {tostring(all[2]), "Huge Quartz Gems, 20g"}, {tostring(all[1]), "Gold Nuggets, 10g"}}}
  local rows = {}; for i, x in ipairs(b) do local last = {}; for j, y in ipairs(x.last) do last[j] = VAL[y[2]] .. SHORT[y[2]] .. "|r" end; local n = C.classed(x.n, C.classOf(x.n)); local c = {n}; for k = 1, 4 do c[#c + 1] = (x.count[k] > 0 and VAL[k] or GRAY) .. x.count[k] .. "|r" end; local sum = (x.bonus or x.mgold or 0) + x.gold * 10000; c[6] = GOLD .. x.gold .. T.COIN .. "|r"; c[7] = (x.bonus or (x.mgold or 0) > 0) and WHITE .. T.gold(x.bonus or x.mgold) .. "|r" or GRAY .. "-|r"; c[8] = GOLD .. T.gold(sum) .. "|r"; c[9] = table.concat(last, GRAY .. " · |r")
    local tip = {n}; for _, y in ipairs(x.last) do tip[#tip + 1] = {GRAY .. date("%b %d", y[1] * 86400 + 43200) .. "|r", VAL[y[2]] .. T.TREASURE[y[2]][1] .. "|r"} end; if #x.mats > 0 then tip[#tip + 1] = GRAY .. "This week with " .. mats(x.mats) .. "|r" end
    rows[i] = {name = n, cells = c, s = {x.n, x.count[1], x.count[2], x.count[3], x.count[4], x.gold, x.bonus or x.mgold or 0, sum, x.all}, tip = tip} end
  local w = {}; for _, x in ipairs(b) do if x.week then w[#w + 1] = x end end; table.sort(w, function(p, q) if p.wgold ~= q.wgold then return p.wgold > q.wgold end; return p.n < q.n end)
  local wr = {}; for i, x in ipairs(w) do local n = C.classed(x.n, C.classOf(x.n)); local tr = VAL[x.week] .. T.TREASURE[x.week][1] .. "|r"; local pics, tip, late = {}, {n, {tr, GOLD .. T.TREASURE[x.week][2] .. T.COIN .. "|r"}}, false
    for _, y in ipairs(x.mats) do local nm = T.name(y[1]) or "item " .. y[1]; pics[#pics + 1] = WHITE .. y[2] .. "x|r |T" .. T.itemIcon(y[1]) .. ":15:15:0:0:64:64:5:59:5:59|t"; late = late or y[5]; tip[#tip + 1] = {WHITE .. y[2] .. "x " .. nm .. "|r", y[4] and GOLD .. T.gold(y[4] * y[2]) .. "|r" .. GRAY .. (y[2] > 1 and ", " .. T.gold(y[4]) .. " each" or "") .. (y[5] and ", priced later" or "") .. "|r" or GRAY .. "no price|r"} end
    local bonus = x.mgold > 0 and WHITE .. (late and "~" or "") .. T.gold(x.mgold) .. "|r" or GRAY .. "-|r"; local sum = GOLD .. (late and "~" or "") .. T.gold(x.wgold) .. "|r"
    wr[i] = {name = n .. (i == 1 and #w > 1 and GOLD .. "  best box|r" or ""), sub = T.TREASURE[x.week][1] .. (#x.mats > 0 and " and " .. mats(x.mats) or ""), r = sum, rsub = x.mgold > 0 and "bonus " .. (late and "~" or "") .. T.gold(x.mgold) or nil, wide = 130, tip = tip, plain = true, cells = {n, tr, #pics > 0 and table.concat(pics, "  ") or GRAY .. "nothing|r", bonus, sum}} end
  if #wr > 0 then parts[#parts + 1] = {t = "list", title = "This week's boxes", right = "auction price when it was opened, ~ = priced later", cols = {{"Raider", w = 150}, {"Treasure", w = 140}, {"Bonus items", w = 270}, {"Bonus", w = 98, right = true}, {"Box", w = 100, right = true}}, rows = wr} end
  parts[#parts + 1] = {t = "list", table = true, key = "box", title = "Scoreboard", right = "click a column to sort, point at a name for the days", cols = BCOLS, rows = rows}
  local bad; for _, x in ipairs(b) do if x.count[1] > 1 and (not bad or x.count[1] > bad.count[1]) then bad = x end end; if bad then parts[#parts + 1] = {t = "note", h = 30, note = "Nugget collector: " .. bad.n .. ", " .. bad.count[1] .. " Gold Nuggets."} end; return parts
end
-- who has the weekly, who doesn't, who is done
local function weekGroups(who, spots)
  local has, done, no, dark, seen = {}, {}, {}, 0, {}; local g = T.roster()
  local with, without = T.wkGroup(); local lack = {}; for _, n in ipairs(without) do lack[n] = true end      -- in my own group the game itself knows it, faster than any message
  for _, x in ipairs(who) do seen[x.n] = true; local n = C.classed(x.n, C.classOf(x.n)); local left = {}; local a, b = x.v:match("^(%d+)/(%d+)$"); local full = a and a == b; for i, p in ipairs(spots) do if x.h and x.h:sub(i, i) == "0" then left[#left + 1] = p[1] end end
    if x.v == "done" then done[#done + 1] = {name = n, r = GOOD .. "done|r", plain = true, cells = {n, "", GOOD .. "done|r"}} else local t = full and "all three done, hand it in to Pix Xizzix" or #left > 0 and "still needs " .. table.concat(left, ", ") or not x.h and "older addon version, it doesn't say which ones" or ""; local r = GOLD .. x.v:gsub("/", " of ") .. "|r"; has[#has + 1] = {name = n, sub = t ~= "" and t or nil, r = r, plain = true, cells = {n, GRAY .. t .. "|r", r}} end end
  local names = {}; for n in pairs(g) do names[#names + 1] = n end; if not g[C.me()] then names[#names + 1] = C.me() end; table.sort(names, function(a, b) local x, y = g[a] and g[a].on and 1 or 0, g[b] and g[b].on and 1 or 0; if x ~= y then return x > y end; return a < b end)
  for _, n in ipairs(with) do if not seen[n] then seen[n] = true; local t = C.classed(n, C.classOf(n)); has[#has + 1] = {name = t, sub = "in your group", r = GOLD .. "has it|r", plain = true, cells = {t, GRAY .. "in your group|r", GOLD .. "has it|r"}} end end
  for _, n in ipairs(names) do if not seen[n] then local x = g[n] or {}; local c = C.db().mates[n]; local s = lack[n] and "no" or T.wkOf(n, c, x.level); if s == "no" then local t = C.classed(n, x.c or C.classOf(n)); local on = x.on or n == C.me(); no[#no + 1] = {name = t, dot = on and true or false, r = on and GOOD .. "online|r" or GRAY .. T.ago(x.ago) .. "|r", plain = true, cells = {t, "", on and GOOD .. "online|r" or GRAY .. T.ago(x.ago) .. "|r"}} elseif not s and ((x.level or 0) == 0 or x.level >= 60) then dark = dark + 1 end end end
  local cols, o = {{"Who", w = 190}, {"", w = 468}, {"", w = 100, right = true}}, {}
  if #has > 0 then o[#o + 1] = {t = "list", title = T.wkIcon(14) .. " Has it, not done yet", right = tostring(#has), cols = cols, rows = has} end
  if #no > 0 then o[#o + 1] = {t = "list", title = "Doesn't have it yet", right = tostring(#no), cols = cols, rows = no} end
  if #done > 0 then o[#o + 1] = {t = "list", title = "Done", right = tostring(#done), cols = cols, rows = done} end
  if dark > 0 then o[#o + 1] = {t = "note", h = 44, note = dark .. (dark == 1 and " level 60 character is" or " level 60 characters are") .. " not in these lists: no addon, or not online together with you since the weekly reset."} end; return o
end
local function shareRow()
  local wk, mine = T.wkNow(); local n = GetNumGroupMembers(); if not wk or not mine or C.isSecret(n) or n < 2 then return end; local _, no = T.wkGroup()
  local sub = #no > 0 and #no <= 2 and table.concat(no, " and ") .. (#no == 1 and " doesn't have it" or " don't have it") or #no > 2 and #no .. " guild members don't have it" or "All guild members here have it"
  return {name = "Share it with your group", sub = #no > 0 and GOLD .. sub .. "|r" or sub, plain = true, btn = {"Share", T.wkShare}, cells = {ACCENT .. "share it with your group|r", GRAY .. sub .. "|r", ACCENT .. "share|r"}}
end
function weekRows(q2)
  local wk, mine = T.wkNow(); local o = {}; local done = T.weekly() == "done"
  o[1] = {name = wk and "Weekly: " .. wk.name or "Weekly dungeon quest", sub = wk and not mine and not done and "Get it from Pix Xizzix, Booty Bay" or nil, r = q2, click = wk and openWeek or nil}
  if wk and not done then for i, p in ipairs(T.wkPlaces(wk)) do local have = mine and mine.have[i]; o[#o + 1] = {name = p[1], sub = p[3] ~= "" and p[3] or nil, r = have and GOOD .. "done|r" or GRAY .. "needed|r", plain = true, click = openWeek} end; o[#o + 1] = shareRow() end
  return o
end
function P.weekly()
  local wk, mine = T.wkNow(); if not wk then local o = {{t = "hero", title = "Weekly dungeon quest", sub = "Nobody with this addon has picked it up yet this week."}, {t = "note", h = 44, note = "You get it from Pix Xizzix in Booty Bay, at level 60. As soon as one of us has it, the three dungeons show up here for everybody."}}; for _, x in ipairs(weekInfo()) do o[#o + 1] = x end; return o end
  local v, who, spots = T.weekly(), T.wkGuild(), T.wkPlaces(wk); local parts = {{t = "hero", title = wk.name, sub = "Weekly dungeon quest from Pix Xizzix, Booty Bay. " .. (v == "done" and "You are done." or mine and "You have " .. v:gsub("/", " of ") .. "." or "You don't have it yet."), btn = {"Weekly box", function() U.open(P.box) end, 100}}}
  local rows = {}; for i, p in ipairs(spots) do local need, short = 0, {}; for _, x in ipairs(who) do if x.h and x.h:sub(i, i) == "0" then need = need + 1; if x.n ~= C.me() then short[#short + 1] = x.n:match("^%S+") end end end
    local st = (v == "done" or mine and mine.have[i]) and GOOD .. "done|r" or GOLD .. "needed|r"; local more = #short > 0 and "Also need it: " .. table.concat(short, ", ", 1, math.min(5, #short)) .. (#short > 5 and " +" .. #short - 5 or "") or ""
    rows[i] = {name = p[1], sub = (p[3] ~= "" and p[3] .. ": " .. p[4] or "") .. (more ~= "" and ". " .. more or ""), r = st, plain = true, cells = {WHITE .. p[1] .. "|r", GRAY .. p[3] .. "|r", GRAY .. more .. "|r", st}} end
  parts[2] = {t = "list", title = "The three dungeons", cols = {{"Where", w = 190}, {"Boss", w = 190}, {"", w = 278}, {"You", w = 100, right = true}}, rows = rows}; local sh = v ~= "done" and shareRow(); if sh then parts[#parts + 1] = {t = "list", title = "Your group", cols = {{"", w = 250}, {"", w = 408}, {"", w = 100, right = true}}, rows = {sh}} end
  for _, x in ipairs(weekGroups(who, spots)) do parts[#parts + 1] = x end; for _, x in ipairs(weekInfo()) do parts[#parts + 1] = x end; return parts
end
-- soft reserves, beta test: how it works, when they lock, are my picks in. Line.lua has the rest
function P.lock()
  T.onPage = "sr"
  local function row(i, a, b) return {name = i .. ". " .. a, sub = b, wide = 20, plain = true, cells = {WHITE .. i .. ". " .. a .. "|r", GRAY .. b .. "|r"}} end; local function say2(a, b) return {name = a, sub = b, wide = 20, plain = true, cells = {WHITE .. a .. "|r", GRAY .. b .. "|r"}} end; local cols = {{"", w = 200}, {"", w = 558}}
  local p = T.lockPart(true); p.title = "Your picks"
  return {{t = "hero", title = "Soft reserves (beta test)", sub = "This is coming for all raids. Get set up now, not on raid night. Questions? Ask an officer.", btn = {"Website", function() T.link("uncapped.win/#sr") end, 90}}, p, T.lockedPart() or {t = "note", h = 1, note = ""}, T.pityList(),
    {t = "list", title = "How to do it", cols = cols, rows = {row(1, "Connect, only once", "uncapped.win, log in with Discord, pick your character. An officer approves it"), row(2, "Pick on the website", "Hyjal 2, Barrow 2, Onyxia 1. Only items on your own list"), row(3, "Copy my picks", "press it on the website, then paste it in the search box up here. That's your receipt, and the guild sees you're locked in"), row(4, "They lock", (C.now() < 1799125140 and "Barrow this weekend: Saturday, 7:25 PM Eastern. After that: " or "") .. "Tuesday, 8:55 PM Eastern, for all raids of the week"), row(5, "Check it", "the loot master loads the final list, and your addon compares it with your receipt")}},
    {t = "list", title = "What it does", cols = cols, rows = {say2("With a reserve", "you go first within your step: BiS with a reserve, BiS, Strong with a reserve, Strong, and so on"), say2("Without one", "you can still roll, after the reserves in your step"), say2("Somebody else got it", "+20 on your next roll for that item. Starts with the raid week of January 5"), say2("Changed your mind", "change it on the website until they lock, then copy again. The website's list is the one that counts")}}}
end
T.lockPage = P.lock; T.itemPage = P.item; function T.personPage(n) return P.person(n) end
-- every dungeon and raid you beat, and how often
function P.beaten()
  local l, rows, all = T.beaten(), {}, 0; for i, x in ipairs(l) do if not x.own then all = all + x.c end; local sub = x.own and "raids with the guild, since you have the addon" or x.boss; rows[i] = {name = x.n, sub = sub, r = GOLD .. x.c .. "|r", plain = true, cells = {WHITE .. x.n .. "|r", GRAY .. sub .. "|r", GOLD .. x.c .. "|r"}} end
  if #rows == 0 then rows[1] = {name = "Nothing yet", plain = true, cells = {GRAY .. "nothing yet|r", "", ""}} end
  return {{t = "hero", title = "Places you beat", sub = all .. " dungeons and raids finished on this character. From the game's own Statistics page: how often the last boss died."}, {t = "list", cols = {{"Place", w = 300}, {"Last boss", w = 358}, {"Times", w = 100, right = true}}, rows = rows}}
end
function P.needs() P.needRaw = true; local ok, l = pcall(P.me); P.needRaw = nil; if not ok then C.save("Window: needs you", "error", C.clean(l)) end; return ok and l or {{name = GRAY .. "?|r", plain = true, cells = {GRAY .. "?|r"}}} end
function P.me()
  if not P.meRaw and not P.needRaw then T.onPage = "me" end
  local me, w = C.me(), T.week(); local name, best = T.fastest(); local c = C.unpackCard(C.myCard()); local cds, rows, side = T.cooldowns(), {}, {"Cooldowns", "", rows = {}}
  local function add2(a, b) side.rows[#side.rows + 1] = {cells = {WHITE .. a .. "|r", b}} end
  local cdRow = function(x) return {name = x.name, sub = C.classed(x.who, C.classOf(x.who)), icon = T.recipeIcon(x.id), r = x.ready and GOOD .. "Ready|r" or WHITE .. T.wait(x.left) .. "|r", plain = true} end; local allCds = cds; if #cds > 8 then local few = {}; for i = 1, 7 do few[i] = cds[i] end; cds = few end
  for _, x in ipairs(cds) do rows[#rows + 1] = cdRow(x); add2(x.name, x.ready and GOOD .. "ready|r" or WHITE .. T.wait(x.left) .. "|r") end
  local quest = C.weekText(c); local q2 = quest == "done" and GOOD .. "done|r" or quest and GOLD .. quest:gsub("/", " of ") .. "|r" or GRAY .. "not picked up|r"; add2("Weekly dungeon quest", q2)
  local locks = {}; for i = 1, GetNumSavedInstances() or 0 do local n, _, reset, _, locked, _, _, raid, _, _, bosses, done = GetSavedInstanceInfo(i); if not C.isSecret(n) and raid and locked and (reset or 0) > 0 then locks[#locks + 1] = {n, (done or 0) .. "/" .. (bosses or 0), reset}; add2(n:gsub(" Summit", ""):gsub(" Deeps", "") .. " lockout " .. (done or 0) .. "/" .. (bosses or 0), WHITE .. T.wait(reset) .. "|r") end end
  add2("Lowest durability", ((tonumber(c.du) or 100) < 40 and WARN or WHITE) .. (c.du or "?") .. "%|r")
  for _, x in ipairs(weekRows(q2)) do rows[#rows + 1] = x end; for _, x in ipairs(locks) do rows[#rows + 1] = {name = x[1] .. "  " .. GRAY .. x[2] .. "|r", r = WHITE .. T.wait(x[3]) .. "|r"} end
  local nums = {{tostring(w.dungeons), "dungeons since the reset"}, {tostring(w.bosses), "bosses since the reset"}}; if best then nums[3] = {C.clock(best), "fastest " .. name} end; if w.deaths > 0 and #nums < 3 then nums[3] = {tostring(w.deaths), "deaths since the reset"} end
  local left = {"This week", "", rows = {{cells = {WHITE .. "Dungeons|r", GOLD .. w.dungeons .. "|r"}}, {cells = {WHITE .. "Bosses down|r", GOLD .. w.bosses .. "|r"}}, {cells = {WHITE .. "Deaths|r", (w.deaths > 0 and WARN or GRAY) .. w.deaths .. "|r"}}}}; if best then left.rows[4] = {cells = {WHITE .. "Fastest " .. name .. "|r", WHITE .. C.clock(best) .. "|r"}} end
  local cd, week = {}, {}; for i, x in ipairs(rows) do if i <= #cds then cd[#cd + 1] = x else week[#week + 1] = x end end; for _, l in ipairs({cd, week}) do for _, x in ipairs(l) do x.cells = {WHITE .. x.name .. "|r", x.sub or "", x.r or x.btn and ACCENT .. x.btn[1]:lower() .. "|r"} end end
  if #allCds > #cds then cd[#cd + 1] = {name = ACCENT .. "See all|r", r = GRAY .. #allCds .. "|r", click = function() U.open(function() local l = {}; for i, x in ipairs(T.cooldowns()) do l[i] = cdRow(x); l[i].cells = {WHITE .. x.name .. "|r", l[i].sub, l[i].r} end; return {{t = "hero", title = "Cooldowns", sub = "All your characters on this PC. Never shared."}, {t = "list", cols = {{"What", w = 330}, {"Who", w = 270}, {"", w = 158, right = true}}, rows = l}} end) end, cells = {ACCENT .. "see all|r", "", GRAY .. #allCds .. "|r"}} end; if #cd == 0 then cd[1] = {name = GRAY .. "Open your profession window once|r", cells = {GRAY .. "open your profession window once|r"}} end
  local bits = {}; local function bit(k, title, r, make, go) if not hidden(k) then bits[#bits + 1] = {k = k, title = title, r = r, make = make, go = go} end end
  local t0 = "Shift-click the line on the Overview to hide it"
  if not T.justAlt() then local open2, left = false, nil; for _, x in ipairs(T.lockRows()) do if x.left > 0 then left = math.min(left or x.left, x.left); if x.st == "none" then open2 = true end elseif x.st == "diff" then open2 = true end end; local r = open2 and WARN .. "no picks yet|r" or GOOD .. "picked|r"; bit("sr", "Soft reserves", r .. (left and GRAY .. "  " .. T.wait(left) .. "|r" or ""), nil, function() U.open(T.lockPage) end); if #bits > 0 then bits[#bits].needs = open2 end end
  do local r = GRAY .. "no raid yet|r"; for _, g in ipairs(T.guildRuns()) do local x = T.lacked(g.r, me); if x then r = x.text and WARN .. "something missing|r" or GOOD .. "all good|r"; break end end; bit("check", "My raid check", r, nil, function() U.open(P.mine) end) end
  do local l = T.parsesOf(T.parseWho()); if l[1] then bit("parse", "Your parses", T.parseColor(l[1].avg) .. l[1].avg .. "|r" .. GRAY .. " average|r", nil, function() U.open(P.parses) end) end end
  do local n, cheap = #(C.db().watch or {}), 0; for _, id in ipairs(C.db().watch or {}) do local all, lo, hi = T.prices(id); local x = all[1]; if x and lo and hi > lo * 1.1 and x.p <= lo * 1.05 then cheap = cheap + 1 end end; if n > 0 then T.askPrices(C.db().watch) end; bit("watch", "Watchlist", n == 0 and GRAY .. "nothing yet|r" or cheap > 0 and GOOD .. cheap .. " low this week|r" or WHITE .. n .. (n == 1 and " item|r" or " items|r"), function() return {P.watch(39)} end) end
  local ready, one = 0, nil; for _, x in ipairs(allCds) do if x.ready then ready = ready + 1; one = one or x.name end end
  bit("cds", "Cooldowns", #allCds == 0 and GRAY .. "none seen|r" or ready > 0 and GOOD .. (ready == 1 and one or ready) .. " ready|r" or WHITE .. T.wait(allCds[1].left) .. "|r", function() return {{t = "list", title = "Cooldowns", right = "all your characters on this PC, never shared", rows = cd}} end); if ready > 0 and bits[#bits].k == "cds" then bits[#bits].needs = true end
  bit("week", "This week", WHITE .. w.bosses .. (w.bosses == 1 and " boss|r" or " bosses|r"), function() return {{t = "nums", nums = nums}, {t = "list", title = "This week", right = T.reset() and "resets in " .. T.wait(T.reset() - C.now()) or nil, rows = week}} end)
  do local n7 = T.usedIn(7); bit("used", "What I use up", n7 > 0 and WHITE .. n7 .. " this week|r" or GRAY .. "nothing yet|r", nil, function() U.open(T.usedPage) end) end
  do local n = #T.boxes(); bit("box", "Weekly box", n > 0 and WHITE .. n .. (n == 1 and " box|r" or " boxes|r") or GRAY .. "nothing yet|r", function() return {boxList()} end) end
  do local l = myLoot(50); local n = l.rows[1] and strip(l.rows[1].name) ~= "Nothing yet" and #l.rows or 0; bit("loot", "My raid loot", n > 0 and WHITE .. n .. (n == 1 and " item|r" or " items|r") or GRAY .. "nothing yet|r", function() return {myLoot(50)} end) end
  local bl = T.beaten(); if bl[1] then bit("beaten", "Places you beat", WHITE .. #bl .. "|r", nil, function() U.open(P.beaten) end) end
  -- what waits for you, only what is open
  local needs, more, _, full = {}, {{}, {}}, T.specOf(me); local function row(name, r, click, k) return {name = name, r = r, click = click, hide = k, tip = k and {WHITE .. name .. "|r", GRAY .. t0 .. ". Settings brings it back.|r"} or nil, cells = {WHITE .. name .. "|r", r}} end
  for _, x in ipairs(bits) do x.click = x.go or function() U.open(function() local again; P.meRaw = true; local fine, raw = pcall(P.me); P.meRaw = nil; for _, y in ipairs(fine and raw or {}) do if y.k == x.k then again = y end end; if x.k == "cds" then T.onPage = "cds" end; local l = again and again.make() or {}; table.insert(l, 1, {t = "hero", title = x.title, sub = "Overview"}); return l end) end end; if P.meRaw then return bits end
  for _, x in ipairs(bits) do if x.needs then needs[#needs + 1] = row(x.title, x.r, x.click, x.k) end end
  if not hidden("ready") then for _, x in ipairs(readyRows()) do if x.r:find(WARN, 1, true) then local y = row(x.name, x.r, x.click); y.plain = x.plain; needs[#needs + 1] = y end end end
  do local a, b, fn = T.attNeed(); if a then needs[#needs + 1] = row(a, b, fn) end end
  if not hidden("week") and (UnitLevel("player") or 0) >= 60 and quest ~= "done" then needs[#needs + 1] = row("Weekly quest", quest and GOLD .. quest:gsub("/", " of ") .. "|r" or GOLD .. "not picked up|r", openWeek) end
  if P.needRaw then if #needs == 0 then needs[1] = {name = GOOD .. "Nothing. Go have fun|r", plain = true, cells = {GOOD .. "nothing, go have fun|r"}} end; P.needOut = needs; return needs end
  if #needs == 0 then needs[1] = {name = GOOD .. "Nothing. Go have fun|r", plain = true, cells = {GOOD .. "nothing, go have fun|r"}} end
  local rest = {}; for _, x in ipairs(bits) do rest[#rest + 1] = row(x.title, x.r, x.click, x.k) end; local half = math.ceil(#rest / 2); for i, x in ipairs(rest) do table.insert(more[i <= half and 1 or 2], x) end
  local two = {{"", w = 240}, {"", w = 140, right = true}}; local parts = {{t = "hero", title = me or "?", sub = full or "Your runs and cooldowns stay on your PC."}}
  if #rest > 1 then parts[#parts + 1] = {t = "cols", {{t = "list", title = "Your stuff", cols = two, rows = more[1]}}, {{t = "list", title = " ", cols = two, rows = more[2]}}} elseif #rest == 1 then parts[#parts + 1] = {t = "list", title = "Your stuff", cols = two, rows = rest} end; return parts
end
-- what the guild is up to: three lines at most, the rarest first, nothing older than a day. Never who won an item
-- raid items that drop in less than 3 of 100 kills, from the loot table on uncapped.win
P.RARE = {[278506] = 2, [278502] = 2.1, [279496] = 2.5, [279495] = 2.5, [278497] = 2.6, [278496] = 2.6, [278498] = 2.6, [279498] = 2.7, [279494] = 2.7, [278500] = 2.8, [279493] = 2.8, [279497] = 2.9, [278503] = 2.9}
function P.today()
  local ups = T.upList(); local c0 = P.todayWas; if c0 and GetTime() - c0.at < 15 and c0.n == #ups and c0.up == T.upMe() then return c0.p end
  local o, g, t = {}, T.roster(), C.now(); local function line(v, name, r, click) o[#o + 1] = {v = v, name = name, r = r, wide = 130, click = click, cells = {name, r}} end
  local function ago(x) return GRAY .. T.ago(math.floor((t - x) / 3600)) .. (t - x >= 3600 and " ago|r" or "|r") end
  for _, x in ipairs(T.awayRaids()) do local n = T.awayRun(x); local down = n and C.downOf(n) or x.down or #x.kills; local all = T.bossCount(x.raid) or 0; local quiet = t - math.max(x.at or 0, x.last and x.last.t or 0) > 2400
    line(800, C.classed(x.lead, C.classOf(x.lead)) .. "'s group " .. (quiet and "was" or "is") .. " in " .. x.raid .. ", " .. down .. (all > 0 and " of " .. all or " down"), quiet and ago(math.max(x.at or 0, x.last and x.last.t or 0)) or GOOD .. "now|r", function() U.open(function() return P.away(x) end) end) end
  local names = {}; for _, x in ipairs(ups) do if x[1] ~= C.me() then names[#names + 1] = x[1] end end; if #names > 0 then T.pvpAsk(); line(850, P.PV.names(names, 2) .. (#names == 1 and " wants" or " want") .. " company for PvP", GOOD .. "now|r", function() U.redGo("up") end) end
  for _, x in ipairs(T.duAll("ord")) do local ch = T.duChamp(x); local go2 = function() U.redGo("duels"); T.duOpen(x.id) end; if ch and t - x.at < 86400 and t >= x.at then line(950, P.PV.nm(ch) .. " won " .. x.name, ago(x.at), go2) elseif x.st == "o" then line(840, P.PV.nm(x.host) .. " hosts duels: " .. x.name, GOLD .. #x.p .. " in|r", go2) elseif x.st == "r" then line(840, "Duel tournament: " .. x.name, GOOD .. "now|r", go2) end end
  -- raids of the last day: cleared, something rare, a new best time
  local rare, best, runs = nil, {}, {}; for _, x in ipairs(T.runs(true)) do if x.r and not x.practice then runs[#runs + 1] = x end end
  for i = #runs, 1, -1 do local x = runs[i]; local e = x.start + (x.len or 0); local new = t - e < 86400 and t - e >= 0; local click = new and runRow(x, true).click
    if new and not x.live and x.down > 0 and not (C.rec() and C.rec() == x.r) then local all = T.bossCount(x.raid) or 0; local who = x.from and C.classed(x.from, C.classOf(x.from)) .. "'s group" or "We"; local full2 = all > 0 and x.down >= all; line(full2 and 650 or 300, full2 and who .. " cleared " .. x.raid .. ", all " .. all .. " bosses" or who .. " killed " .. x.down .. (all > 0 and " of " .. all or "") .. " in " .. x.raid, ago(e), click) end
    for _, b in ipairs(x.r.bosses) do if new then for _, l in ipairs(b.loot or {}) do local id = tonumber((l.i or ""):match("item:(%d+)")); local p = id and P.RARE[id]; if p and (not rare or p < rare.p) then rare = {p = p, id = id, raid = x.raid, e = b.t or e, click = click, n = l.i:match("%[(.-)%]")} end end end
      if b.ok and (b.len or 0) > 20 then local k = x.raid .. b.name .. (x.size or 0); local was = best[k]; if not was or b.len < was.len then best[k] = {len = b.len, first = not was, new = new, was = was and was.len, name = b.name, e = b.t or e, click = click} end end end end
  if rare then line(1000, "Rare drop in " .. rare.raid .. ": " .. item(rare.id, T.name(rare.id) or rare.n or "item " .. rare.id), GOLD .. rare.p .. "% chance|r", rare.click) end
  local top; for _, x in pairs(best) do if x.new and not x.first and x.was - x.len >= 3 and (not top or x.was - x.len > top.was - top.len) then top = x end end; if top then line(700, "Our fastest " .. top.name .. " yet, " .. C.clock(top.len) .. GRAY .. " (before: " .. C.clock(top.was) .. ")|r", ago(top.e), top.click) end
  -- people: the weekly together, new ranks, level 60
  local seen = {}; for n, c in pairs(C.db().mates) do if g[n] then local a, b, w = tonumber(c.pt), tonumber(c.lt), tonumber(c.wf)
    if a and t - a < 86400 and t >= a then line(c.pr == "14" and 900 or 400, P.PV.nm(n) .. " is PvP rank " .. tostring(c.pr), ago(a), P.PV.go(n)) end; if b and t - b < 86400 and t >= b then line(500, P.PV.nm(n) .. " reached level 60", ago(b), P.PV.go(n)) end
    if w and t - w < 86400 and t >= w and c.wg then local l = {n}; for x in c.wg:gmatch("[^,]+") do if g[x] and #l < 5 then l[#l + 1] = x end end; table.sort(l); local k = table.concat(l, ","); if #l > 1 and not seen[k] then seen[k] = true; local last = P.PV.nm(l[#l]); l[#l] = nil; line(600, P.PV.names(l, 4) .. " and " .. last .. " finished the weekly together", ago(w), openWeek) end end end end
  table.sort(o, function(a, b) if a.v ~= b.v then return a.v > b.v end; return a.name < b.name end); for i = #o, 4, -1 do o[i] = nil end
  local p = #o > 0 and {t = "list", title = "Today in Uncapped", right = "gone tomorrow", hide = "today", tip = {WHITE .. "Today in Uncapped|r", GRAY .. "Shift-click to hide this. Settings brings it back.|r"}, cols = {{"", w = 600}, {"", w = 158, right = true}}, rows = o} or nil
  P.todayWas = {at = GetTime(), n = #ups, up = T.upMe(), p = p}; return p
end

-- completely pointless
local function big(n) local t = tostring(math.floor(n)); while true do local k; t, k = t:gsub("^(%d+)(%d%d%d)", "%1,%2"); if k == 0 then return t end end end
local function awards(red)
  local rows, me = {}, C.me(); for i, x in ipairs(T.FUNLIST) do if (x.pvp or false) == red and (not x.odd or T.funHas(x)) then local l = T.funRank(i); if l[1] then local place, mine; for k, y in ipairs(l) do if y[1] == me then place, mine = k, y[2] end end; local tip = {x[1], GRAY .. x[2] .. "|r"}; for k = 1, math.min(10, #l) do tip[#tip + 1] = GRAY .. k .. ".|r " .. C.classed(l[k][1], C.classOf(l[k][1])) .. "  " .. WHITE .. big(l[k][2]) .. "|r" end
    local who, you = C.classed(l[1][1], C.classOf(l[1][1])), mine and (place == 1 and GOLD .. "that's you|r" or GRAY .. "you: " .. big(mine) .. ", " .. place .. " of " .. #l .. "|r") or GRAY .. "you: none|r"
    rows[#rows + 1] = {name = x[1], sub = x[2], r = who .. "  " .. WHITE .. big(l[1][2]) .. "|r", rsub = you, wide = 260, tip = tip, dead = x[1]:find("^Menace") and true or nil, plain = true, cells = {WHITE .. x[1] .. "|r", GRAY .. x[2] .. "|r", who, WHITE .. big(l[1][2]) .. "|r", you}} end end end; return rows
end
local AWARDS = {{"Award", w = 180}, {"For", w = 210}, {"Winner", w = 150}, {"", w = 78, right = true}, {"You", w = 140, right = true}}
function P.fun()
  T.funAsk(); local db, rows, n = C.db(), awards(false), 1; for _ in pairs(db.fun or {}) do n = n + 1 end
  local parts = {{t = "hero", title = "Statistics", sub = "Completely pointless. " .. n .. (n == 1 and " person" or " people") .. " so far", btn = {db.nofun and "Share mine" or "Stop sharing mine", function() db.nofun = not db.nofun or nil; U.draw() end, 138}}}
  parts[2] = #rows > 0 and {t = "list", title = "The guild's champions of nothing", right = "point at one for the top 10", cols = AWARDS, rows = rows} or {t = "note", h = 40, note = "Nothing yet. Go hug somebody."}
  parts[3] = {t = "note", h = 60, note = "From the game's own Statistics page. Steps, jumps, emotes and traded waters are counted here, since you have the version that can. Steps are a guess."}; return parts
end
local PUMP = {{"", w = 30}, {"Who", w = 220}, {"Where", w = 330}, {"", w = 120, right = true}}
function P.pumpers()
  T.onPage = "pump"
  local x, parts = T.pumpers(), {{t = "hero", title = "Pumpers", sub = "Bragging rights. Guild raids of the last 30 days, best boss kill per person"}}
  local function board(title, l, unit, right) if not l or #l == 0 then return end; local rows = {}
    for i, p in ipairs(l) do local v = GOLD .. C.num(p.v) .. "|r" .. GRAY .. " " .. unit .. "|r"; local where = p.boss and p.boss .. ", " .. date2(p.at) or "all boss kills"; local name = C.classed(p.n, C.classOf(p.n, p.r) or p.c)
      rows[i] = {name = GOLD .. i .. "|r  " .. name, sub = where, r = v, cells = {GOLD .. i .. "|r", name, GRAY .. where .. "|r", v}, click = function() U.open(function() return P.person(p.n) end) end} end
    parts[#parts + 1] = {t = "list", title = title, right = right, cols = PUMP, rows = rows} end
  local fame = T.parseFame(15); if #fame > 0 then local rows = {}; for i, p in ipairs(fame) do local v = T.parseColor(p.p) .. p.p .. "|r"; local name = C.classed(p.n, C.classOf(p.n)); rows[i] = {name = name, sub = p.boss .. ", " .. date2(p.start), r = v .. GRAY .. (p.h and " healing|r" or p.t and " tank|r" or " damage|r"), click = function() U.open(function() return P.person(p.n) end) end, cells = {v, name, GRAY .. p.boss .. ", " .. date2(p.start) .. "|r", GRAY .. (p.h and "healing" or p.t and "tank" or "damage") .. "|r"}} end
    parts[#parts + 1] = {t = "list", title = "Hall of fame", right = fame.all > #fame and "orange and pink parses, " .. fame.all .. " so far" or "orange and pink parses", cols = PUMP, rows = rows} end
  board("Most damage", x.d, "DPS"); board("Most healing", x.h, "HPS"); board("Top tanks", x.t, "DPS", "damage while tanking")
  if x.last then local when = x.last.raid .. ", " .. date2(x.last.start); board("Last raid, damage", x.ld, "DPS", when); board("Last raid, healing", x.lh, "HPS", when) end
  if #parts == 1 then parts[2] = {t = "note", h = 44, note = "No numbers yet. They come from guildmates who are online and were in the raid."} end; return parts
end
-- the red side. Everybody only sees names of people who are ahead or did something today, never who is behind
P.PV = {nm = function(n) return C.classed(n, C.classOf(n)) end, go = function(n) return function() U.open(function() return P.PV.person(n) end) end end}
function P.PV.names(l, most) local o = {}; for i, n in ipairs(l) do if i <= most then o[i] = P.PV.nm(n) end end; return table.concat(o, GRAY .. ", |r") .. (#l > most and GRAY .. " and " .. #l - most .. " more|r" or "") end
function T.parseRows(n, most)
  local l, avg = T.parseBest(n); if #l == 0 then return end; local rows = {}; for i, y in ipairs(l) do if i <= most then local v = T.parseColor(y.p) .. y.p .. "|r"; local s = (y.h and "healing" or y.t and "tank" or "damage") .. ", " .. date2(y.start) .. (y.times > 1 and ", best of " .. y.times or ""); rows[i] = {name = y.boss, sub = s, r = v, plain = true, cells = {WHITE .. y.boss .. "|r", GRAY .. s .. "|r", v}} end end
  if #l > most then rows[#rows + 1] = {name = ACCENT .. "See all " .. #l .. " bosses|r", click = function() U.open(function() return {{t = "hero", title = C.classed(n, C.classOf(n)), sub = "Best parses in our guild raids, from Warcraft Logs"}, T.parseRows(n, 99)} end) end, cells = {ACCENT .. "see all " .. #l .. " bosses|r", "", ""}} end
  return {t = "list", title = "Best parses", right = T.parseColor(avg) .. ("%.0f"):format(avg) .. "|r" .. GRAY .. " on average, one per boss|r", rows = rows}
end
-- one person, the PvP side of them. Only what they did, never losses or deaths
function P.PV.person(n)
  T.onPage = "who " .. n; T.funAsk(); T.pvpAsk(); local g, me = T.roster(), C.me(); local x, all, d = g[n] or {}, T.funOf(n), nil; for _, y in ipairs(T.pvpToday()) do if y.n == n then d = y end end
  local rank; for _, y in ipairs(T.pvpRanks()) do if y[1] == n then rank = y[2] end end; local on = x.on or n == me; local spec = T.nick(T.playsFull(n) or select(2, T.specOf(n)))
  local parts = {{t = "hero", title = C.classed(n, x.c), sub = (spec and spec .. ", " or "") .. (on and "online" .. (x.zone and ", " .. x.zone or "") or "offline"), btn = {"Full profile", function() U.open(function() return P.person(n) end) end, 110}}}
  local nums = {{GOLD .. (rank and "Rank " .. rank or "No rank yet") .. "|r", "PvP rank"}}; local function num2(k, t) if all[k] and all[k] > 0 then nums[#nums + 1] = {WHITE .. big(all[k]) .. "|r", t} end end
  num2("honorable kills", "Honorable kills"); num2("killing blows", "Killing blows"); num2("battlegrounds won", "Battlegrounds won"); parts[2] = {t = "nums", nums = nums}
  for _, y in ipairs(T.upList()) do if y[1] == n then parts[#parts + 1] = {t = "list", title = "Up for it right now", rows = {{name = T.kindName(y[2]), r = n ~= me and ACCENT .. "Invite|r" or GOOD .. "that's you|r", plain = n == me, click = n ~= me and function() T.upInvite(n) end or nil, cells = {WHITE .. T.kindName(y[2]) .. "|r", "", n ~= me and ACCENT .. "Invite|r" or GOOD .. "that's you|r"}}}} end end
  local rows = {}; local function row(a, s, r) rows[#rows + 1] = {name = a, sub = s, r = WHITE .. r .. "|r", plain = true, cells = {WHITE .. a .. "|r", GRAY .. (s or "") .. "|r", WHITE .. r .. "|r"}} end
  for _, y in ipairs(T.placesOf(n)) do row(y[1], y[3] > 0 and y[3] .. " played" .. (y[4] > 0 and ", " .. y[4] .. " won" or "") or nil, y[2] == 1 and "1 kill" or big(y[2]) .. " kills") end
  if #rows == 0 and d and (d.k > 0 or d.b > 0) then row(d.z and "Most of it in " .. d.z or "Kills", d.b > 0 and d.b .. " played" .. (d.w > 0 and ", " .. d.w .. " won" or "") or nil, big(d.k) .. " kills") end
  if #rows > 0 then parts[#parts + 1] = {t = "list", title = "Today", right = d and big(d.k) .. " kills altogether" or nil, rows = rows} end
  rows = {}; for i, y in ipairs({{"battlegrounds played", "Battlegrounds played"}, {"duels won", "Duels won"}, {"killing blows out in the world", "Killing blows out in the world"}}) do if all[y[1]] and all[y[1]] > 0 then row(y[2], nil, big(all[y[1]])) end end
  for _, y in ipairs(T.duBest()) do if y[1] == n then row("Won in our duel tournaments", nil, tostring(y[2])) end end
  if #rows > 0 then parts[#parts + 1] = {t = "list", title = "All time", rows = rows} end
  if #nums == 1 and #parts == 2 then parts[#parts + 1] = {t = "note", h = 44, note = "Nothing known yet. The numbers come from people who have the addon, when they're online."} end; return parts
end
-- everybody of ours in one battleground
function P.PV.match(z, l, run, sure)
  local by, rows = {}, {}; for _, y in ipairs(T.pvpToday()) do by[y.n] = y.k end; for i, n in ipairs(l) do local s = T.nick(T.playsFull(n) or select(2, T.specOf(n))) or ""; local r = by[n] and by[n] > 0 and WHITE .. big(by[n]) .. " kills today|r" or ""; rows[i] = {name = P.PV.nm(n), sub = s, r = r, k = by[n] or 0, wide = 160, click = P.PV.go(n), cells = {P.PV.nm(n), GRAY .. s .. "|r", r}} end
  table.sort(rows, function(a, b) if a.k ~= b.k then return a.k > b.k end; return a.name < b.name end)
  return {{t = "hero", title = z, sub = #l .. " of us in here" .. (run and ", started " .. math.max(0, math.floor((C.now() - run) / 60)) .. " minutes ago" or "")}, {t = "list", cols = {{"", w = 260}, {"", w = 320}, {"", w = 178, right = true}}, rows = rows}, not sure and {t = "note", h = 44, note = "They're all in " .. z .. ", but maybe not in the same match. That's only known when one of them has the newest addon."} or nil}
end
function P.PV.now()
  local rows, many = {}, {}; local l = T.matches(); for _, x in ipairs(l) do if x.sure then many[x[1]] = (many[x[1]] or 0) + 1 end end; local at = {}
  for _, x in ipairs(l) do local z, t = x[1], ""; at[z] = (at[z] or 0) + 1; if x.sure and many[z] > 1 then t = "Group " .. at[z] elseif x.more then t = "maybe another match" end; if x[3] then t = t .. (t ~= "" and ", " or "") .. math.max(0, math.floor((C.now() - x[3]) / 60)) .. " min in" end
    local r = GOOD .. z .. "|r" .. (t ~= "" and GRAY .. "  " .. t .. "|r" or ""); rows[#rows + 1] = {name = P.PV.names(x[2], 4), r = r, wide = 260, click = function() U.open(function() return P.PV.match(z, x[2], x[3], x.sure) end) end, cells = {P.PV.names(x[2], 4), r}} end; return rows
end
function P.PV.rank()
  local k = T.pvpRank(); if not k then return end; local line = {{GOLD .. "Rank " .. k.r .. "|r", "Your rank"}}; if k.need and k.need > 0 and not (k.max and k.r >= k.max) then line[2] = {WHITE .. big(k.have) .. "|r" .. GRAY .. " / " .. big(k.need) .. "|r", "Points to rank " .. k.r + 1} end
  if k.cap then line[#line + 1] = {WHITE .. "Rank " .. k.cap .. "|r", "Highest you can get this week"}; if k.left then line[#line + 1] = {k.left == 0 and GOOD .. "done|r" or WHITE .. big(k.left) .. "|r", "Points left this week"} end end; return {t = "nums", nums = line}
end
-- what happened today: who is raking it up and where, battlegrounds, new ranks
function P.PV.news()
  local o, g = {}, T.roster(); for _, x in ipairs(T.pvpToday()) do
    if x.k >= 25 then local z = x.z and " in " .. x.z or ""; o[#o + 1] = {v = x.k, name = P.PV.nm(x.n) .. " " .. (x.k >= 150 and "is on a rampage" or x.k >= 60 and "is raking it up" or "is out hunting") .. z, r = WHITE .. x.k .. " kills|r", click = P.PV.go(x.n)} end
    if x.b >= 3 then o[#o + 1] = {v = x.b * 8, name = P.PV.nm(x.n) .. " can't stop queueing", r = WHITE .. x.b .. " battlegrounds|r" .. (x.w > 0 and GRAY .. ", " .. x.w .. " won|r" or ""), click = P.PV.go(x.n)} end end
  for n, c in pairs(C.db().mates) do local t = tonumber(c.pt); if t and g[n] and C.now() - t < 86400 and n ~= C.me() then o[#o + 1] = {v = 100, name = P.PV.nm(n) .. " is rank " .. tostring(c.pr) .. " now", r = GOLD .. "new rank|r", click = P.PV.go(n)} end end
  table.sort(o, function(a, b) return a.v > b.v end); for i = #o, 6, -1 do o[i] = nil end; for _, x in ipairs(o) do x.wide = 190; x.cells = {x.name, x.r} end; return #o > 0 and {t = "list", title = "Today", right = "since the daily reset", cols = {{"", w = 560}, {"", w = 198, right = true}}, rows = o} or nil
end
-- Field of Honor, and who needs the same thing
function P.PV.weekly()
  local h = T.honorQuest(); if not h then return end; local rows = {}
  if h.done then rows[1] = {name = "All done", sub = h.week < 10 and "The next one opens with the weekly reset" or nil, r = GOOD .. "done|r", plain = true}
  else local i = h.info; local n = i and i[1] or "Objective not known yet"; local r = h.have and h.need and WHITE .. h.have .. " of " .. h.need .. "|r" or h.on and WHITE .. "in your log|r" or GOLD .. "pick it up|r"
    rows[1] = {name = "Week " .. h.i .. ": " .. n, sub = (i and big(i[3]) .. " Rank Points. " or "") .. "From Wizzik Dustfizz in Gadgetzan" .. (h.week > h.i and ". " .. h.week - h.i .. " more waiting after this one" or ""), r = r, plain = true}
    if i then local same, g = {}, T.roster(); for _, x in ipairs(T.pvpToday()) do if x.n ~= C.me() and x.h and x.h > 0 and T.honorText(x.h) and T.honorText(x.h)[2] == i[2] and g[x.n] and g[x.n].on then same[#same + 1] = x.n end end
      rows[2] = {name = #same > 0 and P.PV.names(same, 3) .. (#same == 1 and " needs that too" or " need that too") or ACCENT .. "Look for company|r", r = T.upMe() == i[2] and GOOD .. "you're up for it|r" or ACCENT .. "I'm up for " .. T.kindName(i[2]) .. "|r", wide = 230, click = function() if T.upMe() ~= i[2] then T.upFor(i[2]) end; U.redGo("up") end} end end
  for _, x in ipairs(rows) do x.cells = {x.name, x.sub or "", x.r} end; return {t = "list", title = "Weekly quest: Field of Honor", right = "old weeks stay open", cols = {{"", w = 300}, {"", w = 268}, {"", w = 190, right = true}}, rows = rows}
end
function P.pv_room()
  T.funAsk(); T.pvpAsk(); local side = UnitFactionGroup and UnitFactionGroup("player") or "Horde"; if C.isSecret(side) or not side then side = "Horde" end; local l = T.upList()
  local parts = {{t = "hero", title = "For the " .. side .. "!", sub = "Who's fighting, and who wants company", btn = {T.upMe() and "I'm out" or "Want company?", function() if T.upMe() then T.upFor(nil); U.draw() else U.redGo("up") end end, 128}}}
  parts[2] = P.PV.rank(); local by, rows = {}, {}; for _, x in ipairs(l) do by[x[2]] = by[x[2]] or {}; table.insert(by[x[2]], x[1]) end
  for _, k in ipairs(T.KINDS) do local p = by[k[1]]; if p then rows[#rows + 1] = {name = P.PV.names(p, 3), r = WHITE .. k[2] .. "|r", click = function() U.redGo("up") end} end end
  local inside = P.PV.now(); if #inside > 0 then parts[#parts + 1] = {t = "list", title = "In a battleground right now", right = "click one to see everybody", cols = {{"", w = 480}, {"", w = 278, right = true}}, rows = inside} end
  if #rows == 0 then rows[1] = {name = "Nobody yet", sub = "Be the first. Others who are up for the same thing get a little pop-up", click = function() U.redGo("up") end} end
  for _, x in ipairs(rows) do x.cells = {x.name, x.r or ""} end; parts[#parts + 1] = {t = "list", title = "Up for it right now", right = #l > 0 and #l .. (#l == 1 and " person" or " people") or nil, cols = {{"", w = 520}, {"", w = 238, right = true}}, rows = rows}
  T.duAsk(); local du = {}; for i, t in ipairs(T.duAll("or")) do if i <= 3 then du[i] = {name = t.name, sub = t.host .. ", " .. #t.p .. (#t.p == 1 and " person" or " people") .. (t.prize and ". Prize: " .. t.prize or ""), r = P.PV.state(t), wide = 200, click = function() T.duOpen(t.id) end, cells = {WHITE .. t.name .. "|r", P.PV.state(t)}} end end; if #du > 0 then parts[#parts + 1] = {t = "list", title = "Duel tournaments", cols = {{"", w = 520}, {"", w = 238, right = true}}, rows = du} end
  parts[#parts + 1] = P.PV.news(); parts[#parts + 1] = P.PV.weekly(); return parts
end
function P.pv_up()
  T.pvpAsk(); local mine, pills = T.upMe(), {}; for i, k in ipairs(T.KINDS) do pills[i] = {t = k[2], on = mine == k[1], fn = function() T.upFor(k[1]); U.draw() end} end
  local parts = {{t = "hero", title = "Want company?", sub = "Click what you're up for. It turns itself off after two hours or when you log out", btn = mine and {"I'm out", function() T.upFor(nil); U.draw() end, 90} or nil}, {t = "pills", pills = pills}}
  local l, g, has = T.upList(), T.roster(), {}; for _, x in ipairs(T.pvpRanks()) do has[x[1]] = x[2] end
  for _, k in ipairs(T.KINDS) do local rows = {}; for _, x in ipairs(l) do if x[2] == k[1] then local n = x[1]; local z = k[1] == "o" and g[n] and g[n].zone or nil; local s = {}; local full = T.playsFull(n) or select(2, T.specOf(n)); s[#s + 1] = T.nick(full); if has[n] then s[#s + 1] = "rank " .. has[n] end; if z then s[#s + 1] = "in " .. z end
        local left = (x[3] >= 60 and math.floor(x[3] / 60) .. "h " or "") .. x[3] % 60 .. "m left"; rows[#rows + 1] = {name = P.PV.nm(n) .. (n == C.me() and GRAY .. " (you)|r" or ""), sub = table.concat(s, ", "), r = WHITE .. left .. "|r", wide = 100, click = P.PV.go(n), btn = n ~= C.me() and {"Invite", function() T.upInvite(n) end} or nil, cells = {P.PV.nm(n), GRAY .. table.concat(s, ", ") .. "|r", WHITE .. left .. "|r"}} end end
    if #rows > 0 then parts[#parts + 1] = {t = "list", title = k[2], right = #rows == 1 and "1 person" or #rows .. " people", cols = {{"", w = 220}, {"", w = 380}, {"", w = 158, right = true}}, rows = rows} end end
  local bg = P.PV.now(); if #bg > 0 then parts[#parts + 1] = {t = "list", title = "In a battleground right now", cols = {{"", w = 480}, {"", w = 278, right = true}}, rows = bg} end
  if #l == 0 then parts[#parts + 1] = {t = "note", h = 44, note = "Nobody has said yes yet. When somebody picks the same as you, you both get a little pop-up."} end
  parts[#parts + 1] = {t = "note", h = 30, note = "Good to know: Alterac Valley gives no Rank Points, the other three do. A win gives a lot more than a loss."}; return parts
end
-- duel tournaments
function T.duOpen(id) U.open(function() return P.duel(id) end) end
function P.PV.du(n) return n and P.PV.nm(n) .. (T.duGuest(n) and GRAY .. " guest|r" or "") or GRAY .. "?|r" end
function P.PV.state(t) local c = T.duChamp(t); return t.st == "o" and GOLD .. #t.p .. " in, join now|r" or t.st == "r" and GOOD .. "running|r" or c and WHITE .. "won by |r" .. P.PV.nm(c) or GRAY .. "called off|r" end
function P.pv_duels()
  T.duAsk(); local own; for _, t in ipairs(T.duAll("or")) do if T.duMine(t) then own = t end end
  local parts = {{t = "hero", title = "Duels", sub = "Anybody can host. People outside the guild can play too, the host adds them", btn = {own and "My tournament" or "Host one", function() T.duOpen(T.duHost().id) end, 124}}}; local function rows(l, most) local o = {}; for i, t in ipairs(l) do if i <= most then local s = t.host .. ", " .. date("%b %d", t.made) .. ", best of " .. t.best .. (t.prize and ". Prize: " .. t.prize or ""); o[i] = {name = t.name, sub = s, r = P.PV.state(t), wide = 220, click = function() T.duOpen(t.id) end, cells = {WHITE .. t.name .. "|r", GRAY .. s .. "|r", P.PV.state(t)}} end end; return o end
  local cols = {{"", w = 220}, {"", w = 338}, {"", w = 200, right = true}}; local a, b, best = rows(T.duAll("or"), 6), rows(T.duAll("d"), 8), {}
  parts[2] = #a > 0 and {t = "list", title = "Now", cols = cols, rows = a} or {t = "note", h = 44, note = "No tournament right now. Press Host one: name, best of 1 or 3, a prize if you like. The others click I'm in, you press Start, and the bracket shows up for everybody."}
  for i, x in ipairs(T.duBest()) do if i <= 5 then local w = x[3] > 0 and x[3] .. (x[3] == 1 and " tournament won" or " tournaments won") or ""; best[i] = {name = GOLD .. i .. "|r  " .. P.PV.nm(x[1]), sub = w, r = WHITE .. x[2] .. (x[2] == 1 and " win|r" or " wins|r"), click = P.PV.go(x[1]), cells = {GOLD .. i .. "|r  " .. P.PV.nm(x[1]), GRAY .. w .. "|r", WHITE .. x[2] .. " wins|r"}} end end
  if #best > 0 then parts[#parts + 1] = {t = "list", title = "Best duelists", right = "from our tournaments, top 5", cols = cols, rows = best} end; if #b > 0 then parts[#parts + 1] = {t = "list", title = "Hall of fame", cols = cols, rows = b} end; return parts
end
function P.duelMatch(id, i)
  local t = T.duGet(id); local x = t and t.m[i]; if not x or x.a < 1 then return {{t = "note", h = 40, note = "This match isn't there any more."}} end; local a, b = t.p[x.a], x.b > 0 and t.p[x.b] or nil
  local parts = {{t = "hero", title = a .. " against " .. (b or "?"), sub = t.name .. ", best of " .. t.best}, {t = "nums", nums = {{WHITE .. x.x .. " : " .. x.y .. "|r", x.w and (x.w == 1 and a or b) .. " won" or "Duels won"}, x.s and {WHITE .. C.clock(x.s) .. "|r", "The last duel took"} or nil}}}
  if x.h then table.insert(parts[2].nums, {(x.h <= 15 and WARN or WHITE) .. x.h .. "%|r", "Health the winner had left"}) end; if not x.s and not x.h and x.x + x.y > 0 then parts[3] = {t = "note", h = 30, note = "Time and health show up when the duelists have the addon themselves."} end
  if x.q then parts[#parts + 1] = {t = "note", h = 26, note = WARN .. (x.q == 1 and a or b) .. " was thrown out by the host.|r"} end
  if T.duMine(t) and x.f and next(x.f) then local rows = {}; for _, y in pairs(x.f) do rows[#rows + 1] = {name = P.PV.du(y[1] == 1 and a or b), sub = "used " .. y[2], r = WARN .. "not allowed|r", plain = true, cells = {P.PV.du(y[1] == 1 and a or b) .. GRAY .. " used " .. y[2] .. "|r", WARN .. "not allowed|r"}} end; parts[#parts + 1] = {t = "list", title = "Seen by the addon", right = "you decide", cols = {{"", w = 500}, {"", w = 258, right = true}}, rows = rows} end
  if T.duMine(t) and b then local rows = {}; local function row(n, s, fn) rows[#rows + 1] = {name = n, sub = s, click = function() fn(); if t.st == "d" or x.w then U.back() else U.draw() end end, cells = {n, GRAY .. s .. "|r"}} end
    if T.duReady(x) then row(P.PV.du(a) .. " won a duel", "Press it when the addon didn't see it", function() T.duWon(t, i, 1) end); row(P.PV.du(b) .. " won a duel", "Press it when the addon didn't see it", function() T.duWon(t, i, 2) end) end
    if T.duReady(x) then row(WARN .. "Throw out|r " .. P.PV.du(a), "The other one wins the match", function() T.duOut(t, i, 1) end); row(WARN .. "Throw out|r " .. P.PV.du(b), "The other one wins the match", function() T.duOut(t, i, 2) end) end
    if x.x + x.y > 0 or x.q then row(ACCENT .. "Take the last duel back|r", "Works until the next match starts", function() T.duBack(t, i) end) end; if #rows > 0 then parts[#parts + 1] = {t = "list", title = "Only you as the host see this", cols = {{"", w = 340}, {"", w = 418}}, rows = rows} end end; return parts
end
T.duelMatchPage = P.duelMatch
function P.duel(id)
  local t = T.duGet(id); if not t then return {{t = "note", h = 40, note = "This tournament is gone."}} end; local host, me = T.duMine(t), C.me(); local isIn = T.duIn(t, me); local sub = "Hosted by " .. t.host .. ". " .. #t.p .. (#t.p == 1 and " person" or " people") .. ", best of " .. t.best .. (T.duBans(t) and ". Not allowed: " .. T.duBans(t) or "")
  local champ = T.duChamp(t); local btn = t.st == "o" and (host and {"Start", function() T.duStart(t) end, 90} or isIn and {"I'm out", function() T.duJoin(t, false) end, 90} or {t.asked and GetTime() - t.asked < 8 and "Asking..." or "I'm in!", function() T.duJoin(t, true) end, 90}) or nil
  local parts = {{t = "hero", title = t.name, sub = sub, btn = btn}}; if t.st == "x" then parts[2] = {t = "note", h = 40, note = "The host called it off."}; return parts end
  if champ then parts[#parts + 1] = {t = "nums", nums = {{GOLD .. champ .. "|r", "Champion"}, t.prize and {GOLD .. t.prize .. "|r", "Prize, from " .. t.host} or {WHITE .. #t.p .. "|r", "People"}, {WHITE .. date("%b %d", t.at > 0 and t.at or t.made) .. "|r", "Played"}}}; if host and t.prize and champ ~= me then parts[#parts + 1] = {t = "note", h = 26, note = GOLD .. "Don't forget to hand " .. champ .. " the prize.|r"} end
  elseif t.prize then parts[#parts + 1] = {t = "nums", nums = {{GOLD .. t.prize .. "|r", "Prize, from " .. t.host}, {WHITE .. #t.p .. "|r", "People"}, {WHITE .. "Best of " .. t.best .. "|r", "Every match"}}} end
  if t.st == "o" then
    if host then local function row(n, s, v, fn) return {name = n, sub = s, r = ACCENT .. v .. "|r", plain = true, click = fn, cells = {WHITE .. n .. "|r", GRAY .. (s or "") .. "|r", ACCENT .. v .. "|r"}} end; local function ask(q2, was, fn) note(me, t, GRAY .. q2 .. "|r", was, fn) end
      parts[#parts + 1] = {t = "list", title = "Set it up", right = "only you see this", cols = {{"", w = 180}, {"", w = 420}, {"", w = 158, right = true}}, rows = {row("Name", t.name, "change", function() ask("What's it called? Enter saves it. Everyone sees it.", t.name, function(v) T.duSet(t, "name", v) end) end), row("Best of", nil, tostring(t.best), function() T.duSet(t, "best", t.best == 1 and 3 or 1); U.draw() end), row("Engineering", "Grenades, sappers, nets and so on", (t.ban or ""):find("e") and "not allowed" or "allowed", function() T.duRule(t, "e"); U.draw() end), row("Potions", nil, (t.ban or ""):find("p") and "not allowed" or "allowed", function() T.duRule(t, "p"); U.draw() end), row("Bandages", nil, (t.ban or ""):find("b") and "not allowed" or "allowed", function() T.duRule(t, "b"); U.draw() end), row("Prize", t.prize or "None. You hand it over yourself", t.prize and "change" or "write", function() ask("What does the winner get? Enter saves it. Everyone sees it.", t.prize, function(v) T.duSet(t, "prize", v) end) end),
        row("Add my target", "Anybody you have targeted, also from outside the guild", "add", function() T.duTarget(t); U.draw() end), row("Add by name", nil, "type", function() ask("Who? The full name, like in the game. Enter adds them.", "", function(v) T.duAdd(t, v or "") end) end), row("Call it off", nil, "call off", function() T.duOff(t); U.draw() end)}} end
    local rows = {}; for i, n in ipairs(t.p) do local s = T.nick(T.playsFull(n) or select(2, T.specOf(n))) or ""; rows[i] = {name = P.PV.du(n), r = GRAY .. s .. "|r", wide = 200, click = not T.duGuest(n) and P.PV.go(n) or nil, del = host and function() T.duDrop(t, n); U.draw() end or nil, delTip = "Take " .. n .. " out", cells = {P.PV.du(n), GRAY .. s .. "|r"}} end
    parts[#parts + 1] = {t = "list", title = "Who's in, " .. #t.p, right = host and "Start when everybody is here" or "the host starts it", cols = {{"", w = 400}, {"", w = 358, right = true}}, rows = rows}; return parts end
  local x, other, k = T.duNext(t, me); if x then parts[#parts + 1] = {t = "list", title = "You're up", rows = {{name = "Against " .. P.PV.du(other), sub = "Stand close to each other, right-click, Duel. The winner is filled in by itself", r = GOLD .. x.x .. " : " .. x.y .. "|r", plain = true, cells = {"Against " .. P.PV.du(other), GOLD .. x.x .. " : " .. x.y .. "|r"}}}} end
  local rs = T.duRounds(t); local lists = {}; for n, r in ipairs(rs) do local left = #rs - n; local rows, open2 = {}, 0; for _, i in ipairs(r) do local y = t.m[i]; if y.b == -1 then rows[#rows + 1] = {name = P.PV.nm(t.p[y.a]), r = GRAY .. "free round|r", wide = 80, plain = true} else local a, b = y.a > 0 and P.PV.nm(t.p[y.a]) or GRAY .. "?|r", y.b > 0 and P.PV.nm(t.p[y.b]) or GRAY .. "?|r"; if not y.w then open2 = open2 + 1 end
        rows[#rows + 1] = {name = y.w == 2 and b .. GRAY .. " beat |r" .. a or a .. GRAY .. (y.w and " beat |r" or " vs |r") .. b, r = (y.w and WHITE or T.duReady(y) and GOLD or GRAY) .. (y.q and "out" or y.w == 2 and y.y .. " : " .. y.x or y.a > 0 and y.b > 0 and y.x .. " : " .. y.y or "") .. "|r", wide = 44, click = y.a > 0 and y.b > 0 and function() U.open(function() return P.duelMatch(id, i) end) end or nil} end end
    for _, z in ipairs(rows) do z.cells = {z.name, z.r} end; lists[n] = {t = "list", title = left == 0 and "Final" or left == 1 and "Semifinals" or left == 2 and "Quarterfinals" or "Round " .. n, right = open2 == 0 and "done" or nil, cols = {{"", w = 300}, {"", w = 80, right = true}}, rows = rows} end
  if #lists == 1 then parts[#parts + 1] = lists[1] else local l, r2 = {lists[1]}, {}; for n = 2, #lists do r2[#r2 + 1] = lists[n] end; parts[#parts + 1] = {t = "cols", l, r2} end
  if host and t.st == "r" then parts[#parts + 1] = {t = "note", h = 44, note = "You're the host: click a match to fill in a winner by hand, or to take one back. When you stand close to the duels, or a guildmate with the addon does, it fills in by itself."} end; return parts
end
function P.pv_ranks()
  T.pvpAsk(); local parts = {{t = "hero", title = "Ranks", sub = "People with the addon, the highest first"}, (P.PV.rank())}; local rows = {}; for i, x in ipairs(T.pvpRanks()) do if i <= 15 then local s = T.nick(select(2, T.specOf(x[1]))) or ""; rows[i] = {name = P.PV.nm(x[1]), sub = s, r = GOLD .. "Rank " .. x[2] .. "|r", click = P.PV.go(x[1]), cells = {P.PV.nm(x[1]), GRAY .. s .. "|r", GOLD .. "Rank " .. x[2] .. "|r"}} end end
  parts[#parts + 1] = #rows > 0 and {t = "list", title = "Highest ranks", cols = {{"", w = 260}, {"", w = 340}, {"", w = 158, right = true}}, rows = rows} or {t = "note", h = 40, note = "Nobody with a rank yet. It fills up when people with this version are online."}; return parts
end
function P.pv_champs()
  T.funAsk(); local rows = awards(true); return {{t = "hero", title = "Champions", sub = "Most dangerous in Uncapped, all time. From the game's own Statistics page"}, #rows > 0 and {t = "list", title = "The guild's best", right = "point at one for the top 10", cols = AWARDS, rows = rows} or {t = "note", h = 40, note = "Nothing yet. Go flag up."}}
end
function P.pv_me()
  local mine, get = T.funMine(), {}; for i, x in ipairs(T.FUNLIST) do get[x[2]] = mine[i] end; local d = T.pvpDay() or {k = 0, b = 0, w = 0}
  local parts = {{t = "hero", title = "My war record", sub = d.z and "Most kills today in " .. d.z or "Today, and since the day you made this character"}, {t = "nums", nums = {{WARN .. big(d.k) .. "|r", "Kills today"}, {WHITE .. d.b .. "|r" .. (d.w > 0 and GRAY .. "  " .. d.w .. " won|r" or ""), "Battlegrounds today"}, {WARN .. big(get["honorable kills"] or 0) .. "|r", "Honorable kills"}, {WARN .. big(get["killing blows"] or 0) .. "|r", "Killing blows"}}}}
  parts[#parts + 1] = P.PV.weekly(); local all = {}; for i, x in ipairs(T.pvpMine()) do all[i] = {name = x[1], r = WHITE .. big(x[2]) .. "|r", plain = true, cells = {WHITE .. x[1] .. "|r", WHITE .. big(x[2]) .. "|r"}} end
  parts[#parts + 1] = #all > 0 and {t = "list", title = "All time", cols = {{"", w = 600}, {"", w = 158, right = true}}, rows = all} or {t = "note", h = 40, note = "Zero kills. A true pacifist. Go flag up."}; return parts
end

---------------------------------------------------------------- the frame around it
-- the menu on the left. who = only for them
local MENUS = {{head = "RAID"}, {"runs", "Home"}, {"bosses", "Bosses and loot"}, {"raids", "Past raids"}, {head = "GUILD"}, {"guild", "Members"}, {"craft", "Who can craft"}, {"bank", "Guild bank"}, {head = "ME"}, {"me", "Overview"}, {"mybis", "My BiS"}, {"mine", "My runs"}, {"met", "People I ran with"}, {head = "OFFICERS", who = function() return T.deSee() end}, {"room", "Command center", who = function() return T.deSee() end}, {"testing", "Testing", who = function() return C.isOfficer(C.me()) end}}
local LOW = {{"link", "Links"}, {"settings", "Settings"}}
P.redMenu = {{head = "PVP"}, {"pv_room", "Battle room"}, {"pv_up", "Want company?"}, {"pv_duels", "Duels"}, {head = "GUILD"}, {"pv_ranks", "Ranks"}, {"pv_champs", "Champions"}, {head = "ME"}, {"pv_me", "My war record"}, {head = "RAID"}, {"me", "Back to raiding"}}
-- in a guild raid or practice run right now
local function raiding() local run, dungeon = C.rec(); return run ~= nil and (not dungeon or T.on()) or false end
local function menuText(m) if m[1] == "pv_up" then local n = #T.upList(); return n > 0 and tostring(n) or "" elseif m[1] == "pv_duels" then local x = T.duAll("or")[1]; return x and (x.st == "o" and "open" or "live") or "" elseif pvp then return "" elseif m[1] == "runs" then local all = T.nextRaids(); local r = all[1]; for _, x in ipairs(all) do if T.mySpot(x) then r = x; break end end; return (raiding() or #T.awayRaids() > 0) and GOOD .. "LIVE|r" or r and date("%a", r.pull) or "" elseif m[1] == "guild" then return tostring((online())) elseif m[1] == "me" then local n = 0; for _, x in ipairs(T.cooldowns()) do if x.ready then n = n + 1 end end; return n > 0 and n .. " ready" or "" elseif m[1] == "mybis" then local _, full = T.specOf(C.me()); if full and T.bis() then local got, all = T.haveOf(full); return all - got > 0 and all - got .. " left" or "" end end; return "" end
function U.chrome()
  local s = simple(); local face, bold = s and "Regular" or "term", s and "SemiBold" or "term"
  body:ClearAllPoints(); body:SetPoint("TOPLEFT", win, "TOPLEFT", MENU + (mid.on and MID or 0), -TOP - 1); body:SetSize(PW, H - TOP - 9); win.midf:SetShown(mid.on)
  local label = ""; MENUS[1].head, MENUS[2][2] = raiding() and "RAID" or "UNCAPPED", raiding() and "Current raid" or "Home"; for _, m in ipairs(LOW) do if m[1] == "link" then local need = T.needLink(); m[2], m.warn = need and "Connect Discord" or "Links", need end end; local function item2(b, m, y) local on = not q and (pvp and m[1] == "pv_" .. pvp or not pvp and m[1] == tab); if on then label = m[2] end; b.key = m[1]; put(b, win, 8, y, MENU - 16, 30); b.bg.show(true); b.bg.set(0, 0, MENU - 16, 30, 8); b.on = on; b.bg.color(on and (pvp and {0.42, 0.09, 0.11} or {0.235, 0.153, 0.4}) or b.hot and FIELD or {0.063, 0.055, 0.09}); if not on and not b.hot then b.bg.show(false) end; b.mark:SetShown(on); if pvp then b.mark:SetColorTexture(1, 0.25, 0.25, 1) else b.mark:SetColorTexture(0.706, 0.361, 1, 1) end; font(b.t, on and bold or face, 12.5); b.t:SetText((on and WHITE or m.warn and GOLD or "|cffc6bfdb") .. m[2] .. "|r"); font(b.r, face, 11); local ok, n = pcall(menuText, m); b.r:SetText(GRAY .. (ok and n or "") .. "|r"); b.t:SetWidth(MENU - (ok and n ~= "" and (pvp and 52 or 74) or 26)); b:Show() end
  local y, k, h = TOP + 8, 0, 0; for _, b in ipairs(win.menu) do b:Hide() end; for _, h2 in ipairs(win.heads) do h2:SetText("") end; for _, m in ipairs(T.outside() and {} or pvp and P.redMenu or MENUS) do if m.head and m.who and not m.who() then h = h elseif m.head then h = h + 1; font(win.heads[h], bold, 10.5); win.heads[h]:SetText("|cff7d7694" .. m.head .. "|r"); put(win.heads[h], win.side, 18, y + 8, 120, 14); y = y + 26 elseif not m.who or m.who() then k = k + 1; item2(win.menu[k], m, y); y = y + 30 end end
  y = H - 34; for i = #LOW, 1, -1 do local m = LOW[i]; if (not m.who or m.who()) and (m[1] == "link" or not T.outside()) then k = k + 1; y = y - 32; item2(win.menu[k], m, y) end end
  box:SetShown(not T.outside()); win.mag:SetShown(not T.outside()); local typing = box:HasFocus(); win.hint:SetShown(box:GetText() == "" and not typing and not T.outside()); win.ring.show(typing); if typing then win.ring.set(W - win.right - 292, 9, 292, 32, 9); win.ring.color(pvp and {0.85, 0.22, 0.22} or {0.56, 0.357, 0.84}) end; font(box, face, 13); font(win.hint, face, 13)
  win.backb:SetAlpha(#hist > 0 and 1 or 0.3); font(win.backb.t, bold, 12.5); local sub = (#stack > 0 or q) and mid.title and strip(mid.title) or nil; font(win.crumb, bold, 13.5); U.topBar(); win.field.show(not T.outside()); win.crumb:SetText(WHITE .. (q and "Search" or pvp and "PvP" or label) .. "|r" .. (sub and sub ~= label and GRAY .. "  ›  " .. sub .. "|r" or "")); win.crumbTo = q and "the search" or label; win.crumbb:SetShown(#stack > 0); win.crumbb:SetWidth(math.max(60, #(q and "Search" or label) * 8 + 12))
  local new = C.newer(); font(win.ver.t, face, 11); win.ver.t:SetText(new and WARN .. new .. " is out|r" or GRAY .. "v" .. C.VERSION .. ", in testing|r")
end
-- the lines in the middle, one frame each
function U.paintMid()
  if not mid.on then return end; local vh = H - TOP - 9; mid.off = math.max(0, math.min(mid.off, (mid.total or 0) - vh)); local n = 0; local face, bold = simple() and "Regular" or "term", simple() and "SemiBold" or "term"
  for _, d in ipairs(mid.list) do if d.y + d.h > mid.off and d.y < mid.off + vh then n = n + 1; local b = mid.rows[n]
      if not b then b = CreateFrame("Button", nil, win.midf); b.bg = rounded(b); b.mark = fill(b, {0.706, 0.361, 1}, "ARTWORK"); b.a, b.b, b.r = text(b, "SemiBold", 12.5), text(b, "Regular", 11), text(b, "Regular", 11, "RIGHT"); mid.rows[n] = b
        b:SetScript("OnClick", function(self) local x = self.d; if x and x.head then local m = C.db().map; m.shut = m.shut or {}; m.shut[x.key] = not m.shut[x.key] or nil; U.draw(); return end; if x and x.click then if not self.d.head and #stack > 1 then keep() end; stack, off, mid.sel = {}, 0, x.k; mid.pick = true; T.tick("click"); x.click(); mid.pick = nil end end)
        b.soft = b:CreateTexture(nil, "BACKGROUND", nil, -7); b.soft:SetColorTexture(0.706, 0.361, 1, 0.09); b.softm = b:CreateTexture(nil, "BACKGROUND", nil, -6); b.softm:SetColorTexture(0.706, 0.361, 1, 0.38); b:SetScript("OnEnter", function(self) if self.d and self.d.click and not self.sel then self.bg.show(true); self.bg.set(0, 0, MID - 14, 39, 8); self.bg.color(CARD) end end); b:SetScript("OnLeave", function(self) if not self.sel then self.bg.show(false) end end) end
      b.d = d; b.sel = not d.head and d.k == mid.sel; put(b, win.midf, 7, d.y - mid.off, MID - 14, d.h - 2); b.bg.show(false); if b.sel then b.bg.show(true); b.bg.set(0, 0, MID - 14, 39, 8); b.bg.color({0.157, 0.125, 0.227}) end; b.mark:SetShown(b.sel); put(b.mark, b, 0, 8, 3, 23); local soft = d.mine and not b.sel and true or false; b.soft:SetShown(soft); b.softm:SetShown(soft); if soft then put(b.soft, b, 0, 1, MID - 14, 37); put(b.softm, b, 0, 1, 2, 37) end; b.b:SetShown(not d.head)
      if d.head then font(b.a, bold, 12.5); b.a:SetText(GRAY .. (d.shut and "+" or "-") .. "|r  " .. ACCENT .. d.head .. "|r"); b.r:SetText(GRAY .. (d.right or "") .. "|r"); b.bg.show(true); b.bg.set(0, d.gap, MID - 14, 27, 8); b.bg.color({0.173, 0.133, 0.263}); put(b.a, b, 9, d.gap + 7, 130, 14); put(b.r, b, 130, d.gap + 7, MID - 153, 14)
      else font(b.a, bold, 12.5); font(b.b, face, 11); font(b.r, face, 11); local rw = d.r ~= "" and (d.rw or 66) or 0; b.a:SetText((d.click and "" or GRAY) .. d.name); b.b:SetText(GRAY .. (d.sub or "") .. "|r"); b.r:SetText(GRAY .. d.r .. "|r"); put(b.a, b, 11, 5, MID - 36 - rw, 16); put(b.b, b, 11, 21, MID - 34, 14); put(b.r, b, MID - 24 - rw, 6, rw, 14) end; b:Show() end end
  for i = n + 1, #mid.rows do mid.rows[i].d = nil; mid.rows[i]:Hide() end
  local much = (mid.total or 0) > vh; mid.thumb:SetShown(much); win.midbar:SetShown(much); if much then local h = math.max(24, vh * vh / mid.total); win.midbar.at, win.midbar.h = (vh - h) * mid.off / (mid.total - vh), h; put(mid.thumb, win.midf, MID - 5 - (win.midbar.hot and 2 or 0), win.midbar.at, win.midbar.hot and 5 or 3, h) end
end
function U.switch() C.db().map.egg = simple() or nil; off = 0; U.draw() end
local function typed(t)
  if t:find("UN[CWBNPS]1[@~]") then local ok, m = pcall(T.paste, t); if ok and m and not (m:find("didn't work") or m:find("missing") or m:find("^Only") or m:find("another version") or m:find("^That is not") or m:find("These are the picks of", 1, true)) then T.snd("yes") end; C.say(ok and m or "that didn't work: " .. C.clean(m)); box:SetText(""); box:ClearFocus(); q, stack, mid.sel = nil, {}, nil
  else t = t:match("^%s*(.-)%s*$"); if t:lower() == "pvp" then if #hist > 0 and q then local h = table.remove(hist); U.show(h) end; return U.redGo("room") end; local new = #t >= 2 and t or nil; if new and not q then keep() end; if not new and q then U.back(); return end; q = new; if q then stack = {} end end; off = 0; U.draw()
end
-- normal or big: the big one shows more, it is not a zoom. Everything with a fixed place is put here
local function layOut()
  local w, h = UIParent:GetWidth() or 0, UIParent:GetHeight() or 0; if C.isSecret(w) or w < 100 or h < 100 then w, h = 1400, 800 end; local big = C.db().map.big
  if big then W, H = math.max(1000, math.min(1380, math.floor(w - 60))), math.max(640, math.min(840, math.floor(h - 60))) else W, H = 1000, 640 end
  win.right = win.right or 78; win:SetSize(W, H); win.first = math.min(1, (w - 20) / W, (h - 20) / H); local s = win.side; win:SetScale(math.min(C.db().map.scale or win.first, big and math.max(win.first, 0.6) or 9))
  win.edge.set(0, 0, W, H, 14); s.bg.set(1, 1, W - 2, H - 2, 13); s.menu.set(1, TOP, MENU - 1, H - TOP - 1, 13, false, true); put(s.fix, s, MENU - 13, H - 15, 13, 14); put(s.a, s, 1, TOP, W - 2, 1); put(s.b2, s, MENU, TOP, 1, H - TOP - 1)
  put(win.midf, win, MENU + 1, TOP + 1, MID - 1, H - TOP - 9); put(win.ml, win.midf, MID - 2, 0, 1, H - TOP - 9); put(win.bar, win, W - 13, TOP + 6, 12, H - TOP - 9); put(win.midbar, win.midf, MID - 14, 0, 12, H - TOP - 9); put(win.grip, win, W - 17, H - 17, 16, 16); put(win.ver, win, 20, H - 26, 140, 16)
end
-- the bar on top depends on the look: Terminal has one button more
function U.topBar() win.right = simple() and 78 or 108; local x = W - win.right; put(win.crumb, win.side, 138, 17, x - 290 - 154, 17); win.field.set(x - 290, 11, 288, 28, 8); put(win.mag, win.side, x - 280, 18, 14, 14); put(box, win, x - 258, 11, 250, 28); put(win.bigb, win, W - 68, 11, 28, 28); put(win.idb, win, W - 100, 11, 30, 28); win.idb:SetShown(not simple() and not pvp) end
-- right-click on the logo. You didn't see this
local COLORS = {BG, CARD, FIELD, LINE, HOVER, SIDE}; local plain = {}; for i, c in ipairs(COLORS) do plain[i] = {c[1], c[2], c[3]} end
local function paintRed() for i, c in ipairs(COLORS) do local p = plain[i]; if pvp then c[1], c[2], c[3] = math.min(1, p[1] * 1.9 + 0.03), p[2] * 0.62, p[3] * 0.5 else c[1], c[2], c[3] = p[1], p[2], p[3] end end
  local s = win.side; for _, fn in ipairs(U.dyed) do fn() end; for _, t in ipairs({win.thumb, mid.thumb}) do if pvp then t:SetColorTexture(0.5, 0.16, 0.17, 1) else t:SetColorTexture(0.35, 0.31, 0.47, 1) end end; win.edge.color(pvp and {0.75, 0.13, 0.13} or LINE); s.bg.color(BG); s.menu.color(SIDE); s.fix:SetColorTexture(SIDE[1], SIDE[2], SIDE[3], 1); for _, l in ipairs({s.a, s.b2, win.ml}) do l:SetColorTexture(LINE[1], LINE[2], LINE[3], 1) end; win.field.color(FIELD); win.logo:SetVertexColor(1, pvp and 0.25 or 1, pvp and 0.25 or 1) end
function U.red(on) if pvp ~= on then local was = pvp; pvp = on; if (was == nil) ~= (on == nil) then paintRed() end end end
function U.redGo(page) if pvp == page and not q and #stack == 0 then return end; keep(); q, stack, off = nil, {}, 0; box:SetText(""); box:ClearFocus(); if not pvp then pcall(PlaySound, SOUNDKIT and SOUNDKIT.PVP_ENTER_QUEUE or 8458) end; U.red(page); U.draw() end
function T.mapRed() if win and win:IsShown() and pvp then win:Hide() else T.openRed() end end
function T.openRed(page) if not win or not win:IsShown() then T.toggle() end; U.redGo(page or "room") end
U.leave = function() U.red(nil) end
local function build()
  win = CreateFrame("Frame", "UncappedAddonWindow", UIParent, "BackdropTemplate"); win:SetPoint("CENTER"); win:SetFrameStrata("HIGH"); win:SetMovable(true); win:SetClampedToScreen(true); win:EnableMouse(true); win:RegisterForDrag("LeftButton"); win:SetScript("OnDragStart", win.StartMoving); win:SetScript("OnDragStop", win.StopMovingOrSizing); tinsert(UISpecialFrames, "UncappedAddonWindow"); win:Hide()
  win.edge = rounded(win, "BACKGROUND"); win.edge.color(LINE); local s = CreateFrame("Frame", nil, win); s:SetAllPoints(); win.side = s; s.bg = rounded(s, "BACKGROUND"); s.bg.color(BG)
  s.menu = rounded(s, "BORDER"); s.menu.color(SIDE); local fix = fill(s, SIDE, "ARTWORK"); s.fix = fix
  local a, b2 = fill(s, LINE, "ARTWORK"), fill(s, LINE, "ARTWORK"); s.a, s.b2 = a, b2
  win.midf = CreateFrame("Frame", nil, win); win.midf:SetClipsChildren(true); win.midf:SetFrameLevel(win:GetFrameLevel() + 5); local ml = fill(win.midf, LINE, "ARTWORK"); win.ml = ml; mid.thumb = win.midf:CreateTexture(nil, "OVERLAY"); mid.thumb:SetColorTexture(0.35, 0.31, 0.47, 1)
  body = CreateFrame("Frame", nil, win); body:SetClipsChildren(true); body:SetFrameLevel(win:GetFrameLevel() + 5); win:EnableMouseWheel(true)
  win:SetScript("OnMouseWheel", function(_, d) if mid.on and win.midf.IsMouseOver and win.midf:IsMouseOver() then mid.off = mid.off - d * 82; U.paintMid() else off = off - d * 63; U.paint() end end)
  local over = CreateFrame("Frame", nil, win); over:SetAllPoints(); over:SetFrameLevel(win:GetFrameLevel() + 8); win.thumb = over:CreateTexture(nil, "OVERLAY"); win.thumb:SetColorTexture(0.35, 0.31, 0.47, 1)
  -- drag the scroll bar, or click next to it to jump there
  local function dragBar(parent, x, y, h, thumb, move) local b = CreateFrame("Button", nil, parent); b.h, b.at = 24, 0; put(b, parent, x, y, 12, h); b:SetFrameLevel(win:GetFrameLevel() + 12)
    local function where() local _, cy = GetCursorPosition(); return (b:GetTop() or 0) - cy / b:GetEffectiveScale() end
    b.follow = function() move((where() - b.grab) / math.max(1, b:GetHeight() - b.h)) end
    b:SetScript("OnMouseDown", function(_, key) if key ~= "LeftButton" then return end; local p = where(); b.grab = p >= b.at and p <= b.at + b.h and p - b.at or b.h / 2; b.drag = true; b.follow(); b:SetScript("OnUpdate", b.follow) end)
    local function stop() b.drag = nil; b:SetScript("OnUpdate", nil); if b.IsMouseOver and not b:IsMouseOver() then b.hot = nil; if pvp then thumb():SetColorTexture(0.5, 0.16, 0.17, 1) else thumb():SetColorTexture(0.35, 0.31, 0.47, 1) end; U.paint(); U.paintMid() end end; b:SetScript("OnMouseUp", stop); b:SetScript("OnHide", function() b.drag, b.hot = nil, nil; b:SetScript("OnUpdate", nil) end)
    b:SetScript("OnEnter", function() b.hot = true; if pvp then thumb():SetColorTexture(0.85, 0.22, 0.22, 1) else thumb():SetColorTexture(0.706, 0.361, 1, 1) end; U.paint(); U.paintMid() end); b:SetScript("OnLeave", function() if not b.drag then stop() end end); b:Hide(); return b end
  win.bar = dragBar(win, W - 13, TOP + 6, H - TOP - 9, function() return win.thumb end, function(p) off = math.max(0, math.min(1, p)) * math.max(0, total - view()); U.paint() end)
  win.midbar = dragBar(win.midf, MID - 14, 0, H - TOP - 9, function() return mid.thumb end, function(p) mid.off = math.max(0, math.min(1, p)) * math.max(0, (mid.total or 0) - win.midf:GetHeight()); U.paintMid() end)
  -- the corner makes the whole window bigger or smaller, right-click puts it back
  local grip = CreateFrame("Button", nil, win); win.grip = grip; grip:SetFrameLevel(win:GetFrameLevel() + 14); for i = 1, 3 do local l = grip:CreateTexture(nil, "OVERLAY"); l:SetColorTexture(0.55, 0.5, 0.68, 0.9); put(l, grip, 14 - i * 4, 11, 2, 2); local m = grip:CreateTexture(nil, "OVERLAY"); m:SetColorTexture(0.55, 0.5, 0.68, 0.9); if i < 3 then put(m, grip, 10, 11 - i * 4, 2, 2) else put(m, grip, 6, 7, 2, 2) end end
  local function size(s, l, t) s = math.max(0.6, math.min(1.6, s)); win:SetScale(s); win:ClearAllPoints(); win:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", l / s, t / s); C.db().map.scale = s end
  local function corner() return (win:GetLeft() or 0) * win:GetScale(), (win:GetTop() or 0) * win:GetScale() end
  T.setSize = function(s) local l, t = corner(); size(s, l, t) end
  grip:RegisterForClicks("RightButtonUp"); grip:SetScript("OnClick", function() C.db().map.scale = nil; win:ClearAllPoints(); win:SetPoint("CENTER"); win.lay() end)
  grip:SetScript("OnMouseDown", function(self, key) if key ~= "LeftButton" then return end; local l, t = corner(); self:SetScript("OnUpdate", function() local x = GetCursorPosition() / UIParent:GetEffectiveScale(); size((x - l) / W, l, t) end) end)
  grip:SetScript("OnMouseUp", function(self) self:SetScript("OnUpdate", nil) end); grip:SetScript("OnHide", function(self) self:SetScript("OnUpdate", nil) end)
  grip:SetScript("OnEnter", function(self) GameTooltip:SetOwner(self, "ANCHOR_TOPLEFT"); GameTooltip:ClearLines(); GameTooltip:AddLine("Drag: bigger or smaller"); GameTooltip:AddLine(GRAY .. "Right-click: normal size|r"); GameTooltip:Show() end); grip:SetScript("OnLeave", function() GameTooltip:Hide() end)
  win.drop = CreateFrame("Frame", nil, win); win.drop:SetFrameLevel(win:GetFrameLevel() + 30); win.drop:EnableMouse(true); win.drop:SetPoint("TOPRIGHT", win, "TOPRIGHT", -20, -(TOP + 52)); win.drop.edge, win.drop.bg, win.drop.rows = rounded(win.drop, "BACKGROUND"), rounded(win.drop, "BORDER"), {}; win.drop:Hide()
  -- the menu
  win.heads = {}; for i = 1, 4 do win.heads[i] = text(s, "SemiBold", 10.5) end; win.menu = {}
  for i = 1, #MENUS + #LOW do local b = CreateFrame("Button", nil, win); b:SetFrameLevel(win:GetFrameLevel() + 9); b.bg = rounded(b); b.mark = fill(b, {0.706, 0.361, 1}, "ARTWORK"); put(b.mark, b, 0, 7, 3, 16); b.t, b.r = text(b, "Regular", 12.5), text(b, "Regular", 11, "RIGHT"); put(b.t, b, 12, 7, MENU - 68, 16); put(b.r, b, MENU - 72, 8, 46, 14); b:SetScript("OnClick", function(self) local red = self.key:match("^pv_(.+)"); if red and red ~= pvp or not red and self.key ~= tab or #stack > 0 or q or pvp and not red then T.tick("page") end; if not red then T.menuSound(self.key, not pvp and not q and self.key == tab) end; if red then U.redGo(red) else U.go(self.key) end end); win.menu[i] = b
    b:SetScript("OnEnter", function(self) self.hot = true; T.hoverSound(); if not self.on then self.bg.show(true); self.bg.set(0, 0, MENU - 16, 30, 8); self.bg.color(FIELD) end end); b:SetScript("OnLeave", function(self) self.hot = nil; if not self.on then self.bg.show(false) end end) end
  -- the bar on top: logo, Back, where you are, search. It never scrolls away
  local bk = CreateFrame("Button", nil, win); win.backb = bk; bk:SetFrameLevel(win:GetFrameLevel() + 9); put(bk, win, 50, 11, 74, 28); bk.bg = rounded(bk); bk.bg.set(0, 0, 74, 28, 8); bk.bg.color({0.184, 0.137, 0.314}); bk.t = text(bk, "SemiBold", 12.5, "CENTER"); bk.t:SetPoint("CENTER"); bk.t:SetText("‹  Back"); bk:SetScript("OnClick", function() if #hist > 0 then T.tick("back"); U.back() end end)
  bk:SetScript("OnEnter", function() if #hist > 0 then bk.bg.color({0.255, 0.188, 0.42}) end end); bk:SetScript("OnLeave", function() bk.bg.color({0.184, 0.137, 0.314}) end); win.crumb = text(s, "SemiBold", 13.5); local cb = CreateFrame("Button", nil, win); win.crumbb = cb; cb:SetFrameLevel(win:GetFrameLevel() + 9); put(cb, win, 134, 11, 100, 28)
  cb:SetScript("OnClick", function() if #stack == 0 then return end; if q then keep(); stack, off = {}, 0; U.draw() elseif pvp then U.redGo(pvp) else U.go(tab) end end); cb:SetScript("OnEnter", function(self) if #stack == 0 then return end; GameTooltip:SetOwner(self, "ANCHOR_BOTTOM"); GameTooltip:ClearLines(); GameTooltip:AddLine("Back to " .. (win.crumbTo or "the start")); GameTooltip:Show() end); cb:SetScript("OnLeave", function() GameTooltip:Hide() end); local side = CreateFrame("Frame", nil, win); T.sideFrame = side; pcall(side.RegisterEvent, side, "GLOBAL_MOUSE_UP"); side:SetScript("OnEvent", function(_, e, b) if e == "GLOBAL_MOUSE_UP" and (b == "Button4" or b == "Button5") and win:IsShown() and win:IsMouseOver() then U.side(b) end end)
  
  win.ring, win.field = rounded(s, "BORDER"), rounded(s, "ARTWORK"); win.field.color(FIELD); local mag = s:CreateTexture(nil, "OVERLAY"); mag:SetTexture(PATH .. "search.tga"); mag:SetVertexColor(0.553, 0.525, 0.639); win.mag = mag
  box = CreateFrame("EditBox", nil, win); win.box = box; box:SetFrameLevel(win:GetFrameLevel() + 9); box:SetAutoFocus(false); box:SetMaxLetters(0); box:SetTextColor(1, 1, 1); win.hint = box:CreateFontString(nil, "OVERLAY"); font(win.hint, "Regular", 13); font(box, "Regular", 13); win.hint:SetJustifyH("LEFT"); put(win.hint, box, 0, 6, 250, 16); win.hint:SetText("|cff8d86a3Ask me something, or type an item|r")
  box:SetScript("OnEditFocusGained", function() T.askSound(); T.preload(); T.ahWarm(); U.chrome(); T.tips(win, box, box:GetText() == "") end); box:SetScript("OnEditFocusLost", function() U.chrome(); T.tips(win, box, false) end)
  box:SetScript("OnEscapePressed", function(self) if q then self:ClearFocus(); U.back() elseif self:GetText() ~= "" then self:SetText(""); self:ClearFocus(); U.draw() else self:ClearFocus(); win:Hide() end end)
  box:SetScript("OnEnterPressed", function(self) self:ClearFocus(); if q then for _, x in ipairs(lay) do if (x.k == "row" or x.k == "tr" or x.k == "ts") and x.d.click and not x.d.hand then x.d.click(); return end end end end)
  -- an item dragged into the search box, or shift-clicked while you type in it: its auction prices
  local function price(id) if not id then return end; box:SetText(""); box:ClearFocus(); q, stack = nil, {}; U.open(function() return P.ah(id) end) end
  local function drop() local kind, id = GetCursorInfo(); if kind == "item" and tonumber(id) then ClearCursor(); price(tonumber(id)) end end; box:SetScript("OnReceiveDrag", drop); box:SetScript("OnMouseUp", drop)
  local wait = false; box:SetScript("OnTextChanged", function(self, user) T.tips(win, box, self:HasFocus() and self:GetText() == ""); if not user or wait then return end; wait = true; C_Timer.After(0.25, function() wait = false; typed(self:GetText() or "") end) end)
  local logo = CreateFrame("Button", nil, win); logo:SetFrameLevel(win:GetFrameLevel() + 9); logo:SetSize(26, 26); logo:SetPoint("TOPLEFT", win, "TOPLEFT", 14, -12); local lt = logo:CreateTexture(nil, "ARTWORK"); lt:SetTexture(PATH .. "icon.tga"); lt:SetAllPoints(); local lh = logo:CreateTexture(nil, "HIGHLIGHT"); lh:SetTexture(PATH .. "icon.tga"); lh:SetAllPoints(); lh:SetBlendMode("ADD"); lh:SetAlpha(0.35); logo:RegisterForClicks("LeftButtonUp", "RightButtonUp"); win.logo = lt; logo:SetScript("OnClick", function(_, key) if IsShiftKeyDown() then if key == "RightButton" and not pvp then U.redGo("room") end; return U.switch() end; if pvp then U.go(tab) elseif key == "RightButton" then U.redGo("room") else U.go("me") end end)
  local ver = CreateFrame("Button", nil, win); win.ver = ver; ver:SetFrameLevel(win:GetFrameLevel() + 9); ver.t = text(ver, "Regular", 11); ver.t:SetPoint("LEFT"); ver:SetScript("OnClick", function() if C.newer() then T.link() end end)
  ver:SetScript("OnEnter", function() GameTooltip:SetOwner(ver, "ANCHOR_LEFT"); GameTooltip:ClearLines(); GameTooltip:AddLine(ACCENT .. "You have version " .. C.VERSION .. "|r"); GameTooltip:AddLine(C.newer() and WARN .. C.newer() .. " is out. Click for the link|r" or GRAY .. "Nobody in the guild has shown a newer one|r"); GameTooltip:AddLine(GRAY .. "Still in testing, so updates come often|r"); GameTooltip:Show() end); ver:SetScript("OnLeave", function() GameTooltip:Hide() end)
  function T.openTesting() if not win:IsShown() then T.toggle() end; if win:IsShown() then U.go("testing") end end
  local x = CreateFrame("Button", nil, win); x:SetFrameLevel(win:GetFrameLevel() + 9); x:SetSize(28, 28); x:SetPoint("TOPRIGHT", win, "TOPRIGHT", -10, -11); local xt = text(x, "Regular", 19, "CENTER"); xt:SetPoint("CENTER"); xt:SetText(GRAY .. "×|r"); x:SetScript("OnClick", function() win:Hide() end)
  -- big window, and what Terminal shows for items
  local function small(tip) local b = CreateFrame("Button", nil, win); b:SetFrameLevel(win:GetFrameLevel() + 9); b:SetScript("OnEnter", function() GameTooltip:SetOwner(b, "ANCHOR_LEFT"); GameTooltip:ClearLines(); for i, t in ipairs(tip()) do GameTooltip:AddLine((i == 1 and ACCENT or GRAY) .. t .. "|r") end; GameTooltip:Show() end); b:SetScript("OnLeave", function() GameTooltip:Hide() end); return b end
  local bb = small(function() return {C.db().map.big and "Normal window" or "Big window", "Shows more at once"} end); win.bigb = bb; local function edge(ex, ey, ew, eh) local t = bb:CreateTexture(nil, "OVERLAY"); t:SetColorTexture(0.612, 0.584, 0.702, 1); put(t, bb, ex, ey, ew, eh) end; edge(8, 9, 12, 2); edge(8, 9, 1, 11); edge(19, 9, 1, 11); edge(8, 19, 12, 1)
  bb:SetScript("OnClick", function() U.big(not C.db().map.big) end); U.big = function(on) C.db().map.big = on or nil; win:ClearAllPoints(); win:SetPoint("CENTER"); win.lay(); U.draw() end
  local ib = small(function() local m = C.db().map.ids or "both"; return {"Items: " .. (m == "both" and "number and name" or m == "only" and "only numbers" or "only names"), "Click: " .. (m == "both" and "only numbers" or m == "only" and "only names" or "number and name")} end); win.idb = ib; ib.t = text(ib, "SemiBold", 13, "CENTER"); ib.t:SetPoint("CENTER"); ib.t:SetText(ACCENT .. "#|r")
  ib:SetScript("OnClick", function() local m = C.db().map; m.ids = (m.ids or "both") == "both" and "only" or m.ids == "only" and "names" or nil; GameTooltip:Hide(); U.draw() end)
  win.lay = layOut; layOut()
  -- names that came in late: draw again, but never in a loop
  local f, n, from, soon = CreateFrame("Frame"), 0, 0, false; pcall(f.RegisterEvent, f, "ITEM_DATA_LOAD_RESULT"); f:SetScript("OnEvent", function() if soon or not T.missing or not win:IsShown() then return end; if GetTime() - from > 60 then from, n = GetTime(), 0 end; if n >= 15 then return end; n = n + 1; soon = true; C_Timer.After(0.4, function() soon = false; T.missing = nil; if win:IsShown() then U.draw() end end) end)
  local late = 0; C_Timer.NewTicker(2, function() if not win:IsShown() then late = 0 elseif T.missing and late < 5 then late, T.missing = late + 1, nil; U.draw() elseif not T.missing then late = 0 end end)      -- and if the game never tells
end
function U.toggle()
  if not win then build() elseif win:IsShown() then win:Hide(); return end
  local run, dungeon = C.rec(); local l = T.current(); stack, q, off, hist, mid.off, mid.sel = {}, nil, 0, {}, 0, nil; fwd = {}; tab = "runs"; mid.quiet, mid.pick = nil, nil; U.red(nil)
  win:Show(); T.tick(T.openSound()); box:SetText(""); U.draw()
end
