# WL Avionics widget — INAV telemetry + map for EdgeTX 3.0 (ELRS/CRSF) — RadioMaster TX15 (480×320)

One of three WingLabs EdgeTX telemetry widgets:

| Widget | Center of the screen | Project folder (in `widgets_edgetx\480x320px`) | SD folder |
|---|---|---|---|
| WL Attitude Ind | attitude indicator | `WLAttitudeInd` | `/WIDGETS/WLAttitudeInd/` |
| **WL Avionics** | **attitude indicator on top, map below** | `WLAvionics` | `/WIDGETS/WLAvionics/` |
| WL Maps | full-height map | `WLMaps` | `/WIDGETS/WLMaps/` |

The map: home at the center, north up, aircraft arrow rotated by heading, flight trail, range
rings with automatic zoom (100 ft → 20 mi or 50 m → 50 km), line to home and heading (HDG).
Optional satellite photo underneath (see below). Target: RadioMaster TX15 (480×320).

**Requires EdgeTX 3.0 or later** (the first release for the RadioMaster TX15). This is the
RadioMaster TX15 build (480×320): the Lua code is identical to the TX16S MK2 build in
`widgets_edgetx\480x272px` (same EdgeTX scale, 1.0; the cards simply get taller); only the
simulator size, map tile sets and screenshots differ. **Tested on a real RadioMaster TX15**
(December 2026): everything worked. Other 480×320 landscape color radios (Jumper T15 / T15 Pro,
FlySky PL18 / PL18EV) use the same screen and should work too, but are untested.

A color-screen telemetry widget for EdgeTX with a modern LVGL UI and themes, built to stay
responsive for the whole flight.

![map](tools/sim/map_gallery.png)

## Installation

1. Copy `WIDGETS/WLAvionics/` to the radio SD card: `/WIDGETS/WLAvionics/`.
   Do not rename it to something longer: EdgeTX silently skips widget folders over 13 characters.
2. On the radio: *Model → Screens* → add a screen with the **Full screen** layout (turn off Top bar,
   Sliders, Trims and Flight mode) and pick the **WL Avionics** widget. Small zones get a compact layout.
3. Widget options:

| Option | Values | Default |
|---|---|---|
| Theme | Dark, Light, Navy, Sunlight, Night, Carbon | Dark |
| Units | Imperial, Metric | Imperial |
| Cells | 0 = auto, 1–14 | 0 |
| CellWarn / CellCrit | centivolts per cell (350 = 3.50 V) | 350 / 330 |
| AltWarn | alert altitude in ft/m, 0 = off | 400 |
| Sounds | Voice (radio voice), Tones, Off: GPS, battery %, altitude ceiling/low only | Voice |
| Haptic | on/off | on |
| MapPhoto | satellite photo under the map | on |
| AltLow | low-altitude call in ft/m after climbing above it, 0 = off | 50 |

Run *Discover new sensors* on the telemetry page with the model connected. Missing sensors are
looked up again every 2 s.

## Design principles

Built to stay responsive for a whole flight:

- Plain `.lua` only; EdgeTX compiles and caches it itself.
- Every module is loaded once in `create()`; nothing is read from the SD card per frame.
- No manual garbage collection; almost no garbage per frame (~0.8 KB).
- Telemetry is polled at a fixed rate and display strings are formatted only when a value changes.
- Colors come from semantic theme tokens (`lcd.RGB`), so themes are easy to add.
- No globals, no bitmaps, and model timers are never touched.
- When the link is lost, the last values stay on screen dimmed (last position helps find the model).

The horizon and map are drawn with LVGL lines only: EdgeTX LVGL triangles malloc/free a mask
every time they change, which fragments RAM at 20 Hz.

## Satellite photo of the flying field (optional)

Step-by-step guide for beginners: [MAP_TUTORIAL.md](../../MAP_TUTORIAL.md).

Imagery: USGS NAIP in the USA (US public domain, ~0.6 m/px, every zoom step); anywhere else
Sentinel-2 cloudless by EOX (~10 m/px, far zoom steps only, CC BY-NC-SA 4.0). The tool picks
the source from the coordinates (`--source auto|naip|s2`).

1. Make the tiles on the PC (Python with Pillow):

   ```
   python tools/maptiles/make_field.py --name ama --lat 40.1666 --lon -85.3195 --radius-mi 5
   ```

   For every map zoom step (100 ft … 5 mi) it renders 256×256 JPG tiles at **exactly the screen
   pixel size of that step**, so the radio never scales images. Each map size has its own tile set
   (`--radio tx15` = this widget, ring 54 px; `tx15full` = WL Maps, ring 135 px; default
   `all` = both). The TX16S tile sets (`mk2`, `mk3`…) do not fit the TX15 rings: make the `tx15` ones. Fine steps cover a smaller radius (this widget: 100 ft 0.5 mi, 200 ft 1 mi, 500 ft 2 mi;
   1000 ft and up: the whole radius). It can be stopped and restarted: it resumes. Several fields:
   run it once per field.
2. Copy `tools/maptiles/out/WLMAP` to the **root** of the SD card → `/WLMAP/` (shared by both map widgets).
3. Widget option **MapPhoto** = on (default).

