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

import Foundation
import MCP

public struct Query: Sendable {
    public enum Error: Swift.Error {
        case blank
    }

    enum Comparison: String {
        case caseSensitive = ""
        case ignoringCase = "c"
        case ignoringCaseAndDiacritics = "cd"
    }

    public let text: String
    private var isConjunction = false

    public init(_ text: String) throws(Error) {
        guard !text.isBlank else {
            throw .blank
        }

        self.text = text
    }

    init(attribute: SpotlightAttribute, matches pattern: String, comparison: Comparison = .caseSensitive) {
        text = #"\#(attribute.rawValue) == "\#(pattern)"\#(comparison.rawValue)"#
    }

    init(attribute: SpotlightAttribute, contains text: String, comparison: Comparison) {
        self.init(attribute: attribute, matches: "*\(Self.literal(text))*", comparison: comparison)
    }

    init(attribute: SpotlightAttribute, endsWith text: String, comparison: Comparison) {
        self.init(attribute: attribute, matches: "*\(Self.literal(text))", comparison: comparison)
    }

    init(attribute: SpotlightAttribute, startsWith text: String, comparison: Comparison) {
        self.init(attribute: attribute, matches: "\(Self.literal(text))*", comparison: comparison)
    }

    // Backslashes must be escaped first, or the backslashes added for quotes and asterisks would be doubled.
    private static func literal(_ text: String) -> String {
        text
            .replacingOccurrences(of: #"\"#, with: #"\\"#)
            .replacingOccurrences(of: #"""#, with: #"\""#)
            .replacingOccurrences(of: "*", with: #"\*"#)
    }

    init(_ left: Query, and right: Query) {
        text = "\(left.text) && \(right.text)"
        isConjunction = true
    }

    init?(allOf queries: [Query]) {
        guard let first = queries.first else { return nil }
        self = queries.dropFirst().reduce(first) { Query($0, and: $1) }
    }

    // A conjunction among alternatives is bracketed, so the grouping never rests on Spotlight's operator precedence.
    init(anyOf queries: [Query]) {
        let alternatives = queries.map { $0.isConjunction ? "(\($0.text))" : $0.text }
        text = "(\(alternatives.joined(separator: " || ")))"
    }

    static let everyFile = Query(attribute: .displayName, matches: "*")
}

struct QueryArgument: NonEmptyStringArgument {
    static let name = "query"
    static let schema: Value = .object([
        "type": "string",
        "description": "Spotlight query syntax, e.g. kMDItemFSName == \"*.pdf\"c",
    ])

    let query: Query

    init(_ argument: Value) throws(NonEmptyStringError) {
        let text = try Self.stringValue(of: argument)

        do {
            query = try Query(text)
        } catch {
            throw .empty(argument: Self.name)
        }
    }
}
