-- Uncapped Addon: the window. Two looks, same pages: Simple (for everyone) and Terminal (for people who like tables). The logo switches between them.
-- A page is a list of parts (P.guild, P.runs, ...). Each look draws the same parts in its own way.
local ADDON, T = ...
local C = T.core
local GRAY, WHITE, GOOD, WARN, ACCENT, GOLD = C.GRAY, C.WHITE, C.GOOD, C.WARN, C.ACCENT, C.GOLD
local EPIC = "|cffb65cf5"
local U = {}; T.ui = U
local W, H = 760, 520
local PATH = "Interface\\AddOns\\" .. ADDON .. "\\"
local BG, CARD, FIELD, LINE, HOVER = {0.078, 0.071, 0.11}, {0.118, 0.102, 0.169}, {0.133, 0.118, 0.188}, {0.184, 0.161, 0.259}, {0.157, 0.137, 0.222}
local win, body, box, tab, q, off, lay, total = nil, nil, nil, "guild", nil, 0, {}, 0
local stack, sort = {}, {}                   -- pages opened on top of a tab, and the column a table is sorted by
local P = {}
local function simple() return C.db().map.look ~= "term" end
local function date2(t) return date("%a, %b %d", t) end
local QUAL = {[0] = "|cff9d9d9d", [1] = "|cffffffff", [2] = "|cff1eff00", [3] = "|cff3d8eff", [5] = "|cffff8000"}
local function item(id, n) local ok, q = pcall(C_Item.GetItemQualityByID, tonumber(id)); return (ok and not C.isSecret(q) and QUAL[q] or EPIC) .. n .. "|r" end      -- in the color of its quality
local function strip(t) return (t or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "") end

---------------------------------------------------------------- small drawing helpers
local function font(fs, face, size)
  local file = face == "term" and "Fonts\\ARIALN.TTF" or PATH .. "Inter-" .. face .. ".ttf"
  pcall(fs.SetFont, fs, file, size, ""); if not fs:GetFont() then fs:SetFont(STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF", size, "") end
end
local function text(f, face, size, side) local t = f:CreateFontString(nil, "OVERLAY"); font(t, face, size); t:SetJustifyH(side or "LEFT"); t:SetWordWrap(false); t:SetTextColor(0.925, 0.91, 0.961); return t end
local function put(r, f, x, y, w, h) r:ClearAllPoints(); r:SetPoint("TOPLEFT", f, "TOPLEFT", x, -y); if w then r:SetWidth(math.max(1, w)) end; if h then r:SetHeight(h) end end
local function fill(f, c, layer) local t = f:CreateTexture(nil, layer or "BACKGROUND"); t:SetColorTexture(c[1], c[2], c[3], 1); return t end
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
  function b.color(c, c2)
    for i = 1, 4 do local k = c2 and i % 2 == 0 and c2 or c; b.c[i]:SetVertexColor(k[1], k[2], k[3], 1) end
    for i = 1, 3 do b.s[i]:SetColorTexture(c[1], c[2], c[3], 1); if c2 and b.s[i].SetGradient and CreateColor then b.s[i]:SetColorTexture(1, 1, 1, 1); pcall(b.s[i].SetGradient, b.s[i], "HORIZONTAL", CreateColor(c[1], c[2], c[3], 1), CreateColor(c2[1], c2[2], c2[3], 1)) end end
  end
  function b.show(on) for i = 1, 4 do if not on then b.c[i]:Hide() end end; for i = 1, 3 do if not on then b.s[i]:Hide() end end end
  return b
end
local function button(parent, size, fn)      -- the small round button of the Simple look
  local b = CreateFrame("Button", nil, parent); b.bg = rounded(b); b.t = text(b, "SemiBold", size or 12, "CENTER"); b.t:SetPoint("CENTER"); b:SetHeight(26)
  function b.label(t, w, c, tc) b.t:SetText(t); b:SetWidth(w); b.bg.set(0, 0, w, 26, 7); b.bg.color(c or {0.22, 0.157, 0.353}); b.c = c or {0.22, 0.157, 0.353}; b.t:SetTextColor(unpack(tc or {0.902, 0.827, 1})) end
  b:SetScript("OnClick", function(self) if self.fn then self.fn() end end); return b
end
-- what the small pop-ups are made of, the same look as the window
T.look = {button = button, text = text, put = put, rounded = rounded, item = item, logo = PATH .. "icon.tga",
  card = function(f) local a, b = rounded(f, "BACKGROUND"), rounded(f, "BORDER"); return function(w, h) a.set(0, 0, w, h, 16); a.color({0.255, 0.22, 0.36}); b.set(1, 1, w - 2, h - 2, 15); b.color(BG) end end,
  big = function(f, label, c, tc, fn) local b = CreateFrame("Button", nil, f); b:SetSize(160, 34); b:SetPoint("TOPLEFT", label == "Roll" and 16 or 184, -94); b.bg = rounded(b); b.bg.set(0, 0, 160, 34, 10); b.bg.color(c); b.t = text(b, "SemiBold", 13.5, "CENTER"); b.t:SetPoint("CENTER"); b.t:SetText(label); b.t:SetTextColor(unpack(tc))
    b:SetScript("OnEnter", function() b.bg.color({math.min(1, c[1] + 0.07), math.min(1, c[2] + 0.07), math.min(1, c[3] + 0.07)}) end); b:SetScript("OnLeave", function() b.bg.color(c) end); b:SetScript("OnClick", fn); return b end}
local function whisper(raw) local fn = ChatFrameUtil and ChatFrameUtil.SendTell or ChatFrame_SendTell; if fn then fn(raw) end end
local function hover(f, d)
  if d.link or d.tip then GameTooltip:SetOwner(f, "ANCHOR_CURSOR"); GameTooltip:ClearLines(); if d.link then pcall(GameTooltip.SetHyperlink, GameTooltip, d.link:match("item:[%-%d:]+") or d.link) else for _, t in ipairs(d.tip) do GameTooltip:AddLine(t) end end; GameTooltip:Show() end
end
local function clicked(d)
  if d.link and IsShiftKeyDown() then local get = C_Item.GetItemInfo or GetItemInfo; local _, full = get(d.link:match("item:(%d+)") or 0); if full then if HandleModifiedItemClick and HandleModifiedItemClick(full) then return end; if ChatEdit_InsertLink then ChatEdit_InsertLink(full) end end; return end
  if d.click then d.click() end
end

---------------------------------------------------------------- the pieces a page is made of, one pool per kind
local make, paint, pool, used = {}, {}, {}, {}
local function take(kind) local p = pool[kind]; if not p then p = {}; pool[kind] = p end; used[kind] = (used[kind] or 0) + 1; local f = p[used[kind]]
  if not f then f = CreateFrame("Frame", nil, body); f:EnableMouse(true); f:SetScript("OnMouseUp", function(self) if self.d then clicked(self.d) end end); f:SetScript("OnEnter", function(self) if self.d then hover(self, self.d); if self.light and (self.d.click or self.d.link) then self.light(true) end end end); f:SetScript("OnLeave", function(self) GameTooltip:Hide(); if self.light then self.light(false) end end); make[kind](f); p[used[kind]] = f end; return f end

-- Simple: a line in a card
function make.row(f)
  f.bg = rounded(f); f.sep = fill(f, LINE, "ARTWORK"); f.dot = f:CreateTexture(nil, "ARTWORK"); f.dot:SetTexture(PATH .. "dot.tga"); f.icon = f:CreateTexture(nil, "ARTWORK"); f.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
  f.a, f.b, f.r, f.s = text(f, "SemiBold", 13), text(f, "Regular", 11), text(f, "Regular", 12.5, "RIGHT"), text(f, "Regular", 11, "RIGHT"); f.go = text(f, "Regular", 17); f.go:SetText(GRAY .. "›|r"); f.btn = button(f); f.light = function(on) f.bg.color(on and HOVER or CARD) end
end
function paint.row(f, d, w, h)
  f.bg.set(0, 0, w, h, 10, d.first or false, d.last or false); f.bg.color(CARD); f.sep:SetShown(not d.first); put(f.sep, f, 14, 0, w - 28, 1)
  local x = 14; f.dot:SetShown(d.dot ~= nil); if d.dot ~= nil then put(f.dot, f, x, h / 2 - 4, 8, 8); if d.dot then f.dot:SetVertexColor(0.373, 0.839, 0.545) else f.dot:SetVertexColor(0.29, 0.267, 0.376) end; x = x + 19 end
  f.icon:SetShown(d.icon ~= nil); if d.icon then f.icon:SetTexture(d.icon); put(f.icon, f, x, h / 2 - 12, 24, 24); x = x + 34 end
  local right = w - 14; f.go:SetShown(d.click ~= nil and not d.btn and not d.plain); if d.click and not d.btn and not d.plain then put(f.go, f, right - 6, h / 2 - 11, 12, 20); right = right - 16 end
  f.btn:SetShown(d.btn ~= nil); if d.btn then f.btn.fn = d.btn[2]; f.btn.label(d.btn[1], 76); f.btn:ClearAllPoints(); f.btn:SetPoint("RIGHT", f, "RIGHT", -12, 0); right = right - 84 end
  local wide = d.r and d.r ~= "" and (d.wide or 150) or 0; f.r:SetShown(wide > 0); f.s:SetShown(wide > 0 and d.rsub ~= nil and d.rsub ~= "")
  if wide > 0 then f.r:SetText(d.r); f.s:SetText(GRAY .. (d.rsub or "") .. "|r"); put(f.r, f, right - wide, f.s:IsShown() and 6 or h / 2 - 8, wide, 16); put(f.s, f, right - wide, 23, wide, 14) end
  f.a:SetText(d.name); f.b:SetText(GRAY .. (d.sub or "") .. "|r"); local sub = d.sub and d.sub ~= ""; f.b:SetShown(sub and true or false); put(f.a, f, x, sub and 6 or h / 2 - 8, right - wide - x - 8, 16); put(f.b, f, x, 23, right - wide - x - 8, 14)
end
function make.h2(f) f.a, f.r = text(f, "SemiBold", 11.5), text(f, "Regular", 11.5, "RIGHT") end
function paint.h2(f, d, w) f.a:SetText(GRAY .. d.title .. "|r"); f.r:SetText((d.click and ACCENT or GRAY) .. (d.right or "") .. "|r"); put(f.a, f, 4, 10, w * 0.6, 14); put(f.r, f, w * 0.6, 10, w * 0.4 - 4, 14) end
function make.hero(f) f.icon = f:CreateTexture(nil, "ARTWORK"); f.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92); f.a, f.b = text(f, "Bold", 21), text(f, "Regular", 12.5); f.btn = button(f) end
function paint.hero(f, d, w) local x = 4; f.icon:SetShown(d.icon ~= nil); if d.icon then f.icon:SetTexture(d.icon); put(f.icon, f, 4, 12, 44, 44); x = 62 end; f.a:SetText(d.title); f.b:SetText(GRAY .. (d.sub or "") .. "|r"); put(f.a, f, x, 11, w - x - 90, 26); put(f.b, f, x, 38, w - x - 90, 16)
  f.btn:SetShown(d.btn ~= nil); if d.btn then f.btn.fn = d.btn[2]; f.btn.label(d.btn[1], 80); f.btn:ClearAllPoints(); f.btn:SetPoint("RIGHT", f, "RIGHT", -4, 0) end end
