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

struct PhotosResponse: Codable {

    struct Photo: Codable {

        struct Camera: Codable {
            let make: String
            let model: String
        }

        let path: String
        let camera: Camera
        let lens: String
    }

    let truncated: Bool
    let photos: [Photo]

    init(photos: [Photo], truncated: Bool) {
        self.photos = photos
        self.truncated = truncated
    }

    static let schema: Value = .object([
        "type": "object",
        "properties": .object([
            "photos": .object([
                "type": "array",
                "items": .object([
                    "type": "object",
                    "properties": .object([
                        "path": .object([
                            "type": "string",
                            "description": "Path of the photo's file",
                        ]),
                        "camera": .object([
                            "type": "object",
                            "properties": .object([
                                "make": .object([
                                    "type": "string",
                                    "description":
                                        "Camera maker as the camera records it, e.g. FUJIFILM. Left out when Spotlight does not have it",
                                ]),
                                "model": .object([
                                    "type": "string",
                                    "description":
                                        "Camera model as the camera records it, e.g. X-T4. Left out when Spotlight does not have it",
                                ]),
                            ]),
                            "description": "The camera that took the photo",
                        ]),
                        "lens": .object([
                            "type": "string",
                            "description":
                                "Lens model as the camera records it, e.g. XF16-80mmF4 R OIS WR. Left out when Spotlight does not have it, as for some phone photos",
                        ]),
                    ]),
                    "required": ["path"],
                ]),
                "description": "Matching photos, in Spotlight's order. Each file is its own photo, so a RAW and its JPEG are two photos",
            ]),
            "truncated": .object([
                "type": "boolean",
                "description": "True when more matches exist than photos holds, so raise limit or narrow the search",
            ]),
        ]),
        "required": ["photos", "truncated"],
    ])

    var asResult: CallTool.Result {
        get throws {
            let encoder = JSONEncoder()
            encoder.outputFormatting = .withoutEscapingSlashes
            let text = String(decoding: try encoder.encode(self), as: UTF8.self)
            return try CallTool.Result(content: [.text(text: text, annotations: nil, _meta: nil)], structuredContent: self, isError: false)
        }
    }
}

extension Array where Element == SpotlightItem {
    var asPhotos: [PhotosResponse.Photo] {
        compactMap(\.asPhoto)
    }
}

extension SpotlightItem {
    var asPhoto: PhotosResponse.Photo? {
        guard let make = attributes["kMDItemAcquisitionMake"], let model = attributes["kMDItemAcquisitionModel"],
            let lens = attributes["kMDItemLensModel"]
        else {
            return nil
        }

        return .init(path: path, camera: .init(make: make, model: model), lens: lens)
    }
}
