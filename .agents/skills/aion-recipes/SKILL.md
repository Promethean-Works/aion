---
name: aion-recipes
description: Step-by-step recipes with exact files and commands for the most common Aion changes - a new feature module, screen and route, model with codegen, API call, state, localized string, platform integration, and tests. Use whenever you're about to make one of these changes and aren't sure of the project's exact conventions, before guessing.
---

# Aion recipes

Copy the closest existing example instead of inventing a new shape. Unsure about a package's API? Look it up (Context7 MCP, Dart MCP `pub_dev_search`, or the package source in the pub cache). Don't guess.

> This file starts generic. When the architecture is decided (state management, routing, networking, codegen), replace the placeholders below with the real files and an existing example per recipe, and record the decision in `docs/design/decisions.md`.

Paths are relative to `lib/` unless they start with the repo root.

## A. New feature module

`features/<name>/{data,domain,presentation}`: `data/` repositories + DTOs, `domain/` entities and use cases (pure Dart, no Flutter imports), `presentation/` screens, widgets, state. Add a test file per layer under `test/features/<name>/`.

## B. New screen and route

1. Screen widget in `features/<name>/presentation/<name>_screen.dart`, small `build()`, extracted widgets, `const` where possible.
2. Register the route in `core/router/` (<!-- TODO: router package -->); no hard-coded path strings outside the route table.
3. Widget test: pump the screen with fakes, assert loading / data / error states.
4. Verify with `aion-ui-verify`.

## C. Model with codegen

1. Define it in `domain/` (<!-- TODO: freezed / json_serializable / dart_mappable -->).
2. `dart run build_runner build --delete-conflicting-outputs`; commit generated files if the repo commits them (see `.gitignore`).
3. Round-trip test (JSON → model → JSON).

## D. API / data call

1. Repository interface in `domain/`, implementation in `data/`; the UI depends on the interface.
2. Map transport errors to a small domain error type; never leak raw exceptions to widgets.
3. Test the repository with a fake HTTP client; test the screen with a fake repository.
4. Base URL and keys come from `--dart-define`, never constants in code.

## E. State

Follow the project's chosen approach (<!-- TODO: riverpod / bloc / provider -->). One state holder per screen; expose immutable state; handle loading, data, empty, error. Dispose everything you create. Test state transitions without widgets.

## F. Localized string

Add the key to `lib/l10n/app_en.arb` (with `@key` description) and every other `app_*.arb`, run `flutter gen-l10n`, use `AppLocalizations.of(context)`. No literal user-facing strings in widgets.

## G. Platform integration (permission, plugin, channel)

1. Define an interface in `core/platform/`; implementations per platform; a fake for tests.
2. Update `ios/Runner/Info.plist` usage descriptions and `android/app/src/main/AndroidManifest.xml` in the same PR, with the reason in the PR body.
3. Guard web with conditional imports; never import `dart:io` in shared code if web is a target.
4. Verify on each supported platform (`aion-ui-verify`); list the ones you ran.

## H. A big feature (spec first)

Copy `docs/specs/_template.md` to `docs/specs/<feature>.md`; fill in goal, non-goals, platforms, design, parts, acceptance checks and open questions (each with a recommendation). Get a yes before code. One PR per part; each PR body names the spec part.

## I. Before you say "done"

- [ ] `scripts/check.sh` passes (generated code committed if the repo tracks it).
- [ ] New code has tests, including a failure case.
- [ ] UI changes verified running (`aion-ui-verify`), platforms listed.
- [ ] New dependency → license row in `docs/design/licenses.md`. Design change → `docs/design/` + `decisions.md`.
- [ ] PR opened with auto-merge (`aion-ship`).
- [ ] `docs/STATUS.md` updated; new lessons in `docs/agents/gotchas/`.
