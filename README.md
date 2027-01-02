![Bloodpane — Scrolling windows for macOS](docs/bloodpane.svg)

**Bloodpane** is a standalone macOS window manager written in Blood. Each display gets its own scrolling strip. Open a window next to your editor and the windows to its right make room. Stack a pair, visit another column, then return to the row you left.

The split drop in the menu bar controls the app. Choose **Pause Bloodpane** to release its shortcuts and restore your windows. Use **Resume Bloodpane** to start arranging them again.

## Build

This development build targets Apple silicon Macs. It uses Blood 0.0.25 and the Apple command line tools with the Metal toolchain (`metal` and `metallib`). The Blood executable uses system frameworks directly. A bundled Swift helper calls Apple Foundation Models for on-device settings proposals. Building it requires an SDK that includes Foundation Models.

```sh
blood check
blood test
./build.sh
mkdir -p "$HOME/Applications"
ditto Bloodpane.app "$HOME/Applications/Bloodpane.app"
open "$HOME/Applications/Bloodpane.app"
```

Quit any running copy before replacing the app. Allow Bloodpane to control windows when macOS asks. On macOS 27.3, look for **Bloodpane.app** under **Add** in **System & App Protection Override**.

### Keeping approval across updates

Sign every build with the same code-signing identity. Set `BLOODPANE_SIGN_IDENTITY` to its certificate fingerprint, or save the 40-character SHA-1 fingerprint in `~/Library/Application Support/Bloodpane/signing-identity`. The private key stays in Keychain. If the configured identity is unavailable, the build fails. Without a configured identity, the build uses an ad hoc signature and warns that approval may need to be repeated.

Switching from an ad hoc build to a persistent identity can require a one-time removal and reapproval in System Settings. The signing certificate and bundle identifier together identify later builds.

## Keyboard

Hold **Hyper** (Control + Option + Shift + Command) to see a translucent guide at the bottom center of the active display. Bloodpane leaves your Caps Lock mapping alone. Turn the guide off with **Show Hyper Guide** in the menu.

These are the default keys. To change one, open the **Shortcuts** tab in **Settings**, click the key and press a new one. Escape cancels. Choosing a key that is already in use swaps the two. The guide shows your keys, and **Reset All** brings back the defaults. Key names follow your keyboard layout.

| Hyper + | Action |
| --- | --- |
| H / L | Focus the previous or next column |
| J / K | Focus the lower or upper row, or move to the next or previous column |
| Y / O | Move left or right, including out of a stack |
| U / I | Join below or above a neighbor. Repeat to detach |
| Return | Pair with the next column, end a pair or separate a stack |
| N / M | Narrow or widen in 5% steps between 35% and 95%. In a pair, move the split |
| F | Toggle full width for the current column |
| C | Toggle Carousel on the current display |
| V | Float or tile the current window |
| P | Add or remove an always-floating rule for the current app |
| [ / ] | Focus the previous or next display |
| , / . | Send the window to the previous or next display |
| G | Toggle the inactive-window effect |
| Space | Open or close the window overview |
| ' | Open the next activity |
| \\ | Send the current window to the next activity |
| / | Start a new activity |
| ; | Return to the previous window. Repeat to switch back |
| Delete | Undo the last layout change |
| S | Stash or recall a window |
| Escape | Restore frames until the next layout command |

## Pairs

A pair is two columns that fill the display together. The rest of the row keeps its own widths, and you can have several pairs in one row. **Hyper + Return** pairs the current column with the one to its right, or to its left at the end of the row. Press it again to end the pair, and both columns go back to their own widths.

To pair with a window further away, open the overview, select it and press **Hyper + Return** there. It moves next to the current window, even from another display.

N and M move the split in 5% steps, from 20% to 80% for the current half. If the current app refuses to shrink that far, its half grows to fit. Y and O first swap the halves, then move the pair along the row as one. New windows open beside a pair, never inside it. A pair waits for a minimized half to return, and ends when its halves are moved apart.

## Layout memory and undo

