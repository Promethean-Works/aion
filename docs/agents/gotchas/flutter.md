# Flutter gotchas

One bullet per fact, with the why. Add as you learn them.

- Using `BuildContext` after an `await` crashes or targets a dead widget: check `if (!context.mounted) return;` first.
- `dart:io` imports break the web build: use conditional imports behind an interface in `lib/core/platform/`.
- `RenderFlex overflowed` only shows at small widths or large text scale: always check text scale 2.0 and a small phone.
- Generated files (`*.g.dart`, `*.freezed.dart`) are never hand-edited; a stale one shows up as CI "codegen drift".
