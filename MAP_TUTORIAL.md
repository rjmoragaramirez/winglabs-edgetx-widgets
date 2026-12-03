# Tutorial: make the satellite photo map of your flying field

*WingLabs · December 2026*

WL Avionics and WL Maps can show an aerial photo of your field under the moving map. The radio
cannot download anything by itself, so you make the photo once on a computer and copy it to the
SD card. This guide walks you through it step by step. You do not need to know how to program:
you will install one free program, copy one command and paste it.

> **Easier option (USA):** if your field is on the FAA list of recognized flying sites (AMA clubs
> and schools), the [WingLabs Map Loader](https://moragadev.com/maploader/) does all of this from Chrome or Edge, with nothing
> to install: pick your radio, your field and the SD card. Use this tutorial for any other field,
> a bigger area (it covers 1000 m / 0.6 mi around the field) or a field outside the USA.

**Time:** about 15 minutes of your time, plus the download, which runs on its own (from half an
hour to a few hours, depending on how busy the imagery server is).

---

## What you need

- A **Windows PC or a Mac** with an internet connection.
- A flying field **in the USA**. The photos are USGS NAIP aerial imagery (US public domain,
  about 0.6 m per pixel), sharp at every zoom step down to 100 ft.
- **Flying outside the USA?** You can make a photo map too: follow the same steps and read
  [Outside the USA](#outside-the-usa) at the end. Outside the USA the tool uses a different,
  worldwide satellite picture with less detail, so the photo shows on the far zoom steps only.
- Your radio's **USB cable** (or an SD card reader).
- The **widgets already installed** on the radio (see the main [README](README.md), section 3).

---

## Step 1: install Python

The photo tool is a small Python program, so the computer needs Python.

**Windows**

1. Go to [python.org/downloads](https://www.python.org/downloads/) and click the yellow
   **Download Python** button.
2. Run the downloaded file. On the first screen, **tick "Add python.exe to PATH"** at the bottom
   (important), then click **Install Now**.
3. Check it: press the Windows key, type `cmd` and press Enter. In the black window, type

   ```
   python --version
   ```

   and press Enter. It should answer something like `Python 3.13.1`. If it says *'python' is not
   recognized*, see [Troubleshooting](#troubleshooting).

**Mac**

1. Go to [python.org/downloads](https://www.python.org/downloads/), download Python and run the
   installer.
2. Open **Terminal** (Applications → Utilities → Terminal) and type `python3 --version`.

> On a Mac, write `python3` everywhere this guide says `python`.

## Step 2: install Pillow

Pillow is the image library the tool uses. In the same black window (Terminal on a Mac), type:

```
python -m pip install pillow
```

Wait until it says *Successfully installed pillow*. You only do Steps 1 and 2 once.

## Step 3: download the widgets to the computer

If you already have the widget files on your computer, skip this step.

1. Open [github.com/rjmoragaramirez/winglabs-edgetx-widgets](https://github.com/rjmoragaramirez/winglabs-edgetx-widgets).
2. Click the green **Code** button → **Download ZIP**.
3. Unzip it, for example into your **Documents** folder. You get a folder called
   `winglabs-edgetx-widgets-main`.

## Step 4: find your field's coordinates

1. Open [Google Maps](https://maps.google.com) and find your field.
2. **Right-click** the spot where you stand to fly (the pilot station or the middle of the runway).
3. The first line of the menu shows two numbers, for example `40.1666, -85.3195`.
   Click them: they are copied.

- The **first** number is the **latitude** (positive north of the equator, negative south of it).
- The **second** number is the **longitude** (negative west of Greenwich, e.g. the whole USA;
  positive east of it, e.g. Europe, Asia, Australia). Always keep the minus sign if there is one.

![Coordinates of the AMA field in Muncie](article_images/tutorial_field_coordinates.png)

*Example: the AMA International Aeromodeling Center in Muncie, Indiana. Right-click where you
stand to fly and copy the two numbers.*

Write them down, you need them in Step 6.

## Step 5: open a command window in the right folder

Each radio has its own screen size, so the tool lives in a different folder for each build. Use
the one for **your radio**:

| Your radio | Folder |
|---|---|
| TX16S MK2 | `480x272px\WLAvionics` |
| TX16S MK3 | `800x480px\WLAvionics` |
| TX15 | `480x320px\WLAvionics` |

The photo is made for **both** map widgets (WL Avionics and WL Maps) at the same time, even
though you run it from the `WLAvionics` folder.

**Windows:** open that folder in File Explorer (for example
`Documents\winglabs-edgetx-widgets-main\480x272px\WLAvionics`). Click the **address bar** at the
top, type `cmd` and press **Enter**. A black window opens already in that folder.

**Mac:** in Finder, right-click the folder → **Services** → **New Terminal at Folder**. (If you
do not see it, open Terminal, type `cd ` with a space, drag the folder into the window and press
Return.)

## Step 6: run the tool

Type this command, with **your** name and coordinates instead of the example, and press Enter:

```
python tools/maptiles/make_field.py --name myfield --lat 40.1666 --lon -85.3195 --radius-mi 5
```

| Part | What to put |
|---|---|
| `--name myfield` | A short name for the field: **up to 8 letters or digits**, no spaces (for example `club`, `ama`, `home2`) |
| `--lat 40.1666` | The first number from Google Maps |
| `--lon -85.3195` | The second number, **with the minus sign** |
| `--radius-mi 5` | How far around the field the photo goes, in miles. 5 is a good default; 2 is plenty for a park flyer and downloads much less |

(The example coordinates are the AMA International Aeromodeling Center in Muncie, Indiana.)

What you will see:

```
mk2: ring 43 px
  level  1  100 ft:    0.71 m/px  ...
  ...
1531 tiles for 'myfield'
0 already downloaded, 1531 to go
  50/1531
  100/1531
  ...
done: 25.3 MB in ...\tools\maptiles\out\WLMAP\myfield
copy ...\tools\maptiles\out\WLMAP to the SD card root as /WLMAP
```

- First it prints its plan, then it downloads, counting up in steps of 50.
- Leave the window open and keep the computer awake until it says **done**.
- If you close the window, lose the internet or the computer goes to sleep, nothing is lost: run
  the **same command** again and it continues where it stopped.
- If it ends with *"tiles failed (server busy)"*, the USGS server was overloaded: wait a few
  minutes and run the **same command** again. The field only appears on the radio once every
  tile is there.

How big it gets with `--radius-mi 5`:

| Build | Tiles | On the SD card |
|---|---|---|
| TX16S MK2 (480×272) | about 1,500 | about 25 MB |
| TX15 (480×320) | about 2,100 | about 35 MB |
| TX16S MK3 (800×480) | about 1,200 | about 70 MB |

**Optional, for a small field:** add `--fine-mi 2` at the end of the command. The three closest
zoom steps then cover 2 miles around the field instead of the default, so the photo stays sharp
at every zoom over the whole area you fly. It downloads more tiles.

## Step 7: copy the photo to the radio

1. Connect the radio to the computer with the USB cable and choose **USB Storage (SD)** on the
   radio (or put its SD card in a card reader). It appears as a drive.
2. On the computer, open the folder `tools\maptiles\out` (inside the same `WLAvionics` folder
   as in Step 5). Inside there is a folder called **`WLMAP`**.
3. Copy the whole **`WLMAP`** folder to the **root** of the radio's drive, next to the `WIDGETS`
   and `MODELS` folders, so it ends up as `/WLMAP/`. Do not put it inside `WIDGETS`.
   If the radio already has a `WLMAP` folder, replace it: the one on your computer always holds
   every field you have made.
4. Eject the drive safely, then unplug the cable.

## Step 8: check it on the radio

1. In the widget options of WL Avionics or WL Maps, make sure **MapPhoto** is **on** (it is on
   by default).
2. At the field, power the model and wait for the GPS fix. The photo shows on the bench even
   before you arm.
3. When you arm, home is set and the widget picks the nearest field whose photo contains home.
   As you fly farther away the map zooms out, and at every zoom it uses a step whose photo fills
   the whole map.

The photo works with imperial and metric units.

![WL Maps over the AMA field](article_images/wl_maps.png)

*The result: WL Maps flying over the satellite photo of the AMA field in Muncie.*

---

## More than one field

Repeat Step 6 with a different `--name` and that field's coordinates. All your fields go into the
same `WLMAP` folder; copy it to the SD card again (Step 7). The widget chooses the right field
automatically when you arm.

If you have two different radios (for example a TX16S MK2 and a TX15), run the tool once in each
radio's folder (Step 5): each makes its own `WLMAP` for its screen size. Copy each one to its own
radio.

---

## Outside the USA

Everything above is for fields in the USA and works the same as always. This section is for
pilots in the **rest of the world**.

The USA photos (USGS NAIP) do not exist outside the USA, so for a field anywhere else the tool
automatically uses the **Sentinel-2 cloudless** mosaic instead, a cloud-free satellite picture of
the whole world. Follow Steps 1 to 8 exactly as written, with your own field's coordinates: you do
not need to type anything extra. The first line the tool prints tells you which source it used:

```
source: Sentinel-2 cloudless (whole world, ~10 m/px) - https://s2maps.eu by EOX ...
```

What to expect:

- Each pixel of that mosaic is about 10 m of ground, so roads, buildings, fields and rivers are
  clear, but a runway is only a few pixels wide.
- The tool only makes the zoom steps where it still looks good: from about **1000 ft** up on WL
  Avionics and **2000 ft** up on WL Maps (TX16S MK3: 2000 ft on WL Avionics, 1 mi on WL Maps). When the map
  zooms in closer, it stays on the nearest step that has a photo.
- The download is small (a few MB) and fast.
- Fields in the USA are not affected: they keep getting the sharp NAIP photos.
- The imagery is "Sentinel-2 cloudless - https://s2maps.eu by EOX IT Services GmbH (Contains modified Copernicus Sentinel data 2024), CC BY-NC-SA 4.0": free for personal, non-commercial use.

## Troubleshooting

| Problem | Solution |
|---|---|
| *'python' is not recognized as an internal or external command* | Python was installed without "Add python.exe to PATH". Run the Python installer again, choose **Modify**/**Repair** and tick that option, or use `py` instead of `python` in the commands. Close the black window and open a new one afterwards. |
| *No module named PIL* | Pillow is missing: do Step 2. |
| *can't open file ... make_field.py* | The black window is not in the right folder. Repeat Step 5: the window must be open in the `WLAvionics` folder of your build. |
| *--name: use up to 8 letters/digits* | Shorten the name and remove spaces, dashes or accents. |
| *tiles failed (server busy)* | Run the same command again later; it only downloads what is missing. |
| The photos look blank or grey | Check the coordinates (latitude first, keep the minus sign). Outside the USA, make sure the tool printed `source: Sentinel-2 cloudless`; you can force it with `--source s2`. |
| Outside the USA there is no photo at 100-500 ft | Normal: the worldwide imagery is about 10 m per pixel, so the close zoom steps are not made and the map keeps the nearest step with a photo. |
| No photo on the radio | `WLMAP` must be at the root of the SD card (not inside `WIDGETS`); MapPhoto must be on; home must be inside the photo area (check the coordinates, and the minus sign on the longitude); and the photo must have been made in the folder of **your** radio's build. |
| It takes very long | It is normal: the server sends the tiles a few at a time. Let it run, or use a smaller `--radius-mi`. |

Still stuck? Open an issue on
[GitHub](https://github.com/rjmoragaramirez/winglabs-edgetx-widgets/issues) with the message the
tool printed.
