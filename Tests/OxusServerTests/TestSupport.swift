/*
 MIT License

 Copyright (c) 2026 Calogero Sanfilippo

 Permission is hereby granted, free of charge, to any person obtaining a copy
 of this software and associated documentation files (the "Software"), to deal
 in the Software without restriction, including without limitation the rights
 to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
 copies of the Software, and to permit persons to whom the Software is
 furnished to do so, subject to the following conditions:

 The above copyright notice and this permission notice shall be included in all
 copies or substantial portions of the Software.

 THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
 IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
 FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
 AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
 LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
 OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
 SOFTWARE.
 */

import MCP
import OxusServer

final class MalformedQuerySpotlight: Sendable, Spotlight {
    func search(query: Query, limit: Limit, folder: Folder?, attributes: [SpotlightAttribute]) async throws(SpotlightError)
        -> SpotlightMatches
    {
        throw SpotlightError.malformedQuery(query: query.text)
    }
}

final class FailingExecutionSpotlight: Sendable, Spotlight {
    func search(query: Query, limit: Limit, folder: Folder?, attributes: [SpotlightAttribute]) async throws(SpotlightError)
        -> SpotlightMatches
    {
        throw SpotlightError.executionFailed(query: query.text)
    }
}

final class SpySpotlight: Spotlight, @unchecked Sendable {
    private(set) var receivedQuery: Query?
    private(set) var receivedLimit: Limit?
    private(set) var receivedFolder: Folder?

    private let result: [SpotlightItem]
    init(result: [String] = []) { self.result = result.map { SpotlightItem(path: $0, attributes: [:]) } }
    init(result: [SpotlightItem]) { self.result = result }
    func search(query: Query, limit: Limit, folder: Folder?, attributes: [SpotlightAttribute]) async throws(SpotlightError)
        -> SpotlightMatches
    {
        receivedQuery = query
        receivedLimit = limit
        receivedFolder = folder

        let truncated = result.count > limit.value

        return SpotlightMatches(items: Array(result.prefix(limit.value)), truncated: truncated)
    }
}

final class SearchableFileSystem: Sendable, FileSystem {
    func checkSearchable(_ folder: Folder) throws(FolderError) {}
}

final class FolderNotFoundFileSystem: Sendable, FileSystem {
    func checkSearchable(_ folder: Folder) throws(FolderError) {
        throw FolderError.notFound(path: folder.path)
    }
}

final class NotAFolderFileSystem: Sendable, FileSystem {
    func checkSearchable(_ folder: Folder) throws(FolderError) {
        throw FolderError.notAFolder(path: folder.path)
    }
}

final class PackageFileSystem: Sendable, FileSystem {
    func checkSearchable(_ folder: Folder) throws(FolderError) {
        throw FolderError.package(path: folder.path)
    }
}

final class UnreadableFolderFileSystem: Sendable, FileSystem {
    private let reason: String

    init(reason: String) {
        self.reason = reason
    }

    func checkSearchable(_ folder: Folder) throws(FolderError) {
        throw FolderError.unreadable(path: folder.path, reason: reason)
    }
}

final class FilePermissionsDeniedFileSystem: Sendable, FileSystem {
    func checkSearchable(_ folder: Folder) throws(FolderError) {
        throw FolderError.deniedByFilePermissions(path: folder.path)
    }
}

final class PrivacyProtectionDeniedFileSystem: Sendable, FileSystem {
    func checkSearchable(_ folder: Folder) throws(FolderError) {
        throw FolderError.deniedByPrivacyProtection(path: folder.path)
    }
}

final class ScriptedFileSystem: FileSystem, @unchecked Sendable {
    private(set) var checkedPaths: [String] = []

    private let failures: [String: FolderError]
    init(failures: [String: FolderError] = [:]) { self.failures = failures }

    func checkSearchable(_ folder: Folder) throws(FolderError) {
        checkedPaths.append(folder.path)
        if let failure = failures[folder.path] {
            throw failure
        }
    }
}

final class CheckedPathsRecordingSpotlight: Spotlight, @unchecked Sendable {
    private(set) var checkedPathsWhenSearched: [String]?

    private let fileSystem: ScriptedFileSystem
    init(fileSystem: ScriptedFileSystem) { self.fileSystem = fileSystem }

    func search(query: Query, limit: Limit, folder: Folder?, attributes: [SpotlightAttribute]) async throws(SpotlightError)
        -> SpotlightMatches
    {
        checkedPathsWhenSearched = fileSystem.checkedPaths
        return SpotlightMatches(items: [], truncated: false)
    }
}

enum UnscopedCall: CaseIterable {
    case spotlightQuery
    case search

    var request: CallTool.Parameters {
        switch self {
        case .spotlightQuery: .init(name: "spotlight_query", arguments: ["query": "test"])
        case .search: .init(name: "search", arguments: ["name_contains": "test"])
        }
    }

    var rejectedRequest: CallTool.Parameters {
        switch self {
        case .spotlightQuery: .init(name: "spotlight_query", arguments: ["query": "test", "limit": 0])
        case .search: .init(name: "search", arguments: ["name_contains": "test", "limit": 0])
        }
    }
}

func connectedClient(
    spotlight: any Spotlight = SpySpotlight(), fileSystem: any FileSystem = SearchableFileSystem(), home: String = "/"
) async throws -> Client {
    let (clientTransport, serverTransport) = await InMemoryTransport.createConnectedPair()
    let server = try await makeOxusServer(spotlight: spotlight, fileSystem: fileSystem, home: Folder(absolutePath: home))
    try await server.start(transport: serverTransport)
    let client = Client(name: "oxus-tests", version: "0")
    try await client.connect(transport: clientTransport)
    return client
}

func texts(in content: [Tool.Content]) -> [String] {
    content.compactMap {
        if case .text(let text, _, _) = $0 { text } else { nil }
    }
}

func toolWithName(tools: [Tool], name: String) -> Tool? {
    tools.first { $0.name == name }
}
