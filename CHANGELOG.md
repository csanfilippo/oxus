# Changelog

All notable changes to oxus are documented here. The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and versions follow [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [0.6.0] - 2026-12-06

### Fixed

- `search_photos` no longer leaves out the photos in `~/Downloads`, `~/Documents` and `~/Desktop` without a word when macOS privacy protection denies them to oxus: it lists each denied folder in `unreadableFolders`, as `spotlight_query` and `search` do. In a client where macOS judges oxus itself, such as Claude Desktop, a photo search now brings up the access prompt, so it no longer returns no photos with no way to grant access.

## [0.5.0] - 2026-12-06

### Added

- `search_photos` finds photos by the camera and the lens that took them, for any brand, without Spotlight query syntax. `camera` matches the make, the model, or both joined by a space (`fujifilm x-t4`), and `lens` the lens model, ignoring case; given both, a photo must match both. Each photo comes with its path, its camera's make and model, and its lens, leaving out what Spotlight does not have. Photos whose metadata Spotlight has not indexed, such as cloud placeholders never downloaded, cannot be found.

## [0.4.0] - 2026-11-06

### Changed

- Every `spotlight_query` and `search` result now carries `truncated`, which is `false` when `paths` holds every match. A client that tests whether the key exists, instead of its value, has to be updated.

## [0.3.0] - 2026-11-06

### Added

- `spotlight_query` and `search` results carry `truncated: true` when more matches exist than `paths` holds, so a client can raise `limit` or narrow the search. A result with every match has no `truncated` key.

## [0.2.1] - 2026-11-04

### Fixed

- As many concurrent tool calls as the Mac has CPUs, or more, no longer hang the server with no reply: Spotlight queries now run one at a time.

## [0.2.0] - 2026-11-03

### Added

- `oxus --version` prints `oxus <version>` on stdout and exits without starting a server, so a binary installed from the release zip can report its version.

### Changed

- oxus rejects any arguments other than a lone `--version`: it prints `usage: oxus [--version]` on stderr and exits with status 64, instead of ignoring them and starting the server. A client configuration that passes arguments to oxus must drop them.

## [0.1.0] - 2026-11-02

### Added

- `spotlight_query` tool: runs a raw Spotlight query and returns the paths of matching files, in Spotlight's order.
- `search` tool: finds files by `name_contains` (ignoring case and diacritics), `kind` (`image`, `movie`, `audio`, `pdf`, `folder`, `application`) and `folder` (an absolute path, `~`, or a path starting with `~/`), or any combination of them, without Spotlight query syntax.
- Both tools take an optional `limit`, default 25, capped at 100.
- Both tools return `{"paths": [...]}` as structured content, described by an `outputSchema`, and as JSON in a single text block.
- A `search` `folder` that does not exist, is a file, is a package, or cannot be read returns an error result naming the path and the fix, instead of an empty list.
- A `search` `folder` denied by macOS privacy protection names the Privacy & Security setting to change, and one lacking read permission says so.
- A `search` whose `folder` contains `~/Downloads`, `~/Documents` or `~/Desktop`, a `search` without a `folder`, and every `spotlight_query` list in `unreadableFolders` those of the three folders macOS privacy protection denies, each with the setting to change, since Spotlight silently leaves out their files.

[Unreleased]: https://github.com/csanfilippo/oxus/compare/v0.6.0...HEAD
[0.6.0]: https://github.com/csanfilippo/oxus/compare/v0.5.0...v0.6.0
[0.5.0]: https://github.com/csanfilippo/oxus/compare/v0.4.0...v0.5.0
[0.4.0]: https://github.com/csanfilippo/oxus/compare/v0.3.0...v0.4.0
[0.3.0]: https://github.com/csanfilippo/oxus/compare/v0.2.1...v0.3.0
[0.2.1]: https://github.com/csanfilippo/oxus/compare/v0.2.0...v0.2.1
[0.2.0]: https://github.com/csanfilippo/oxus/compare/v0.1.0...v0.2.0
[0.1.0]: https://github.com/csanfilippo/oxus/releases/tag/v0.1.0
