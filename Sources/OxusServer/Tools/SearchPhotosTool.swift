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

    let definition: Tool = .readOnly(
        name: "search_photos",
        description:
            "Finds photos by the camera and the lens that took them, without Spotlight query syntax. \(CameraArgument.name) matches the make, the model, or both joined by a space, and \(LensArgument.name) matches the lens model, ignoring case. At least one of \(CameraArgument.name) or \(LensArgument.name) is required; when both are given, a photo must match both. Photos without indexed metadata cannot be found, such as cloud placeholders that were never downloaded. Returns at most \(Limit.maximum) photos.",
        arguments: [CameraArgument.self, LensArgument.self, LimitArgument.self],
        outputSchema: PhotosResponse.schema
    )

    let spotlight: any Spotlight
    let folderAccess: FolderAccess

    func call(with arguments: [String: Value]) async throws -> CallTool.Result {
        do {
            let camera = try arguments.optional(CameraArgument.self)?.camera
            let lens = try arguments.optional(LensArgument.self)?.lens

            let criteria = try SearchPhotosCriteria(camera: camera, lens: lens)
            let limit = try LimitArgument.limit(in: arguments)

            let unreadableFolders = folderAccess.unreadableFolders(in: nil)
            let matches = try await spotlight.search(
                query: criteria.query,
                limit: limit,
                folder: nil,
                attributes: SpotlightAttribute.photo.map(\.rawValue)
            )
            return try PhotosResponse(
                photos: matches.items.map(PhotosResponse.Photo.init),
                unreadableFolders: unreadableFolders,
                truncated: matches.truncated
            ).asResult
        } catch SearchPhotosCriteria.Error.noFilters {
            throw Error.noFilters
        }
    }
}
