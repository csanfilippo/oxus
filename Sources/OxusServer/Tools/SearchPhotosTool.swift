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

struct SearchPhotosTool: OxusTool {
    let definition: Tool = Tool(
        name: "search_photos",
        description: nil,
        inputSchema: .object([
            "type": "object",
            "properties": .object([
                "camera": .object(["type": "string"]),
                "lens": .object(["type": "string"]),
                LimitArgument.name: LimitArgument.schema,
            ]),
            "required": [],
        ]),
        annotations: Tool.Annotations(readOnlyHint: true, openWorldHint: false),
        outputSchema: .object([
            "type": "object",
            "properties": .object([
                "photos": .object([
                    "type": "array",
                    "items": .object([
                        "type": "object",
                        "properties": .object([
                            "path": .object(["type": "string"]),
                            "camera": .object([
                                "type": "object",
                                "properties": .object([
                                    "make": .object(["type": "string"]),
                                    "model": .object(["type": "string"]),
                                ]),
                            ]),
                            "lens": .object(["type": "string"]),
                        ]),
                        "required": ["path"],
                    ]),
                ]),
                "truncated": .object(["type": "boolean"]),
            ]),
            "required": ["photos", "truncated"],
        ])
    )

    let spotlight: any Spotlight

    func call(with arguments: [String: Value]) async throws -> CallTool.Result {
        let criteria = [
            arguments["camera"]?.stringValue.map { CameraCriterion($0).query },
            arguments["lens"]?.stringValue.map { LensCriterion($0).query },
        ]
        guard let query = Query.all(of: criteria.compactMap { $0 }) else {
            return CallTool.Result()
        }
        _ = try await spotlight.search(query: query, limit: .default, folder: nil)
        return CallTool.Result()
    }
}
