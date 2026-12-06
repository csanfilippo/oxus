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

struct CameraCriterion {
    private let text: NonBlankText

    init(_ text: NonBlankText) {
        self.text = text
    }

    var query: Query {
        Query(
            anyOf: [
                Query(attribute: PhotoAttribute.make.rawValue, contains: text.value, comparison: .ignoringCase),
                Query(attribute: PhotoAttribute.model.rawValue, contains: text.value, comparison: .ignoringCase),
            ] + acrossTheJoin
        )
    }

    // Text found in make + " " + model either lies in one of them or spans the space between them.
    private var acrossTheJoin: [Query] {
        splitsAtEachSpace.map { split in
            Query(
                Query(attribute: PhotoAttribute.make.rawValue, endsWith: split.beforeSpace, comparison: .ignoringCase),
                and: Query(attribute: PhotoAttribute.model.rawValue, startsWith: split.afterSpace, comparison: .ignoringCase)
            )
        }
    }

    private var splitsAtEachSpace: [(beforeSpace: String, afterSpace: String)] {
        let value = text.value
        return value.indices.filter { value[$0] == " " }.map { space in
            (String(value[..<space]), String(value[value.index(after: space)...]))
        }
    }
}

struct CameraArgument: NonEmptyStringArgument {
    static let name = "camera"
    static let schema: Value = .object(["type": "string"])

    let camera: CameraCriterion

    init(_ argument: Value) throws(NonEmptyStringError) {
        camera = CameraCriterion(try Self.nonBlankText(of: argument))
    }
}