On the radio: arming sets home and picks the nearest field that contains it. At most 4 tiles are
used at a time (EdgeTX's LVGL cache keeps 8 decoded images), so a tile is read from the SD card
once and the next one is loaded only when crossing into it. Without `/WLMAP` or outside the area:
vector map without photo (the photo works in imperial and metric).

Example above: the AMA International Aeromodeling Center, Muncie, Indiana. Use your own field's
coordinates. Tiles are not stored in the repository: generate them for your fields.

## Layout

```
WIDGETS/WLAvionics/
  main.lua     widget life cycle, options, field list (/WLMAP/fields.lua, read once)
  telem.lua    CRSF sensor discovery, 10 Hz polling, home/distance, cached strings
  map.lua      vector map + photo tiles: trail store (meters from home, survives theme changes)
               + view (projection, automatic zoom with hysteresis, 4 image slots by tile parity)
  horizon.lua  attitude indicator in the WingLabs firmware style (WingUI): 5° pitch ladder,
               bank ticks, gold pointer (lines only, preallocated tables)
  alerts.lua   priority banner + haptic; sound only for GPS, battery %, altitude ceiling/low; a repeating alert sounds at
               most 3 times per episode, haptic = 3 short pulses (~80 ms)
  ui.lua       LVGL build (full screen and compact layouts)
  themes.lua   palettes (add themes here)
tools/sim/     desktop simulator (strict EdgeTX/LVGL mock on Lua 5.3)
tools/maptiles/make_field.py   photo tile generator (shared by both map widgets)
```

## Simulator

```
pip install -r tools/sim/requirements.txt
python tools/sim/run_sim.py
```

Runs a synthetic flight (no link → WAIT GPS → armed → RTH → link lost → failsafe → battery
critical). Checks types and coordinates like the firmware, the line first-point redraw
rule, instructions per call (EdgeTX limit 20,000; for callbacks only the widget's own instructions
count) and bytes allocated per frame. Counts photo tile loads, writes screenshots to
`tools/sim/out/` and runs the "model switched off" test: 70 s without telemetry → exactly 3 alerts
and 9 haptic pulses.

## Changes

- **make_field.py** (2026-12-02): photo maps outside the USA. New `--source auto|naip|s2`; auto uses
  USGS NAIP inside the USA and the worldwide Sentinel-2 cloudless mosaic (EOX, ~10 m/px) elsewhere,
  making only the zoom steps where a screen pixel is at least 4 m.
- **0.5.1** (2026-11-29): fixes an Emergency Mode crash on the TX16S MK3 (EdgeTX 2.12.6) when the widget is added. EdgeTX crashes when a moving line is hidden directly, so the moving parts that can be hidden (home arrow, pitch ladder, map aircraft, trail and photo tiles) now sit inside a box that is hidden instead. Nothing changes on screen.
- **0.3.1** (2026-11-09): the satellite photo now shows in **metric** too (metric map steps use the same ring distances as the tiles: 30 m, 61 m, 152 m...); over a photo field the map zooms out to the nearest step that has tiles (fields made with --min-level); before the first arm a provisional home follows the model, so the map and photo show on the bench.
- **0.3.0** (2026-11-09): sound call-outs only for GPS fix/lost (rising/falling tone), battery every 10 % (FC Bat%, else a LiPo estimate from the smoothed cell voltage), altitude ceiling (*AltWarn*) and the new low-altitude call (*AltLow*, after climbing above it); numbers spoken with the radio's own voice pack. Arming, flight modes, telemetry lost, failsafe, battery low/critical and weak link are now silent (banner + haptic). Battery alerts use a ~3 s smoothed cell voltage so throttle sag no longer trips them. *Sounds* is now Voice / Tones / Off.
- **0.2.1** (2026-10-07): photo tiles per map size (`/WLMAP/<field>/<ring px>/...`) so both map
  widgets share `/WLMAP`; scale label moves under HDG when the ring fills the width.
- **0.2.0** (2026-10-07): optional satellite photo under the map (USGS NAIP, tiles per zoom step,
  MapPhoto option, `tools/maptiles/make_field.py`).
- **0.1.0** (2026-10-07): first version, based on WL Attitude Ind 0.2.0 (alerts max 3, short
  haptic pulses, WingLabs-style horizon). Horizon without the ROLL/PITCH strip; heading in the map;
  alerts at the bottom edge of the horizon.

## To verify on the radio (not possible in the simulator)

- [ ] **Pitch/roll sign**: model in hand, nose up = horizon moves down; right wing down = horizon
      rotates left. If reversed, change `PITCH_SIGN` / `ROLL_SIGN` in `telem.lua`.
- [ ] Ground band performance, and the horizon box must not scroll when touched in full screen.
- [ ] Real font sizes (the simulator approximates with Segoe UI).
- [ ] Haptic pulse strength (`PULSE`/`GAP` in `alerts.lua`; also Radio Setup → Haptic length/strength).
- [ ] `CHOICE` options (Theme/Units) on your exact EdgeTX 3.x.
- [ ] Altitude: if INAV sends baro and GPS, check which one the `Alt` sensor uses.
- [ ] Photo: tiles show up (`/WLMAP/...` path), no stutter when crossing tiles, and the aircraft
      position over the photo matches reality (runway, streets).

## Ideas

- Flight statistics page (maximums) and touch in full screen to switch pages.
- Log playback (non-blocking: incremental read per frame).
