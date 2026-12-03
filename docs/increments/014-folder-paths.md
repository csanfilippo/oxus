# Increment 14 — Folder paths

**Status:** Done (2026-12-03), not yet released

## Goal

Move the path arithmetic that callers do on `Folder.path` onto `Folder`. This is a refactoring: no tool's observable behaviour changes.

## Contract

- `search` and `spotlight_query` return the same results, errors and `unreadableFolders` as before, and probe the same folders in the same order.
- `Folder` answers three questions it leaves to its callers today:
  - whether two folders are the same folder;
  - whether a folder is strictly inside another;
  - which folder lies below it at a relative path.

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

None.

## Decisions

- **One containment question, strict** (2026-12-03): `Folder` answers whether two folders are the same and whether one is strictly inside the other. Increment 7's inclusive check is composed from the two at its only call site, in `ProtectedFolder`. Once `Folder` knows sameness, an inclusive question adds no knowledge, and composing it at the call site keeps visible the one case, equality, where increments 7 and 8 deliberately differ. Two methods on `Folder` would put that difference only in their names. Sameness ignores a trailing slash: today's prefix check gives a scope of `~/Downloads/` the Downloads denial, and a raw string comparison would drop it. Revisit if a second caller needs the inclusive check.
- **One operation, appending a relative path** (2026-12-03): appending `Downloads` to home and resolving `~/<rest>` are the same question: the folder at a relative path below another. The two call sites differ only in who supplies the separator, an artefact of `~` syntax, and in whether the path has one component, which no caller needs enforced. A separate join would take the remainder after dropping `~`, a string defined by `FolderArgument`'s syntax, and so carry that syntax into `Folder`. `FolderArgument` resolves `~` to home itself and `~/<rest>` to `<rest>` appended to home. The cost is `~/`: appending an empty path must give the home path with a trailing slash, to keep today's scope `/Users/test/`. Joining the remainder `/` would have given it with no special case.

## Risks

- **A behaviour change the suite cannot see.** If the strict check becomes inclusive, a search scoped to a readable `~/Downloads` checks `~/Downloads` twice, and no test asserts the checked paths for that scope. The same applies to `/` as a scope, whose trailing-slash handling no test covers. The first tests in the list pin both down before the refactoring starts. They pass on arrival: they are characterisation tests, not red tests.

## Test list

See `014-folder-paths.test-list.txt`.
