-- Minimal EdgeTX 2.11 Lua API mock for desktop testing of the WL Avionics widget.
-- Mirrors the strictness of the firmware where it matters:
--  * integer-only coordinates (luaL_checkinteger), unsigned line/triangle points
--  * unknown LVGL properties raise "Invalid property"
--  * per-call instruction limit (EdgeTX: 100 hook ticks x 200 instructions)

local M = { log = {}, now = 0, sensors = {}, vals = {}, linked = false, lq = 0, imgLoads = 0 }
local ROOT, PHOTO_ROOT = ...  -- local folders that map to /WIDGETS/WLAvionics/ and /WLMAP/

-- constants -----------------------------------------------------------------
LEFT, RIGHT, CENTER, VCENTER = 0, 0x04, 0x08, 0x10
BOLD, SMLSIZE, MIDSIZE, DBLSIZE, XXLSIZE, TINSIZE = 0x100, 0x200, 0x300, 0x400, 0x500, 0x700
PREC1, PREC2 = 0x10, 0x20
COLOR, BOOL, VALUE, SOURCE, STRING, CHOICE = 1, 2, 3, 4, 5, 6
PLAY_NOW, PLAY_BACKGROUND = 1, 2
UNIT_RAW, UNIT_VOLTS, UNIT_METERS, UNIT_FEET, UNIT_DEGREE, UNIT_RADIANS, UNIT_DB = 0, 1, 9, 10, 22, 23, 18
UNIT_PERCENT = 13

-- api -----------------------------------------------------------------------
function getTime() return M.now end
function getRSSI() return M.linked and M.lq or 0, 45, 42 end
function getFieldInfo(name)
  local s = M.sensors[name]
  if not s then return nil end
  return { id = s.id, name = name, unit = s.unit }
end
-- Radio battery: M.txv volts (default 7.9 V on a 6.6-8.4 V range)
function getGeneralSettings() return { battMin = 6.6, battMax = 8.4, battWarn = 6.6 } end
function getValue(id)
  if id == "tx-voltage" then return M.txv or 7.9 end
  if not M.linked then
    local v = M.vals[id]
    if type(v) == "table" then return 0 end
    if type(v) == "string" then return "" end
    return 0
  end
  local v = M.vals[id]
  if v == nil then return 0 end
  return v
