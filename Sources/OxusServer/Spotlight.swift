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

public enum SpotlightError: Error, ToolFailure {
    case malformedQuery(query: String)
    case executionFailed(query: String)

    var message: String {
        return switch self {
        case .malformedQuery(let query):
            #"malformed Spotlight query: '\#(query)'. Use Spotlight query syntax, e.g. kMDItemFSName == "*.pdf"c."#
        case .executionFailed(let query):
            "Spotlight could not run the query '\(query)'"
        }
    }
}

public struct SpotlightItem: Sendable {
    public let path: String
    public let attributes: [String: String]

    public init(path: String, attributes: [String: String]) {
        self.path = path
        self.attributes = attributes
    }
}

public struct SpotlightMatches: Sendable {
    public let items: [SpotlightItem]
    public let truncated: Bool

    public var paths: [String] {
        items.map(\.path)
    }

    public init(items: [SpotlightItem], truncated: Bool) {
        self.items = items
        self.truncated = truncated
    }
}

public protocol Spotlight: Sendable {
    func search(query: Query, limit: Limit, folder: Folder?) async throws(SpotlightError) -> SpotlightMatches
    func search(query: Query, limit: Limit, folder: Folder?, attributes: [String]) async throws(SpotlightError)
        -> SpotlightMatches
}

extension Spotlight {
    public func search(query: Query, limit: Limit, folder: Folder?, attributes: [String]) async throws(SpotlightError)
        -> SpotlightMatches
    {
        try await search(query: query, limit: limit, folder: folder)
    }
}