function make.back(f) f.a = text(f, "SemiBold", 12.5); f.light = function(on) f.a:SetAlpha(on and 1 or 0.85) end end
function paint.back(f, d, w) f.a:SetText(ACCENT .. "‹  Back|r"); put(f.a, f, 4, 8, 120, 16) end
function make.nums(f) f.v, f.l = {}, {}; for i = 1, 4 do f.v[i], f.l[i] = text(f, "Bold", 24), text(f, "Regular", 11.5) end end
function paint.nums(f, d, w) for i = 1, 4 do local x = d.nums[i]; f.v[i]:SetShown(x ~= nil); f.l[i]:SetShown(x ~= nil); if x then f.v[i]:SetText(x[1]); f.l[i]:SetText(GRAY .. x[2] .. "|r"); put(f.v[i], f, 4 + (i - 1) * 145, 4, 140, 28); put(f.l[i], f, 4 + (i - 1) * 145, 34, 140, 14) end end end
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
function make.sline(f) f.bg = rounded(f); f.a, f.r = text(f, "Regular", 12), text(f, "Regular", 12, "RIGHT"); f.light = function(on) f.bg.color(on and HOVER or CARD) end end
function paint.sline(f, d, w, h) f.bg.set(0, 0, w, h, 10, d.first or false, d.last or false); f.bg.color(CARD); f.a:SetText(d.a or ""); f.r:SetText(d.r or ""); local r = d.r and d.r ~= "" and (d.wide or 235) or 0; put(f.a, f, 12, h / 2 - 8, w - 28 - r, 16); put(f.r, f, w - 12 - r, h / 2 - 8, r, 16) end
function make.note(f) f.a = text(f, "Regular", 12.5); f.a:SetWordWrap(true); f.a:SetJustifyV("TOP") end
function paint.note(f, d, w, h) font(f.a, simple() and "Regular" or "term", simple() and 12.5 or 13); f.a:SetText(GRAY .. d.note .. "|r"); put(f.a, f, simple() and 4 or 10, 8, w - 20, h - 8) end

-- Terminal
function make.bar(f) f.bg = fill(f, CARD); f.bg:SetAllPoints(); f.a, f.r = text(f, "term", 13), text(f, "term", 13, "RIGHT") end
function paint.bar(f, d, w) if d.live then f.bg:SetColorTexture(0.353, 0.145, 0.565, 1) else f.bg:SetColorTexture(0.173, 0.114, 0.267, 1) end; f.a:SetText((d.live and "|cffffffff" or ACCENT) .. d.title .. "|r"); f.r:SetText((d.click and ACCENT or d.live and "|cffead9ff" or "|cffc3bbd6") .. (d.right or "") .. "|r"); put(f.a, f, 10, 5, w * 0.6 - 10, 15); put(f.r, f, w * 0.4, 5, w * 0.6 - 10, 15) end
local function cells(f, size) f.c = {}; for i = 1, 9 do f.c[i] = text(f, "term", size) end end
local function place(f, cols, w, y) local x = 0; for i = 1, 9 do local c = cols[i]; f.c[i]:SetShown(c ~= nil); if c then f.c[i]:SetJustifyH(c.right and "RIGHT" or "LEFT"); put(f.c[i], f, x + 10, y, c.w - (c.right and 20 or 12), 15); x = x + c.w end end end
function make.th(f) f.bg = fill(f, BG); f.bg:SetAllPoints(); f.line = fill(f, LINE, "ARTWORK"); cells(f, 12); f.hit = {}; for i = 1, 9 do local b = CreateFrame("Button", nil, f); b:SetHeight(20); b:SetScript("OnClick", function() if f.d and f.d.pick then f.d.pick(i) end end); f.hit[i] = b end end
function paint.th(f, d, w, h) place(f, d.cols, w, 4); put(f.line, f, 0, h - 1, w, 1); local x = 0; for i = 1, 9 do local c = d.cols[i]; f.hit[i]:SetShown(c ~= nil and d.pick ~= nil); if c then f.c[i]:SetText((d.by == i and ACCENT or "|cff8d86a3") .. c[1] .. "|r"); put(f.hit[i], f, x, 0, c.w); x = x + c.w end end end
function make.tr(f) f.bg = fill(f, CARD); f.bg:SetAllPoints(); cells(f, 13); f.dot = f:CreateTexture(nil, "ARTWORK"); f.dot:SetTexture(PATH .. "dot.tga"); f.light = function(on) if on then f.bg:SetColorTexture(0.173, 0.137, 0.251, 1) elseif f.odd then f.bg:SetColorTexture(0.09, 0.078, 0.122, 1) else f.bg:SetColorTexture(0.118, 0.102, 0.169, 1) end end end
function paint.tr(f, d, w) f.odd = d.odd; f.light(false); place(f, d.cols, w, 3); for i = 1, 9 do if d.cols[i] then f.c[i]:SetText(d.cells[i] or "") end end; f.dot:SetShown(d.dot ~= nil); if d.dot ~= nil then put(f.dot, f, 11, 7, 7, 7); if d.dot then f.dot:SetVertexColor(0.608, 0.906, 0.659) else f.dot:SetVertexColor(0.4, 0.37, 0.48) end end end

