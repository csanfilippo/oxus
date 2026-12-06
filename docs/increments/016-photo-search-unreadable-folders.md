# Increment 16 — Unreadable protected folders in photo search

**Status:** Planned (2026-12-06). Inserted before capture date, which moved to increment 17, because the gap it closes was found in released 0.5.0.

## Goal

`search_photos` tells which protected folders macOS privacy protection denies to oxus, as `spotlight_query` and `search` do with `unreadableFolders`, so a result missing their photos is never silent. In a client where macOS judges oxus itself, such as Claude Desktop, a user who only searches photos also gets the access prompt, and with it a way to grant access.

Found on 2026-12-06 with 0.5.0. `camera: "fujifilm x-t4"` returned 100 photos with `truncated: true` in Claude Code under iTerm, all under `~/Desktop` or `~/Downloads`, and `mdfind -count` finds 1,098 matches with the same query. The same call returned no photos in Claude Desktop. Claude Desktop launches oxus through its `disclaimer` helper, so macOS judges oxus itself rather than Claude. `search_photos` only queries Spotlight and never opens a protected folder, so macOS never asked for access, and Spotlight left out every photo in those folders.

## Contract

To be settled in its interview.

## Out of scope

`folder` and `name_contains` for `search_photos`: a later increment. Capture date (increment 17), exposure settings (increment 18), focal length (increment 19), numeric ranges (increment 20).

## Open decisions

- How the release describes the change: a fix of the silent result, a new result field, or both. The version follows `docs/releasing.md`.

## Risks

- **The prompt is answered during the tool call.** The call waits while the prompt is open; a client that gives up first returns before the user answers, as for `search` and `spotlight_query`.
- **A denied folder stays denied.** Once the user declines the prompt, macOS does not ask again; only `unreadableFolders` and its fix tell the user what to change.
