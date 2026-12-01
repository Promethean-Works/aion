# 04 — Input, Widgets, Theme

## Theme
Dark Material 3. Background `#0B0F19` (OLED mode: pure black), card `#151C2C`, dialog `#111827`,
default accent `#38BDF8` (cyan). Palettes: Midnight Cyan `#38BDF8`, Neon Violet `#A855F7`, Emerald `#10B981`, Crimson `#F43F5E`.
Focused element = accent border + soft glow (BoxShadow accent @ ~0.45 opacity, blur 10–20), slight scale.
Rounded corners 12–18. Screens use header (AION wordmark + title, right: wifi/battery/clock), body, bottom legend bar.
Clock / battery / wifi in headers are decorative in the mockups (optional live data).

## GamepadFocusCard
Props: `child`, `onActivate`, `autofocus`, `accentColor`, `borderRadius`. Wraps `Focus` + `Shortcuts/Actions`:
Enter / Select / `gameButtonA` activate. Animated border/glow when focused. `onActivate == null` → disabled.

## AnalogStickNavigator
Wraps child, listens to the gamepad axes (via `gamepads` package or key events), converts left stick beyond
`ControllerConfig.analogDeadzone` into directional focus traversal (`FocusScope.of(ctx).focusInDirection`), with repeat delay.

## ControllerLegendBar
Bottom bar: `prompts: List<LegendPrompt{buttonLabel, actionLabel, badgeColor?}>`. Badge is a circle (A green, B red, X blue, Y yellow)
or pill for L1/R1/START. Text e.g. "A Confirm", "B Back".
If `swapAcceptBack` is on, labels A/B swap.

## Key mapping
Android gamepad → Flutter `LogicalKeyboardKey`: A=`gameButtonA`, B=`gameButtonB`, X=`gameButtonX`, Y=`gameButtonY`,
L1=`gameButtonLeft1`, R1=`gameButtonRight1`, START=`gameButtonStart`, SELECT=`gameButtonSelect`.
Per screen B = pop, plus the screen-specific X/Y bindings in 05-screens.

## System menu overlay (`showAionSystemMenuOverlay(context, ref)`)
Dialog "AION System Menu" with focus-card rows (see [system-menu](images/system-menu.jpg)):
Favorites & Collections (sets `__favorites__` filter / opens Collections) · Artwork & Metadata Scraper · Controller & Hotkey Mapper ·
Android Wi-Fi Settings (`android.settings.WIFI_SETTINGS`) · Bluetooth Controllers (`android.settings.BLUETOOTH_SETTINGS`) ·
Reboot Device · Sleep Handheld (mockup only; need device-admin/root so likely stubbed or `ACTION_POWER` intents).
Also should link the other screens (Core/BIOS, Achievements, Appearance, Cloud Sync, SAF).
