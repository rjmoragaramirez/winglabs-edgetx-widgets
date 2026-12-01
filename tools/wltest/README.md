# WLTest: crash bisect widget (developer tool)

Diagnostic widget used to find the TX16S MK3 Emergency Mode crash (EdgeTX 2.12.6) fixed in
WL Attitude Ind 0.5.1, WL Avionics 0.5.1 and WL Maps 0.4.1. **Not for flying.**

- `WIDGETS/WLTest/main.lua` builds one screen element at a time, chosen with the widget option
  **Part**. Parts 1-17 are the pieces of the WL Attitude Ind full-screen UI (17 = all); parts
  18-28 are pieces of the HOME card and the candidate fixes.
- Before building a part it writes `run N` to `state.txt`; after 5 s without a crash it becomes
  `ok N`. If the radio crashes, the next boot finds `run N`, shows **PART N CRASHED** and does not
  rebuild it.
- `uitest.lua` is a copy of the WL Attitude Ind UI used by the bisect.

Result: EdgeTX 2.12.6 on the MK3 crashes when an LVGL object has both a dynamic geometry
function (`pts`) and a `visible` function. The fix puts those objects inside a plain box that
carries the `visible` function.

To use it, copy `WIDGETS/WLTest` to `/WIDGETS/` on the SD card (WL Attitude Ind must be
installed too), add it to a full-screen page and step through the parts. Remove it afterwards.
