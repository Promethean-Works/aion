# Game metadata and artwork

Status: Approved (2026-11-30, all open questions accepted)

## Goal

Show covers, screenshots, descriptions, release dates, genres, developers, publishers and ratings for scanned games, from interchangeable providers, with attribution and offline browsing. Follows `emulator-frontend.md` part 4 (library scan).

## Non-goals

- Bundling or redistributing third-party artwork with the app.
- Building our own metadata database or a public mirror.
- Video playback in v1.
- A backend in v1 (see Design, Credentials).

## Platforms

Android only.

## Design

Pipeline: **scanner** (filename, system, file hash, region) -> **resolver** -> **providers** -> **artwork manager** -> **local cache** (drift).

- **Resolver order:** stored provider ID -> hash match -> normalised title + system match -> manual selection by the user. Low-confidence matches are never applied silently.
- **Provider interface** (`lib/features/metadata/domain/`): `search(title, system)`, `lookupByHash(hash, system)`, `fetch(id)`, plus `capabilities` (hash lookup, artwork kinds) and `attribution`. Each provider lives in `data/`, is behind the interface, and is swappable without UI changes.
- **Storage:** per game, provider IDs kept independently; every field and every artwork file records its source and fetch date; configurable per-field provider priority when sources disagree; local artwork overrides everything.
- **Artwork:** kinds = cover, logo, screenshot, fan art. Downloaded to the app cache on demand, never committed, refreshable, deletable. Attribution visible wherever a source requires it.
- **Providers (candidates, all unverified):**
  - IGDB: broad, free via Twitch credentials; commercial use has partner terms.
  - ScreenScraper: retro/arcade and ROM hashing; account, quota and redistribution terms to check.
  - TheGamesDB: lookup by name, platform, ID, hash.
  - LaunchBox GamesDB, MobyGames: only if API access and licence are confirmed.
  - Wikidata: open facts and identifiers; artwork coverage poor.
  - RAWG, Steam: PC/modern only, low priority.
  - Local user-supplied artwork: always supported as the fallback.
- **Credentials:** no private secret ships in the APK. v1: each user enters their own provider credentials in settings (stored in secure storage), or the provider needs none. Store distribution would need a small proxy backend; that is a separate decision and spec.
- **Licensing rule:** API access is not an image licence. Each provider's terms (caching, redistribution, commercial use, attribution) are recorded in `docs/design/licenses.md` before its code merges.

## Parts (one PR each)

1. Models, provider interface, resolver (with fakes), drift tables, unit tests.
2. Local artwork provider and artwork manager/cache; UI shows covers.
3. First network provider (recommend TheGamesDB or IGDB, after the licence check) with user-supplied credentials.
4. Hash matching in scanner (needs streaming hash of large files off the UI isolate).
5. ScreenScraper provider for retro/arcade.
6. Manual match UI and attribution screen.

## Acceptance checks

- Resolver tests cover each match step and the low-confidence path.
- Swapping or removing a provider needs no UI change (test with fakes).
- Each stored field and artwork file carries its source.
- Works offline once cached; no network call on the UI isolate.
- No credentials in the repo or APK; `docs/design/licenses.md` has a row per provider.

## Decisions (2026-11-30)

- The app is free and open source under Apache-2.0. Commercial-only terms (IGDB partnership, RAWG commercial tier) do not apply, but dependencies and provider terms must stay compatible with Apache-2.0 redistribution of the code.
- First network provider: TheGamesDB if its terms allow free use, otherwise IGDB; decided after the licence check in part 3.
- User-supplied credentials in v1; a proxy backend only if the app goes on a store.
- Hash matching after title matching (part 4).
- Videos out of v1.
