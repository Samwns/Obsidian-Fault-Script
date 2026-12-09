# OAL Reference (v1)

OAL (**Obsidian AnyVisual Language**, `.oal`): one visual language for any platform. It describes the interface of an OFS app (screens, styles, actions, animation and lifecycle) and runs on Android, Linux, macOS and Windows from the same file; on Android the `app` block also generates the manifest. Logic stays in `.ofs`. It is a sibling of ODL (document → HTML) and OES (style → CSS), and is absorbing OLL (desktop UI) into a single engine. Until version 3.0 the name was "Obsidian Android Language"; the acronym and the files did not change.

```
app.oal ──oalc──► AndroidManifest.xml
                └► app_oal.ofs ──ofscc (aarch64)──► libapp.so ──► APK
```

- Compiler: `ofs/tools/oalc.ofs` (`OALC_INPUT`, `OALC_OUT_DIR`, `OALC_TARGET=android|desktop`).
- Runtime: `ofs/stdlib/oal_runtime.ofs` (neutral core) + `oal_android.ofs` (backend). You never import OAL itself: the generated file already links the runtime and `android.ofs`.
- Build: `ofs build --target android app.oal [-o app.apk] [--install] [--serial ID]` (see [ANDROID.md](ANDROID.md)).

---

## Example

```oal
// logic in OFS: both forms below have the same effect
use "library.ofs"
// attach {F:library.ofs}

app "M.O.O.N" "com.fixedseat.moon"
  version "0.1.0"
  orientation any
  permission internet

style button.primary
  fill #8b6cff
  ink #101020
  curve 24
  pressed fill #5f45c8
  pressed ink #ffffff

screen library
  bar "M.O.O.N"
    button.icon "plugins" -> open_plugins
  title "Library"
  text library.summary()
  button.primary "Import game" icon=import -> import_game
  list games from library.games
    item title=item.name sub=item.engine -> open_game(item)
    empty "No games yet."

screen plugins
  bar "Plugins"
    button.icon "back" -> @back
  list from library.plugins
    item title=item.name sub=item.state
    empty "No plugins registered."

on back -> go_back
on pause -> quick_save
```

```ofs
// library.ofs
namespace library {
    vein games_count() -> ingot { return 0; }
    vein games_name(i: ingot) -> rune { return ""; }
    vein games_engine(i: ingot) -> rune { return ""; }
    vein summary() -> rune { return "0 games installed"; }
}
vein open_plugins() -> dull { oal.go(1); }
vein go_back() -> dull { oal.back(); }
```

---

## General rules

- One declaration per line; the hierarchy is given by **indentation** (2 spaces or a tab).
- Comments: `// ...` or `# ...` on their own line.
- Quoted text `"..."` (with `\"`, `\n`). Outside quotes, a value is an **OFS expression** (`library.summary()`).
- `key=value` without spaces around the `=` (`title=item.name`, `corner=bottom_left`).
- Portuguese words are accepted too: `tela`, `barra`, `botao`, `texto`, `titulo`, `lista`, `grade`, `cartao`, `linha`, `vazio`, `retrato`, `paisagem`, `estilo`, `usa`, `ao`.
- Errors are reported as `oalc: linha N: ...` and nothing is generated.

## Top level

| Declaration | Effect |
|---|---|
| `use "file.ofs"` | includes the logic (path relative to the `.oal`) |
| `attach {F:file.ofs}` | same as `use`, with the OFS `attach` syntax |
| `attach {module}` | OFS short form: `module.ofs` next to the `.oal`, else from the stdlib (hyphen becomes `_`) |
| `app "Name" "package"` + properties | generates `AndroidManifest.xml` |
| `style target` + properties | style (see below) |
| `screen name` + widgets | a screen; the first one is the start screen |
| `on event -> action` | lifecycle |

In desktop apps, `screen name modal width=480 title="Title"` opens that screen as a centered modal over the previous screen. `width` is in dp (480 by default); `title` accepts text or an OFS expression. The × button and Esc/Back close it through the normal OAL screen stack. Android ignores this declaration and keeps the screen full size.

### `app`

| Property | Example | Manifest |
|---|---|---|
| `version "a.b.c"` | `version "0.1.0"` | `versionName`; `versionCode = a*10000 + b*100 + c` |
| `code N` | `code 7` | explicit `versionCode` |
| `icon "file.png"` | | `@mipmap/ic_launcher` (PNG only; the CLI copies it to `res/mipmap/`) |
| `orientation any\|portrait\|landscape` | | `screenOrientation` (`sensorLandscape` for landscape) |
| `permission a b ...` | `permission internet vibrate` | `android.permission.INTERNET`... (`storage` = read + write; a dotted name passes as is) |
| `fullscreen` | | `NoTitleBar.Fullscreen` theme |
| `assets "folder"` | `assets "../android/assets"` | the folder goes to the APK `assets/` (read with `android.asset_read`) |

