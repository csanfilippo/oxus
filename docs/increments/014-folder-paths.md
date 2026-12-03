# Increment 14 — Folder paths

**Status:** Planned

## Goal

Move the path arithmetic that callers do on `Folder.path` onto `Folder`. This is a refactoring: no tool's observable behaviour changes.

## Contract

- `search` and `spotlight_query` return the same results, errors and `unreadableFolders` as before, and probe the same folders in the same order.
- `Folder` answers three questions it leaves to its callers today:
  - whether a folder is inside another;
  - which folder lies below it under a given name;
  - where a path relative to home lies.

## Out of scope

- `SearchTool`'s own translation of a privacy-protection denial (refactoring #1) and the argument names in `SearchCriteria.Error` (refactoring #2).
- Recognising `~` and `~/`: these are argument syntax and stay in `FolderArgument`.
- `/` as the home folder, and a home folder with a trailing slash: `NSHomeDirectory()` returns neither.

## Design

Today's call sites:

| Behaviour | Where |
|---|---|
| Inside, strict: a protected folder strictly inside the scope (increment 8) | `ProtectedFolder.swift:38-41` |
| Inside, inclusive: the scope is a protected folder or inside one (increment 7) | `ProtectedFolder.swift:56-59` |
| Name appended to a folder | `ProtectedFolder.swift:47-54`, with a `try!` |
| Path joined to home | `Folder.swift:71` |

These two containment checks are different on purpose:
- Increment 7 gives a scope equal to a protected folder the folder's own error.
- Increment 8 probes only the protected folders strictly inside a scope.

## Open decisions

- Whether `Folder` offers one containment question or two, strict and inclusive.
- Whether appending a name and joining a path to home are one operation. After `dropFirst()`, the remainder of a `~` path is either empty or starts with `/`. Appending a name adds the separator itself.

## Risks

- **A behaviour change the suite cannot see.** If the strict check becomes inclusive, a search scoped to a readable `~/Downloads` checks `~/Downloads` twice, and no test asserts the checked paths for that scope. The same applies to `/` as a scope, whose trailing-slash handling no test covers. The first tests in the list pin both down before the refactoring starts. They pass on arrival: they are characterisation tests, not red tests.

## Test list

See `014-folder-paths.test-list.txt`.
