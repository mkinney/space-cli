# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

CLI tool for querying and writing Space flashcard data directly from/to the local PowerSync SQLite database. No network calls — operates on the synced local DB file. Supports both read (list, search, export, stats) and write (add decks/cards/groups, edit cards, reorder) operations.

Part of the Space monorepo (`../`). The Flutter frontend (`../space-frontend/`) owns the database; this CLI accesses it concurrently via WAL mode.

## Commands

```bash
dart pub get                                          # Install dependencies
dart analyze                                          # Static analysis
dart test                                             # Run all tests
dart run bin/space.dart <command>                      # Run directly
dart compile exe bin/space.dart -o bin/space           # Compile native binary
```

After compiling, `bin/space` is on PATH (configured in `~/.zshrc`).

## Architecture

**Entry point** (`bin/space.dart`): Parses global options (`--db-path`, `--no-color`, `--version`), creates two lazy database wrappers — `readDb` (read-only) and `writeDb` (read-write) — so `--help` works without a DB. Registers commands with `CommandRunner` from the `args` package.

**Database layer** (`lib/src/db/`):
- `database.dart` — Abstract `SpaceDatabase` interface with `open()` factory. Accepts `readOnly` parameter (default `true`). Provides `query()`, `queryOne()`, `execute()`, and `transaction()` methods. Validates `ps_data__Deck` table exists.
- `queries.dart` — All SQL as string constants. Read queries use PowerSync views (`"Deck"`, `"Card"`, `"LearningState"`, `"DeckMember"`, `"Repetition"`, `"CardGroup"`) which auto-extract JSON fields from `ps_data__*` tables. Write queries use `INSERT OR REPLACE` directly on `ps_data__*` tables (bypassing views).

**Commands** (`lib/src/commands/`): Each command extends `Command<void>`, receives `SpaceDatabase` via constructor. All support prefix-matching on IDs (e.g. `space cards ck3u` resolves to the full UUID).
- Read commands: `decks`, `cards`, `card`, `search`, `stats`, `export`
- Write commands: `add` (umbrella for `deck`, `card`, `group`), `edit` (umbrella for `card`), `reorder`

**Models** (`lib/src/models/`): Plain Dart classes with `fromRow(Map<String, dynamic>)` factories. No codegen. Models: `deck`, `card`, `learning_state`, `card_group`.

**Utils** (`lib/src/utils/`): Ported from `space-frontend` since Flutter projects can't be used as Dart dependencies:
- `fsrs.dart` — FSRS retrievability (`R = (1 + F*t/S)^D`) and strength (`S/(S+20)*R`) formulas
- `card_maturity.dart` — Maturity classification from FSRS state (New/Learning/Young/Mature)
- `utc_datetime.dart` — `parseUtcDateTime()` to handle PostgreSQL stripping the Z suffix
- `platform_paths.dart` — Resolves DB path per platform (macOS sandboxed + non-sandboxed, Linux, Windows)

**Formatting** (`lib/src/formatting/`): ANSI colors (with `--no-color` support), aligned table printer, HTML tag stripper for terminal display.

## Database Details

- **macOS (App Store):** `~/Library/Containers/app.getspace.space/Data/Library/Application Support/app.getspace.space/space.db`
- **macOS (dev):** `~/Library/Application Support/app.getspace.space/space.db`
- Platform path auto-detection tries sandboxed path first, falls back to non-sandboxed.
- PowerSync views filter `deletedAt IS NULL` for soft deletes.
- LearningState joins use `MAX(createdAt)` subquery to get the latest state per card.

## Keeping Utils in Sync

`fsrs.dart`, `card_maturity.dart`, and `utc_datetime.dart` are manual copies from `space-frontend`. Source of truth:
- `../space-frontend/lib/services/fsrs/fsrs_service.dart` (FSRS constants + formulas)
- `../space-frontend/lib/services/fsrs/card_maturity_service.dart` (maturity logic)
- `../space-frontend/lib/data/local/utc_date_time.dart` (UTC parsing)

If the frontend changes these, update the CLI copies accordingly.
