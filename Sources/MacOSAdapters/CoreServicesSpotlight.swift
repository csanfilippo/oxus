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

import CoreServices
import Foundation
import OxusServer

// A synchronous MDQueryExecute blocks its thread, and once as many queries as the cooperative pool has
// threads are in flight, none of them ends. Queries run one at a time across every instance to prevent that.
@globalActor private actor SpotlightQueries {
    static let shared = SpotlightQueries()
}

public struct CoreServicesSpotlight: Spotlight {
    public func search(query: Query, limit: Limit, folder: Folder?) async throws(SpotlightError) -> SpotlightMatches {
        try await search(query: query, limit: limit, folder: folder, attributes: [])
    }

    @SpotlightQueries
    public func search(query: Query, limit: Limit, folder: Folder?, attributes: [String]) async throws(SpotlightError)
        -> SpotlightMatches
    {

        guard let spotlightQuery = MDQueryCreate(kCFAllocatorDefault, query.text as CFString, nil, nil) else {
            throw .malformedQuery(query: query.text)
        }

        // No MDQuerySetMaxCount: a capped kMDItemDisplayName query can stop before its cap with more matches left.
        if let folder {
            MDQuerySetSearchScope(spotlightQuery, [folder.path] as CFArray, 0)
        }

        guard MDQueryExecute(spotlightQuery, CFOptionFlags(kMDQuerySynchronous.rawValue)) else {
            throw .executionFailed(query: query.text)
        }

        let resultCount = MDQueryGetResultCount(spotlightQuery)

        let items = (0..<min(resultCount, limit.value)).compactMap { index -> SpotlightItem? in
            let item = Unmanaged<MDItem>.fromOpaque(MDQueryGetResultAtIndex(spotlightQuery, index)).takeUnretainedValue()
            guard let path = MDItemCopyAttribute(item, kMDItemPath) as? String else {
                return nil
            }

            let values = attributes.compactMap { name in
                (MDItemCopyAttribute(item, name as CFString) as? String).map { (name, $0) }
            }
            return SpotlightItem(path: path, attributes: Dictionary(uniqueKeysWithValues: values))
        }

        return SpotlightMatches(items: items, truncated: resultCount > limit.value)
    }

    public init() {}
}
