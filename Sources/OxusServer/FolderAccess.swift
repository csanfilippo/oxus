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

struct ProtectedFolderDenial: ToolFailure {
    let path: String
    let protectedFolder: ProtectedFolder

    var message: String {
        PrivacyProtection.denial(of: path, fix: protectedFolder.fix)
    }
}

struct UnreadableFolder: Codable {
    let path: String
    let fix: String

    static func schema(missingFrom resultField: String) -> Value {
        .object([
            "type": "array",
            "items": .object([
                "type": "object",
                "properties": .object([
                    "path": .object([
                        "type": "string",
                        "description": "Path of a protected folder that oxus cannot read",
                    ]),
                    "fix": .object([
                        "type": "string",
                        "description": "What the user has to change for oxus to read the folder",
                    ]),
                ]),
                "required": ["path", "fix"],
            ]),
            "description":
                "Protected folders macOS privacy protection denies to oxus. Their files are missing from \(resultField) until the user applies the fix",
        ])
    }
}

struct FolderAccess {
    let fileSystem: any FileSystem
    let home: Folder

    // Spotlight silently drops the files of a protected folder that privacy protection denies, so each one in the scope is probed.
    // No scope means the whole index, which contains every protected folder.
    func unreadableFolders(in scope: Folder?) -> [UnreadableFolder] {
        let protectedFolders = scope.map { ProtectedFolder.inside($0, home: home) } ?? ProtectedFolder.allCases
        return protectedFolders.compactMap { protectedFolder in
            let folder = protectedFolder.folder(home: home)
            return isDeniedByPrivacyProtection(folder) ? UnreadableFolder(path: folder.path, fix: protectedFolder.fix) : nil
        }
    }

    func checkSearchable(_ scope: Folder) throws {
        do {
            try fileSystem.checkSearchable(scope)
        } catch {
            guard case .deniedByPrivacyProtection(let path) = error,
                let protectedFolder = ProtectedFolder(containing: scope, home: home)
            else {
                throw error
            }

            throw ProtectedFolderDenial(path: path, protectedFolder: protectedFolder)
        }
    }

    private func isDeniedByPrivacyProtection(_ folder: Folder) -> Bool {
        do {
            try fileSystem.checkSearchable(folder)
            return false
        } catch .deniedByPrivacyProtection {
            return true
        } catch {
            return false
        }
    }
}