---------------------------------------------------------------- from a page to pieces
local function add(kind, x, y, w, h, d) lay[#lay + 1] = {k = kind, x = x, y = y, w = w, h = h, d = d} end
local function sorted(p)
  if not p.key then return p.rows end; local by = sort[p.key]; if not by then return p.rows end; local o = {}; for i, r in ipairs(p.rows) do o[i] = r; r.at = i end
  table.sort(o, function(a, b) local x, y = a.s and a.s[by[1]], b.s and b.s[by[1]]; if x == nil or y == nil or type(x) ~= type(y) then if (x ~= nil) ~= (y ~= nil) then return x ~= nil end; return a.at < b.at end; if x ~= y then if by[2] then return x > y end; return x < y end; return a.at < b.at end); return o
end
local function drawSimple(parts)
  local X, w, y = 90, 580, 2
  for _, p in ipairs(parts) do
    if p.t == "back" then add("back", X, y, w, 28, {click = U.back}); y = y + 28
    elseif p.t == "hero" then add("hero", X, y, w, 66, p); y = y + 68
    elseif p.t == "nums" then add("nums", X, y, w, 54, p); y = y + 58
    elseif p.t == "pills" then local h = layPills(p, w); add("pills", X, y, w, h, p); y = y + h
    elseif p.t == "note" then add("note", X, y, w, p.h or 40, p); y = y + (p.h or 40)
    elseif p.t == "night" then local h = p.btn and #p.mine < 2 and 134 or 98 + math.max(1, math.min(3, #p.mine)) * 18 + (#p.mine > 3 and 28 or 14); add("night", X, y + 6, w, h, p); y = y + h + 12
    elseif p.t == "list" and not p.term then
      if p.title then add("h2", X, y, w, 30, p); y = y + 30 end; local n = p.few and math.min(p.few, #p.rows) or #p.rows
      for i = 1, n do local r = p.rows[i]; r.first, r.last = i == 1, i == n; local h = (r.sub and r.sub ~= "" or r.rsub and r.rsub ~= "" or r.btn) and 43 or 35; add("row", X, y, w, h, r); y = y + h end; y = y + 4
    elseif p.t == "lines" then
      local n, open = #p.rows, false
      for i, r in ipairs(p.rows) do
        if r.head then if i > 1 then y = y + 4 end; add("h2", X, y, w, 30, {title = strip(r[1]), right = strip(r.right), click = r.click}); y = y + 30; open = false
        else local nxt = p.rows[i + 1]; add("sline", X, y, w, r.boss and 27 or 22, {a = r.stat and r[1] .. "   " .. r[2] or r[1], r = r.stat and r[3] .. (r[3] ~= "" and "   " or "") .. r[4] or r.right, first = not open, last = not nxt or nxt.head or false, click = r.click, link = r.link}); y = y + (r.boss and 27 or 22); open = true end
      end; y = y + 6
    end
  end
  total = y + 8
end
local function drawTerm(parts)
  local y = 0
  local function rows(x, w, cols, list, y0) for i, r in ipairs(list) do add("tr", x, y0, w, 21, {cols = cols, cells = r.cells or {r.name, r.sub, r.r}, dot = r.dot, odd = i % 2 == 1, click = r.click or r.btn and r.btn[2], link = r.link, tip = r.tip}); y0 = y0 + 21 end; return y0 end
  for _, p in ipairs(parts) do
    if p.t == "back" then add("bar", 0, y, W - 2, 25, {title = "<  back", click = U.back}); y = y + 25
    elseif p.t == "hero" then add("bar", 0, y, W - 2, 25, {title = strip(p.title), right = p.btn and strip(p.btn[1]):lower() .. "   " .. strip(p.sub) or strip(p.sub), click = p.btn and p.btn[2]}); y = y + 25
    elseif p.t == "pills" then local h = layPills(p, W - 20); add("pills", 8, y, W - 18, h, p); y = y + h
    elseif p.t == "note" then add("note", 0, y, W - 2, p.h or 40, p); y = y + (p.h or 40)
    elseif p.t == "night" then add("bar", 0, y, W - 2, 25, {title = (p.live and "NOW  " or "NEXT RAID  ") .. strip(p.title), right = strip(p.termSub or p.small), live = true}); y = y + 25 end
    if p.pair then                           -- two small tables side by side
      local half, most = math.floor((W - 2) / 2), 0
      for i, s in ipairs(p.pair) do local x, w = (i - 1) * half, i == 1 and half - 1 or W - 2 - half; local cols = {{s[1], w = w - 130}, {s[2] or "", w = 130, right = true}}; add("th", x, y, w, 21, {cols = cols}); most = math.max(most, rows(x, w, cols, s.rows, y + 21)) end; y = most
    end
    if p.t == "list" and not p.plain then
      if p.title then add("bar", 0, y, W - 2, 25, {title = strip(p.title), right = strip(p.right), click = p.click}); y = y + 25 end
      if p.cols and p.cols[2][1] ~= "" then local by = p.key and sort[p.key]; add("th", 0, y, W - 2, 21, {cols = p.cols, by = by and by[1], pick = p.key and function(i) local s = sort[p.key]; sort[p.key] = s and s[1] == i and {i, not s[2]} or {i, p.cols[i].right or false}; U.draw() end}); y = y + 21 end
      y = rows(0, W - 2, p.cols or {{"", w = 330}, {"", w = 220}, {"", w = 208, right = true}}, sorted(p), y)
    elseif p.t == "lines" then
      for i, r in ipairs(p.rows) do if r.head then add("bar", 0, y, W - 2, 25, {title = strip(r[1]), right = strip(r.right), click = r.click}); y = y + 25 else add("tr", 0, y, W - 2, 21, {cols = r.stat and {{"", w = 130}, {"", w = 240}, {"", w = 130}, {"", w = 258}} or {{"", w = 430}, {"", w = 328, right = true}}, cells = r.stat and r or {r[1], r.right}, odd = i % 2 == 1, click = r.click, link = r.link}); y = y + 21 end end
    end
  end
  total = y
end
local function view() return body:GetHeight() end
function U.paint()
  off = math.max(0, math.min(off, total - view())); for k in pairs(used) do used[k] = 0 end
  for _, x in ipairs(lay) do if x.y + x.h > off and x.y < off + view() then local f = take(x.k); f.d = x.d; f:ClearAllPoints(); f:SetPoint("TOPLEFT", body, "TOPLEFT", x.x, off - x.y); f:SetSize(x.w, x.h); paint[x.k](f, x.d, x.w, x.h); f:Show() end end
  for k, p in pairs(pool) do for i = (used[k] or 0) + 1, #p do p[i].d = nil; p[i]:Hide() end end
  local much = total > view(); win.thumb:SetShown(much); if much then local h = math.max(24, view() * view() / total); put(win.thumb, win, W - 6, (simple() and 104 or 42) + (view() - h) * off / (total - view()), 3, h) end
end
function U.page()
  local ok, parts
  if #stack > 0 then ok, parts = pcall(stack[#stack].fn); if ok then table.insert(parts, 1, {t = "back"}) end elseif q then ok, parts = pcall(P.search, q) else ok, parts = pcall(P[tab]) end
  if not ok then C.save("Window: " .. (q and "search" or tab), "error", C.clean(parts)); parts = {{t = "note", note = WARN .. "This page has a problem: " .. C.clean(parts) .. "|r\nType /uncapped old for the old window."}} end; return parts
end
function U.draw() if not win or not win:IsShown() then return end; lay = {}; local parts = U.page(); if simple() then drawSimple(parts) else drawTerm(parts) end; U.chrome(); U.paint() end
local waiting
function U.refresh() if win and win:IsShown() and not waiting then waiting = true; C_Timer.After(1, function() waiting = false; U.draw() end) end end
function U.shown() return win ~= nil and win:IsShown() end
function U.redraw() if U.shown() and #stack > 0 and stack[#stack].run then U.draw() end end
function U.go(t) tab, q, stack, off = t, nil, {}, 0; box:SetText(""); box:ClearFocus(); U.draw() end
function U.open(fn, run) stack[#stack + 1] = {fn = fn, run = run, off = off}; off = 0; U.draw() end
function U.back() local s = table.remove(stack); off = s and s.off or 0; U.draw() end
function U.ask(t) stack, off = {}, 0; q = t; box:SetText(t); U.draw() end
-- one run: its own page in the Simple look, the side window in the Terminal
function U.run(r, boss)
  if not U.shown() or not simple() then return false end; T.setView(r, boss)
  local function page() T.setView(r); return {{t = "hero", title = r.raid, sub = date("%a, %b %d, %H:%M", r.start) .. (r.from and ", from " .. r.from or "")}, {t = "lines", rows = T.lines()}} end
  U.open(page, true); return true
end

---------------------------------------------------------------- pages
local function online() local g, n, all = T.roster(), 0, 0; for _, x in pairs(g) do all = all + 1; if x.on then n = n + 1 end end; return n, all end
-- the guild rank, officers in gold
local function rankOf(x) return x.title and x.title ~= "" and ((x.rank or 99) <= 2 and GOLD or GRAY) .. x.title:gsub("|", "") .. "|r" or "" end
local function personRow(n, g, btn)
  local me, x = C.me(), g[n] or {}; local c = n == me and C.unpackCard(C.myCard()) or C.db().mates[n] or {}; local on = x.on or n == me; local spec = T.specOf(n) or ""; if (x.level or 60) < 60 and x.level and x.level > 0 then spec = "Level " .. x.level end
  local jobs, long = {}, {}; for _, j in ipairs(T.jobsOf(n)) do jobs[#jobs + 1] = j[1]; long[#long + 1] = j[1] .. (j[2] and " " .. j[2] or "") end
  local miss, saved = tonumber(c.me), c.lo and c.lo:gsub(",", ", "):gsub(":", " "):gsub(" Summit", ""):gsub(" Deeps", ""):gsub("'s Lair", "") or ""; local seen = on and "online" or T.ago(x.ago)
  return {n = n, dot = on and true or false, name = C.classed(n, x.c or c.c) .. (c.v and " |T" .. PATH .. "icon.tga:12:12:0:0|t" or ""), sub = #jobs > 0 and table.concat(jobs, ", ") or on and x.zone or "", r = x.title and rankOf(x) or spec, rsub = (x.title and spec ~= "" and spec .. ((c.il or not on and x.ago) and ", " or "") or "") .. (c.il and "ilvl " .. math.floor(tonumber(c.il) or 0) or not on and x.ago and T.ago(x.ago) or ""), click = function() U.open(function() return P.person(n) end) end,
    cells = {"", C.classed(n, x.c or c.c) .. (c.v and " |T" .. PATH .. "icon.tga:12:12:0:0|t" or ""), rankOf(x), WHITE .. spec .. "|r", c.il and GOLD .. ("%.0f"):format(tonumber(c.il) or 0) .. "|r" or "", miss and (miss > 0 and WARN .. "-" .. miss or GOOD .. "ok") .. "|r" or "", WHITE .. table.concat(long, ", ") .. "|r", saved ~= "" and WHITE .. saved .. "|r" or GRAY .. "none|r", on and GOOD .. "online|r" or GRAY .. seen .. "|r"},
    s = {on and 0 or 1, n, x.rank or 99, spec, tonumber(c.il) or -1, miss or 99, table.concat(long, ", "), saved, on and -1 or x.ago or 99999}, tip = c.v and T.tip and T.tip(n, c) or nil, on = on}
end
local GCOLS = {{"", w = 24}, {"Raider", w = 132}, {"Rank", w = 96}, {"Spec", w = 64}, {"ilvl", w = 44, right = true}, {"Ench", w = 50, right = true}, {"Professions", w = 172}, {"Saved", w = 106}, {"Seen", w = 70, right = true}}
local HAS = "\1has"
local pick                                  -- the rank picked on the Guild tab, nil = everybody
function P.guild()
  local g, names, on, offl, all = T.roster(), {}, {}, {}, {}; for n in pairs(g) do names[#names + 1] = n end; if #names == 0 then for n in pairs(C.db().mates) do names[#names + 1] = n end; names[#names + 1] = C.me() end; table.sort(names)
  local ranks, seen = {}, {}; for _, x in pairs(g) do if x.title and x.title ~= "" and not seen[x.title] then seen[x.title] = true; ranks[#ranks + 1] = x end end; table.sort(ranks, function(a, b) return a.rank < b.rank end); if pick and pick ~= HAS and not seen[pick] then pick = nil end; local function has(n) return n == C.me() or C.db().mates[n] ~= nil end
  local pills = {{t = "Everyone", on = not pick, fn = function() pick = nil; off = 0; U.draw() end}}; for _, x in ipairs(ranks) do if #pills < 14 then local t = x.title; pills[#pills + 1] = {t = t:gsub("|", ""), on = pick == t, fn = function() pick = pick ~= t and t or nil; off = 0; U.draw() end} end end
  local with, old = 0, 0; for _, n in ipairs(names) do if has(n) then with = with + 1; local c = C.db().mates[n]; if c and T.verNum(c.tv or c.v) < T.verNum(C.VERSION) then old = old + 1 end end end; table.insert(pills, 2, {t = "Has the addon", on = pick == HAS, fn = function() pick = pick ~= HAS and HAS or nil; off = 0; U.draw() end})
  local total2 = 0; for _, n in ipairs(names) do if not pick or pick == HAS and has(n) or g[n] and g[n].title == pick then total2 = total2 + 1; local r = personRow(n, g); if r.on then on[#on + 1] = r else offl[#offl + 1] = r end end end; for _, r in ipairs(on) do all[#all + 1] = r end; for _, r in ipairs(offl) do all[#all + 1] = r end
  local parts = {}; if #ranks > 0 then parts[1] = {t = "pills", pills = pills} end
  if pick == HAS then parts[#parts + 1] = {t = "note", h = 30, note = with .. " of " .. #names .. " characters have the addon" .. (C.isOfficer(C.me()) and old > 0 and ", " .. old .. " with an older version" or "") .. ". Seen while you were online, in the last 14 days."} end
  if #on > 0 or not pick then parts[#parts + 1] = {t = "list", plain = true, title = "Online now", right = #on .. " of " .. total2, rows = on} end; if #offl > 0 then parts[#parts + 1] = {t = "list", plain = true, title = "Offline", rows = offl} end
  parts[#parts + 1] = {t = "list", term = true, key = "guild", cols = GCOLS, rows = all}; return parts
end
local function gear(c) local o, by = {}, T.bis(); for slot, id, ench in (c.ge or ""):gmatch("(%d+):(%d+):?(%d*)") do slot, id = tonumber(slot), tonumber(id); if slot ~= 4 then local n = T.name(id); if not n then pcall(C_Item.RequestLoadItemDataByID, id) end
    o[#o + 1] = {icon = T.itemIcon(id), name = n and item(id, n) or GRAY .. "item " .. id .. "|r", r = GRAY .. T.slot(id) .. "|r", link = "item:" .. id, cells = {"|T" .. T.itemIcon(id) .. ":14:14:0:0:64:64:5:59:5:59|t " .. (n and item(id, n) or GRAY .. "item " .. id .. "|r"), GRAY .. T.slot(id) .. "|r", ench ~= "" and ench ~= "0" and GOOD .. "enchanted|r" or ""}} end end; return o end
function P.person(n)
  local g = T.roster(); local x, me = g[n] or {}, C.me(); local c = n == me and C.unpackCard(C.myCard()) or C.db().mates[n] or {}; local on = x.on or n == me; local _, full = T.specOf(n); local parts = {}
  parts[1] = {t = "hero", title = C.classed(n, x.c or c.c), sub = (x.title and strip(x.title) .. ", " or "") .. (full and full .. ", " or "") .. (c.il and "ilvl " .. c.il .. ", " or "") .. (on and "online" .. (x.zone and ", " .. x.zone or "") or x.ago and "last seen " .. T.ago(x.ago) .. " ago" or "offline"), btn = on and n ~= me and {"Whisper", function() whisper(x.raw or n) end} or nil}
  local jobs = {}; for _, j in ipairs(T.jobsOf(n)) do local letter; for k, v in pairs(T.LETTER) do if v == j[1] then letter = k end end; local r = letter and C.db().recipes[n .. "/" .. letter]; local many = 0; if r then for _ in r.ids:gmatch("[^%.]+") do many = many + 1 end end
    jobs[#jobs + 1] = {name = j[1], sub = r and many .. " recipes" or "Recipes not shared yet", r = j[2] and tostring(j[2]) or "", cells = {WHITE .. j[1] .. "|r", GRAY .. (r and many .. " recipes" or "recipes not shared yet") .. "|r", GOLD .. (j[2] or "") .. "|r"}, click = r and function() U.open(function() return P.recipes(n, letter) end) end or nil} end
  if #jobs > 0 then parts[#parts + 1] = {t = "list", title = "Professions", rows = jobs} end
  local lock = {}; for name, k in (c.lo or ""):gmatch("([^:,]+):([%d/]+)") do lock[#lock + 1] = {name = name, r = k, cells = {WHITE .. name .. "|r", "", WHITE .. k .. "|r"}} end; if #lock > 0 then parts[#parts + 1] = {t = "list", title = "Saved to", rows = lock} end
  local items = gear(c); if #items > 0 then parts[#parts + 1] = {t = "list", title = "Gear", right = c.me and tonumber(c.me) > 0 and c.me .. " enchants missing" or "all enchanted", rows = items} end
  local f = P.found(n, 12); if f then parts[#parts + 1] = f end
  if c.v then local cv = c.tv or c.v; parts[#parts + 1] = {t = "note", h = 26, note = "Addon version " .. cv .. (T.verNum(cv) < T.verNum(C.VERSION) and " (older than yours)" or T.verNum(cv) > T.verNum(C.VERSION) and " (newer than yours)" or "")} end
  if not c.v and #jobs == 0 then parts[#parts + 1] = {t = "note", note = "Doesn't have the addon yet, so there is not much to see here."} end
  return parts
end
function P.recipes(n, letter)
  local rows = {}; for id, m in pairs(T.makers()) do if m.p == letter then for _, x in ipairs(m) do if x == n then local name = T.recipeName(id); if name then rows[#rows + 1] = {name = name, icon = T.recipeIcon(id), cells = {WHITE .. name .. "|r", "", GRAY .. #m .. (#m == 1 and " person" or " people") .. "|r"}, r = GRAY .. #m .. (#m == 1 and " person" or " people") .. "|r", click = function() U.ask(name) end} end end end end end
  table.sort(rows, function(a, b) return a.name < b.name end); return {{t = "hero", title = T.LETTER[letter], sub = n .. ", " .. #rows .. " recipes"}, {t = "list", rows = rows}}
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
local function bisRow(x, spec) local n, got = T.name(x.id), T.haveText(x.id); local where = x.place[1] .. (x.place[2] ~= "" and ", " .. x.place[2] or ""); return {icon = T.itemIcon(x.id), name = n and item(x.id, n) or GRAY .. "item " .. x.id .. "|r", sub = where, r = GRAY .. x.slot .. "|r", rsub = got and GOOD .. got .. "|r" or nil, link = "item:" .. x.id, plain = true, click = n and function() U.ask(n) end or nil, cells = {GRAY .. x.slot .. "|r", n and item(x.id, n) or GRAY .. "item " .. x.id .. "|r", WHITE .. where .. "|r", got and GOOD .. got .. "|r" or ""}} end
function P.bis(spec)
  local parts = {{t = "hero", title = spec, sub = "BiS list from " .. date("%b %d", T.bis().made) .. ", the same as on uncapped.win"}}
  local got, all = T.haveOf(spec); parts[2] = {t = "note", h = 26, note = "You have " .. got .. " of " .. all .. " BiS items. Only you can see that."}
  for _, k in ipairs({"b", "s", "g", "p"}) do local rows = {}; for i, x in ipairs(T.bisFor(spec, k)) do rows[i] = bisRow(x) end; if #rows > 0 then parts[#parts + 1] = {t = "list", title = T.TIER[k], right = tostring(#rows), cols = {{"Slot", w = 90}, {"Item", w = 270}, {"From", w = 288}, {"You", w = 110, right = true}}, rows = rows} end end
  return parts
end
local function noBis() local got, all = T.coming(); return got and "The BiS list is on its way: " .. math.floor(got / all * 100) .. "%." or "No BiS list yet. An officer copies it from uncapped.win and pastes it in this search box." end
function P.item(id)                          -- one item: which specs, and who that is in the guild
  local x, w, n = T.entry(id), T.wantedBy(id), T.name(id) or "Item " .. id; local parts = {{t = "hero", title = n, icon = T.itemIcon(id), sub = (T.slot(id) ~= "" and T.slot(id) .. ", " or "") .. (x and x.place[1] ~= "" and x.place[1] .. (x.place[2] ~= "" and ", " .. x.place[2] or "") or "")}}
  for _, k in ipairs({"b", "s", "g", "p"}) do local rows = {}; for i, l in ipairs(w[k]) do local names = {}; for j, p in ipairs(l.names) do names[j] = p.has and GRAY .. p.n .. " (has it)|r" or C.classed(p.n, C.classOf(p.n)) end
      local text = #names > 0 and table.concat(names, ", ") or GRAY .. "nobody in the raid roster|r"; rows[i] = {name = l.spec, sub = text, plain = true, cells = {WHITE .. l.spec .. "|r", text}} end
    if #rows > 0 then parts[#parts + 1] = {t = "list", title = T.TIER[k] .. " for", cols = {{"Spec", w = 220}, {"Who", w = 538}}, rows = rows} end end
  if #parts == 1 then parts[2] = {t = "note", note = "Not on the list of any spec on uncapped.win."} end; return parts
end
function P.search(t)
  T.preload(); local low, parts = t:lower(), {}
  local rec = T.recipes(t); local top = rec[1]
  if top then
    local people = crafterRows(top.id, top.m.p); local on = 0; for _, r in ipairs(people) do if r.dot then on = on + 1 end end
    parts[1] = {t = "hero", title = top.n, icon = T.recipeIcon(top.id), sub = #people .. (#people == 1 and " person" or " people") .. " can do this. " .. (on == 0 and "Nobody is" or on == 1 and "1 is" or on .. " are") .. " online."}; parts[2] = {t = "list", cols = MCOLS, rows = people}; local maybe = P.silent(4, top.m.p); if maybe then parts[3] = maybe end
    local also = {}; local miss = T.without(top.id, top.m.p); if #miss > 0 then also[1] = {name = "Still need the recipe", sub = T.LETTER[top.m.p], r = WHITE .. #miss .. (#miss == 1 and " person|r" or " people|r"), tip = miss, plain = true, cells = {WHITE .. "Still need the recipe|r", GRAY .. T.LETTER[top.m.p] .. "|r", WHITE .. table.concat(miss, ", ", 1, math.min(3, #miss)) .. (#miss > 3 and " +" .. #miss - 3 or "") .. "|r"}} end
    for i = 2, math.min(#rec, 9) do local r = rec[i]; also[#also + 1] = {name = r.n, icon = T.recipeIcon(r.id), r = GRAY .. #r.m .. (#r.m == 1 and " person|r" or " people|r"), click = function() U.ask(r.n) end, cells = {WHITE .. r.n .. "|r", GRAY .. T.LETTER[r.m.p] .. "|r", GRAY .. #r.m .. (#r.m == 1 and " person|r" or " people|r")}} end
    if #also > 0 then parts[#parts + 1] = {t = "list", title = #rec > 1 and "Also found" or "Recipe", right = #rec > 9 and #rec - 9 .. " more, type a bit more" or nil, rows = also} end
  end
  local g, who, names = T.roster(), {}, {}; for n in pairs(g) do names[n] = true end; for n in pairs(C.db().mates) do names[n] = true end; for n in pairs(names) do if n:lower():find(low, 1, true) then who[#who + 1] = personRow(n, g) end end
  table.sort(who, function(a, b) if a.on ~= b.on then return a.on end; return a.n < b.n end); while #who > 8 do table.remove(who) end
  if #who > 0 then table.insert(parts, 1, {t = "list", title = "People", cols = GCOLS, rows = who}) end
  local specs = {}; for _, s in ipairs(T.specs(t)) do specs[#specs + 1] = {name = s, sub = "BiS list", r = GRAY .. #T.bisFor(s, "b") .. " BiS|r", click = function() U.open(function() return P.bis(s) end) end, cells = {WHITE .. s .. "|r", GRAY .. "BiS list|r", GRAY .. #T.bisFor(s, "b") .. " BiS|r"}} end
  if #specs > 0 then table.insert(parts, #who > 0 and 2 or 1, {t = "list", title = "BiS lists", rows = specs}) end
  local items, worn = {}, {}; local b = T.bis()
  for id in pairs(b and b.items or {}) do local n = T.name(id); if n and n:lower():find(low, 1, true) then local by, x, mine = T.bisLine(id); local text = (#by.b > 0 and "BiS for " .. table.concat(by.b, ", ") or "") .. (#by.b > 0 and #by.s > 0 and ". " or "") .. (#by.s > 0 and "Strong for " .. table.concat(by.s, ", ") or "") .. (#by.b + #by.s == 0 and (#by.g > 0 and "Side grade for " .. table.concat(by.g, ", ") or #by.p > 0 and "Pre-raid for " .. table.concat(by.p, ", ") or "On nobody's list") or "")
    local got = T.haveText(id); if got then text = GOOD .. "You have it, " .. got .. ".|r " .. text end
    items[#items + 1] = {n = n, icon = T.itemIcon(id), name = item(id, n), sub = text, r = mine and GOLD .. T.TIER[mine] .. " for you|r" or GRAY .. (x.place[2] ~= "" and x.place[2] or x.place[1]) .. "|r", rsub = mine and x.place[2] or x.place[2] ~= "" and x.place[1] or nil, link = "item:" .. id, click = function() U.open(function() return P.item(id) end) end, cells = {item(id, n), WHITE .. (x.place[2] ~= "" and x.place[2] or x.place[1]) .. "|r", (mine and GOLD or WHITE) .. text .. "|r"}} end end
  table.sort(items, function(a, c) return a.n < c.n end); while #items > 12 do table.remove(items) end; if #items > 0 then parts[#parts + 1] = {t = "list", title = "BiS list", right = "from " .. date("%b %d", b.made), cols = {{"Item", w = 230}, {"From", w = 160}, {"Good for", w = 368}}, rows = items} end
  local me, wear = C.me(), {}; for n, c in pairs(C.db().mates) do wear[n] = c end; if me then wear[me] = C.unpackCard(C.myCard()) end
  for n, c in pairs(wear) do for id in (c.ge or ""):gmatch("%d+:(%d+)") do local name = T.name(tonumber(id)); if name and name:lower():find(low, 1, true) then worn[#worn + 1] = {n = n, icon = T.itemIcon(tonumber(id)), name = item(id, name), r = C.classed(n, c.c), rsub = n == me and "you, worn now" or "worn now", link = "item:" .. id, cells = {item(id, name), C.classed(n, c.c), GRAY .. "worn now|r"}} end end end
  table.sort(worn, function(a, c) return a.n < c.n end); while #worn > 10 do table.remove(worn) end; if #worn > 0 then parts[#parts + 1] = {t = "list", title = "Who wears it", rows = worn} end
  local met = T.metList(t); if #met > 0 then parts[#parts + 1] = P.metRows(met, 6, "People you ran with") end
  local f = P.found(t, 15); if f then parts[#parts + 1] = f end
  if #parts > 0 and not top then
    local many, n2 = {}, 0; for key in pairs(C.db().recipes) do local n = key:match("^(.*)/"); if not many[n] then many[n] = true; n2 = n2 + 1 end end
    parts[#parts + 1] = {t = "note", h = 60, note = "Nobody is known to make \"" .. t .. "\". " .. (n2 == 0 and "Nobody has shared recipes yet" or n2 == 1 and "1 person has shared recipes so far" or n2 .. " people have shared recipes so far") .. ". It happens by itself when they open their profession window once with version 0.16 or newer." .. (b and "" or "\n" .. noBis())}
  end
  if #parts == 0 then parts[1] = {t = "note", h = 80, note = "Nothing found for \"" .. t .. "\"." .. (next(C.db().recipes) and "" or "\nRecipes show up once people with the addon open their profession window.") .. (b and "" or "\n" .. noBis())} end
  if not top and #who == 0 and #met == 0 then local s = P.silent(4); if s then parts[#parts + 1] = s end end
  return parts
end

local function runRow(x, raid)
  local open = x.r and function() T.show(x.site and not x.live and x.r.from and x.site or x.r) end or nil
  return {name = x.raid .. (x.live and "  " .. GOLD .. "now|r" or x.practice and "  " .. GOLD .. "practice|r" or ""), sub = (raid and date2(x.start) or date("%Y%m%d", x.start) == date("%Y%m%d") and "Today" or date2(x.start)) .. (x.from and x.from ~= "uncapped.win" and ", from " .. x.from or ""), r = WHITE .. x.down .. (x.down == 1 and " boss" or " bosses") .. "|r", rsub = raid and x.drops .. " drops" or C.clock(x.len), click = open, plain = not open,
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
local eatPage = table3("eat", "Flasks and food", {{"Raider", w = 180}, {"Flask", w = 180}, {"Food", w = 80}, {"Elixirs", w = 318}})
local rollPage = table3("roll", "Rolls", {{"Item", w = 270}, {"Reserved by", w = 200}, {"Rolls", w = 288}})
-- bosses and their loot: what is BiS for you, what you have, who reserved it
local GEM = "|TInterface\\TargetingFrame\\UI-RaidTargetingIcon_3:13:13:0:0|t "      -- Strong. The star is BiS
local STAR, BOLT = "|TInterface\\TargetingFrame\\UI-RaidTargetingIcon_1:13:13:0:0|t ", " |T" .. PATH .. "icon.tga:12:12:0:0|t"
local function reserved(raid, id) local l = T.current(); return l and T.sameRaid(l.raid, raid) and l.sr[id] or {} end
function P.boss(raid, o)
  local rows, me = {}, C.me(); local b = T.bis()
  for _, id in ipairs(o.ids) do local t, have = T.forMe(id); local x, sr, by, mineSR = T.entry(id) or {s = {}}, reserved(raid, id), {}, false; for s, k in pairs(x.s) do if k == "b" then by[#by + 1] = s end end; table.sort(by); for _, n in ipairs(sr) do mineSR = mineSR or n == me end
    local n = T.name(id); if not n then pcall(C_Item.RequestLoadItemDataByID, id) end; local slot = T.slot(id); local first = {}; for i, w in ipairs(sr) do first[i] = i <= 3 and w:match("^%S+") or nil end
    local mark = t == "b" and STAR .. GOLD .. "BiS for you|r" or t == "s" and GEM .. ACCENT .. "Strong for you|r" or t == "g" and GRAY .. "Side grade for you|r" or ""; local note = have and GOOD .. "you have it|r" or mineSR and GOOD .. "you reserved it|r" or ""
    local more = #sr > 0 and "SR: " .. table.concat(first, ", ") .. (#sr > 3 and " +" .. #sr - 3 or "") or #by > 0 and "BiS: " .. table.concat(by, ", ", 1, math.min(#by, 3)) .. (#by > 3 and " +" .. #by - 3 or "") or ""
    rows[#rows + 1] = {o = (t == "b" and 0 or t == "s" and 1 or t == "g" and 2 or #by > 0 and 3 or 4) + (have and 0.5 or 0), n = n or "zz", name = (n and item(id, n) or GRAY .. "loading item " .. id .. "|r"), icon = T.itemIcon(id), sub = (slot ~= "" and slot .. (more ~= "" and "  ·  " or "") or "") .. more, r = mark ~= "" and mark or note, rsub = mark ~= "" and note or "", link = "item:" .. id, wide = 130,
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
function P.away(x)
  local title, down, last = awayText(x); local parts, kills, drops = {{t = "hero", title = title, sub = down .. (x.wipes and ", " .. x.wipes .. (x.wipes == 1 and " wipe" or " wipes") or "") .. (last ~= "" and ". " .. last or "")}}, {}, {}
  for i = #x.kills, 1, -1 do local k = x.kills[i]; local sub = C.clock(k.len or 0) .. ((k.pull or 0) > 1 and ", pull " .. k.pull or ", first pull"); kills[#kills + 1] = {name = k.n, sub = sub, r = GRAY .. date("%H:%M", k.t) .. "|r", plain = true, cells = {WHITE .. k.n .. "|r", GRAY .. sub .. "|r", GRAY .. date("%H:%M", k.t) .. "|r"}}
    for id in (k.ids or ""):gmatch("%d+") do local n = T.name(id); if not n then pcall(C_Item.RequestLoadItemDataByID, tonumber(id)) end; n = n and item(id, n) or GRAY .. "loading item " .. id .. "|r"; drops[#drops + 1] = {name = n, icon = T.itemIcon(tonumber(id)), sub = k.n, link = "item:" .. id, cells = {n, GRAY .. k.n .. "|r"}} end end
  local cols = {{"Boss", w = 330}, {"", w = 228}, {"", w = 200, right = true}}; if #kills > 0 then parts[#parts + 1] = {t = "list", title = "Down", cols = cols, rows = kills} end; if #drops > 0 then parts[#parts + 1] = {t = "list", title = "Epics that dropped", cols = {{"Drop", w = 330}, {"Boss", w = 428}}, rows = drops} end
  local card = T.cardDown(x); local miss = (card or 0) - #x.kills; if miss > 0 then parts[#parts + 1] = {t = "note", h = 30, note = miss .. (miss == 1 and " more boss is down, but its kill message" or " more bosses are down, but their kill messages") .. " didn't get here."} end
  parts[#parts + 1] = {t = "note", h = 30, note = "Comes from " .. (x.from or x.lead) .. "'s addon. Older versions only report kills, not wipes."}; return parts
end
local function awayList() local rows = {}; for _, x in ipairs(T.awayRaids()) do local title, down, last = awayText(x); local wipes = (x.wipes or 0) > 0 and x.wipes .. (x.wipes == 1 and " wipe" or " wipes") or ""; rows[#rows + 1] = {name = title, sub = last, r = GOOD .. down .. "|r", rsub = wipes, cells = {WHITE .. title .. "|r", GRAY .. last .. "|r", GOOD .. down .. "|r"}, click = function() U.open(function() return P.away(x) end) end} end
  return #rows > 0 and {t = "list", title = "Raiding right now", cols = {{"Raiding right now", w = 270}, {"", w = 348}, {"", w = 140, right = true}}, rows = rows} or nil end
-- one raid that is coming up: who signed up, by role, and who is online right now
function P.raid(r)
  local g, me, parts = T.roster(), T.mySpot(r), {}; local left = T.inTime(r.pull)
  parts[1] = {t = "hero", title = r.title, sub = T.raidDay(r.pull) .. (left ~= "" and ", " .. left or "") .. (r.raid ~= "" and ", " .. r.raid or "") .. (r.lead ~= "" and ", led by " .. r.lead or "")}
  parts[2] = {t = "note", h = 30, note = me and GOOD .. "You signed up as " .. T.ROLE[me.r] .. (me.s == "l" and ", late" or me.s == "t" and ", tentative" or me.s == "b" and ", bench" or "") .. ".|r" or GRAY .. "You are not on this sign-up. If you are, log in on uncapped.win once and pick your character.|r"}
  local function group(title, ok) local rows, on = {}, 0; for _, p in ipairs(r.who) do if ok(p) then local x = g[p.n]; local here = p.n == C.me() or x and x.on; if here then on = on + 1 end; local mark = here and GOOD .. "online|r" or x and GRAY .. "offline|r" or GRAY .. "-|r"; local note = p.s == "l" and "late" or p.s == "t" and "tentative" or ""
      rows[#rows + 1] = {name = C.classed(p.n, x and x.c or p.c) .. ((p.n == C.me() or C.db().mates[p.n]) and BOLT or ""), sub = note ~= "" and note or nil, r = mark, cells = {C.classed(p.n, x and x.c or p.c), GRAY .. note .. "|r", mark}, click = x and function() U.open(function() return P.person(p.n) end) end or nil} end end
    if #rows > 0 then parts[#parts + 1] = {t = "list", title = title .. " (" .. #rows .. ")", right = on .. " online", cols = {{title, w = 330}, {"", w = 228}, {"", w = 200, right = true}}, rows = rows} end end
  for _, k in ipairs({"T", "H", "M", "R"}) do group(({T = "Tanks", H = "Healers", M = "Melee", R = "Ranged"})[k], function(p) return p.r == k and p.s ~= "b" end) end; group("Bench", function(p) return p.s == "b" end)
  if #r.who == 0 then parts[#parts + 1] = {t = "note", note = "Nobody signed up yet."} end; return parts
end
function T.openRaid(r) if not win or not win:IsShown() then T.toggle() end; if win and win:IsShown() then U.open(function() return P.raid(r) end) end end
local function nextParts(parts, skip)
  local list, made = T.nextRaids(); local r = list[1]
  if r and not skip then local me, left = T.mySpot(r), T.inTime(r.pull); local spot = me and GOOD .. T.ROLE[me.r] .. (me.s == "l" and ", late" or me.s == "t" and ", tentative" or me.s == "b" and ", bench" or "") .. "|r" or GRAY .. "Not signed up|r"; local open = function() U.open(function() return P.raid(r) end) end; local many = r.n .. (r.size > 0 and " of " .. r.size or "") .. " signed up"
    parts[#parts + 1] = {t = "night", live = false, small = T.raidDay(r.pull) .. (left ~= "" and "  ·  " .. left or ""), title = r.title, sub = (r.raid ~= "" and r.raid .. ", " or "") .. many .. (r.lead ~= "" and ", led by " .. r.lead or ""), termSub = left .. ", " .. many, mineTitle = "You", mine = {{spot}}, btn = {"Who's in", open},
      pair = {{"Next raid", "", rows = {{cells = {WHITE .. "You|r", spot}}, {cells = {WHITE .. "Leader|r", WHITE .. (r.lead ~= "" and r.lead or "-") .. "|r"}}, {cells = {ACCENT .. "see who's in|r"}, click = open}}}, {"Sign-up", "", rows = {{cells = {WHITE .. "Signed up|r", WHITE .. r.n .. (r.size > 0 and " / " .. r.size or "") .. "|r"}}, {cells = {WHITE .. "Starts|r", WHITE .. (left ~= "" and left or T.raidDay(r.pull)) .. "|r"}}}}}} end
  local rows = {}; for i, x in ipairs(list) do if (i > 1 or skip and x.pull > C.now()) and (not skip or x.pull > C.now()) and #rows < 5 then local me = T.mySpot(x); local many = x.n .. (x.size > 0 and " of " .. x.size or "") .. " in"
    rows[#rows + 1] = {name = x.title, sub = T.raidDay(x.pull) .. (x.raid ~= "" and ", " .. x.raid or ""), r = many, rsub = me and "you: " .. T.ROLE[me.r] or "", cells = {WHITE .. x.title .. "|r", GRAY .. T.raidDay(x.pull) .. "|r", WHITE .. many .. "|r"}, click = function() U.open(function() return P.raid(x) end) end} end end
  if #rows > 0 then parts[#parts + 1] = {t = "list", title = "Coming up", cols = {{"Coming up", w = 330}, {"When", w = 228}, {"", w = 200, right = true}}, rows = rows} end
  if C.isOfficer(C.me()) and (not made or C.now() - made > 86400) then parts[#parts + 1] = {t = "note", h = 46, note = made and "The raid times are from " .. date("%a, %I:%M %p", made):gsub(" 0", " ") .. ". Copy new ones on uncapped.win, Loot Log." or "No raid times yet. Copy everything for the addon on uncapped.win, Loot Log, and paste it in the search box."} end
  return #list
end
function P.runs()
  local parts, l, run, dungeon, me = {}, T.current(), nil, nil, C.me(); run, dungeon = C.rec(); local live = run and not dungeon or T.on()
  if l and (not live and l.pull < C.now() - 6 * 3600 or l.id:sub(1, 1) ~= "t" and not next(l.sr)) then l = nil end      -- old, or nobody reserved anything
  if l and not live and l.id:sub(1, 1) == "t" then for _, d in ipairs(C.db().dungeons) do if d.practice == l.id and C.now() - (d.last or 0) > 1200 then l = nil; break end end end      -- a practice run that is over
  if not live then parts[1] = P.connect() end
  if not live then local al = awayList(); if al then parts[#parts + 1] = al end; nextParts(parts) end
  if l or live then
    local mine, ids, have, others = {}, {}, {}, {}; for id, who in pairs(l and l.sr or {}) do for _, n in ipairs(who) do have[n] = true; if n == me then ids[#ids + 1] = id; others[id] = #who - 1 end end end; table.sort(ids); local picked = 0; for _ in pairs(have) do picked = picked + 1 end
    for i, id in ipairs(ids) do mine[i] = {item(id, T.name(id) or "item " .. id) .. (T.have(id) and GRAY .. "  you have it|r" or ""), others[id], id}; if not T.name(id) then pcall(C_Item.RequestLoadItemDataByID, id) end end
    local when = l and (date("%Y%m%d", l.pull) == date("%Y%m%d", C.now()) and "Tonight" or date2(l.pull)) .. ", " .. date("%I:%M %p", l.pull):gsub("^0", "") or ""
    local left = {"Your reserves", "Others on it", rows = {}}; for _, m in ipairs(mine) do left.rows[#left.rows + 1] = {cells = {m[1], m[2] == 0 and GOOD .. "only you|r" or WHITE .. m[2] .. "|r"}, link = "item:" .. m[3]} end; if #mine == 0 then left.rows[1] = {cells = {GRAY .. (l and "nothing reserved|r" or "no list loaded|r")}} end; left.rows[#left.rows + 1] = {cells = {ACCENT .. "see everyone|r"}, click = function() U.open(srPage) end}
    local ready = {"Ready check", "", rows = {}}; local function add2(a, b, fn, tip) ready.rows[#ready.rows + 1] = {cells = {WHITE .. a .. "|r", b}, click = fn, tip = tip} end
    if T.watching() then
      local seen, fl, food, miss = 0, 0, 0, {}; for i = 1, GetNumGroupMembers() do local n = IsInRaid() and C.short((GetRaidRosterInfo(i))) or i == GetNumGroupMembers() and me or C.short(UnitName("party" .. i)); if n then local x = T.ate[n]; if x then seen = seen + 1; if x.f or #x.e > 0 then fl = fl + 1 end; if x.d then food = food + 1 end end; if l and not have[n] then miss[#miss + 1] = n end end end
      if C.isOfficer(me) then add2("Flask or elixir", WHITE .. fl .. " of " .. seen .. "|r", function() U.open(eatPage) end); add2("Food", WHITE .. food .. " of " .. seen .. "|r", function() U.open(eatPage) end) else local x = T.ate[me]; add2("Your flask", x and ((x.f or #x.e > 0) and GOOD .. "yes|r" or WARN .. "no|r") or GRAY .. "?|r"); add2("Your food", x and (x.d and GOOD .. "yes|r" or WARN .. "no|r") or GRAY .. "?|r") end
      if l and C.isOfficer(me) then add2("No soft reserves", #miss == 0 and GOOD .. "nobody|r" or WARN .. #miss .. (#miss == 1 and " raider|r" or " raiders|r"), nil, #miss > 0 and miss or nil) end
    else add2("Raiders with reserves", WHITE .. picked .. "|r"); add2("Check code", GOLD .. (l and l.sum or "-") .. "|r"); add2("Flasks and food", GRAY .. "shows in the raid|r") end
    parts[#parts + 1] = {t = "night", live = live, small = live and "Live now" .. (run and #run.bosses > 0 and ", " .. C.downOf(run) .. " down" or "") or when, title = run and live and run.raid or l.raid, sub = l and "Soft reserves are loaded. " .. picked .. (picked == 1 and " raider" or " raiders") .. " picked." or "Recording this raid.", termSub = (live and "live" or when) .. (l and ", SR loaded, " .. picked .. " picked" or ", no SR list"), mineTitle = "Your reserves", mine = #mine > 0 and mine or {{GRAY .. (l and (T.locked(l) and "None|r" or "None yet|r") or "-|r")}}, btn = l and {"See everyone", function() U.open(srPage) end} or nil, pair = {left, ready}}
    local none = l and T.noReserve(l); if none then parts[#parts + 1] = {t = "note", h = 34, note = WARN .. none .. "|r"} end
    if live then local al = awayList(); if al then parts[#parts + 1] = al end end
    if live and run then local bl = bossList(run.raid); if bl then parts[#parts + 1] = bl end end
    if live and simple() then local rows = {}; for i, r in ipairs(ready.rows) do rows[i] = {name = strip(r.cells[1]), r = r.cells[2], click = r.click, tip = r.tip} end; parts[#parts + 1] = {t = "list", plain = true, title = "Ready check", rows = rows} end
    if live and run then local drops = {}; for i = #run.bosses, 1, -1 do for _, x in ipairs(run.bosses[i].loot) do if #drops < 6 and not T.isMat(x.i) then drops[#drops + 1] = {name = C.icon(x.i) .. C.pretty(x.i), sub = run.bosses[i].name, link = x.i, cells = {C.icon(x.i) .. C.pretty(x.i), GRAY .. run.bosses[i].name .. "|r"}} end end end; if #drops > 0 then parts[#parts + 1] = {t = "list", title = "Latest drops", rows = drops} end end
  end
  if live then nextParts(parts, true) end
  if not live then local bl = bossList(); if bl then parts[#parts + 1] = bl end end
  local list = runList(true, simple() and 6 or 10); if #list.rows == 0 then parts[#parts + 1] = {t = "note", note = "No raids yet. The guild's raids show up here a few minutes after you log in."} else parts[#parts + 1] = list end
  return parts
end
-- Testing: officers only. A practice run from start to end: is everything ready, open the rolls, and does the loot end up with the winner
function P.testing()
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
      local a = v.w and v.w .. " won" .. (v.all and " (open for everybody)" or "") or "nobody rolled"; local b = de and "disenchanted" or who and "with " .. who or "not seen yet"
      rep[#rep + 1] = {name = "|cff66aaff" .. v.n .. "|r", link = "item:" .. v.i, sub = a .. (fine and "" or ", " .. b) .. (#out > 0 and ". Ignored: " .. table.concat(out, ", ") or ""), r = fine and GOOD .. "matches|r" or WARN .. "check|r", plain = true, cells = {"|cff66aaff" .. v.n .. "|r", WHITE .. a .. "|r", (#out > 0 and WARN .. "ignored: " .. table.concat(out, ", ") .. "|r  " or "") .. GRAY .. b .. "|r", fine and GOOD .. "matches|r" or WARN .. "check|r"}} end end
    parts[#parts + 1] = {t = "list", title = "Report", right = good .. " of " .. #rep .. " went to the winner", cols = {{"Item", w = 230}, {"Result", w = 190}, {"Who has it", w = 238}, {"", w = 100, right = true}}, rows = rep}
  end
  parts[#parts + 1] = {t = "note", h = 44, note = "Reserved items: only the people who reserved them can roll. A /roll by hand is written down but doesn't count. Afterwards /reload and add your file on uncapped.win, Testing."}
  parts[#parts + 1] = {t = "list", title = "More", rows = {{name = "Rolls start by themselves", sub = "When you are the loot master and open the loot", r = ACCENT .. (db.map.noauto and "off" or "on") .. "|r", plain = true, click = function() db.map.noauto = not db.map.noauto or nil; U.draw() end, cells = {WHITE .. "Rolls start by themselves|r", GRAY .. "when you are the loot master and open the loot|r", ACCENT .. (db.map.noauto and "off" or "on") .. "|r"}}, {name = "Items go to the winner", sub = "You are the loot master and the loot is open", r = ACCENT .. (db.map.nogive and "by hand" or "by itself") .. "|r", plain = true, click = function() db.map.nogive = not db.map.nogive or nil; U.draw() end, cells = {WHITE .. "Items go to the winner|r", GRAY .. "you are the loot master and the loot is open|r", ACCENT .. (db.map.nogive and "by hand" or "by itself") .. "|r"}}, {name = "Technical test page", sub = "What the game lets the addon read", click = function() win:Hide(); T.oldTest() end, cells = {WHITE .. "Technical test page|r", GRAY .. "what the game lets the addon read|r", ACCENT .. "open|r"}}, {name = "Old window", sub = "The one from 0.15", click = function() win:Hide(); T.oldWindow() end, cells = {WHITE .. "Old window|r", GRAY .. "the one from 0.15|r", ACCENT .. "open|r"}}}}
  return parts
end
local function settings()
  local db, me = C.db(), C.me(); local rows = {}
  local function s(name, sub, value, fn) rows[#rows + 1] = {name = name, sub = sub, r = ACCENT .. value .. "|r", click = function() fn(); U.draw() end, plain = true, cells = {WHITE .. name .. "|r", GRAY .. sub .. "|r", ACCENT .. value .. "|r"}} end
  s("Look", "The logo at the top does the same", simple() and "Simple" or "Terminal", function() U.switch() end)
  s("BiS on item tooltips", "Point at an item to see who it is BiS for", db.map.notip and "off" or "on", function() db.map.notip = not db.map.notip or nil end)
  s("Raid alerts", "1 hour and 15 minutes before a raid you signed up for", db.map.noalert and "off" or "on", function() db.map.noalert = not db.map.noalert or nil end)
  s("Who a drop is BiS for", "A pop-up in your own raid when a boss is looted", db.nodrops and "off" or "on", function() db.nodrops = not db.nodrops or nil end)
  s("Boss news", "A pop-up and a chat line when another guild raid kills a boss", db.news and "on" or "off", function() db.news = not db.news or nil end)
  s("Map icon", "The round button at the minimap", db.map.off and "off" or "on", function() db.map.off = not db.map.off or nil; T.mini() end)
  s("This character", "Records and shares. Off = it does nothing at all", db.on[me] and "on" or "off", function() if db.on[me] then db.off[me] = true; db.on[me] = nil else db.off[me] = nil; db.on[me] = true; pcall(T.wake) end end)
  rows[#rows + 1] = {name = "What it saves and shares", sub = "Everything, in plain words", click = function() U.open(P.about) end, cells = {WHITE .. "What it saves and shares|r", GRAY .. "everything, in plain words|r", ACCENT .. "read|r"}}
  if C.isOfficer(me) and T.quiet() and not C.newer() then local sure = T.sure and GetTime() - T.sure < 8; s("Send " .. C.VERSION .. " to everyone", "Test version. Nobody is told about it until you press this", sure and "press again" or "send", function() if sure then T.sure = nil; T.push() else T.sure = GetTime() end end) end
  if C.isOfficer(me) and T.behind() > 0 and not C.newer() then rows[#rows + 1] = {name = "Ask people to update", sub = T.behind() .. " have an older version", click = T.remind, cells = {WHITE .. "Ask people to update|r", GRAY .. T.behind() .. " have an older version|r", ACCENT .. "ask|r"}} end
  rows[#rows + 1] = {name = "How it used to look!", sub = "Melon's first version, still in here", click = function() win:Hide(); T.oldWindow() end, cells = {WHITE .. "How it used to look!|r", GRAY .. "Melon's first version, still in here|r", ACCENT .. "open|r"}}
  return {t = "list", rows = rows}
end
-- shows until your Discord is connected on uncapped.win
function P.connect()
  if not T.needLink() then return end; local ask = function() C.db().map.linked = C.now(); C.say("Thanks! An officer approves it once, then you are set."); U.draw() end
  return {t = "list", title = "Connect your Discord", right = "for soft reserves, coming soon", cols = {{"", w = 260}, {"", w = 340}, {"", w = 158, right = true}}, rows = {
    {name = "Sign up on uncapped.win", sub = "Once. An officer approves your character", r = ACCENT .. "Copy the link|r", click = T.copySite, cells = {WHITE .. "Sign up on uncapped.win|r", GRAY .. "once, an officer approves your character|r", ACCENT .. "copy the link|r"}},
    {name = "Done already?", sub = "This goes away", r = ACCENT .. "I did it|r", click = ask, cells = {WHITE .. "Done already?|r", GRAY .. "this goes away|r", ACCENT .. "I did it|r"}}}}
end
-- people from your dungeons, with your own mark and note. Only on this PC
local function note(n, m)
  local f = win.noteBox; if not f then
    f = CreateFrame("Frame", "UncappedAddonNote", UIParent, "BackdropTemplate"); win.noteBox = f; f:SetSize(430, 78); f:SetPoint("CENTER", 0, 120); f:SetFrameStrata("DIALOG"); T.flat(f, 0.078, 0.071, 0.11, 0.98); tinsert(UISpecialFrames, "UncappedAddonNote")
    f.t = text(f, "Regular", 12); f.t:SetPoint("TOPLEFT", 14, -12); local e = CreateFrame("EditBox", nil, f, "BackdropTemplate"); e:SetSize(402, 28); e:SetPoint("BOTTOM", 0, 14); T.flat(e, 0.169, 0.129, 0.251, 1); font(e, "Regular", 13); e:SetTextInsets(8, 8, 0, 0); e:SetAutoFocus(false); e:SetMaxLetters(80); f.e = e
    e:SetScript("OnEscapePressed", function() f:Hide() end); e:SetScript("OnEnterPressed", function() local t = e:GetText():gsub("[|%c]", " "):gsub("^%s+", ""):gsub("%s+$", ""); f.m.note = t ~= "" and t or nil; f:Hide(); U.draw() end)
  end
  f.m = m; f.t:SetText(GRAY .. "Your note about |r" .. n .. GRAY .. ". Enter saves it. Only you see it.|r"); f.e:SetText(m.note or ""); f:Show(); f.e:SetFocus()
end
function P.metOne(n)
  local m = T.met()[n]; if not m then return {{t = "note", note = n .. " is not in your list anymore."}} end
  local function row(name, sub, r, fn) return {name = name, sub = sub, r = r, click = function() fn(); U.draw() end, plain = true, cells = {WHITE .. name .. "|r", GRAY .. sub .. "|r", r}} end; local on = GOOD .. "yes|r"
  return {{t = "hero", title = C.classed(n, m.c), sub = m.k .. (m.k == 1 and " run" or " runs") .. " together, last " .. (m.w or "?") .. ", " .. date2(m.at) .. (m.g and ", guild" or "")}, {t = "list", title = "Only you see this", rows = {
    row("Cool", "Would run with them again", m.mark == "good" and on or "", function() m.mark = m.mark ~= "good" and "good" or nil end), row("Avoid", "You get a line in your chat when you group with them", m.mark == "bad" and on or "", function() m.mark = m.mark ~= "bad" and "bad" or nil end),
    row("Note", m.note or "Nothing written yet", ACCENT .. (m.note and "change|r" or "write|r"), function() note(n, m) end), row("Forget", "Takes them off your list", ACCENT .. "forget|r", function() T.met()[n] = nil; U.back() end)}}}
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
-- the two lists that are only yours
function P.yours()
  local _, full = T.specOf(C.me()); local rows, n = {}, #T.metList(); if full and T.bis() then local got, all = T.haveOf(full); rows[1] = {name = "Your BiS list", sub = full, r = WHITE .. got .. " of " .. all .. "|r", click = function() U.open(function() return P.bis(full) end) end, cells = {WHITE .. "Your BiS list|r", GRAY .. full .. "|r", GOLD .. got .. " of " .. all .. "|r"}} end
  rows[#rows + 1] = {name = "People you ran with", sub = "Mark them cool or avoid, and write a note", r = WHITE .. n .. "|r", click = function() U.open(P.metAll) end, cells = {WHITE .. "People you ran with|r", GRAY .. "mark them cool or avoid, and write a note|r", GOLD .. n .. "|r"}}
  return {t = "list", title = "Only you see this", rows = rows}
end
-- crafters whose recipes are not known yet, so a search can't find them
function P.silent(few, letter)
  local l, rows = T.silent(letter), {}; if #l == 0 then return end
  for i = 1, math.min(few, #l) do local x = l[i]; rows[i] = {dot = x.on and true or false, name = C.classed(x.n, x.c), sub = x.job .. ", " .. x.why, plain = true, btn = x.on and x.n ~= C.me() and {"Whisper", function() whisper(x.raw or x.n) end} or nil, cells = {"", C.classed(x.n, x.c), WHITE .. x.job .. "|r", GRAY .. x.why .. "|r", x.on and x.n ~= C.me() and ACCENT .. "whisper|r" or ""}} end
  if #l > few then rows[#rows + 1] = {name = ACCENT .. "See all|r", r = GRAY .. #l .. "|r", click = function() U.open(function() return {{t = "hero", title = "Recipes not shared yet", sub = "They need version 0.16 or newer, and have to open their profession window once."}, P.silent(5000, letter)} end) end, cells = {"", ACCENT .. "see all " .. #l .. "|r"}} end
  return {t = "list", title = letter and "Might know it too" or "Recipes not shared yet", right = letter and "recipes not shared yet" or "the search can't find these", cols = {{"", w = 24}, {"Who", w = 180}, {"Profession", w = 140}, {"Why", w = 270}, {"", w = 144, right = true}}, rows = rows}
end
function P.about()
  local rows = {}; for _, x in ipairs({{"The guild gets", "class, spec, level, gear, enchants, professions, recipes you know, durability, raid lockouts, boss kills, weekly quest, and finished guild raids"}, {"Your raid gets", "potions and runes you used on a boss, and if your weapon had an oil or stone"}, {"Officers' copies save", "the guild list from the game, for the website: names, rank, level, class, last online and professions. No notes, no zones"}, {"Only on your PC", "your dungeons, crafting cooldowns, damage, healing and deaths. They are never sent"}, {"Your bags and bank", "the addon looks if you already have an item from the BiS list. None of it is shared: not with the guild, not with officers, not with the website"}, {"People you ran with", "names from your dungeons, and your cool, avoid and notes. Only on your PC. Nobody else can see them"}, {"Officers see", "who has a flask and food before a pull, in guild raids. Everybody else sees only themselves"}, {"Never", "whispers, gold, chat. It doesn't click, trade or write in chat for you"}, {"The website gets", "only what an officer uploads by hand: bosses, who was there, drops and who has them"}}) do rows[#rows + 1] = {t = "hero", title = x[1]}; rows[#rows] = {t = "note", h = 44, note = WHITE .. x[1] .. ": |r" .. GRAY .. x[2] .. ".|r"} end
  table.insert(rows, 1, {t = "hero", title = "What it saves and shares", sub = "Version " .. C.VERSION .. (T.quiet() and ", test version" or "")}); return rows
end
function P.me()
  local me, w = C.me(), T.week(); local name, best = T.fastest(); local c = C.unpackCard(C.myCard()); local cds, rows, side = T.cooldowns(), {}, {"Cooldowns", "", rows = {}}
  local function add2(a, b) side.rows[#side.rows + 1] = {cells = {WHITE .. a .. "|r", b}} end
  for _, x in ipairs(cds) do rows[#rows + 1] = {name = x.name, icon = T.recipeIcon(x.id), r = x.ready and GOOD .. "Ready|r" or WHITE .. T.wait(x.left) .. "|r"}; add2(x.name, x.ready and GOOD .. "ready|r" or WHITE .. T.wait(x.left) .. "|r") end
  local quest = C.weekText(c); local q2 = quest == "done" and GOOD .. "done|r" or quest and GOLD .. quest:gsub("/", " of ") .. "|r" or GRAY .. "not picked up|r"; add2("Weekly dungeon quest", q2)
  local locks = {}; for i = 1, GetNumSavedInstances() or 0 do local n, _, reset, _, locked, _, _, raid, _, _, bosses, done = GetSavedInstanceInfo(i); if not C.isSecret(n) and raid and locked and (reset or 0) > 0 then locks[#locks + 1] = {n, (done or 0) .. "/" .. (bosses or 0), reset}; add2(n:gsub(" Summit", ""):gsub(" Deeps", "") .. " lockout " .. (done or 0) .. "/" .. (bosses or 0), WHITE .. T.wait(reset) .. "|r") end end
  add2("Lowest durability", ((tonumber(c.du) or 100) < 40 and WARN or WHITE) .. (c.du or "?") .. "%|r")
  rows[#rows + 1] = {name = "Weekly dungeon quest", r = q2}; for _, x in ipairs(locks) do rows[#rows + 1] = {name = x[1] .. "  " .. GRAY .. x[2] .. "|r", r = WHITE .. T.wait(x[3]) .. "|r"} end
  local nums = {{tostring(w.dungeons), "dungeons this week"}, {tostring(w.bosses), "bosses this week"}}; if best then nums[3] = {C.clock(best), "fastest " .. name} end; if w.deaths > 0 and #nums < 3 then nums[3] = {tostring(w.deaths), "deaths this week"} end
  local left = {"This week", "", rows = {{cells = {WHITE .. "Dungeons|r", GOLD .. w.dungeons .. "|r"}}, {cells = {WHITE .. "Bosses down|r", GOLD .. w.bosses .. "|r"}}, {cells = {WHITE .. "Deaths|r", (w.deaths > 0 and WARN or GRAY) .. w.deaths .. "|r"}}}}; if best then left.rows[4] = {cells = {WHITE .. "Fastest " .. name .. "|r", WHITE .. C.clock(best) .. "|r"}} end
  local set = settings(); local parts = {{t = "hero", title = me or "?", sub = "Your runs and cooldowns stay on your PC."}, {t = "nums", nums = nums, pair = {left, side}}, {t = "list", plain = true, title = "Cooldowns", rows = rows}}
  local con = P.connect(); if con then table.insert(parts, 2, con) end
  if #cds == 0 then parts[#parts + 1] = {t = "note", h = 26, note = "Crafting cooldowns show up after you open your profession window once."} end
  local list = runList(false, 5); parts[#parts + 1] = #list.rows > 0 and list or {t = "note", h = 28, note = "No dungeons yet. Walk into one and it starts by itself."}
  parts[#parts + 1] = P.yours()
  if simple() then parts[#parts + 1] = {t = "list", rows = {{name = "Settings", click = function() U.open(function() return {{t = "hero", title = "Settings", sub = "Uncapped Addon " .. C.VERSION}, settings()} end) end}}} else set.title = "Settings"; set.cols = {{"", w = 210}, {"", w = 390}, {"", w = 158, right = true}}; parts[#parts + 1] = set end
  return parts
end

---------------------------------------------------------------- the frame around it
function U.chrome()
  local s = simple(); local A, Z = win.simple, win.term; A:SetShown(s); Z:SetShown(not s)
  body:ClearAllPoints(); body:SetPoint("TOPLEFT", win, "TOPLEFT", 1, s and -104 or -42); body:SetSize(W - 2, s and H - 112 or H - 68)
  for _, t in ipairs(A.tabs) do local me = t.key == tab and not q and not (stack[1] and stack[1].test); t.bg.show(true); t.bg.set(0, 0, 92, 28, 7); t.bg.color(me and {0.231, 0.2, 0.325} or FIELD); t.t:SetTextColor(unpack(me and {1, 1, 1} or {0.643, 0.616, 0.729})) end
  for _, t in ipairs(Z.tabs) do local me = t.key == tab and not q and not (stack[1] and stack[1].test); if me then t.bg:SetColorTexture(0.639, 0.208, 0.933, 1) else t.bg:SetColorTexture(0.118, 0.102, 0.169, 1) end end
  if win.look ~= s then win.look = s; box:ClearAllPoints(); font(box, s and "Regular" or "term", s and 14.5 or 13); font(win.hint, s and "Regular" or "term", s and 14.5 or 13)
    if s then box:SetPoint("TOPLEFT", win, "TOPLEFT", 128, -56); box:SetSize(500, 38) else box:SetPoint("TOPLEFT", win, "TOPLEFT", 368, -9); box:SetSize(344, 24) end; put(win.hint, box, 0, s and 11 or 5, 330, 18) end
  local typing = box:HasFocus(); win.hint:SetShown(box:GetText() == "" and not typing); A.ring.show(typing); if typing then A.ring.set(88, 54, 584, 42, 13); A.ring.color({0.56, 0.357, 0.84}) end; A.field.set(90, 56, 580, 38, 11); A.field.color(FIELD); A.esc:SetShown(q ~= nil)
  local v = win.ver; local new = C.newer(); font(v.t, s and "Regular" or "term", s and 11.5 or 12); v.t:SetText(new and WARN .. new .. " is out" .. (s and "" or ", you have " .. C.VERSION) .. "|r" or GRAY .. "v" .. C.VERSION .. "|r"); v:ClearAllPoints(); v.t:ClearAllPoints()
  if s then v:SetPoint("TOPLEFT", win, "TOPLEFT", 46, -11); v.t:SetPoint("LEFT") else v:SetPoint("TOPLEFT", win, "TOPLEFT", W - 246, -(H - 24)); v.t:SetPoint("RIGHT") end
  local officer = C.isOfficer(C.me()); win.testS:SetShown(officer and s); win.testT:SetShown(officer and not s)
  local a, b = online(); Z.foot:SetText(GRAY .. (q and "Esc clears. Click a line to open it." or #stack > 0 and "Click back, or press a tab." or tab == "guild" and a .. " of " .. b .. " online. Click a column to sort, a name to open it." or tab == "runs" and "Click a raid for bosses, rolls, deaths and damage." or "Click the logo to switch to Simple.") .. "|r")
end
function U.switch() C.db().map.look = simple() and "term" or nil; off = 0; U.draw() end
local function typed(t)
  if t:find("UN[CWBN]1[@~]") then local ok, m = pcall(T.paste, t); C.say(ok and m or "that didn't work: " .. C.clean(m)); box:SetText(""); box:ClearFocus(); q = nil
  else t = t:match("^%s*(.-)%s*$"); q = #t >= 2 and t or nil end; stack, off = {}, 0; U.draw()
end
local function build()
  win = CreateFrame("Frame", "UncappedAddonWindow", UIParent, "BackdropTemplate"); win:SetSize(W, H); win:SetPoint("CENTER"); win:SetFrameStrata("HIGH"); win:SetMovable(true); win:SetClampedToScreen(true); win:EnableMouse(true); win:RegisterForDrag("LeftButton"); win:SetScript("OnDragStart", win.StartMoving); win:SetScript("OnDragStop", win.StopMovingOrSizing); tinsert(UISpecialFrames, "UncappedAddonWindow"); win:Hide()
  local s = CreateFrame("Frame", nil, win); s:SetAllPoints(); win.simple = s; s.edge = rounded(s, "BACKGROUND"); s.edge.set(0, 0, W, H, 16); s.edge.color(LINE); local in2 = CreateFrame("Frame", nil, s); in2:SetAllPoints(); in2.bg = rounded(in2, "BACKGROUND"); in2.bg.set(1, 1, W - 2, H - 2, 15); in2.bg.color(BG); s = in2
  win.simple.ring, win.simple.field = rounded(s, "BORDER"), rounded(s, "ARTWORK"); local mag = s:CreateTexture(nil, "OVERLAY"); mag:SetTexture(PATH .. "search.tga"); mag:SetVertexColor(0.553, 0.525, 0.639); put(mag, s, 104, 67, 16, 16); win.simple.esc = text(s, "Regular", 11, "RIGHT"); win.simple.esc:SetText(GRAY .. "esc|r"); put(win.simple.esc, s, 616, 69, 42, 14)
  local pill = rounded(s, "ARTWORK"); pill.set(W / 2 - 143, 11, 286, 34, 9); pill.color(FIELD); win.simple.tabs = {}
  for i, t in ipairs({{"runs", "Runs"}, {"guild", "Guild"}, {"me", "Me"}}) do local b = CreateFrame("Button", nil, s); b.key = t[1]; put(b, s, W / 2 - 140 + (i - 1) * 94, 14, 92, 28); b.bg = rounded(b); b.t = text(b, "SemiBold", 12.5, "CENTER"); b.t:SetPoint("CENTER"); b.t:SetText(t[2]); b:SetScript("OnClick", function() U.go(t[1]) end); win.simple.tabs[i] = b end
  local z = CreateFrame("Frame", nil, win); z:SetAllPoints(); win.term = z; local e = fill(z, LINE); e:SetAllPoints(); local zb = z:CreateTexture(nil, "BORDER"); zb:SetColorTexture(BG[1], BG[2], BG[3], 1); put(zb, z, 1, 1, W - 2, H - 2); local name = text(z, "term", 14); name:SetText(ACCENT .. "UNCAPPED|r"); put(name, z, 44, 13, 80, 16); z.tabs = {}
  for i, t in ipairs({{"runs", "Runs"}, {"guild", "Guild"}, {"me", "Me"}}) do local b = CreateFrame("Button", nil, z); b.key = t[1]; put(b, z, 134 + (i - 1) * 67, 9, 68, 24); local l = fill(b, LINE); l:SetAllPoints(); b.bg = b:CreateTexture(nil, "BORDER"); put(b.bg, b, 1, 1, 66, 22); b.t = text(b, "term", 13, "CENTER"); b.t:SetPoint("CENTER"); b.t:SetText(t[2]); b:SetScript("OnClick", function() U.go(t[1]) end); z.tabs[i] = b end
  local l1 = fill(z, {0.231, 0.2, 0.325}, "ARTWORK"); put(l1, z, 346, 9, 374, 24); local l2 = z:CreateTexture(nil, "OVERLAY"); l2:SetColorTexture(0.051, 0.043, 0.075, 1); put(l2, z, 347, 10, 372, 22); local cz = CreateFrame("Frame", nil, z); cz:SetAllPoints(); local pr = text(cz, "term", 14); pr:SetText(GOLD .. ">|r"); put(pr, cz, 354, 13, 12, 16); local fl = fill(z, LINE, "ARTWORK"); put(fl, z, 1, H - 26, W - 2, 1); z.foot = text(z, "term", 12); put(z.foot, z, 10, H - 20, W - 20, 14)
  body = CreateFrame("Frame", nil, win); body:SetClipsChildren(true); body:SetFrameLevel(win:GetFrameLevel() + 5); win:EnableMouseWheel(true); win:SetScript("OnMouseWheel", function(_, d) off = off - d * 63; U.paint() end)
  local over = CreateFrame("Frame", nil, win); over:SetAllPoints(); over:SetFrameLevel(win:GetFrameLevel() + 8); win.thumb = over:CreateTexture(nil, "OVERLAY"); win.thumb:SetColorTexture(0.35, 0.31, 0.47, 1)
  box = CreateFrame("EditBox", nil, win); win.box = box; box:SetFrameLevel(win:GetFrameLevel() + 9); box:SetAutoFocus(false); box:SetMaxLetters(0); box:SetTextColor(1, 1, 1); win.hint = box:CreateFontString(nil, "OVERLAY"); font(win.hint, "Regular", 14.5); font(box, "Regular", 14.5); win.hint:SetJustifyH("LEFT"); win.hint:SetText("|cff8d86a3Item, enchant, person or boss|r")
  box:SetScript("OnEditFocusGained", function() T.preload(); U.chrome() end); box:SetScript("OnEditFocusLost", function() U.chrome() end)
  box:SetScript("OnEscapePressed", function(self) if self:GetText() ~= "" or q then self:SetText(""); q, stack, off = nil, {}, 0; self:ClearFocus(); U.draw() else self:ClearFocus(); win:Hide() end end)
  box:SetScript("OnEnterPressed", function(self) self:ClearFocus(); if q then for _, x in ipairs(lay) do if (x.k == "row" or x.k == "tr") and x.d.click then x.d.click(); return end end end end)
  local wait = false; box:SetScript("OnTextChanged", function(self, user) if not user or wait then return end; wait = true; C_Timer.After(0.25, function() wait = false; typed(self:GetText() or "") end) end)
  local logo = CreateFrame("Button", nil, win); logo:SetFrameLevel(win:GetFrameLevel() + 9); logo:SetSize(26, 26); logo:SetPoint("TOPLEFT", win, "TOPLEFT", 12, -8); local lt = logo:CreateTexture(nil, "ARTWORK"); lt:SetTexture(PATH .. "icon.tga"); lt:SetAllPoints(); local lh = logo:CreateTexture(nil, "HIGHLIGHT"); lh:SetTexture(PATH .. "icon.tga"); lh:SetAllPoints(); lh:SetBlendMode("ADD"); lh:SetAlpha(0.35); logo:SetScript("OnClick", U.switch)
  logo:SetScript("OnEnter", function() GameTooltip:SetOwner(logo, "ANCHOR_LEFT"); GameTooltip:ClearLines(); GameTooltip:AddLine(ACCENT .. "Switch to " .. (simple() and "Terminal" or "Simple") .. "|r"); GameTooltip:AddLine(GRAY .. "Same pages, other look|r"); GameTooltip:Show() end); logo:SetScript("OnLeave", function() GameTooltip:Hide() end)
  local ver = CreateFrame("Button", nil, win); win.ver = ver; ver:SetFrameLevel(win:GetFrameLevel() + 9); ver:SetSize(160, 20); ver.t = text(ver, "Regular", 11.5); ver:SetScript("OnClick", function() if C.newer() then T.link() end end)
  ver:SetScript("OnEnter", function() GameTooltip:SetOwner(ver, "ANCHOR_LEFT"); GameTooltip:ClearLines(); GameTooltip:AddLine(ACCENT .. "You have version " .. C.VERSION .. "|r"); GameTooltip:AddLine(C.newer() and WARN .. C.newer() .. " is out. Click for the link|r" or GRAY .. "Nobody in the guild has shown a newer one|r"); GameTooltip:AddLine(GRAY .. "Still in testing, so updates come often|r"); GameTooltip:Show() end); ver:SetScript("OnLeave", function() GameTooltip:Hide() end)
  local function testing() if #stack > 0 and stack[#stack].test then return end; q, stack = nil, {}; box:SetText(""); box:ClearFocus(); U.open(P.testing); stack[#stack].test = true end
  function T.openTesting() if not win:IsShown() then T.toggle() end; if win:IsShown() then testing() end end
  local ts = button(in2, 11.5, testing); ts.fn = testing; ts:SetFrameLevel(win:GetFrameLevel() + 9); ts.label("Testing", 74); ts:SetPoint("TOPRIGHT", win, "TOPRIGHT", -44, -15); win.testS = ts
  local tt = CreateFrame("Button", nil, z); tt:SetFrameLevel(win:GetFrameLevel() + 9); put(tt, z, W - 80, H - 24, 72, 20); local tx = text(tt, "term", 13, "RIGHT"); tx:SetPoint("RIGHT"); tx:SetText(ACCENT .. "testing|r"); tt:SetScript("OnClick", testing); win.testT = tt
  local x = CreateFrame("Button", nil, win); x:SetFrameLevel(win:GetFrameLevel() + 9); x:SetSize(28, 28); x:SetPoint("TOPRIGHT", win, "TOPRIGHT", -8, -7); local xt = text(x, "Regular", 18, "CENTER"); xt:SetPoint("CENTER"); xt:SetText(GRAY .. "×|r"); x:SetScript("OnClick", function() win:Hide() end)
end
function U.toggle()
  if not win then build() elseif win:IsShown() then win:Hide(); return end
  local run, dungeon = C.rec(); local l = T.current(); stack, q, off = {}, nil, 0; tab = (run and not dungeon or T.on() or l and math.abs(l.pull - C.now()) < 3 * 3600) and "runs" or "guild"
  win:Show(); box:SetText(""); U.draw()
end
