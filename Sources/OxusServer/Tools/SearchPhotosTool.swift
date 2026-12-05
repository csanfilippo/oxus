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

    enum Error: ToolFailure {
        case noFilters

        var message: String {
            "at least one of \(CameraArgument.name) or \(LensArgument.name) is required"
        }
    }

    let definition: Tool = Tool(
        name: "search_photos",
        description: nil,
        inputSchema: .object([
            "type": "object",
            "properties": .object([
                CameraArgument.name: CameraArgument.schema,
                LensArgument.name: LensArgument.schema,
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
        do {
            let camera = try arguments.optional(CameraArgument.self)?.camera
            let lens = try arguments.optional(LensArgument.self)?.lens

            let criteria = try SearchPhotosCriteria(camera: camera, lens: lens)

            _ = try await spotlight.search(query: criteria.query, limit: .default, folder: nil)
            return CallTool.Result()
        } catch SearchPhotosCriteria.Error.noFilters {
            return Error.noFilters.asResult
        } catch let error as ToolFailure {
            return error.asResult
        }
    }
}
