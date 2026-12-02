# Controls

Aion is designed for a gamepad. Every screen shows its button hints along the bottom, and those hints are the authority if this page ever lags behind.

## Button map

Aion uses Android's standard gamepad key codes: A, B, X, Y, L1, R1, SELECT and START. Left stick moves focus, with a configurable deadzone.

### Library

| Button | Action |
|---|---|
| L1 / R1 | Previous / next system tab |
| D-pad, left stick | Move focus |
| A | Open game details (or launch an app on the Android Apps tab) |
| Y | Quick option for the focused game: toggle favorite (or App Info for an app) |
| X | Search |
| SELECT | Open the system menu |
| START | Open Settings |

### Everywhere else

| Button | Action |
|---|---|
| A | Activate the focused item |
| B | Go back |
| Y / X | Screen-specific; see the hints at the bottom |

Some screens add their own actions, for example **A Verify MD5** and **X Scan BIOS Folder** in the Core & BIOS Manager, or **Y Sync Profile** in Achievements.

## Face button layout

By default **A** confirms and **B** goes back (Xbox style). If your controller uses the Nintendo layout, enable the swap in the **Controller & Hotkey Mapper**; the on-screen hints follow.

## Analog stick deadzone

The default deadzone is 55%. In the Controller & Hotkey Mapper, press **A** on *Analog Deadzone* to cycle it between 35% and 75%. Lower values react to smaller movements; raise it if your stick drifts.

## Input tester

The Controller & Hotkey Mapper shows the last button pressed, which helps when a pad reports unexpected codes.

## Touch and keyboard

Touch works everywhere. Enter and Select also activate the focused item, so a keyboard works for testing.
