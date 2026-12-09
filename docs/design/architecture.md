# Architecture

oxus follows ports and adapters: the behaviour lives in `OxusServer`, which reaches macOS only through two protocols, its ports, that `MacOSAdapters` implements.

![oxus architecture](architecture.png)

## Three modules

| Module | Kind | Role | Imports |
|---|---|---|---|
| `oxus` | executable | Composition root: wires the adapters into the server and connects it to stdio | `OxusServer`, `MacOSAdapters`, `MCP` |
| `OxusServer` | library | The tools, their domain values, and the `Spotlight` and `FileSystem` ports | `MCP` |
| `MacOSAdapters` | library | `CoreServicesSpotlight` on `MDQuery`, `LocalFileSystem` on `FileManager` | `OxusServer`, CoreServices |

Dependencies point inward. `MacOSAdapters` depends on `OxusServer` to implement its ports, never the other way round, and it never imports `MCP`. `OxusServer` never imports CoreServices, so its tests swap the adapters for test doubles and drive the server through an in-memory MCP client.

## A tool call

1. The MCP client sends a JSON-RPC request on stdin; `StdioTransport` hands it to the `Server` that `makeOxusServer` built.
2. The server passes `tools/call` to `Toolbox`, which dispatches it by name to an `OxusTool`: `SpotlightQueryTool`, `SearchTool` or `SearchPhotosTool`. An unknown name is a protocol error.
3. The tool reads its arguments once into domain values (see [Tool arguments](tool-arguments.md)). `SearchTool` turns them into `SearchCriteria`, and `SearchPhotosTool` into `SearchPhotosCriteria`; each builds the Spotlight query.
4. Every tool hands its query, limit and scope to `ScopedSearch`. Through `FolderAccess` and `FileSystem`, it checks that a scope, which only `search` has, can be searched, and finds which of Downloads, Documents and Desktop macOS privacy protection denies, since Spotlight silently leaves out their files.
5. `ScopedSearch` then runs the query through `Spotlight`, which returns each match with the `kMDItem` attributes the tool asks for: `search_photos` asks for those `Photo` reads (camera make, model and lens), the other tools for none.
6. The tool builds its response from the outcome: `spotlight_query` and `search` return `paths`; `search_photos` returns `photos`, each with its path, camera and lens. All three return `truncated`, which says whether `limit` cut the result off, and any `unreadableFolders`. A failure of a known tool returns a result with `isError: true`.

`oxus --version` never reaches the server: `Oxus` prints the version and exits before creating the transport.

## Regenerating the diagram

The diagram is drawn by a script; change it with the modules and run it from the repository root:

```sh
swift docs/design/architecture.swift docs/design/architecture.png
```
