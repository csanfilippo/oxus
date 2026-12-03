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

import Testing

@testable import OxusServer

@Suite struct FolderTests {
    @Test func `A folder is the same folder as itself`() throws {
        let folder = try Folder(absolutePath: "/Users/test/Downloads")

        #expect(folder.isSame(as: try Folder(absolutePath: "/Users/test/Downloads")))
    }

    @Test func `A folder is the same folder as its path written with a trailing slash`() throws {
        let folder = try Folder(absolutePath: "/Users/test/Downloads/")

        #expect(folder.isSame(as: try Folder(absolutePath: "/Users/test/Downloads")))
    }

    @Test func `A folder is not the same folder as one below it`() throws {
        let folder = try Folder(absolutePath: "/Users/test")

        #expect(!folder.isSame(as: try Folder(absolutePath: "/Users/test/Downloads")))
    }

    @Test func `A folder below another folder is inside it`() throws {
        let folder = try Folder(absolutePath: "/Users/test/Downloads")

        #expect(folder.isInside(try Folder(absolutePath: "/Users/test")))
    }

    @Test func `A folder several levels below another folder is inside it`() throws {
        let folder = try Folder(absolutePath: "/Users/test/Downloads/Invoices/2026")

        #expect(folder.isInside(try Folder(absolutePath: "/Users/test")))
    }

    @Test(arguments: ["/Users/test/Downloads", "/"])
    func `A folder is not inside itself`(path: String) throws {
        let folder = try Folder(absolutePath: path)

        #expect(!folder.isInside(try Folder(absolutePath: path)))
    }

    @Test func `A folder written with a trailing slash is not inside the same folder written without one`() throws {
        let folder = try Folder(absolutePath: "/Users/test/Downloads/")

        #expect(!folder.isInside(try Folder(absolutePath: "/Users/test/Downloads")))
    }

    @Test func `A folder whose path only starts with another folder's path is not inside it`() throws {
        let folder = try Folder(absolutePath: "/Users/test/Downloads Archive")

        #expect(!folder.isInside(try Folder(absolutePath: "/Users/test/Downloads")))
    }

    @Test func `A folder is not inside a folder below it`() throws {
        let folder = try Folder(absolutePath: "/Users/test")

        #expect(!folder.isInside(try Folder(absolutePath: "/Users/test/Downloads")))
    }

    @Test func `A folder is inside a containing folder written with a trailing slash`() throws {
        let folder = try Folder(absolutePath: "/Users/test/Downloads")

        #expect(folder.isInside(try Folder(absolutePath: "/Users/test/")))
    }

    @Test(arguments: ["/Users", "/Users/test/Downloads"])
    func `Every folder other than / is inside /`(path: String) throws {
        let folder = try Folder(absolutePath: path)

        #expect(folder.isInside(try Folder(absolutePath: "/")))
    }

    @Test func `Appending a name to a folder gives the folder below it with that name`() throws {
        let folder = try Folder(absolutePath: "/Users/test")

        #expect(folder.appending(relativePath: "Downloads").path == "/Users/test/Downloads")
    }

    @Test func `Appending a path of several components gives the folder several levels below`() throws {
        let folder = try Folder(absolutePath: "/Users/test")

        #expect(folder.appending(relativePath: "Downloads/Invoices/2026").path == "/Users/test/Downloads/Invoices/2026")
    }

    @Test func `Appending an empty path gives the folder's path with a trailing slash`() throws {
        let folder = try Folder(absolutePath: "/Users/test")

        #expect(folder.appending(relativePath: "").path == "/Users/test/")
    }

    @Test func `The folder below a folder is inside it`() throws {
        let folder = try Folder(absolutePath: "/Users/test")

        #expect(folder.appending(relativePath: "Downloads").isInside(folder))
    }
}
