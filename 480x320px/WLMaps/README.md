# WL Maps widget — INAV telemetry + full-height map for EdgeTX 3.0 (ELRS/CRSF) — RadioMaster TX15 (480×320)

One of three WingLabs EdgeTX telemetry widgets:

| Widget | Center of the screen | Project folder (in `widgets_edgetx\480x320px`) | SD folder |
|---|---|---|---|
| WL Attitude Ind | attitude indicator | `WLAttitudeInd` | `/WIDGETS/WLAttitudeInd/` |
| WL Avionics | attitude indicator on top, map below | `WLAvionics` | `/WIDGETS/WLAvionics/` |
| **WL Maps** | **full-height map** | `WLMaps` | `/WIDGETS/WLMaps/` |

The map: home at the center, north up, aircraft arrow rotated by heading, flight trail, range
rings with automatic zoom (100 ft → 20 mi or 50 m → 50 km), line to home, heading (HDG) and the
alert banner at its bottom edge. Optional satellite photo underneath. Battery, link, altitude,
speed and home cards are the same as in the other two widgets. Target: RadioMaster TX15 (480×320).

**Requires EdgeTX 3.0 or later** (the first release for the RadioMaster TX15). This is the
RadioMaster TX15 build (480×320): the Lua code is identical to the TX16S MK2 build in
`widgets_edgetx\480x272px` (same EdgeTX scale, 1.0; the cards simply get taller); only the
simulator size, map tile sets and screenshots differ. **Tested on a real RadioMaster TX15**
(December 2026): everything worked. Other 480×320 landscape color radios (Jumper T15 / T15 Pro,
FlySky PL18 / PL18EV) use the same screen and should work too, but are untested.

![map only](tools/sim/map_gallery.png)

## Installation

1. Copy `WIDGETS/WLMaps/` to the radio SD card: `/WIDGETS/WLMaps/`
   (EdgeTX silently skips widget folders over 13 characters).
2. On the radio: *Model → Screens* → **Full screen** layout (Top bar, Sliders, Trims and Flight mode
   off) → widget **WL Maps**.
3. Options: Theme, Units, Cells, CellWarn/CellCrit, AltWarn, Sounds (Voice/Tones/Off), Haptic, MapPhoto, AltLow
   (same meaning as in WL Avionics).

## Satellite photo (optional)

Step-by-step guide for beginners: [MAP_TUTORIAL.md](../../MAP_TUTORIAL.md).

Tiles are made with the generator in the WL Avionics project and shared by both map widgets:

```
cd ..\WLAvionics
python tools/maptiles/make_field.py --name ama --lat 40.1666 --lon -85.3195 --radius-mi 5 --radio all
```

This widget uses the `tx15full` tile set (ring 135 px). Fine steps cover: 100 ft 0.25 mi,
200 ft 0.5 mi, 500 ft 1 mi; 1000 ft and up: the whole radius. At 100 ft the screen is 0.23 m/px,
finer than the 0.6 m/px imagery, so that step looks a bit soft.
Copy `..\WLAvionics\tools\maptiles\out\WLMAP` to the SD card root → `/WLMAP/`.

## Layout

```
WIDGETS/WLMaps/
  main.lua     widget life cycle, options, field list (/WLMAP/fields.lua, read once)
  telem.lua    CRSF sensor discovery, 10 Hz polling, home/distance, cached strings
  map.lua      vector map + photo tiles (same module as WL Avionics)
  alerts.lua   priority banner + tones/voice/haptic (max 3 per episode, 3 short pulses)
  ui.lua       LVGL build (full screen and compact layouts)
  themes.lua   palettes
tools/sim/     desktop simulator (reads photo tiles from the WLAvionics project)
```

## Simulator

```
pip install -r tools/sim/requirements.txt
python tools/sim/run_sim.py
```

## Changes

- **0.4.1** (2026-11-29): fixes an Emergency Mode crash on the TX16S MK3 (EdgeTX 2.12.6) when the widget is added. EdgeTX crashes when a moving line is hidden directly, so the moving parts that can be hidden (home arrow, map aircraft, trail and photo tiles) now sit inside a box that is hidden instead. Nothing changes on screen.
- **0.2.1** (2026-11-09): the satellite photo now shows in **metric** too (metric map steps use the same ring distances as the tiles: 30 m, 61 m, 152 m...); over a photo field the map zooms out to the nearest step that has tiles (fields made with --min-level); before the first arm a provisional home follows the model, so the map and photo show on the bench.
- **0.2.0** (2026-11-09): sound call-outs only for GPS fix/lost (rising/falling tone), battery every 10 % (FC Bat%, else a LiPo estimate from the smoothed cell voltage), altitude ceiling (*AltWarn*) and the new low-altitude call (*AltLow*, after climbing above it); numbers spoken with the radio's own voice pack. Arming, flight modes, telemetry lost, failsafe, battery low/critical and weak link are now silent (banner + haptic). Battery alerts use a ~3 s smoothed cell voltage so throttle sag no longer trips them. *Sounds* is now Voice / Tones / Off.
- **0.1.0** (2026-10-07): first version, from WL Avionics 0.2.1 without the attitude indicator.

## To verify on the radio

- [ ] Photo tiles show up, no stutter when crossing tiles, position over the photo matches reality.
- [ ] Real font sizes, haptic pulse strength, `CHOICE` options on your EdgeTX 3.x.
