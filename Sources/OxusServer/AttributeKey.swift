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

protocol SpotlightValueConvertible {
    init?(_ value: SpotlightValue)
}

extension String: SpotlightValueConvertible {
    init?(_ value: SpotlightValue) {
        switch value {
        case .text(let text): self = text
        }
    }
}

struct AttributeKey<Value: SpotlightValueConvertible> {
    let attribute: SpotlightAttribute
}

extension AttributeKey where Value == String {
    static var cameraMake: Self { Self(attribute: .cameraMake) }
    static var cameraModel: Self { Self(attribute: .cameraModel) }
    static var lensModel: Self { Self(attribute: .lensModel) }
}

extension SpotlightItem {
    subscript<Value>(_ key: AttributeKey<Value>) -> Value? {
        attributes[key.attribute].flatMap { Value($0) }
    }
}
