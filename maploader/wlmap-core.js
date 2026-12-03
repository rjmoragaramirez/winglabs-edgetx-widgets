/* WingLabs Map Loader core: the tile plan and the /WLMAP/fields.lua format.
 * Must stay in step with tools/maptiles/make_field.py (STEPS, RADIOS, NAIP request) and
 * the widgets' map.lua (folder layout, fields.lua fields). Works in the browser and in Node (tests).
 */
(function (root) {
  "use strict";
  const R_EARTH = 6378137.0;
  const FT = 0.3048, MI = 1609.344;
  // Zoom steps of the widget map (map.lua STEPS.imperial, same order = same level index)
  const STEPS = [100 * FT, 200 * FT, 500 * FT, 1000 * FT, 2000 * FT, 0.5 * MI, 1 * MI, 2 * MI, 5 * MI];
  const LABELS = ["100 ft", "200 ft", "500 ft", "1000 ft", "2000 ft", "0.5 mi", "1 mi", "2 mi", "5 mi"];
  // Per widget layout: ring radius (px), tile size, coverage (mi) of the 3 finest levels, max tiles per side
  const RADIOS = {
    mk2:      { ring: 43,  tile: 256, fine: [0.5, 1, 2],     maxN: 24 },
    mk2full:  { ring: 111, tile: 256, fine: [0.25, 0.5, 1],  maxN: 24 },
    mk3:      { ring: 85,  tile: 512, fine: [0.5, 1, 2],     maxN: 16 },
    mk3full:  { ring: 207, tile: 512, fine: [0.25, 0.5, 1],  maxN: 16 },
    tx15:     { ring: 54,  tile: 256, fine: [0.5, 1, 2],     maxN: 24 },
    tx15full: { ring: 135, tile: 256, fine: [0.25, 0.5, 1],  maxN: 24 },
  };
  // Screens: [WL Avionics layout, WL Maps layout]
  const SCREENS = {
    "480x272": { label: "480x272 - RadioMaster TX16S MK2", layouts: ["mk2", "mk2full"] },
    "480x320": { label: "480x320 - RadioMaster TX15", layouts: ["tx15", "tx15full"] },
    "800x480": { label: "800x480 - RadioMaster TX16S MK3", layouts: ["mk3", "mk3full"] },
  };
  const NAIP = "https://imagery.nationalmap.gov/arcgis/rest/services/USGSNAIPImagery/ImageServer/exportImage";
  // Rough NAIP coverage boxes: lower 48, Hawaii, Puerto Rico + USVI (same as make_field.py)
  const NAIP_BOXES = [[24.4, 49.5, -125.0, -66.8], [18.8, 22.4, -160.5, -154.7], [17.6, 18.6, -67.4, -64.5]];

  function mercator(lat, lon) {
    return [lon * Math.PI / 180 * R_EARTH, Math.log(Math.tan(Math.PI / 4 + lat * Math.PI / 360)) * R_EARTH];
  }
  function inNaip(lat, lon) {
    return NAIP_BOXES.some(([a, b, c, d]) => a <= lat && lat <= b && c <= lon && lon <= d);
  }

  // Tiles for one field and the given layouts. Returns { rings: {ring: {tile, level: n}}, tiles: [...] }
  // tile = { ring, level, i, j, size, bbox: [xmin, ymin, xmax, ymax] (EPSG:3857) }
  function plan(lat, lon, radiusM, layouts) {
    const [cx, cy] = mercator(lat, lon);
    const k = 1 / Math.cos(lat * Math.PI / 180);
    const rings = {}, tiles = [];
    for (const key of layouts) {
      const R = RADIOS[key], ring = R.ring, TILE = R.tile;
      const levels = { tile: TILE };
      STEPS.forEach((step, idx) => {
        const li = idx + 1;
        const fineLevel = li <= R.fine.length;
        const cov = fineLevel ? Math.min(radiusM, R.fine[li - 1] * MI) : radiusM;
        const mpp = step / ring;
        const n = Math.min(R.maxN, Math.max(1, Math.ceil(2 * cov / (mpp * TILE))));
        levels[li] = n;
        const half = n * TILE / 2;
        for (let j = 0; j < n; j++) {
          for (let i = 0; i < n; i++) {
            const x0 = i * TILE - half, y0 = j * TILE - half;
            tiles.push({ ring, level: li, i, j, size: TILE, bbox: [
              cx + x0 * mpp * k, cy - (y0 + TILE) * mpp * k, cx + (x0 + TILE) * mpp * k, cy - y0 * mpp * k] });
          }
        }
      });
      rings[ring] = levels;
    }
    return { rings, tiles };
  }

  function naipUrl(t) {
    const b = t.bbox.map((v) => v.toFixed(3)).join(",");
    return `${NAIP}?bbox=${b}&bboxSR=3857&imageSR=3857&size=${t.size},${t.size}&format=jpg` +
      `&interpolation=RSP_BilinearInterpolation&f=image`;
  }
  const tilePath = (t) => [String(t.ring), String(t.level), `${t.i}_${t.j}.jpg`];

  // FRIA refNumber "2023-CBO-01106-FRIA-R1" -> "c2301106" (club) / "e2400929" (school): <= 8 chars, a-z0-9.
  // The FAA restarts the number every year, so the year is part of the name (unique over all 2771 FRIAs, 2026-12-03).
  function shortName(refNumber, objectId) {
    const m = /(\d{4})-(CBO|EDU)-(\d+)/i.exec(refNumber || "");
    if (m) return (m[2].toUpperCase() === "CBO" ? "c" : "e") + m[1].slice(2) + m[3].padStart(5, "0").slice(-5);
    return ("f" + String(objectId || 0)).slice(0, 8);
  }

  // ---- fields.lua (written by make_field.py; parsed so fields made with the script are kept) ----
  function parseFieldsLua(text) {
    const out = {};
    let cur = null;
    for (const line of String(text || "").split(/\r?\n/)) {
      const f = /\{\s*name\s*=\s*"([^"]+)"\s*,\s*lat\s*=\s*([-\d.eE]+)\s*,\s*lon\s*=\s*([-\d.eE]+)\s*,\s*radius\s*=\s*([-\d.eE]+)/.exec(line);
      if (f) {
        cur = { name: f[1], lat: +f[2], lon: +f[3], radius_m: +f[4], rings: {} };
        out[cur.name] = cur;
        continue;
      }
      const r = cur && /^\s*\[(\d+)\]\s*=\s*\{\s*tile\s*=\s*(\d+)\s*,(.*)\},?\s*$/.exec(line);
      if (r) {
        const lv = { tile: +r[2] };
        for (const m of r[3].matchAll(/\[(\d+)\]\s*=\s*\{\s*n\s*=\s*(\d+)\s*\}/g)) lv[m[1]] = +m[2];
        cur.rings[r[1]] = lv;
      }
    }
    return out;
  }

  // Same text as make_field.py write_fields_lua (registry = {name: {name, lat, lon, radius_m, rings}})
  function writeFieldsLua(registry) {
    const L = ["-- WL Avionics: flying fields with photo tiles. Generated by tools/maptiles/make_field.py",
      "-- (do not edit by hand; re-run the script). rings[<ring px>][<zoom step index>] = tiles per side.",
      "return {"];
    for (const f of Object.values(registry)) {
      L.push(`  { name = "${f.name}", lat = ${f.lat.toFixed(8)}, lon = ${f.lon.toFixed(8)}, ` +
        `radius = ${Math.round(f.radius_m)}, units = "imperial", rings = {`);
      for (const ring of Object.keys(f.rings).sort((a, b) => a - b)) {
        const lvs = f.rings[ring];
        const lv = Object.keys(lvs).filter((x) => x !== "tile").map(Number).sort((a, b) => a - b)
          .map((x) => `[${x}] = { n = ${lvs[x]} }`).join(", ");
        L.push(`    [${ring}] = { tile = ${lvs.tile || 256}, ${lv} },`);
      }
      L.push("  } },");
    }
    L.push("}");
    return L.join("\n") + "\n";
  }

  const api = { STEPS, LABELS, RADIOS, SCREENS, MI, FT, mercator, inNaip, plan, naipUrl, tilePath,
    shortName, parseFieldsLua, writeFieldsLua };
  if (typeof module !== "undefined" && module.exports) module.exports = api;
  else root.WLMap = api;
})(typeof self !== "undefined" ? self : this);
