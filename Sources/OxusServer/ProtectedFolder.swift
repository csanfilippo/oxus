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

enum ProtectedFolder: String, CaseIterable {
    case downloads = "Downloads"
    case documents = "Documents"
    case desktop = "Desktop"

    init?(containing folder: Folder, home: Folder) {
        guard let protectedFolder = Self.allCases.first(where: { $0.contains(folder, home: home) }) else {
            return nil
        }

        self = protectedFolder
    }

    static func inside(_ scope: Folder, home: Folder) -> [ProtectedFolder] {
        allCases.filter { $0.folder(home: home).isInside(scope) }
    }

    var fix: String {
        "Allow access in System Settings › Privacy & Security › Files and Folders › \(rawValue), for \(privacyProtectionGrantee)"
    }

    func folder(home: Folder) -> Folder {
        home.appending(relativePath: rawValue)
    }

    // A scope that is a protected folder is as denied as one inside it.
    private func contains(_ folder: Folder, home: Folder) -> Bool {
        let protectedFolder = self.folder(home: home)
        return folder.isSame(as: protectedFolder) || folder.isInside(protectedFolder)
    }
}

// TCC judges either oxus or the app that launched it, depending on the host, and oxus cannot tell which.
let privacyProtectionGrantee = "oxus if it is listed there, otherwise the app that launched oxus"

struct ProtectedFolderDenial: ToolFailure {
    let path: String
    let protectedFolder: ProtectedFolder

    var message: String {
        "'\(path)' is denied by macOS privacy protection. \(protectedFolder.fix)"
    }
}

struct UnreadableFolder: Codable {
    let path: String
    let fix: String
}

struct FolderAccess {
    let fileSystem: any FileSystem
    let home: Folder

    // Spotlight silently drops the files of a protected folder that privacy protection denies, so each one in the scope is probed.
    // No scope means the whole index, which contains every protected folder.
    func unreadableFolders(searching scope: Folder?) throws -> [UnreadableFolder] {
        if let scope {
            try checkSearchable(scope)
        }

        let protectedFolders = scope.map { ProtectedFolder.inside($0, home: home) } ?? ProtectedFolder.allCases
        return protectedFolders.compactMap { protectedFolder in
            let folder = protectedFolder.folder(home: home)
            return isDeniedByPrivacyProtection(folder) ? UnreadableFolder(path: folder.path, fix: protectedFolder.fix) : nil
        }
    }

    private func checkSearchable(_ scope: Folder) throws {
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
        } catch {
            guard case .deniedByPrivacyProtection = error else {
                return false
            }

            return true
        }
    }
}
