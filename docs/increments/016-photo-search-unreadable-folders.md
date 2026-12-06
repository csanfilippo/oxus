# Increment 16 — Unreadable protected folders in photo search

**Status:** Done (2026-12-06), checked by hand in Claude Desktop; unreleased. Inserted before capture date, which moved to increment 17, because the gap it closes was found in released 0.5.0.

## Goal

`search_photos` tells which protected folders macOS privacy protection denies to oxus, as `spotlight_query` and `search` do with `unreadableFolders`, so a result missing their photos is never silent. In a client where macOS judges oxus itself, such as Claude Desktop, a user who only searches photos also gets the access prompt, and with it a way to grant access.

Found on 2026-12-06 with 0.5.0. `camera: "fujifilm x-t4"` returned 100 photos with `truncated: true` in Claude Code under iTerm, all under `~/Desktop` or `~/Downloads`, and `mdfind -count` finds 1,098 matches with the same query. The same call returned no photos in Claude Desktop. Claude Desktop launches oxus through its `disclaimer` helper, so macOS judges oxus itself rather than Claude. `search_photos` only queries Spotlight and never opens a protected folder, so macOS never asked for access, and Spotlight left out every photo in those folders.

## Contract

- `search_photos`, which has no `folder`, counts as a scope containing `~/Downloads`, `~/Documents` and `~/Desktop`, as an unscoped `search` and `spotlight_query` do (increment 9), and carries increment 8's `unreadableFolders` for each one macOS privacy protection denies.
- The three folders are probed after the arguments are accepted and before Spotlight runs the query. A rejected argument returns its error and probes nothing.
- The result gains an optional `unreadableFolders` next to `photos` and `truncated`, with the entry shape, order and absence rule of increment 8. The output schema describes it; the tool description is unchanged.

## Out of scope

`folder` and `name_contains` for `search_photos`: a later increment. Capture date (increment 17), exposure settings (increment 18), focal length (increment 19), numeric ranges (increment 20).

## Open decisions

None.

## Decisions

- **All three folders on every call** (2026-12-06): `search_photos` searches the whole index, so it probes as an unscoped `search` does. Reporting only folders holding matches was rejected: a denied folder's photos never come back, so it would never be reported.
- **Same output as `spotlight_query` and `search`** (2026-12-06): an optional `unreadableFolders`, left out when nothing is denied, rather than an always-present array.
- **Description unchanged** (2026-12-06): as for `spotlight_query` and `search`, the output schema explains `unreadableFolders`.
- **Probe order as increment 9** (2026-12-06): after argument checks, before the Spotlight query, so an invalid call never prompts.
- **Changelog: Fixed** (2026-12-06): one entry for the silent empty result and the missing prompt. The new result field makes the release 0.6.0 under `docs/releasing.md`.
- **Shared `unreadableFolders` schema** (2026-12-06): `search_photos` and the path tools describe the field with one schema, naming the result field whose files are missing (`paths` or `photos`).
- **Manual check in Claude Desktop** (2026-12-06): after `tccutil reset` for oxus, the X-T4 search must prompt, list a denied folder, and return the folder's photos once allowed.

## Manual check

2026-12-06, Claude Desktop running the local release build. The Downloads, Documents and Desktop permissions were reset with `tccutil reset`, then Claude Desktop was asked to search photos with camera `fujifilm x-t4`.

- **Prompt:** the search brought up macOS's access prompt.
- **Denied:** with Desktop denied and Downloads allowed, the result listed `/Users/feanor/Desktop` in `unreadableFolders` with the Files and Folders › Desktop fix, and returned the two X-T4 photos in `~/Downloads`, with `truncated: false`.
- **Allowed:** after Desktop was allowed in System Settings, the same search returned the same result until Claude Desktop was restarted. After the restart it returned Desktop photos, with `truncated: true` and no `unreadableFolders`.

## Test list

[`016-photo-search-unreadable-folders.test-list.txt`](016-photo-search-unreadable-folders.test-list.txt)

## Risks

- **Access granted while oxus runs takes effect only after a restart.** In the manual check, Desktop's photos came back only once Claude Desktop restarted oxus, so a user who applies the fix and searches again still sees the folder denied. The cause is not known. README's troubleshooting tells the user to quit and reopen the client after granting access.
- **The prompt is answered during the tool call.** The call waits while the prompt is open; a client that gives up first returns before the user answers, as for `search` and `spotlight_query`.
- **A denied folder stays denied.** Once the user declines the prompt, macOS does not ask again; only `unreadableFolders` and its fix tell the user what to change.
