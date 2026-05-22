# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Critical Constraints

- **Flutter 3.35.7 only** — Flutter 3.38+ causes SIGABRT crash on hot restart due to media-kit NativeCallable incompatibility.
- **iOS and macOS only** — Android/Windows/Linux are not actively maintained and likely broken.
- Sdk constraint: `^3.9.2`

## Build / Dev Commands

```bash
flutter pub get                                    # Install dependencies
flutter run -d macos                                # Run macOS
flutter run -d ios                                  # Run iOS
flutter build macos --release                       # Build macOS release
flutter build ios --release --no-codesign           # Build iOS (no codesign)
./build_ipa.sh [name]                               # Package iOS IPA from build output

# Code generation (run after model/provider/database changes)
dart run build_runner build --delete-conflicting-outputs

# Lint
flutter analyze
```

## Architecture Overview

**State management**: Riverpod 3 with `@riverpod` code generation (`hooks_riverpod`). Providers live in `lib/providers/` and are re-exported through `lib/providers/providers.dart`. Use `hooks_riverpod` (`HookConsumerWidget`) — combine Riverpod with `flutter_hooks`.

**Routing**: GoRouter in `lib/main.dart` (the single `MyApp` widget). Two parallel route trees share the same pages:
- Desktop: `ShellRoute` → `HomeLayout` (sidebar nav) for `size.lgAndUp`, else `MobileHomeLayout` (bottom tabs)
- Mobile: `/mobile/*` routes wrap pages in `MobileFullLayout` via `rootNavigatorKey`
- Public routes (`/login`, `/playing_detail`, etc.) use `rootNavigatorKey`, outside the shell
- Route guard redirects to `/login` if Audio Station cookies are invalid

**Audio playback**: `media_kit` (mpv-based) via `CustomPlayer` in `lib/services/audio_player/`. The global `audioPlayer` singleton (`AudioPlayerInterface`) provides play/pause/seek/queue. A local HTTP server (shelf + shelf_router) proxies NAS audio streams — `ToneHarborMedia` builds stream URLs like `http://localhost:<port>/stream/<songId>`. Cover art is also served through this proxy.

**Database**: Drift (SQLite) — schema in `lib/models/database/database.dart` (5 tables: audio player state, favorite playlists, download tasks, local music, most played). `schemaVersion: 8`.

**Models**: Freezed sealed classes with JSON serialization. All `.freezed.dart` and `.g.dart` files are generated — never edit them directly.

## Key Types

- `ToneHarborTrackObject` (freezed sealed class) — the unified track abstraction. Variants: `full` (NAS track), `multLocal` (downloaded/local with multiple quality levels), `cloudMusic` (cloud API track), `folder`. All code passes this type around; it serializes into `Media.extras` for media_kit.
- `AudioQuality` — enum: `low`, `medium`, `high`, `original`
- `ToneHarborTrackObjectList` — paginated list wrapper (freezed sealed: `empty` or `data`)

## Directory Map

| Directory | Purpose |
|---|---|
| `lib/init/` | App bootstrap: `initialized.dart` (MediaKit, Rhttp, DB, caches), `app_dependencies.dart` (singleton HTTP clients, caches) |
| `lib/providers/` | All Riverpod providers, organized by domain (`audio_player/`, `audio_station/`, `cloud_music/`, `common/`, `server/`, `translate/`) |
| `lib/services/` | Pure Dart services (no Flutter): HTTP API clients, audio player implementation, translation service |
| `lib/models/` | Data models (freezed) and database schema, mirrored to provider/service domains |
| `lib/widgets/` | UI: `pages/` (full screens), `components/` (reusable widgets), `layouts/` (page shells), `mobile/` (mobile-specific layouts) |
| `lib/utils/` | Utilities: breakpoints/responsive, constants, cache manager, logger, metadata |
| `lib/l10n/` | ARB-based localization (en/zh) |

## Provider Patterns

- `@keepAlive` annotation (from `initialized.dart`) — keeps providers alive, used for auth, settings, server URL
- `.dependence.dart` files — extracted Riverpod dependencies to avoid circular imports between providers
- `ExtraProvider<T>` mixin — adds pagination (`loadMore`), sort, and cache invalidation to any `$AsyncNotifier`
- Server providers use `shelf` `Router` + `Pipeline` pattern, composed via Riverpod

## Responsive Breakpoints

Defined in `lib/utils/responsive.dart` as extensions on `BoxConstraints`, `MediaQueryData`, and `Size`:
xs (≤480) → sm (≤640) → md (≤820) → lg (≤1024) → xl (≤1280) → xxl (>1280)

Use `size.lgAndUp` for desktop sidebar layout, `size.mdAndDown` for mobile gestures.

## Custom Forks

The project uses custom git forks of several packages (all under `github.com/LyricTracers/*`):
- `media_kit` — bug fixes
- `tray_manager`, `window_manager` — macOS optimizations
- `flutter_lyric`, `lyricskit` — local path dependencies (`../flutter_lyric`, `../lyricskit`)
- `flutter_context_menu`, `audio_service`, `metadata_god`, `flutter_broadcasts`, `archive_gbk`, `flutter_native_splash`, `flutter_to_airplay`

Test before updating any of these or their transitive dependencies (especially `flutter_rust_bridge` and `rhttp` which are in `dependency_overrides`).
