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
        PrivacyProtection.fix(inSettings: "Privacy & Security › Files and Folders › \(rawValue)")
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
