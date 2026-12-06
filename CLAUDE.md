# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project

`oxus` is an MCP (Model Context Protocol) server that exposes macOS Spotlight search to MCP clients over stdio. It is built with Swift Package Manager on the official [MCP Swift SDK](https://github.com/modelcontextprotocol/swift-sdk) (product `MCP`). It exposes three tools: `spotlight_query` runs a raw Spotlight query and returns matching file paths; `search` finds files by name, kind, folder, or any combination of them, without Spotlight syntax; `search_photos` finds photos by camera and lens and returns each with its camera and lens.

## Commands

```sh
swift test --skip AcceptanceTests                # skip the end-to-end tests; MacOSAdaptersTests still hit real Spotlight
swift format -i -r Sources Tests                 # format with the repo's .swift-format
git config core.hooksPath .githooks              # once per clone: lint staged Swift files before each commit
```

To exercise the server by hand, run the built binary directly instead of `swift run`, so that build output cannot mix with protocol traffic. The server stops as soon as stdin closes, before replying, so keep stdin open briefly with `sleep`:

```sh
{ printf '%s\n' \
  '{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2025-06-18","capabilities":{},"clientInfo":{"name":"sh","version":"0"}}}' \
  '{"jsonrpc":"2.0","method":"notifications/initialized"}' \
  '{"jsonrpc":"2.0","id":2,"method":"tools/call","params":{"name":"spotlight_query","arguments":{"query":"kMDItemFSName == \"Finder.app\""}}}'; sleep 1; } \
  | "$(swift build --show-bin-path)/oxus"
```

## Toolchain and compiler settings

- The minimum deployment target is macOS 27, the only version currently tested.
- Every target enables the `ApproachableConcurrency` upcoming feature through the shared `swiftSettings` in `Package.swift`; new targets must use it too.

## Structure

- `OxusServer` (library) builds the MCP `Server` through `makeOxusServer(spotlight:fileSystem:home:)`, registers the tool handlers, and defines the `Spotlight` and `FileSystem` ports. All behaviour lives here; it never imports CoreServices.
- `MacOSAdapters` (library) implements `Spotlight` as `CoreServicesSpotlight` on `MDQuery`, and `FileSystem` as `LocalFileSystem` on `FileManager`. It depends on `OxusServer`, never the other way round, and never imports `MCP`.
- `oxus` (executable) is the composition root: it passes `CoreServicesSpotlight()`, `LocalFileSystem()` and the home folder to `makeOxusServer(spotlight:fileSystem:home:)` and connects the server to `StdioTransport`. Keep it a thin adapter.
- `OxusServerTests` drives the server through the SDK's `InMemoryTransport` and `Client`, against `SpySpotlight` and fake `FileSystem`s. Tests exercise the protocol a real client sees, not handler internals.
- `MacOSAdaptersTests` tests `CoreServicesSpotlight` directly against real Spotlight, querying always-indexed system files (e.g. `Finder.app`), and `LocalFileSystem` against real folders. Every behaviour a test double assumes (such as `SpySpotlight` honouring `limit`, or each `FolderError` a fake `FileSystem` throws) needs a matching test here.
- `AcceptanceTests` drives the server through an MCP `Client` wired to the real `CoreServicesSpotlight` and `LocalFileSystem`.
- Stdout carries JSON-RPC only. Never `print` from the server; anything diagnostic goes to stderr.
- Unknown tool names throw `MCPError.invalidParams`, which becomes a protocol error. Failures of a known tool are returned as a result with `isError: true`.

## Increments

Each increment is documented in `docs/increments/NNN-<slug>.md` (goal, status, contract, out of scope, design, open decisions, risks). Update its status and decisions as work progresses. Its TDD test list lives next to it, in `docs/increments/NNN-<slug>.test-list.txt`. Planned work, including work outside `Sources`, is an increment too. Design notes and diagrams live in `docs/design`, and the release steps in `docs/releasing.md`.
