# Agent Instructions

A Quickshell menu and its home-manager module; what it does is in [README.md](./README.md) and the docs.

The design language is [DESIGN.md](DESIGN.md); the code map and the rules the code follows [ARCHITECTURE.md](ARCHITECTURE.md); settled decisions [.agents/decisions.md](.agents/decisions.md); how to test [DEVELOPMENT.md](DEVELOPMENT.md). A change that conflicts with a design principle is raised with the owner, not worked around. Anything visible is checked in the preview (the `preview-check` skill), never on the live shell; delegated work follows the `agent-round` skill; a release needs the owner's approval.

## Code style

- Idiomatic Nix and QML. YAGNI. Read neighbouring files and match their patterns.
- A Repeater over a list that changes never takes the array itself, which recreates every delegate on each change, dropping hover and wheel state. Items with an identity (a bar's items, tray icons) take a `ScriptModel` keyed by it (`objectProp`), so each delegate follows its item. Slots by position (a level's numbered rows) take the length, each delegate reading its item by `index`, `?? ({})` since rows past a shrunk list's end read it before they go. A list that changes many times a second, each item costly to draw, keeps a `ListModel` in step instead, so only the item that changed is told.
- A decision worth a unit case goes in a `.js` library beside its QML file, given what it reads, `now` included; the QML keeps thin wrappers. Library names are unique across the shell, as the unit check copies them into one folder.
- Nushell logic in a `script.nu`, wrapped by `pkgs.writers.writeNuBin`.
- One-line `description` on every option, `defaultText` whenever a `default` references other config. Detail goes in a docs chapter.

## Comments

- Default to none. Comment only what the code can't say: the why, a non-obvious constraint, a cross-file pointer.
- One short line by default, at most 160 characters. A contract the code cannot show (a table's fields, a protocol's steps) may take a short block of up to four lines; `tests/comments.nix` fails a longer block or a longer line. A comment the docs reference reads stays one line. Never restate code or repeat what the docs say.

## Commits

- One purpose per commit. The subject says what changed in under 72 characters; the body says why.
- Only the owner edits this file and DESIGN.md.

## Writing style (docs, README)

- Plain declaratives, point first. No windup.
- No em-dashes.
- No LLM cadence: no "not just X but Y", no padded threes, no restating a point.
- Say it once. Cut every word the sentence survives without.

## Docs

- `nix build .#docs` builds the mdBook in `docs/`. Chapters in `docs/src/`, ordered by `SUMMARY.md`. `docs.nix` generates the reference by running `docs/reference.qml` in the shell, headless: the settings, an entry's fields and the built-in names as the shell declares them, each described by the comment above it, then the module's options. A setting or field without a comment shows none there. Preview with `mdbook serve docs`.
- Chapters explain the model, never the options.
- A behaviour change updates its chapter in the same change: the guide only when it changes what a user does; an edge rule goes to Menu in detail as one line; behaviour a test owns and no user needs goes in no chapter.
- Guide chapters keep their word budgets (`tests/docs.nix`); to add, cut or move first.