end
function playTone(f, d, p, fl, inc) M.log[#M.log + 1] = string.format("%.2fs tone %d", M.now / 100, f) end
function playNumber(v, u, fl) M.log[#M.log + 1] = string.format("%.2fs number %s u%d", M.now / 100, tostring(v), u) end
function playHaptic(d, p, fl) M.log[#M.log + 1] = string.format("%.2fs haptic %d/%d%s", M.now / 100, d, p, fl == PLAY_NOW and " NOW" or "") end
function playFile(f) M.log[#M.log + 1] = string.format("%.2fs file %s", M.now / 100, f) end

lcd = {}
function lcd.RGB(r, g, b)
  if g then r = r * 65536 + g * 256 + b end
  assert(math.type(r) == "integer", "lcd.RGB expects integer")
  return 0x1000000 | r
end
function lcd.drawText() end
function lcd.sizeText(s, f) return #tostring(s) * (f == SMLSIZE and 6 or 9), 16 end

model = {}
-- TIMER1: 5:00 countdown from sim start unless M.timer1 = { value=, start=, mode= } is set
function model.getTimer(i)
  if i ~= 0 then return nil end
  if M.timer1 then return M.timer1 end
  return { mode = 1, start = 300, value = 300 - M.now // 100, name = "" }
end
function model.getInfo() return { name = M.modelName or os.getenv("WL_SIM_MODEL") or "Extra 330", bitmap = "" } end

function loadScript(path, mode)
  if string.sub(path, 1, 7) == "/WLMAP/" then
    return loadfile(PHOTO_ROOT .. string.sub(path, 8), "t")   -- nil when missing, like EdgeTX
  end
  local rel = string.gsub(path, "^/WIDGETS/WLAvionics/", "")
  return loadfile(ROOT .. rel, "t")
end

-- io.open on widget paths reads the local widget folder (the voice clip probe)
local rawOpen = io.open
function io.open(path, mode)
  local rel = string.match(path, "^/WIDGETS/[^/]+/(.*)$")
  if rel then return rawOpen(ROOT .. rel, mode) end
  return rawOpen(path, mode)
end

-- lvgl mock -------------------------------------------------------------------
local COMMON = { x = 1, y = 1, w = 1, h = 1, color = 1, opacity = 1, visible = 1, size = 1, pos = 1,
                 floating = 1, children = 1, type = 1, name = 1 }
local EXTRA = {
  label = { text = 1, font = 1, align = 1 },
  rectangle = { filled = 1, thickness = 1, rounded = 1 },
  circle = { radius = 1, filled = 1, thickness = 1 },
  arc = { radius = 1, thickness = 1, startAngle = 1, endAngle = 1, rounded = 1, bgColor = 1, bgOpacity = 1,
          bgStartAngle = 1, bgEndAngle = 1 },
  line = { pts = 1, thickness = 1, rounded = 1, dashGap = 1, dashWidth = 1 },
  triangle = { pts = 1 },
  image = { file = 1, fill = 1 },
  box = { scrollDir = 1, scrollBar = 1, scrollTo = 1, scrolled = 1, align = 1, flexFlow = 1, flexPad = 1 },
}
local INT_KEYS = { x = 1, y = 1, w = 1, h = 1, radius = 1, thickness = 1, rounded = 1, startAngle = 1,
                   endAngle = 1, opacity = 1, bgOpacity = 1, scrollDir = 1 }

lvgl = { LCD_SCALE = 1 }

-- EdgeTX Lua strings have no metatable: ("x"):sub() raises "attempt to index a string value".
debug.setmetatable("", nil)
M.tree = {}

local function checkPts(pts, where)
  assert(type(pts) == "table", where .. ": pts must be a table")
  for i, p in ipairs(pts) do
    for k = 1, 2 do
      local v = p[k]
      assert(math.type(v) == "integer", where .. ": point " .. i .. " not integer: " .. tostring(v))
      assert(v >= 0, where .. ": negative point (LVGL reads unsigned) " .. v)
    end
  end
end

local function mk(spec, path)
  local ty = spec.type
  assert(EXTRA[ty], path .. ": unknown type " .. tostring(ty))
  local node = { type = ty, props = {}, children = {} }
  for k, v in pairs(spec) do
    if not COMMON[k] and not EXTRA[ty][k] then error(path .. ": Invalid property '" .. k .. "'") end
    if INT_KEYS[k] and type(v) ~= "function" and type(v) ~= "boolean" then
      assert(math.type(v) == "integer", path .. ": " .. k .. " must be integer, got " .. tostring(v))
    end
    if k ~= "children" then node.props[k] = v end
  end
  if ty == "line" and type(spec.pts) == "table" then checkPts(spec.pts, path) end
  if spec.children then
    for i, c in ipairs(spec.children) do node.children[i] = mk(c, path .. "/" .. ty .. i) end
  end
  return node
end

function lvgl.clear() M.tree = {} end
function lvgl.build(parent, tbl)
  if tbl == nil then tbl = parent end
  for i, spec in ipairs(tbl) do M.tree[#M.tree + 1] = mk(spec, "root" .. (#M.tree + 1)) end
end
function lvgl.isFullScreen() return true end

-- Evaluate every dynamic property like EdgeTX's callRefs(); returns resolved tree.
-- M.cbInstr counts only instructions spent inside the widget's callbacks: on the radio the
-- tree walk is C code, so only the Lua callbacks count against the instruction limit.
M.cbInstr = 0
local function call(v)
  local hook, mask, cnt = debug.gethook()
  debug.sethook(function() M.cbInstr = M.cbInstr + 1 end, "", 1)
  local a, b = v()
  debug.sethook(hook, mask, cnt)
  return a, b
end
local function resolve(node, path)
  local r = { type = node.type, children = {} }
  for k, v in pairs(node.props) do
    if type(v) == "function" and k ~= "scrolled" then
      if k == "size" or k == "pos" then
        local a, b = call(v)
        assert(math.type(a) == "integer" and math.type(b) == "integer", path .. ": " .. k .. " fn must return integers")
        if k == "size" then r.w, r.h = a, b else r.x, r.y = a, b end
      else
        v = call(v)
        r[k] = v
      end
    elseif r[k] == nil then
      r[k] = v
    end
  end
  if r.visible == false then r.hidden = true end
  if r.type == "line" then
    checkPts(r.pts, path)
    if type(node.props.pts) == "function" then
      -- EdgeTX 2.11.0/2.11.1 hash only the first point: a change elsewhere is never drawn,
      -- and fewer than 2 points leaves LVGL with a freed point array.
      local pts, prev = r.pts, node.prevPts
      assert(#pts >= 2, path .. ": dynamic line returned " .. #pts .. " points (EdgeTX needs >= 2)")
      if prev then
        local same1 = prev[1][1] == pts[1][1] and prev[1][2] == pts[1][2]
        local changed = #prev ~= #pts
        for i = 1, math.min(#prev, #pts) do
          if prev[i][1] ~= pts[i][1] or prev[i][2] ~= pts[i][2] then changed = true end
        end
        assert(not (changed and same1),
          path .. ": points changed but first point did not (not redrawn on EdgeTX 2.11.0/2.11.1)")
      end
      local copy = {}
      for i = 1, #pts do copy[i] = { pts[i][1], pts[i][2] } end
      node.prevPts = copy
    end
  end
  if r.type == "image" then
    assert(type(r.file) == "string", path .. ": image file must be string")
    -- a new file name = one SD read + decode on the radio
    if r.file ~= (node.prevFile or "") and r.file ~= "" then M.imgLoads = M.imgLoads + 1 end
    node.prevFile = r.file
  end
  if r.type == "label" then assert(type(r.text) == "string", path .. ": label text must be string, got " .. type(r.text)) end
  if r.color ~= nil then assert(math.type(r.color) == "integer", path .. ": color must be integer") end
  for i, c in ipairs(node.children) do r.children[i] = resolve(c, path .. "/" .. c.type .. i) end
  return r
end
function M.resolve()
  M.cbInstr = 0
  local out = {}
  for i, n in ipairs(M.tree) do out[i] = resolve(n, "root" .. i) end
  return out
end

-- instruction counting --------------------------------------------------------
function M.counted(fn, ...)
  local n = 0
  debug.sethook(function() n = n + 1 end, "", 100)
  local ok, err = pcall(fn, ...)
  debug.sethook()
  if not ok then error(err, 0) end
  return n * 100
end

-- bytes allocated by fn (GC stopped while it runs)
function M.alloc(fn, ...)
  collectgarbage("collect")
  collectgarbage("stop")
  local before = collectgarbage("count")
  fn(...)
  local after = collectgarbage("count")
  collectgarbage("restart")
  return (after - before) * 1024
end

return M
