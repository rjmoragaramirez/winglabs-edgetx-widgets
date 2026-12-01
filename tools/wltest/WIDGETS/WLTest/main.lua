-- WLTest v2: crash bisect of the WL Attitude Ind full-screen UI (TX16S MK3 Emergency Mode hunt).
-- Part N builds ONLY element N of buildFull() (horizon replaced by a dummy); 17 builds all of them.
-- Before building, "run N" is written to state.txt; after 5 s without a crash it becomes "ok N".
-- After a crash the next boot still finds "run N": it shows PART N CRASHED and does not rebuild it.

local DIR = "/WIDGETS/WLTest/"
local AI = "/WIDGETS/WLAttitudeInd/"
local NAMES = {
  "background", "mode pill", "state label", "timer label", "dBm label", "LQ label",
  "radio batt % label", "radio batt fill", "radio batt outline", "radio batt nub",
  "BATTERY card", "horizon (dummy)", "ALTITUDE card", "GND SPEED card", "TIMER 1 card",
  "HOME card", "ALL parts",
  "HOME card, no arrow", "open circle only", "arrow line: dynamic+hidden",
  "arrow line: static, rounded", "arrow line: dynamic, no hide", "arrow line: static, hidden",
  "dyn+hidden, not rounded", "FIX A: hidden box > dyn line", "FIX A: box blinks 1 s",
  "FIX B: dyn line moves away", "FIX B: line jumps 1 s",
}
local ALL = 17

