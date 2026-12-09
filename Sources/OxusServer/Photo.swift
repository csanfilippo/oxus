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

struct Photo: Codable {

    struct Camera: Codable {
        let make: String?
        let model: String?

        init?(make: String?, model: String?) {

            guard make != nil || model != nil else {
                return nil
            }

            self.make = make
            self.model = model
        }
    }

    // init reads only what is listed here: an attribute left out is never requested and reads as nil.
    static let attributes: [SpotlightAttribute] = [.cameraMake, .cameraModel, .lensModel]

    let path: String
    let camera: Camera?
    let lens: String?

    init(_ item: SpotlightItem) {
        path = item.path
        camera = Camera(make: item[.cameraMake], model: item[.cameraModel])
        lens = item[.lensModel]
    }
}
