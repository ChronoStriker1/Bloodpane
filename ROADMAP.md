# Roadmap

Work runs from top to bottom. The wallpaper engine starts after everything planned before it is done. Every feature needs its settings in the app and in MCP, and live effects run on the GPU.

## Planned

1. **Finding windows**
   - [x] Zoomed-out overview with live thumbnails
   - [x] Jump to a window by number
   - [x] Return to the previous window
   - [x] Drag to reorder columns in the overview
2. **Customizable shortcuts**
   - [x] Change the key for any action
   - [x] Hyper guide that follows the chosen keys
3. **Gestures and mouse**
   - [x] Gesture settings
   - [x] Mouse thumb button as Hyper
4. **Pairs**
   - [x] Pair with a window several columns away
   - [x] Uneven splits such as 60/40
5. **Per-app rules**
   - [x] Width, transparency and display for each app, beside the existing always-float rule
6. **Activities**
   - [x] Saved groups of windows, each with its own order, widths, stacks and displays

7. **Window tools**
   - [x] Inspector, tracking reasons, tile and float overrides and title or role rules
   - [x] Saved layout profiles with display and Wi-Fi triggers
   - [x] Single-window scratchpad, app-specific shortcut pass-through and contextual guide
   - [x] Optional direct Hyper-drag reordering and reviewed window commands
   - [x] Live compositing of overlapping tiles with cropped GPU surfaces and per-window opacity
   - [x] Native opacity for cooperating apps with verified readback and composite fallback
   - [x] Reviewed commands for named windows, activities, layout profiles, input and window rules
   - [ ] Native opacity for apps without writable window alpha and multi-window scratchpads

## Wallpaper engine

Covers most of what Mirage does, written fresh in Blood for Bloodpane. Mirage is GPL-3.0, so its code is a reference for behavior and is not copied.

1. **Player and picker**
   - [x] Video wallpapers decoded on the GPU, with the same frames on the desktop and behind dimmed tiles
   - [x] Separate player process, so a bad wallpaper cannot stop window management
   - [x] Pause based on what is actually visible
   - [x] Picker with search, sorting, filters and favorites, including the existing Mirage library
   - [x] One-time conversion for video formats macOS cannot play
2. **Wallpaper rules manager**
   - [x] Day and night, per display, Wi-Fi, playlists, battery and full screen
   - [x] Native static picture editor, Wi-Fi import, per-screen day/night fallback, missing file checks and MCP
   - [x] Import Mirage display assignments and referenced playlist IDs
   - [x] Timer intervals, per-phase shuffle and local sunrise/sunset mode
   - [ ] Logon, time anchors, weekday schedules and non-rotating playlist imports
3. **Scene wallpapers**
   - [x] Native Metal rendering of single-image PKGV0023/24 scenes with shake, iris and approximate fire
   - [x] Scene selection through the picker, rules and MCP with GPU frame sharing and pause
   - [x] PKGV0011–13, 18, 21–22 archive recognition, genericimage2 and TEXB0003 first mip decoding for supported scenes
   - [x] Static multilayer Metal composition with placement, scaling, visibility and alpha
   - [x] BC3, overlay shake, default visibility and approximate glitter, chromatic aberration, clouds, water ripple and fluid distortion
   - [x] Partial scene playback for additional image layers, particle presets and embedded video
   - [ ] Additional texture codecs, animated layer effects and shader translation
   - [ ] Shake and iris first, then every effect in the installed library, each compared with Mirage
4. **Steam Workshop**
   - [ ] Browse, search, download and update
   - [ ] Sign-in and downloads through Valve's `steamcmd`
5. **Wider Wallpaper Engine support**
   - [ ] Web wallpapers through WebKit
   - [ ] Particles, scripts, text, audio response and animated characters
   - [ ] Compatibility label on anything that will not display correctly
6. **MCP control for all of the above**

Windows program wallpapers cannot run on macOS.

## Needs a check on real hardware

- [ ] Physical external displays and Sidecar
- [ ] Three-finger swipes on the trackpad
- [ ] Layout and Open at Login after a real restart

## Native theming

- [x] Sample wallpaper accents in Blood for the overview, picker and shortcut guide, with MCP controls and readback.
- [x] Generate a full palette and contrast-aware light and dark variants from rendered frames, including wallpapers without previews.
- [x] Replace the theme script’s macOS accent and highlight updates while preserving Auto appearance.
- [x] Independent Ardia, Ghostty/cmux, Zellij and shared wal palette targets
- [x] T3, Brave policy, existing Helium and Brave manifests, tmux, Legcord and Hermes CLI
- [x] On-device prompt with review and app scan with MCP readback
- [x] Zed theme generation, SketchyBar reload, Paneru border and shell palette exports
- [ ] Check in the receiving apps with active configurations, including Helium
- [ ] Verify Legcord contrast, status ramps and opacity overlays in both appearance modes
- [x] Replace the recurring theme script with native palette exports, live Chromium requests, optional Claude Code appearance sync and Bloodpane’s all-Spaces wallpaper player.