local options = { { "Part", VALUE, 1, 1, #NAMES } }

-- Parts 18-23: pieces of the HOME card at its 800x480 position (card 184x111, arrow r=21)
local function homePiece(p)
  local S = lvgl.LCD_SCALE or 1
  local function px(v) return math.floor(v * S + 0.5) end
  local cx, cy, r = 152, 79, 21
  local head = { { cx - 9, cy + 8 }, { cx, cy - 17 }, { cx + 9, cy + 8 } }
  local white, gold = lcd.RGB(0xFFFFFF), lcd.RGB(0xFFC53D)
  local hidden = function() return false end
  local dyn = function() return head end
  local ch = {}
  if p == 18 then
    ch = { { type = "label", x = 11, y = 9, w = 160, text = "HOME", font = SMLSIZE, color = white },
           { type = "label", x = 11, y = 22, w = 160, text = "0 m", font = MIDSIZE, color = white } }
  elseif p == 19 then
    ch = { { type = "circle", x = cx, y = cy, radius = r, filled = false, thickness = px(2), color = white } }
  elseif p == 20 then
    ch = { { type = "line", pts = dyn, thickness = px(3), rounded = true, color = gold, visible = hidden } }
  elseif p == 21 then
    ch = { { type = "line", pts = head, thickness = px(3), rounded = true, color = gold } }
  elseif p == 22 then
    ch = { { type = "line", pts = dyn, thickness = px(3), color = gold } }
  elseif p == 23 then
    ch = { { type = "line", pts = head, thickness = px(3), color = gold, visible = hidden } }
  elseif p == 24 then
    ch = { { type = "line", pts = dyn, thickness = px(3), color = gold, visible = hidden } }
  elseif p == 25 or p == 26 then
    -- fix A: visibility on a plain box, the dynamic line inside has no visible
    local vis = p == 25 and hidden or function() return (getTime() // 100) % 2 == 0 end
    ch = { { type = "box", x = 0, y = 0, w = 184, h = 111, scrollDir = 0, scrollBar = false, visible = vis,
             children = { { type = "line", pts = dyn, thickness = px(3), rounded = true, color = gold } } } }
  elseif p == 27 or p == 28 then
    -- fix B: no visible at all; "hidden" = both points parked outside the clipping box
    local away = { { 1000, 1000 }, { 1001, 1000 }, { 1002, 1000 } }
    local f = p == 27 and function() return away end
      or function() return ((getTime() // 100) % 2 == 0) and head or away end
    ch = { { type = "box", x = 0, y = 0, w = 184, h = 111, scrollDir = 0, scrollBar = false,
             children = { { type = "line", pts = f, thickness = px(3), rounded = true, color = gold } } } }
  end
  lvgl.build({ { type = "rectangle", x = 610, y = 360, w = 184, h = 111, filled = true, rounded = px(8),
                 color = lcd.RGB(0x1C2228), children = ch } })
end

local function readState()
  local f = io.open(DIR .. "state.txt", "r")
  if not f then return "" end
  local s = io.read(f, 32) or ""
  io.close(f)
  return s
end

local function writeState(s)
  local f = io.open(DIR .. "state.txt", "w")
  if f then io.write(f, s .. "          "); io.close(f) end
end

local function loadFrom(dir, name)
  local chunk, err = loadScript(dir .. name .. ".lua")
  if not chunk then error(name .. ": " .. tostring(err)) end
  return chunk()
end

local function msg(wgt, l1, l2, color)
  wgt.l1, wgt.l2, wgt.c1 = l1, l2, color
  if wgt.msgBuilt then return end
  wgt.msgBuilt = true
  lvgl.build({
    { type = "label", x = 10, y = wgt.zone.h - 80, w = 600, text = function() return wgt.l1 end, font = MIDSIZE,
      color = function() return wgt.c1 end },
    { type = "label", x = 10, y = wgt.zone.h - 45, w = 600, text = function() return wgt.l2 end, font = MIDSIZE,
      color = lcd.RGB(0xE0E0E0) },
  })
end

local function dummyHorizon()
  return { M = 0, size = 10, cx = 5, cy = 5, k = 1, bandThick = 1,
    band = { { 0, 0 }, { 1, 1 } }, line = { { 0, 0 }, { 1, 1 } }, ptr = { { 0, 0 }, { 1, 1 } },
    marks = {}, ticks = {}, update = function() end }
end

local function start(wgt)
  local p = wgt.part
  local prev = tonumber(string.match(readState(), "^run (%d+)"))
  lvgl.clear()
  wgt.msgBuilt = false
  if prev and prev == p and not wgt.fresh then
    wgt.mode = "crashed"
    writeState("crashed " .. p)
    msg(wgt, "PART " .. p .. " CRASHED", NAMES[p], lcd.RGB(0xFF4D4F))
    return
  end
  wgt.mode = "running"
  wgt.t0 = getTime()
  writeState("run " .. p)
  local a = { zone = wgt.zone, path = AI, opt = {} }
  a.mkTheme = loadFrom(AI, "themes")
  a.telem = loadFrom(AI, "telem")()
  a.alerts = loadFrom(AI, "alerts")()
  a.mkHorizon = dummyHorizon
  a.opt = { theme = 1, cellWarn = 3.5, cellCrit = 3.3, altWarn = 120, altLow = 15,
            alerts = false, voice = false, haptic = false }
  a.telem.imperial, a.telem.cellsOpt = false, 0
  a.theme = a.mkTheme(1)
  if p > ALL then
    homePiece(p)
  else
    a.only = (p < ALL) and p or nil
    local buildUi = loadFrom(DIR, "uitest")
    buildUi(a)             -- calls lvgl.clear() itself, then builds the selected part(s)
  end
  wgt.msgBuilt = false
  wgt.a = a
  msg(wgt, "RUNNING PART " .. p, NAMES[p] .. " - wait 5 s", lcd.RGB(0xFFC53D))
end

local function create(zone, opts)
  local wgt = { zone = zone, part = opts.Part or 1 }
  start(wgt)
  return wgt
end

local function update(wgt, opts)
  wgt.part = opts.Part or 1
  wgt.fresh = true    -- user picked a part: run it even if it crashed before
  start(wgt)
  wgt.fresh = false
end

local function refresh(wgt)
  if wgt.mode ~= "running" then return end
  if wgt.a then wgt.a.telem.poll(getTime()) end
  if getTime() - wgt.t0 > 500 then
    wgt.mode = "ok"
    writeState("ok " .. wgt.part)
    msg(wgt, "PART " .. wgt.part .. " OK", NAMES[wgt.part], lcd.RGB(0x52C41A))
  end
end

return { name = "WL Test", options = options, create = create, update = update, refresh = refresh,
         useLvgl = true }
