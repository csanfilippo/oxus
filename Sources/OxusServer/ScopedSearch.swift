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

struct SearchOutcome {
    let matches: SpotlightMatches
    let unreadableFolders: [UnreadableFolder]
}

struct ScopedSearch {
    let spotlight: any Spotlight
    let folderAccess: FolderAccess

    // No scope means the whole index.
    func run(_ query: Query, limit: Limit, in scope: Folder?, attributes: [SpotlightAttribute] = []) async throws
        -> SearchOutcome
    {
        if let scope {
            try folderAccess.checkSearchable(scope)
        }
        let unreadableFolders = folderAccess.unreadableFolders(in: scope)
        let matches = try await spotlight.search(query: query, limit: limit, folder: scope, attributes: attributes)
        return SearchOutcome(matches: matches, unreadableFolders: unreadableFolders)
    }
}