The `.so` name (`android.app.lib_name`) is the last segment of the package. The activity always declares orientation/size `configChanges`: rotating does **not** recreate the app, it only fires `on rotate`.

## Widgets (`screen`)

| Widget | Form | Generates |
|---|---|---|
| `bar "Title"` | children: `button` | fixed bar at the top |
| `title "text"` | | title |
| `text "text"` / `text expr()` | | secondary text |
| `button "label" -> action` | `icon=name`, `.class` | button |
| `button.icon "name" -> action` | | icon-only button |
| `card "title" "sub" -> action` | `title=`, `sub=` | card |
| `list [id] [from source]` | children: `item`, `empty` | list |
| `grid [id] [from source] [columns=2] [landscape=4] [height=dp]` | children: `card`, `empty` | grid with columns per orientation and optional card height |
| `row [wrap]` | children | side-by-side widgets; `wrap` moves to the next line when they do not fit |
| `portrait` / `landscape` | children | shown only in that orientation |
| `fab "label" -> action` / `fab.icon "name" -> action` | `corner=` | floating button (layer on top, does not scroll) |
| `dpad -> action(item)` | `corner=` | virtual D-pad (floating layer) |
| `diamond -> action(item)` | `corner=`, `look=` | 4 action buttons in a diamond (floating layer); `item` = tapped button (`oal.SLOT_TOP/RIGHT/BOTTOM/LEFT`); `look` = `oal.PAD_KEYS` (keycaps), `PAD_XBOX` (A B X Y), `PAD_PLAY` (✕ ○ □ △ as vectors, no logos), `PAD_NINTENDO` (mirrored A B X Y) |
| `image expr` | `height=` (dp; 0 = proportional) | PNG image (path) fitted to the width |
| `canvas [full] draw=f touch=g` | `height=` | area drawn by the app (see below) |
| `tabs` | children: `tab "label" icon= selected=expr -> action` | tabs / segments side by side |
| `slider "label" value=expr min= max= -> action(item)` | `icon=` | slider; `item` = new value |
| `colorpicker value=expr -> action(item)` | | touch color picker: saturation/value square, hue bar, preview and hex; `value`/`item` = `0xRRGGBB`; the action runs while dragging |
| `toggle "label" value=expr -> action(item)` | `icon=` | switch; `item` = 1 (on) or 0 |
| `progress "label" value=expr` | | progress bar 0-100 |
| `field "hint" value=expr -> action` | `icon=` | text field (tap calls the action) |
| `keyboard -> action(item)` | | on-screen keyboard; `item` = Unicode code, 8 = backspace, 10 = enter. Hex layer (`oal.kb_layer = 2`): keys 0-9, A-F, backspace, `#` (abc) and ↵. |
| `input value=expr -> action(item)` | `hint=`, `width=`, `password`, `enabled=` | **single-line** editable field in place (desktop): cursor, selection, Ctrl+A/C/X/V, Home/End, Ctrl+Z and Ctrl+Y; Enter runs the action with the text in `item`. On Android it opens the system keyboard. See [Field, dropdown and widths](#single-line-field-dropdown-and-widths). |
| `select value=expr from source -> action(item)` | `hint=`, `enabled=` | dropdown list with the options from `source_count()`/`source_name(i)` (like `table`); `value` is the current index and `item` the chosen index. |

**System text input (`oal.edit_open`).** `oal.edit_open(title, text, multiline) -> bool` opens an Android Dialog with a native `EditText` (stdlib `android_input.ofs`, JNI only): the device's default keyboard (Gboard), cursor, text scrolling, paste and autocomplete. OK/Cancel buttons (`oal.edit_ok_label`/`edit_cancel_label`). The result arrives in `on frame`: `oal.edit_state` 2 = confirmed, 3 = cancelled, with `oal.edit_text`; call `oal.edit_done()` when handled. Returns `false` off Android: use `keyboard`, which stays available as an alternative (e.g. gamepad).

**Color picker (`colorpicker`).** Reusable touch widget: drag in the square (saturation × value) and on the hue bar; the preview and the `#RRGGBB` code appear below. `value=` is the current color (`0xRRGGBB`, integer) and `-> action(item)` receives the new color on every move. Typed hex is up to the app (a `field` + `keyboard` calling the same action). Fixed height (~280 dp). Theme: `oal.set_palette_full(bg, bar, surface, surface_hi, text, muted, accent, button, button_pressed, border, badge)`; text over accent/button is chosen by contrast (`oal.contrast_ink`). A bar button with the `back` icon is placed on the **left side**, before the title.

| Widget | Form | Generates |
|---|---|---|
| `if expr` / `else` | children | conditional blocks (OFS expression) |

`corner`: `bottom_right` (`fab` default), `bottom_left` (`dpad` default), `top_right`, `top_left`, `bottom_row` (centered row at the bottom), `top_row`, `right_column`, `left_column` (centered columns) or an **OFS expression** (`corner=app.dpad_side()`). Bottom corners sit above the `bottom_row`.

Labels, titles, `empty` texts and icon names may be expressions: `button tr("play") icon=play`, `fab.icon player.auto_icon()`, `bar app.name()`. Class and icon together: `fab.ctrl.icon "save"`.

`text` wraps to several lines at the screen width (honors `\n`); the `empty` notice too.

### Navigation: bottom bar, drop-down menu, bottom sheet and long press

| Widget / attribute | Effect |
| --- | --- |
| `navbar` with `tab "label" icon=name selected=expr -> action` children | fixed bottom navigation bar (icon + label; the `selected` tab is highlighted in the theme accent). Content scrolls above it and `fab`s move up with it. |
| `popup menu -> close` / `popup sheet title=expr -> close`, children `item title=... icon=... [show=cond] -> action` | `menu`: drop-down under the bar, on the right (⋮); `sheet`: bottom sheet with a title. A dimmed scrim covers the screen; tapping outside calls the close action. Show it with `if app.menu_open()`. Class: `item.perigo`. |
| `card ... long=action(item)` / `item ... long=action(item)` | long press (~0.45 s) on the card/item calls the action (a normal tap still uses `-> action`). Moving the finger cancels it. |
| `bar "" logo=name` | an `icons.ofs` icon in place of the bar title text. |

Runtime: `oal.nav_begin/nav_tab/nav_end`, `oal.popup_begin(sheet, title, close)/popup_item/popup_end`, `oal.use_long(action)`, `oal.bar_logo(name)`. The screen stack and back button belong to the app (`on back`); `oal.reset_to(screen)` switches tabs clearing the stack. Top `fab` stacks (`top_left`/`top_right`) shrink so they do not cover the D-pad/diamond on the same side.

### Lists and grids with data (`from`)

`list games from library.games` calls user functions by name:

- `library.games_count() -> stone`;
- for each attribute `x=item.field` of the template, `library.games_field(i) -> obsidian`;
- without a template, `library.games_item(i)`.

The template is the `item` child (list) or `card` child (grid). `empty "text"` appears when the count is 0. In the action, `item` is the index (`-> open(item)`). Without `from`, the children are fixed items: `item "title" "sub" -> action`.

Extra attributes of `item`/`card` (literal or `item.field`):

| Attribute | Effect |
|---|---|
| `image=item.cover` | card cover (PNG, cropped to fill) or thumbnail on the left of the item |
| `icon=item.icon` | icon (name from `icons.ofs`); on a card without an image it becomes the "cover" |
| `size=dp` | card title size in dp |
| `badge=item.engine` / `badge_icon=item.icon` | badge (icon + short text) in the corner of the card or on the right of the item |

Images live in a cache (up to 40, shrunk to 480 px); `oal.image_forget(path)` drops a rewritten image.

After changing the data, call `oal.refresh()` to rebuild the screen.

### Icons

`button.icon "name"`, `fab.icon "name"` and `icon=name` use the vector icons from the stdlib `icons.ofs`: `back`, `forward`, `reload`, `home`, `plus`, `close`, `lock`, `info`, `star`, `menu` (three dots), `hamburger`, `search`, `globe`, `download`/`import`, `history`, `settings`/`config`, `profile`, `stop`, `file`, `bookmark`, `shield`, `plugin`/`plugins`, `save`, `folder`/`load`, `play`, `gamepad`.

### SVG icons and new attributes

See [Single-line field, dropdown and widths](#single-line-field-dropdown-and-widths): `icon="file.svg"`, `enabled=`, `hint=`.

## Actions (`->`)

| Action | Effect |
|---|---|
| `function` | calls `function()` from the `.ofs` |
| `function(args)` / `ns.function(item)` | calls with arguments (`item` = item index) |
| `@screen` | opens the screen (push) |
| `@back` | goes back one screen; on the first one, closes the app |
| `@quit` | closes the app |
| `@portrait` / `@landscape` / `@auto` | forces the orientation at runtime |

## Lifecycle (`on`)

`on start|back|pause|resume|rotate|low_memory|frame|key -> action`. `key` (key/button): the runtime only forwards control keys (D-pad, A/B/X/Y, START/SELECT, Enter, Space, Esc, M, H); the app reads `oal.key_code` (Android codes) and held-key repeats are filtered. The system handles the others (volume etc.). Keys from a **physical gamepad** (gamepad source) or its analog stick set `oal.pad_connected = true` (cleared on resume), to hide the virtual gamepad. `start` runs once, after the styles. `frame` runs every frame while `oal.set_animating(true)` (chunked work without freezing the screen, animations, player clock). Without `on back`, back pops the screen or closes the app. With `on back`, the app decides (call `oal.back()` or `oal.quit()`).

## Styles (`style`)

```oal
style button.primary       // class: used as button.primary / fab.primary / dpad.primary
  fill #8b6cff             // background
  ink #101020              // text and icon
  curve 24                 // radius in dp
  opacity 60               // 0-100
  pressed fill #5f45c8     // pressed state
  pressed ink #ffffff
```

Targets without a class change the type default: `style button`, `style card`, `style list`, `style bar` (bar color), `style screen` (`fill` = app background, `ink` = text). `style name` without a type creates the class `name`. Colors: `#rgb`, `#rrggbb` or decimal.

## Runtime API (for the `.ofs`)

| Call | Effect |
|---|---|
| `oal.refresh()` / `oal.redraw()` | rebuilds / redraws |
| `oal.go(n)`, `oal.back()`, `oal.quit()` | navigation (screen index in file order) |
| `oal.set_orientation(oal.ORIENT_PORTRAIT\|ORIENT_LANDSCAPE\|ORIENT_AUTO)` | forces the orientation (JNI `setRequestedOrientation`) |
| `oal.pad_label(style, slot)`, `oal.pad_shape(style, slot)` | text (A/B/Enter...) or icon (`icons.BTN_CROSS/CIRCLE/SQUARE/TRIANGLE`) of each `diamond` button |
| `oal.set_overlay_opacity(0..100)` | opacity of the floating layer (`fab`, `dpad`) |
| `oal.dpad_dir`, `oal.dpad_x`, `oal.dpad_y` | direction (`DIR_NONE/UP/RIGHT/DOWN/LEFT`) and vector (-100..100) of the D-pad |
| `oal.width`, `oal.height`, `oal.is_portrait()`, `oal.dp(v)` | size in px and dp → px conversion |
| `oal.log(text)` | logcat (tag `oal`) |
| `oal.open_url(url)` | opens the address in the browser (desktop, or a VIEW Intent on Android); `false` if it cannot |
| `oal.toast(text)` | short message on top of everything (disappears by itself) |
| `oal.set_animating(bool)`, `oal.now_ms` | continuous frames (`on frame`) and clock in ms |
| `oal.reset_to(n)`, `oal.replace(n)`, `oal.stack_depth()` | navigation without pushing / emptying the stack |
| `oal.set_text_scale(%)`, `oal.set_overlay_scale(%)` | text size; `fab`/`dpad` size |
| `oal.set_palette(bg, bar, surface, surface_hi, text, muted, accent, accent_text)` | whole theme at runtime |
| `oal.image_get(path)`, `oal.image_forget(path)` | decoded PNG cache |
| `oal.cv()`, `oal.font()`, `oal.font_bold()`, `oal._fs(dp)` | for drawing inside a `canvas` |
| `oal.kb_shift`, `oal.kb_layer` | on-screen keyboard state |

### `canvas`

```oal
screen player
  canvas full draw=player.paint touch=player.touch
  fab.icon "menu" corner=bottom_row -> open_menu
```

The `.ofs` defines `paint(x, y, w, h)` (draws into `oal.cv()` in the given area) and `touch(kind, finger, x, y)` (`kind` 0 down, 1 move, 2 up; coordinates relative to the canvas). `full` fills the whole area below the bar (does not scroll; `fab`/`dpad` stay on top). Call `oal.redraw()` when the drawing changes. oalc generates `oal_app_paint`/`oal_app_touch`.

The D-pad calls the action on every direction change, with `item` = direction, and with `DIR_NONE` on release.

## Multitouch

Each finger is tracked separately (`android.touch_id`): you can hold the D-pad and tap a `fab` at the same time. Only the first finger scrolls the content. Buttons fire on release; slider and D-pad follow the drag; the `canvas` receives every finger.

## Rendering

Everything is drawn in software into an RGBA buffer (`canvas` + `raster` + `ttf` + `icons`) and copied to the `ANativeWindow`. The font is the system Roboto. Layout uses the neutral OLL core (`oll.new_node`/`add_child`/`layout_node`); sizes are in dp (density read from `AConfiguration`). The system bar area (`onContentRectChanged`) is respected in portrait and landscape. Content scrolls by dragging.

## The interface inside the program (`attach {F:app.oal}`)

OAL is part of the language: an OFS program attaches its interface like any other file, and `ofscc` compiles the `.oal` along with it (the same compiler as the `oalc` CLI, in-process).

```ofs
// main.ofs
attach {F:app.oal}
```

`ofs run main.ofs` compiles and opens the window (the interpreter does not open windows, so `run` on a program with an interface is native, like `run` on a `.oal`); `ofs build main.ofs -o app` produces the executable, also with `--target windows`. The `main`:

| Program | What happens |
|---|---|
| no `core main` | `ofscc` creates a `main` that just opens the window |
| `core main()` | `main` runs and, at the end, the window opens unless it already did |
| `core main() -> stone` | same; a nonzero code exits without opening the window |

In code, `oal.abrir()` opens the window right away (once: a second call does nothing) and `oal.aberta()` tells whether it is already open. A program has a single `.oal` interface; attaching the same `.oal` again is ignored, and a second `.oal` is an error. `.oal` errors are shown as `app.oal:12: erro de OAL: ...`. The old forms still work: `ofs run app.oal`, `ofs build app.oal` and the `oalc` CLI. The Android target still goes through the `.oal` (`ofs build --target android app.oal`).

## Desktop

`ofs run app.oal` opens the app in a phone-sized window (`oal_x11.ofs`): on Wayland when `WAYLAND_DISPLAY` is set, otherwise on X11 (`OFS_WINDOW=wayland` or `x11` forces the choice). Without a `desktop` block the window is phone-sized; with the `desktop` block (section below) the app is a real desktop app (Linux X11/Wayland, Windows Win32, macOS). The same applies to a program with `attach {F:app.oal}` (section above).

## Animation

A declarative motion engine, valid on every system: drawing belongs to `oal_runtime` (canvas), and the backends only present the frame. Without any of these declarations the result is the same as before. The demo is `ofs/examples/oal/animacao.oal` (with `animacao.ofs`).

| Declaration | Where | Effect |
|---|---|---|
| `transition slide\|fade\|zoom 250ms [ease=x]` | top of file (app default) or `screen` (that screen only) | screen change (`@screen`, `go`, `reset_to`); the screen being entered sets the transition; `back` plays it in reverse. The old and new screens are composed into an off-screen frame. |
| `enter slide_up\|fade\|scale 300ms ease=out stagger=40ms` | `screen` | each first-level item (a widget of the screen, a grid card, a list item) enters with an increasing delay of `stagger` |
| `transition 180ms ease=spring` | `style` | background and text colors, and the scale per state, interpolate instead of switching at once |
| `pressed scale 96` | `style` | scale while pressed |
| `hover scale 103` / `hover glow #color` / `hover fill #color` | `style` | with the mouse over the widget (`glow` is a halo; `fill` changes the background). Mouse only: the desktop backend sends mouse movement; phones have no hover. |
| `ripple` | `style` | a wave that grows from the touched point (450 ms) |
| `shadow 8` | `style` | soft shadow under the widget (in dp) |
| `scroll inertia` | top or `screen` | scrolling continues after the finger is released and slows down; past the limit it springs back. Without the declaration, scrolling is the usual one. |
| `popup sheet ... blur` / `popup menu ... blur` | `popup` | blurs the background behind the popup (approximate and cheap, at 1/4 resolution) |

Easings: `ease=linear|in|out|in_out|spring|bounce` (default `out`). `spring` overshoots the target and settles; `bounce` bounces at the end.

```oal
transition fade 240ms ease=out
scroll inertia

screen showcase
  transition slide 280ms ease=out
  enter slide_up 300ms ease=out stagger=40ms
  grid items from data.items columns=2 landscape=3 height=110
    card title=item.name sub=item.sub -> demo.open(item)

style card
  transition 180ms ease=spring
  hover scale 103
  hover glow #8b6cff
  pressed scale 96
  shadow 8
  ripple
```

Runtime (for the `.ofs`, besides `oal.go`/`back`/`reset_to`): `oal.app_transition(kind, ms, ease)`, `oal.screen_transition(screen, kind, ms, ease)`, `oal.screen_enter(screen, kind, ms, ease, stagger)`, `oal.style_fx(style, press_scale, hover_scale, hover_glow, hover_fill, ms, ease, ripple, shadow)`, `oal.scroll_inertia(on)`, `oal.screen_inertia(screen, on)`, `oal.popup_blur(on)`. Scales in %, times in ms, colors `0xRRGGBB`; `-1` = not set.

Clock: the engine uses the system clock. `oal.anim_clock(ms)` fixes the instant (`-1` returns to the real clock); with it the same frame always comes out the same (useful for tests and for recording video frame by frame).

The engine requests frames only while an animation is running; afterwards the app goes idle again (battery saving).

## Desktop, theme and OLL pieces (AnyVisual)

OAL absorbs OLL (stage 3 of [plans/pendente/OAL_ANYVISUAL.md](../../plans/pendente/OAL_ANYVISUAL.md)). New declarations:

| Declaration | Effect |
|---|---|
| `desktop "Title"` + `size W H`, `min W H`, `fixed` or `resizable`, `icon "file.png"` | desktop window; ignored on Android |
| `theme NAME` | OLL theme: `dark_modern`, `gtk`, `windows`, `neon` (applies to the OLL block) |
| `window "Title"` | OLL dialect: `desktop` + the `principal` screen with the content |

OLL-block pieces: `column`, `stack`, `panel`, `badge "x"`, plus `row`, `text` (label), `title` (header), `button`, `field`, `tabs`/`tab` and `progress`.

Attributes (on any piece in the block): `width`, `height`, `padding`, `margin`, `gap`, `bg`/`fill`, `fg`/`ink`, `border`, `border_color`, `radius`/`curve`, `elevation`, `hover_bg`, `hover_fg`, `hover_border`, `variant`, `icon`, `id`, `bind`, `center`, `state`, `value` (progress) and `selected` (tab). Colors `#rrggbb`; sizes in pixels (on desktop 1 dp = 1 px).

- A screen with a new piece, an attribute above or inside a `desktop` becomes an **OLL block**: the whole screen is a layout of the `oll.ofs` core (the same drawing as `ofs ui`). Screens without these declarations do not change.
- Inside the block only OLL pieces are valid; `bar`, `list`, `grid`, `card`, `fab`, `dpad` and the other phone-OAL pieces are not in it yet.
- `on_click` fires on touch release; `field` fires its `-> action` on touch.
- The desktop window (`oal_desk_run`) opens at the right physical size: it applies the DPI (96 = 100%; `OFS_DPI` forces the value) and the Wayland scale (canvas and mouse), and reacts if the scale changes while the window is open.
- Font: `OAL_FONT` and `OAL_FONT_BOLD` (if the file exists); otherwise, on Linux, Inter, Noto Sans, DejaVu and Droid; on Windows, Segoe UI, Arial and Tahoma (under wine, wine's Tahoma); on macOS, Inter and Arial.
- `min` becomes the minimum window size and `icon` the window icon (see [Frameless window, app fonts and console](#frameless-window-app-fonts-and-console)). The runtime receives the title and size as `oal.desk_title`, `oal.desk_w`, `oal.desk_h`, `oal.desk_minw`, `oal.desk_minh` and `oal.desk_resizable` (dp; 0 = not set).

**Automatic `.oll` migration.** `ofs build` and `ofs run` take a `.oll`, convert it with `oll2oal`, and compare the tree of the generated `.oal` with the tree of the `.oll` (`OLL2OAL_DUMP` against `OALC_TREE`). If they match, the file is rewritten in OAL and **renamed** to `app.oal` (no `.oll` left beside it) and `app.oll convertido para app.oal (OLL -> OAL AnyVisual)` is printed. If they differ, the `.oll` stays as it is and the conversion is compiled in memory, with a warning. `OFS_MIGRAR=off` converts in memory only. If `app.oal` already exists and `app.oll` is requested, `app.oal` is used.

- The rename only happens when no `.ofs`, `.oal` or `.sh` file in the `.oll`'s folder or in its parent folder mentions the file name (e.g. the installers load the `.oll` with `oll.load`). If something mentions it, the `.oll` stays, the conversion is done in memory and `app.oll é usado por X; não renomeado` is printed.
- `ofs ui` never renames: it converts in memory only.

- OLL actions (`on_click: f`, `on_change: f`) become `-> f`. If `f` does not exist in the app's logic (`vein f(` or `vein ns.f(` in a file of `use`, `attach {F:...}` or a local `attach {module}` next to the `.oal`), the build does not break: oalc warns `ação f não definida (tela vinda da OLL); o botão não faz nada` and the button does nothing. Applies to `build`, `run` and `ui`.
- `ofs ui app.oal -o output.ppm` renders the desktop app through OAL (needs a window, X11 or Wayland). `ofs ui` on `.oll` stays on the OLL engine until the migration happens.

## Desktop mode: keys, menus, table, editor and layout

New declarations. On the desktop they work as described; on Android the menu bar becomes the ⋮ button in the bottom corner, which opens the same menu as a sheet, and shortcuts act as hardware keys.

| Declaration | Where | Effect |
|---|---|---|
| `key "Ctrl+S" -> action` | top level or `screen` | shortcut. Modifiers `Ctrl`, `Shift`, `Alt`, `Super`; keys: letter, digit, `F1`–`F12`, `Enter`, `Esc`, `Tab`, arrows, `Home`, `End`, `PageUp`, `PageDown`, `Delete`, `BackSpace`, `Space` |
| `menubar` / `menu "Title"` / `item "Label" key="Ctrl+O" -> action` / `separator` | `screen` | menu bar at the top. Mouse: click opens; F10 opens the first menu; Alt+letter opens the menu whose title starts with the letter; arrows, Enter and Esc on the keyboard |
| `table from source` + `col "Title" field=item.field width=200` | `screen` | table with a fixed header. Selection by click, Shift+click (range), Ctrl+click (toggle), arrows, PageUp/PageDown, Home/End, Ctrl+A and Ctrl+C (copies rows with Tab). Scrolling; only visible rows are read. Attributes: `height=` (dp, default 240), `width=` (dp; the last column stretches), `-> action(item)` (double click or Enter), `select=action(item)` (selection changed) |
| `editor value=expr -> action(item)` | `screen` | multi-line editor, drawn by the engine: caret, selection with mouse and Shift+arrows, Ctrl+A/C/X/V, Ctrl+Z (undo; consecutive typing is one step) and Ctrl+Y or Ctrl+Shift+Z (redo), Home/End, PageUp/PageDown, scrolling. Attributes: `height=` (dp, default 200), `width=`, `wrap`, `mono` (monospaced font). In the action, `item` becomes the new text (`oal.edit_value`). `value=` is applied only when it changes, so typed text is kept when the screen is rebuilt |
| `on drop -> action(item)` | top level | file dropped on the window; `item` is the path (`oal.drop_path`) |
| `compact` / `medium` / `expanded` | `screen` | width blocks: under 600 dp, 600 to 1024 dp and over 1024 dp. Re-evaluated on every window resize |

Screens with these pieces use the native OAL path even with a `desktop` block (the OLL block has no table or editor).

```oal
desktop "TBX Translator"
  size 1100 700

key "Ctrl+Q" -> @quit
on drop -> tbx.drop(item)

screen main
  menubar
    menu "File"
      item "Open..." key="Ctrl+O" -> tbx.open
      separator
      item "Save" key="Ctrl+S" -> tbx.save
  expanded
    row
      table from tbx.lines width=640 height=520 select=tbx.select(item) -> tbx.open_line(item)
        col "Original" field=item.original width=260
        col "Translation" field=item.translation width=260
      editor value=tbx.current_translation() height=520 wrap -> tbx.change(item)
  compact
    table from tbx.lines height=240 -> tbx.open_line(item)
      col "Original" field=item.original
```

Runtime functions (for the `.ofs` and for the backend):

| Call | Effect |
|---|---|
| `oal.key_event(keysym, mods, text) -> bool` | the desktop loop calls it for each key; returns `true` if the key was used. Unused Esc and BackSpace go back to the previous screen |
| `oal.set_mods(mods)` | mouse modifiers (Shift and Ctrl for table selection) |
| `oal.drop_file(path) -> bool` | file dropped on the window; runs the `on drop` |
| `oal.open_file(title, filter)`, `oal.save_file(title, name)`, `oal.pick_folder(title)` | system dialogs (`desktop` module); return the path, or `""` when cancelled. On Android they return `""` |
| `oal.clipboard_get()`, `oal.clipboard_set(text)` | clipboard |
| `oal.width_class()` | 0 compact, 1 medium, 2 expanded |
| `oal.set_font_mono(path)` | font for the `mono` option (default: `OAL_FONT_MONO` or DejaVu Sans Mono) |
| `oal.clip_sim_on`, `oal.clip_sim` | simulated clipboard (for tests) |

Modifiers: Shift 1, Ctrl 4, Alt 8, Super 64. Demo: `ofs/examples/oal/tbx_demo.oal`.

The editor wraps by word (a word longer than the line is broken by character); on Android the ⋮ menu shows separators and a line between one menu and the next.

## Single-line field, dropdown and widths

These widgets work on desktop. On Android the field opens the system keyboard and the list opens as a bottom sheet.

### `input` (single-line field)

```oal
input value=tbx.term() hint="Type the term" -> tbx.search(item)
input value=vault.password() hint="Password" password -> vault.save(item)
```

- Editing in place: a click places the cursor; dragging or Shift+arrows select; Ctrl+A selects all; Ctrl+C, Ctrl+X and Ctrl+V use the clipboard (pasting drops line breaks); Home and End; Ctrl+Z undoes and Ctrl+Y (or Ctrl+Shift+Z) redoes.
- The action does **not** run on each key: it runs on **Enter**, and `item` becomes the text (`oal.edit_value`). A `value=` that changes from outside updates the field without losing what was typed.
- `hint=` is the placeholder shown while the field is empty.
- `password` shows dots and does not copy or cut.
- Android: a tap opens the system keyboard (`oal.edit_open`); the action runs with the text when the dialog is confirmed.

### `select` (dropdown list)

```oal
select value=cfg.engine from cfg.engines -> cfg.change_engine(item)
```

- The options come from `cfg.engines_count()` and `cfg.engines_name(i)`, as in `table`.
- `value=` is the current index; `item` is the chosen index.
- Desktop: the box opens a popup right below it (above, if there is no room), with scrolling. Arrows move the highlight; PageUp, PageDown, Home and End too. A letter jumps to the next item that starts with it. Enter chooses; Esc, or a click outside, closes without choosing.
- Android: opens as a bottom sheet.

### Widths in `row` and `wrap`

Inside `row`, buttons and fields take their content width and do not stretch. `width=N` (dp) still applies. `row wrap` moves the widgets that do not fit to the next line. Outside `row`, nothing changes.

Natural widths apply to apps with a `desktop` block. In phone apps, `row` keeps sharing the width equally, so what already exists does not change.

### Common attributes

| Attribute | Where | Effect |
|---|---|---|
| `enabled=expr` | `button`, `field`, `input`, `select`, `toggle`, `item` | true: enabled; false: faded and unresponsive |
| `hint="text"` | `button`, `toggle`, `select`; `input` (placeholder) | desktop: a small tip with the text after ~600 ms with the mouse still over the widget; moving the mouse hides it |
| `icon="file.svg"` | `button`, `tab`, `item`, `card`, `bar logo=` and wherever `icon=` already works | SVG icon (path relative to the `.oal` or absolute) |

### SVG icons

A simple SVG icon (a single-colour drawing with `path`, `rect`, `circle`, `ellipse`, `line`, `polyline`, `polygon`, `g`, `transform` and `viewBox`, with `fill`, `stroke`, `stroke-width` and opacity) is read at compile time and embedded in the app. This works on desktop and Android without a runtime path. Like the `icons.ofs` icons, it is drawn in the theme colour: the SVG only sets the shape and the opacity. Gradients, masks, clipping, text and images inside the SVG are not supported, and stroke ends and joins are always rounded.

### Opening links

`oal.open_url(url) -> bool` opens the address in the browser: on desktop through `desktop.open_url`; on Android through a VIEW Intent. It returns `false` if it cannot.

### Frameless window, app fonts and console

- `desktop` accepts `font "file.ttf"`, `font_bold "file.ttf"` and `font_mono "file.ttf"` (path relative to the `.oal`, to the current directory or to the executable's directory). Without `font_bold`, bold text uses the `font` file. `OAL_FONT`, `OAL_FONT_BOLD` and `OAL_FONT_MONO` still override them.
- `table from source console [size=N] [ink=item.field]`: a table without header or row lines, in the mono font (`size` in dp, default 12). Each line's color comes from `source_field(i)` (`0xRRGGBB`); without `ink`, it is the theme text color. Scrolling follows the end while the user is at the end. Only the first `col` is used.
- `row gap=N` accepts a negative number: children overlap (tabs with `border 1` and `gap=-1` share one border line).
- A `row` inside a `row` takes its content width (it used to take a share of the leftover space, like a `spacer`).
- `screen name modal height=N`: maximum height of the modal content, in dp; anything taller scrolls.
- `oal.window_transparent(true)` makes the background outside the widgets transparent (rounded corners and the frame `shadow`). It works where the window shows alpha (Wayland for now). On X11, Windows and macOS, and when the window is maximized, the window frame (the `frame` with `shadow` directly on the screen) is drawn flat: no screen margin, corners, border or shadow.
- `shadow N` on a `frame` draws a soft shadow (N dp blur, offset 4 dp down).
- `OAL_PERF=1` logs frames that take longer than 8 ms.
- `desktop` + `icon "file.png"`: window icon (taskbar, Alt+Tab), scaled down to 128×128. Works on X11 (`_NET_WM_ICON`), on Wayland (the `xdg-toplevel-icon-v1` protocol: KWin 6.1+, wlroots) and on Windows. PNG only. In `ofs`: `ofswin.set_icon(oal.icon_canvas(path, 128))`.
- Packaged app: the `desktop` icon and fonts are also looked up next to the executable, with leading `../` and `./` removed (`icon "../assets/x.png"` finds `<exe dir>/assets/x.png`). An installed app (`/opt/app`, AppImage, a Windows folder) finds its files from any current directory, without a launcher script. Order: absolute path at build time, relative to the current directory, next to the executable.
- `desktop` + `app_id "com.example.app"`: the window's Wayland app_id (default `ofs`). The compositor finds the `.desktop` file with that name and groups the window with it in the taskbar. In `ofs`: `ofswin.set_app_id(id)` before `ofswin.open`.
- `frame.x scroll`: area with its own scrolling (like egui's `ScrollArea`). The frame stretches to the end of the visible area and content beyond that scrolls inside it: mouse wheel, drag and a thin bar on the right edge. To the frames around it, it counts as only 40 dp, so a long list does not make the whole screen scroll.
- `editor.class`: the editor takes a style (`fill`, `border`, `curve`, `ink`, `size`, `pad`); with focus, the border turns the accent color.
- `editor` inside `each`: one editor per row, each with its own text, cursor and scroll. The action gets the new text in `item` and the row in `oal.edit_row` (e.g. `-> data.change(oal.edit_row, item)`). The wheel over an editor with nothing to scroll scrolls the enclosing `scroll` frame.
- `oal.focus_next_editor()`: the next `editor` built gets the focus, with the cursor at the end.
- `progress bar [permil=expr | value=expr] [text=expr]`: animated progress bar (24 dp). `permil` goes from 0 to 1000 (`value`, from 0 to 100). The fill pulses in the accent color; at 0 the whole bar pulses slowly (waiting). The `text` (e.g. `"12.3%"`) sits at the tip of the fill, in white, or outside it while the fill is still narrow.

## Limits

- Text: system text field via `oal.edit_open` (`keyboard` + `field` as an alternative); no CJK fonts (the system Roboto has no Japanese).
- Gestures: only tap, drag (scroll) and long press (`long=`); no `swipe`/`pinch`. No declarative `intent` and `storage` (use `android.start_intent` and the `android.ofs` paths).
- Layers: content (scrolls), bar, floating and `canvas full`; one `canvas full` per screen.
- Software rendering: screens with many large images are slower the first time (PNG decoding in OFS).