Bloodpane remembers the order, width, stack and display of every window. A window you minimize or hide returns to its old column. So do the windows on another Space, and the whole layout after a pause, **Restore Windows** or a restart of Bloodpane. Unplugging a display moves its columns to the end of a remaining strip, and they go back when that display reconnects.

After you log in again, windows have new identities, so Bloodpane matches them by app for five minutes. If an app has several windows, they fill its old columns in the order macOS lists them. An app that quits and reopens within two minutes also gets its old columns back. Any other new window opens to the right of the focused one.

**Hyper + Delete** undoes the last layout change, up to 50 steps. It covers moving, stacking, pairing, resizing, filling, Carousel, floating, Hyper-dragging a tile out of the strip and sending a window to another display. Quick presses of N or M count as one step. Undo leaves open windows open and doesn't change which one is focused. Changing a floating-app rule, the default Carousel setting or the connected displays clears the history.

The layout is saved in Bloodpane's preferences on this Mac. It contains app identifiers, window numbers, frames and display identifiers, and no window titles or contents.

## Activities

An activity is a saved group of windows, such as Work or Art. Each one keeps its own order, widths, stacks, pairs and displays. You start with one called Main and can have up to nine.

**Hyper + /** starts an empty activity and opens it. New windows open in the current activity. **Hyper + '** moves to the next activity, and its name shows briefly at the bottom of the screen. **Hyper + \\** sends the current window to the next activity without leaving this one. Windows in other activities stay open just out of sight. Switching to one of them with Command + Tab or the Dock opens its activity.

Apps set to always float stay visible in every activity. The overview lists your activities along the top. Click one to open it, click **+** to add one, or drag a window onto one to send it there. Rename and delete them in the **Activities** tab in Settings. Deleting an activity keeps its windows open and moves them to the current one. Switching activities, sending a window to another one or deleting one clears the undo history.

Activities survive a relaunch. Pausing or quitting Bloodpane puts every window back on screen.

## Window overview

**Hyper + Space** shows every window on the active display, in strip order, with live thumbnails. Each display's columns start on a new line, followed by floating windows. Minimized windows and windows on other Spaces are not shown.

Press 1 to 9 to open a window by its number. You can also move with the arrow keys or H, J, K and L, then press Return or Space, or click a window. Drag a window to the left or right side of another to move its column, including to another display. It keeps its width, and Hyper + Delete undoes the move. Escape, Hyper + Space or a click outside the windows closes the overview.

Thumbnails are drawn by the GPU and need macOS Screen Recording permission. Without it, each window shows its app icon. The overview displays window titles on screen. Bloodpane doesn't save them or send them through MCP.

**Hyper + ;** goes back to the window you used before this one. Windows you only pass through for less than 0.4 seconds are skipped.

## Pointer and trackpad

Hold Hyper and drag to float and move a window, or right-drag to resize it. Hyper with vertical scrolling follows pixel deltas in the scrolling strip, then settles on the nearest column after 105 ms without input. Notched wheels and Carousel step by column. A pair counts as one stop. Horizontal scrolling reorders them. Hyper with a pinch adjusts the current column's width. Settings can turn the pinch off and reverse the scrolling.

Three-finger swipes move between windows without Hyper. Choose four fingers, reverse them or turn them off under **Input**. Settings tells you when macOS already uses the same swipe. Swipes haven't been tested with real fingers on a trackpad yet.

**Mouse button as Hyper** makes the back or forward button on a mouse act as Hyper while you hold it, so you can drag, scroll and use every shortcut without the keyboard keys. A quick click still does the button's normal job.

## Picture in Picture and pop-ups

Bloodpane leaves windows above the normal desktop layer alone. It uses window roles and controls to identify compact floating panels without inspecting titles. When a tile covers a compact pop-up on the same layer, Bloodpane shifts the tile to the nearest clear side, leaving an 8-point gap. Closing the pop-up restores the usual layout. The pop-up keeps its own position and Bloodpane leaves keyboard focus alone. On a crowded display, the covering tile may extend past the screen edge temporarily.

## Settings

Choose **Settings…** from the menu. Changes apply and save immediately. Tabs group them into Layout, Input, Shortcuts, Rules, Activities, Wallpaper, Colors and General. Hover over a setting for help. The preview at the top of Layout uses the same layout code as your real windows. Settings floats above the tiles, and Command + W closes it.

| Setting | Range | Standard |
| --- | --- | --- |
| New column width | 35% to 95% in steps of 5 | 75% |
| Carousel | On or off for every display | Off |
| Animation duration | 0 to 450 ms in steps of 30 | 210 ms |
| Hyper scroll sensitivity | 25% to 300% in steps of 25 | 100% |
| Reverse Hyper scrolling | On or off | Off |
| Hyper pinch resizes the column | On or off | On |
| Swipe between windows | Off, three or four fingers | Three fingers |
| Reverse swipes | On or off | Off |
| Mouse button as Hyper | Off, back or forward button | Off |
| Inactive window transparency | On or off | On |
| Prefer native opacity | Use an app’s writable window opacity when available | Off |
| Inactive window opacity | 0% to 100% in steps of 5 | 75% |
| Live background | On or off | Off |
| Hyper guide | On or off | On |
| Keyboard shortcuts | Any key for each of the 28 actions | See [the table](#keyboard) |
| Open at login | On or off | Off |
| App rules | Float, width, opacity and display for each app | iPhone Mirroring floats |

Each column has its own width. **New column width** sets where new columns start and leaves existing ones alone. Hyper + N, M, F and pinch resize only the current column, and the columns beside it stay edge to edge. The window changes size throughout the animation, as fast as its app can redraw. Its width follows it when you move it, stack it or send it to another display. If an app refuses to shrink that far, its column grows to fit. A single column fills the display.

The **Rules** tab holds rules for one app at a time. Pick an app, including one that isn't running but has rules.

- **Always float** keeps its windows out of the row.
- **Column width** is where its new columns start, from 35% to 95%.
- **Opacity when inactive** replaces the standard level for that app. At 100% it is never dimmed, which suits video.
- **Opens on** sends its new windows to one display. The rule waits while that display is disconnected.

Changes also apply to the app's open windows and clear the undo history. A window that returns to a remembered place keeps that place.

Carousel applies to every display. Hyper + C changes only the current display. The preview follows a slider while you drag it.

## Video and scene wallpapers

Open **Wallpaper** in Settings and click **Choose Wallpaper…**. Search titles, tags or IDs, filter by type, rating or favorites, and sort by title, date added or recent use. Select a display or leave **All displays** selected. Click a card to select it, then click **Set Wallpaper** or double-click the card. Setting all displays replaces individual assignments.

The picker reads local Mirage and Steam Workshop folders in place. Favorites belong to Bloodpane. The default list includes supported Metal scenes and videos that can be converted. **All types** also shows unsupported scenes and web pages. **Add Video…** copies files into `~/Library/Application Support/Bloodpane/Wallpapers`. **Remove** moves only Bloodpane imports to the Trash. Originals stay in place.

The picker, rules and MCP share a catalog. Bloodpane watches the library folders for changes and refreshes the catalog in the background. While a refresh runs, the picker and MCP can show the previous results briefly. Closing the picker releases cached previews.

The separate player uses AVFoundation and Core Animation to share playback between displays and dimmed tiles. Supported codecs use hardware decoding. For other video formats Bloodpane looks for FFmpeg in Homebrew or MacPorts and converts on first selection using the VideoToolbox HEVC encoder. Copies are cached in `~/Library/Application Support/Bloodpane/Converted`. Selecting another wallpaper on the same display cancels a pending conversion.

**Scenes** lists Wallpaper Engine projects. A **Metal scene** badge marks supported packages. Bloodpane reads PKGV0011, 12, 13, 18 and 21–24 archives with a single full-frame genericimage2 or genericimage4 layer, JPEG, PNG or BC3 textures in TEXB0003 or TEXB0004, and up to sixteen supported effects. Shake and iris use the project’s compressed masks. Fire uses procedural noise with an approximate color blend and is marked in the picker. Custom shaders and scripts are never executed. Packages without effects render as still images. For static multilayer scenes, Metal composites up to eight overlays on a full-canvas base. Bloodpane reads the scene’s bottom-left origins, sizes, positive scales, visibility defaults and opacity. Overlays can also use masked shake. An overlay and its masks each consume one of sixteen texture slots. Glitter, chromatic aberration, clouds, masked fluid distortion and water ripple use approximate Metal effects. The fluid effect uses the saved mask and emitter without simulating cursor input. Some shake passes have extra mask channels or no mask, so only the primary motion mask is used. Rotated, parented and scripted layers remain limited. Packages are only read, never repacked.

**Metal · partial scene** marks scenes where Bloodpane can draw up to 16 image layers with approximate motion, distortion and particles. Masks, parented layers, scripts and custom effects may differ or be missing. **Video layer only** plays the embedded MP4 through AVFoundation without scene overlays. Bloodpane caches that video under its own Application Support folder on first play. The picker, rules and MCP share this playback path. In MCP, check `partialScene` and `renderer` to distinguish these from complete scenes.

The player uses a precompiled Metal kernel, then copies each frame on the GPU for the dimmed window layer. No video conversion or Mirage process is required for scenes. The same wallpaper IDs work in rules and MCP. For scenes, `list_wallpapers` reports `playable`, `renderer` (metal when supported) and `approximateFire` or `approximateEffects` when applicable. Check `layout.wallpaper` for playback errors.

Size, volume and manual pause apply across displays. The defaults are fill, muted and automatic pause when covered. A wallpaper stays active while visible through dimmed tiles or on another display. **Use macOS Wallpaper** stops Bloodpane playback without changing the system wallpaper. Other wallpaper apps can continue running underneath.

### Ask Bloodpane

Choose **Ask Bloodpane…** from the menu bar. Type a request such as “Set column width to 70% and pause wallpapers on battery”. Select **Preview Changes**, check the proposed values, then choose **Apply Changes** or **Discard**. The local helper receives the prompt and a snapshot of eligible windows, titles, app IDs, displays, shortcuts, activities and saved layout and rule names. Only the prompt goes to Apple Intelligence. Common window commands work without the model. Apple Intelligence interprets other navigation requests and preference changes. The helper cannot run shell commands.

Type **window help** for examples and current window IDs. Preview one window action at a time. If the focus or target changes, preview again. App-specific adjustments use the same controls as MCP.

| Goal | Example requests |
|---|---|
| Choose a window | Focus Ardia · Inspect window 123 · List windows |
| Arrange tiles | Move Browser left · Make Browser wider · Stack Browser below · Pair with Ardia · Set pair split to 60/40 |
| Float, tile and recall | Float Browser · Tile window 123 · Stash this window · Recall window |
| Change activities | Create activity Writing · Send Browser to activity Writing · Switch to Writing · Rename activity Writing to Desk |
| Save a layout | Save layout Work · Restore layout Work · Set layout Work trigger to Wi-Fi |
| Apply app and window rules | Set Ardia opacity to 65% · Always float Browser by title · List window rules |
| Change input | List shortcuts · Set shortcut move left to F6 · Pass through left in Ardia · Set mouse Hyper to back |
| Control transparency | Enable native opacity · Toggle live background · Set opacity to 60% |

### Native opacity

**Prefer native opacity** in Layout uses a writable numeric window attribute (AXBloodpaneOpacity, AXAlpha or AXOpacity). Bloodpane checks readback before removing its overlay. It restores the original alpha on focus, float, removal from the active layout, pause or normal quit. A zero-percent request stays composited to keep windows interactive. Window Inspector shows Native for compatible windows and Composite for the fallback.

Other processes on the tested macOS build ignored direct WindowServer alpha writes. An AppKit app you build can opt in by including [BloodpaneWindow.swift](integrations/BloodpaneWindow.swift) and using BloodpaneWindow as its window class. No third-party app is modified. The adapter uses legacy AppKit Accessibility attribute methods for custom attributes. MCP exposes toggle_native_opacity through command and reports preferNativeOpacity and nativeOpacityWindows through layout.

**Scan Apps** works independently of the model. It searches the system and user Applications folders, CoreServices applications and running foreground apps. It checks bundle identifiers, common theme resources and supported command-line tools. Apply the proposed changes to enable detected integrations, or open **App Themes…** to choose individual targets. A theme resource alone does not identify a safe way to update an app. Unrecognized apps are listed and left alone.

The MCP tool **bloodpane_assistant** accepts `open`, `scan`, `preview` with a `prompt`, `status`, `apply` and `discard`. Preview is asynchronous. Check `busy` and review `proposal` before applying. The window and MCP share one pending proposal.

### Applying wallpaper themes

**Settings → Colors → App Themes…** controls each destination independently of Bloodpane’s own accent switch. Turning a destination off stops future updates and leaves its last colors in place. **Apply Again** samples the current wallpaper again.

- macOS gets the nearest standard accent and matching highlight. Auto appearance stays unchanged.
- Ardia uses its installed CLI to set the default profile color. The existing Ardia sync opt-out is respected.
- Ghostty and cmux use the existing wal theme files. Bloodpane requests a cmux configuration reload.
- Zed writes a Bloodpane theme into an existing Zed configuration. Select that theme in Zed once. SketchyBar can reload after the shared palette updates. Paneru can update a single quoted active border hex value in an existing configuration.
- Zellij uses the active pywal-a or pywal-b theme file for new sessions.
- Shared wal palette updates the colors and special entries of an existing wal colors.json so shell restores pick up native colors. It also updates color assignments in existing colors.sh, colors-oomox and colors files. VS Code can follow through its Wal extension when that theme is selected. Bloodpane also renders existing terminal sequences and application cache files directly from bundled pywal16 templates under the included MIT license. No wal process is needed for wallpaper changes. The original wallpaper path is recorded in colors.json. Templates that embed paths in code omit paths with unsafe delimiters. Other wal consumers may need their own reload.
- Claude Code follows the selected light or dark phase when its configuration already has a light or dark theme. Custom or missing settings are preserved.
- Running Chrome, Chromium, Edge and Vivaldi receive best-effort live theme requests alongside the Chromium manifests.
- T3 Code uses its installed CLI to publish the Pywal theme. Hermes CLI selects the generated bloodpane skin. tmux updates the running server’s wal options.
- Legcord updates generated Quick CSS in place. Neutral, brand and status ramps follow the palette, with darker fills for white button labels. Custom CSS files with an unrecognized header are left alone.
- Brave uses the existing privileged policy helper. The separate manifests switch updates existing wal extension manifests for Helium and Brave on their next launch.

The **wallpaper_rules** MCP tool accepts **open_themes**, **reapply**, and **options** with boolean fields `macOSAccent`, `ardiaTheme`, `terminalTheme`, `zellijTheme`, `sharedPalette`, `t3Theme`, `hermesTheme`, `tmuxTheme`, `legcordTheme`, `braveTheme`, `chromiumTheme`, `zedTheme`, `sketchyTheme`, `paneruTheme` and `claudeTheme`. Use **list** to read these settings and `themeStatus`.

### Wallpaper Rules & Colors

In **Settings → Wallpaper**, choose **Manual**, **Motion rules** or **Static pictures** under **Choose wallpapers using**. Choosing a wallpaper manually disables automation and keeps your saved rules. Set the Metal scene frame rate to 30 or 60 fps. You can apply wallpaper accents independently to the guide, picker and overview.

**Static Pictures…** manages local images by Wi-Fi name, display slot (1–4 in macOS screen order, primary first) and time. Choose a file and save it to assign it. Use **DEFAULT** for fallback. Bloodpane checks the current network’s day or night entry, then all day, then the same two entries for DEFAULT. An unmatched display shows its macOS background. Static pictures use Bloodpane’s desktop layer and leave the macOS wallpaper store unchanged. **Import Wi-Fi file** reads missing assignments from `~/.config/themesAndColors/ssid_wallpapers.json` once per click without modifying the file. **Show Missing** jumps to a broken assignment. The editor and player work independently of the scripts.

MCP **static_wallpapers** accepts `list`, `open`, `import`, `save`, `delete`, `rename` and `remove_network`. Specify `network`, `slot`, `phase` (any/day/night) and a local `path` to save. Rename with `newName`. Read back `pictures`, `missing`, `currentNetwork` and `active`. Use **wallpaper_rules** with action `options` and both `enabled` and `static` true for pictures, or set `static` false for motion rules. Other options include `sceneFPS`, `guideAccent`, `pickerAccent` and `overviewAccent`.

Open **Motion Rules…** in Wallpaper settings or **Wallpaper Rules & Colors…** in the Wallpaper menu. **Import Mirage** copies missing assignments by name, including IDs from referenced playlists. It leaves Mirage untouched. Imported lists start at 30 minutes per item. Review them before enabling rules. Unsupported scenes and web projects can be imported as IDs but cannot play yet. For a video needing conversion, play it once in the picker first.

Choose **New rule**, give it a unique name and select a display. Leave Wi-Fi blank for any network. **Allow Wi-Fi…** requests macOS location permission so Bloodpane can read the network name. If the name is unavailable, only rules with an empty Wi-Fi field can match. Network matches take priority, then a specific display, then the first saved rule. Save under the same name to replace a rule.

Choose a day wallpaper ID or enter a list like `123 | 456`. A blank night field follows day. Lists rotate on clock boundaries at the chosen interval (1–1440 minutes). **Follow macOS** follows light and dark appearance. Rules check every five seconds. With rules enabled, battery power and a focused full-screen window can pause playback independently of manual pause. Full-screen detection needs Accessibility access. A missing or unsupported selection falls back to the manual wallpaper. Setting a wallpaper manually turns off automatic rules across displays.

**Settings → Colors → Use wallpaper colors in Bloodpane** starts a native background sampler when the primary wallpaper changes. It samples a video frame, a Metal scene render or a still picture, falling back to the macOS desktop image when Bloodpane has no assignment. It weights hue groups by saturation and brightness. The swatches show the current day or night palette. Hover over a color for its hex value. This colors the selected Bloodpane controls without changing system or third-party app themes.

With the accent enabled, read **wallpaper_rules** with action `list`. While sampling, `palettePending` is true. On success, `palette.source` is video, metal or picture, `palette.accent` is the sampled RGB triplet, and `palette.light` and `palette.dark` each contain 16 sRGB triplets. Positions 0 and 8 are the background and alternate surface, 1–6 and 9–14 are accents, and 7 and 15 are foregrounds. Text and accents target at least 4.5:1 contrast against position 0. The raw accent is independent of these contrast adjustments.

MCP tool `wallpaper_rules` supports `list`, `open`, `request_wifi`, `import`, `save`, `delete` and `options`. Save a complete rule with `name`, `display` (default `*`), `wifi`, `day`, `night` and `minutes`. Set individual options with `enabled`, `phase` (auto, day or night), `battery`, `fullscreen` and `accent`. Read back saved rules, effective phase, network visibility, display matches and problems, automatic pause and sampled RGB with `list`.

## Menu and appearance

**Floating Apps** can remove a rule even when the app is closed. iPhone Mirroring floats by default. Under **Inactive Window Opacity**, drag the slider from 0% to 100% in five-point steps or choose 60%, 75%, or 90%. The effect updates as you drag and Bloodpane remembers the value. At 0% an inactive tile can still receive clicks even when it looks invisible.

Inactive windows that need compositing use click-through sheets below the focused window. Once motion settles, Bloodpane splits wallpaper-only regions into unmasked sheets sized to each visible strip and suspends the covered desktop wallpaper layer and unused remote contexts. Metal scenes cap drawables to source resolution and shade only visible strips. Floating windows above the tiles stay clear. Clicks reach the original windows.

Bloodpane's own video or scene plays on the sheet without screen capture. Otherwise the sheet starts with the system wallpaper picture. Enable **Live Background** to show what is really behind the tiles, including video wallpapers. This needs macOS Screen Recording permission. After granting access, reopen Bloodpane if prompted and check the menu item.

Live Background follows the front-to-back window order. For example, a 60% tile in front of a 75% tile lets the rear tile contribute 30% of the result, with the last 10% coming from the background. Only the overlapped part of the rear tile is added. Its exposed portion stays interactive and does not receive a second copy of itself.

Bloodpane uses ScreenCaptureKit to sample the bounding rectangle of the visible regions of each contributing window and hands IOSurfaces to Core Animation. During motion it reuses the current crop until the layout settles. Moving sources capture up to 30 Hz. After 15 idle callbacks, the stream slows to 4 Hz until motion resumes. A one-pixel parked edge or an app's own same-bounds companion backing window does not start a capture. When no tile needs the source, Bloodpane releases the stream after motion settles.

No audio is captured and no frames are saved or transmitted. macOS shows a sharing indicator during capture. Stopping sharing there turns Live Background off. Protected content may be absent. The masks approximate windows as rectangles, so rounded corners and transparent regions inside other apps can differ from native blending. Turn off Live Background for wallpaper only.

Some wallpaper apps pause when windows cover most of the screen. A tiled row nearly always does, so turn that rule off in the wallpaper app if you want the wallpaper to keep moving.

## Development status

The app is a development build. The test suite covers scrolling, stacking, display boundaries, clipping, pop-up clearance, guide placement, layout memory, undo, the overview and shortcut changes. Sending windows between displays, unplugging and reconnecting were checked with a virtual second display and still need testing on physical ones. Window identification uses the private macOS function `_AXUIElementGetWindow`, which could change in future releases.

## AI control with MCP

Open Bloodpane, then configure your MCP client to launch the installed executable with `--mcp` over stdio. For a user install, use the absolute path printed by this command.

```sh
printf '%s\n' "$HOME/Applications/Bloodpane.app/Contents/MacOS/Bloodpane"
```

- **layout** includes `liveSources` with each capture’s window ID, zero-based display index, running state, delivered frame count and pixel dimensions once a frame arrives. It returns app names, window IDs, focus, floating state, display columns, a matching `widths` list of percentages (100 is full width), `pairs` with their splits, `activities` with their window IDs and layout settings. It includes `undoSteps`, `overview`, `openAtLogin`, `opacity`, `glass`, `liveBackground`, `shortcuts`, `guide`, `paused`, `accessibility`, `floatingApps`, `defaultWidthPercent`, `defaultCarousel`, `animationMilliseconds`, `scrollSensitivityPercent`, `swipeFingers`, `reverseSwipe`, `reverseScroll`, `pinch` and `mouseHyper`. Rules for apps without bundle identifiers contain executable paths. It omits window titles and contents.
- **list_wallpapers** returns a total and a page of items. It accepts `search`, `type` (ready, video, scene, web or all), `rating`, `favorites`, `sort` (title, newest or used), `offset` and `limit` (1–100).
- **set_wallpaper** takes an `id` from the list or `null` to stop, plus an optional `display` ID. **set_wallpaper_options** accepts `fit` (fill, fit or stretch), `volume` (0–100 in steps of five), `paused` and `pause_when_hidden`. Read `layout.wallpaper` for assignments, visibility, settings, player state, conversions and errors.
- **add_wallpaper** takes an absolute `path`. **remove_wallpaper** takes an imported `id`. **set_wallpaper_favorite** takes `id` and a boolean `favorite`. The command actions `choose_wallpaper` and `toggle_wallpaper` open the picker and toggle playback.
- **set_opacity** takes an integer `percent` from 0 to 100 in steps of five, including the 60, 75 and 90 presets. It updates the slider and saves the value immediately.
- **set_column_width** and **set_scroll_sensitivity** take an integer `percent`. **set_animation_duration** takes integer `milliseconds`. Each uses the range and step in the Settings table. To resize the focused column, use the `narrow`, `widen` and `toggle_full` commands.
- **pair_with** takes a `window_id` and pairs that window with the focused one. **set_pair_split** takes the focused half's `percent`, from 20 to 80 in steps of five.
- **set_app_rule** takes an `app` (an `appID` from the layout) and any of `width`, `opacity`, `display` and `floating`. Leave a field out to keep it, or pass `null` for the standard. `appRules` in the layout lists every rule, and each display has an `id` to use here.
- **remove_floating_app** takes an exact `rule` from `floatingApps`, even if that app is closed.
- **set_shortcut** takes an `action` and a `key`, such as `H`, `F5` or `Space`. `shortcuts` in the layout lists every action and its key. A key already in use swaps with the action's old one. The `reset_shortcuts` command restores the defaults and `open_shortcuts` shows them in Settings.
- **set_swipe_gesture** takes `fingers`: `off`, `three` or `four`. **set_mouse_hyper** takes `button`: `off`, `back` or `forward`. The `toggle_pinch`, `toggle_reverse_scroll` and `toggle_reverse_swipe` commands change the other gesture settings.
- **focus** takes a numeric `window_id` from the managed windows in the layout.
- **create_activity**, **switch_activity** and **delete_activity** take a `name`. **rename_activity** takes a `name` and `new_name`. **send_to_activity** takes a `window_id` and the `name` of an activity. Creating one doesn't open it.
- **command** takes an `action` from the tool schema. For example, use `move_left`, `stack_below`, `widen` or `toggle_pause`. Menu actions include `toggle_pause`, `restore`, `toggle_float`, `toggle_app_float` (persistent), `toggle_carousel`, `toggle_glass`, `toggle_live_background`, `toggle_guide`, `toggle_default_carousel`, `toggle_open_at_login` and `open_settings`. The `undo` action reverses the last layout change. The `overview` action opens or closes the overview, and `previous_window` returns to the window used before. The `request_accessibility` action asks macOS for access. Only the user can approve permissions. The `quit` action restores windows and exits the manager. Reopen Bloodpane to continue.

Actions enter the same queue as keyboard commands. Read the layout after the animation to confirm the result. The local message port is available to processes in your login session while Bloodpane runs. Only connect trusted clients. No network listener or separate Accessibility approval is needed.

After building, run `python3 tests/mcp.py` to check the stdio protocol without moving windows. Run `uv run --python 3.11 --no-project --with pillow python3 tests/scene.py` on a Metal Mac to exercise the package parser and verify masked animation on the GPU.

With the updated app running and the Bloodpane import folder present, run `python3 tests/catalog.py` to check live library updates through MCP. It creates a temporary web project, replaces and repairs its metadata, then removes it and checks that it disappears from the catalog.

### Scheduling

Wallpaper rules support independent day and night minutes and shuffle switches. Use a vertical bar between wallpaper IDs. Blank night minutes inherit the day interval. Timer-based Mirage imports read playlist hours, minutes and random order. Each shuffle cycle visits every entry once. Sunrise / sunset uses a local Core Location fix and falls back to macOS appearance until a fix is available. Location is kept in memory. The wallpaper_rules MCP tool exposes shuffle, nightShuffle, nightMinutes, phase (including solar), and solarReady.

### Window Inspector

Select a window to see its Accessibility role and tracking status. Tile or float it once, or remember a rule for its app and exact title or role and identifier. An empty identifier matches the whole role. Title rules take precedence. Rules apply to the selected window and to windows as they enter management. Full-screen windows and modal dialogs are excluded.

Hyper-S (customizable) toggles the scratchpad. Stash minimizes one window until Recall or a normal quit. Pass-through leaves the selected Hyper shortcut to the foreground app. Optional Hyper-drag reorders tiles by dropping on the left or right half of a destination tile. Right-drag still resizes.

Named layout profiles save the active layout. Restore matches surviving windows first, then other open windows from the same app. It preserves extra windows and supports Undo. Reusing a profile name replaces its snapshot. Triggers can match the connected displays alone or include the current Wi-Fi network. Wi-Fi triggers require macOS Location access.

Use window_tools with adjust, id and adjustment for named tile operations. Use the window_tools MCP tool with list for current windows, saved rule keys, profiles, triggers and exclusions. Changes are queued. Read result after the request finishes. Ask Bloodpane also previews commands such as “Move window left”, “Float window”, “Open window inspector” and “Undo layout”. Review before applying.
