-- Uncapped Addon: Jeeves. NOT SWITCHED ON YET.
-- One day a tiny second addon, UncappedData, can bring the newest BiS list and parses along, packed by uncapped.win, so nobody has to paste them.
-- It only holds text: UncappedData = {v = 1, made = time, bis = "UNB1~...", parse = "UNP1~...@@@UNP1~..."}. Without it this file does nothing.
-- A newer list from an officer or from the guild always wins over what Jeeves brings, and the other way round.
local _, T = ...
local C = T.core
local function bag() local d = UncappedData; return type(d) == "table" and d.v == 1 and d or nil end
local function text(x) return type(x) == "string" and x or "" end
function T.jeevesParse() local d = bag(); return d and text(d.parse) or "" end
function T.jeeves() local d = bag(); if d and text(d.bis) ~= "" and T.jeevesBis then T.jeevesBis(d.bis) end end
-- one line in Settings, only when the second addon is there
function T.jeevesNote() local d = bag(); local at = d and tonumber(d.made); if not at then return end; return "Brought the BiS list and the parses along, from " .. date("%b %d", at) end
