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
import OxusServer
import Testing

@Suite struct SearchPhotosTests {
    @Test func `search_photos advertises optional camera, lens and limit, and an output schema of photos and truncated`() async throws {
        let client = try await connectedClient()

        let (tools, _) = try await client.listTools()

        let searchPhotos = try #require(toolWithName(tools: tools, name: "search_photos"))
        let input = try #require(searchPhotos.inputSchema.objectValue)
        let inputProperties = try #require(input["properties"]?.objectValue)
        let limit = try #require(inputProperties["limit"]?.objectValue)
        let output = try #require(searchPhotos.outputSchema?.objectValue)
        let outputProperties = try #require(output["properties"]?.objectValue)
        let photos = try #require(outputProperties["photos"]?.objectValue)
        let photo = try #require(photos["items"]?.objectValue)
        let photoProperties = try #require(photo["properties"]?.objectValue)
        let camera = try #require(photoProperties["camera"]?.objectValue)
        let cameraProperties = try #require(camera["properties"]?.objectValue)

        #expect(inputProperties["camera"]?.objectValue?["type"] == "string")
        #expect(inputProperties["lens"]?.objectValue?["type"] == "string")
        #expect(limit["type"] == "integer")
        #expect(limit["minimum"] == 1)
        #expect(limit["maximum"] == 100)
        #expect(input["required"]?.arrayValue ?? [] == [])

        #expect(output["required"] == ["photos", "truncated"])
        #expect(outputProperties["truncated"]?.objectValue?["type"] == "boolean")
        #expect(photos["type"] == "array")
        #expect(photo["type"] == "object")
        #expect(photo["required"] == ["path"])
        #expect(photoProperties["path"]?.objectValue?["type"] == "string")
        #expect(photoProperties["lens"]?.objectValue?["type"] == "string")
        #expect(camera["type"] == "object")
        #expect(cameraProperties["make"]?.objectValue?["type"] == "string")
        #expect(cameraProperties["model"]?.objectValue?["type"] == "string")
    }

    @Test func `The search_photos description warns that photos without indexed metadata cannot be found`() async throws {
        let client = try await connectedClient()

        let (tools, _) = try await client.listTools()

        let searchPhotos = try #require(toolWithName(tools: tools, name: "search_photos"))
        let description = try #require(searchPhotos.description)
        #expect(description.contains("without indexed metadata cannot be found"))
    }

    @Test
    func
        `The search_photos description says it finds photos by camera and lens, what each matches ignoring case, that at least one is required and both must match, and that it returns at most 100 photos`()
        async throws
    {
        let client = try await connectedClient()

        let (tools, _) = try await client.listTools()

        let searchPhotos = try #require(toolWithName(tools: tools, name: "search_photos"))
        let description = try #require(searchPhotos.description)
        #expect(description.contains("Finds photos by the camera and the lens that took them"))
        #expect(description.contains("camera matches the make, the model, or both joined by a space"))
        #expect(description.contains("lens matches the lens model"))
        #expect(description.contains("ignoring case"))
        #expect(description.contains("At least one of camera or lens is required"))
        #expect(description.contains("when both are given, a photo must match both"))
        #expect(description.contains("Returns at most 100 photos"))
    }

    @Test func `A camera matches photos whose make or model contains it, ignoring case`() async throws {
        let spy = SpySpotlight()
        let client = try await connectedClient(spotlight: spy)

        _ = try await client.callTool(name: "search_photos", arguments: ["camera": "x-t4"])

        #expect(
            spy.receivedQuery?.text == #"(kMDItemAcquisitionMake == "*x-t4*"c || kMDItemAcquisitionModel == "*x-t4*"c)"#
        )
    }

    @Test func `A camera matches photos whose make and model joined by a space contain it`() async throws {
        let spy = SpySpotlight()
        let client = try await connectedClient(spotlight: spy)

        _ = try await client.callTool(name: "search_photos", arguments: ["camera": "apple iphone x"])

        #expect(
            spy.receivedQuery?.text
                == #"(kMDItemAcquisitionMake == "*apple iphone x*"c || kMDItemAcquisitionModel == "*apple iphone x*"c || (kMDItemAcquisitionMake == "*apple"c && kMDItemAcquisitionModel == "iphone x*"c) || (kMDItemAcquisitionMake == "*apple iphone"c && kMDItemAcquisitionModel == "x*"c))"#
        )
    }

    @Test(arguments: [
        (
            #"say "hi""#, #"say \"hi\""#,
            #" || (kMDItemAcquisitionMake == "*say"c && kMDItemAcquisitionModel == "\"hi\"*"c)"#
        ),
        (#"C:\temp"#, #"C:\\temp"#, ""),
        ("*.txt", #"\*.txt"#, ""),
        (#"\""#, #"\\\""#, ""),
    ])
    func `Quotes, backslashes and asterisks in the camera are matched literally`(
        camera: String, escapedCamera: String, joinClauses: String
    ) async throws {
        let spy = SpySpotlight()
        let client = try await connectedClient(spotlight: spy)

        _ = try await client.callTool(name: "search_photos", arguments: ["camera": .string(camera)])

        #expect(
            spy.receivedQuery?.text
                == #"(kMDItemAcquisitionMake == "*\#(escapedCamera)*"c || kMDItemAcquisitionModel == "*\#(escapedCamera)*"c\#(joinClauses))"#
        )
    }
    @Test(arguments: [
        (#"say "hi""#, #"say \"hi\""#),
        (#"C:\temp"#, #"C:\\temp"#),
        ("*.txt", #"\*.txt"#),
        (#"\""#, #"\\\""#),
    ])
    func `Quotes, backslashes and asterisks in the lens are matched literally`(lens: String, escapedLens: String) async throws {
        let spy = SpySpotlight()
        let client = try await connectedClient(spotlight: spy)

        _ = try await client.callTool(name: "search_photos", arguments: ["lens": .string(lens)])

        #expect(
            spy.receivedQuery?.text
                == #"kMDItemLensModel == "*\#(escapedLens)*"c"#
        )
    }

    @Test func `A lens matches photos whose lens model contains it, ignoring case`() async throws {
        let spy = SpySpotlight()
        let client = try await connectedClient(spotlight: spy)

        _ = try await client.callTool(name: "search_photos", arguments: ["lens": "xf16-80"])

        #expect(spy.receivedQuery?.text == #"kMDItemLensModel == "*xf16-80*"c"#)
    }

    @Test func `A camera and a lens match only photos that satisfy both`() async throws {
        let spy = SpySpotlight()
        let client = try await connectedClient(spotlight: spy)

        _ = try await client.callTool(name: "search_photos", arguments: ["camera": "x-t4", "lens": "xf16-80"])

        #expect(
            spy.receivedQuery?.text
                == #"(kMDItemAcquisitionMake == "*x-t4*"c || kMDItemAcquisitionModel == "*x-t4*"c) && kMDItemLensModel == "*xf16-80*"c"#
        )
    }

    @Test func `A search with neither camera nor lens is rejected as an error result`() async throws {
        let spy = SpySpotlight()
        let client = try await connectedClient(spotlight: spy)

        let (content, isError) = try await client.callTool(name: "search_photos", arguments: [:])

        #expect(isError == true)
        #expect(texts(in: content).first?.contains("at least one of camera or lens is required") == true)
    }

    @Test(arguments: [
        ("camera", Value.string(""), "camera cannot be empty"),
        ("camera", "   ", "camera cannot be empty"),
        ("camera", 42, "camera must be a string"),
        ("lens", "", "lens cannot be empty"),
        ("lens", "   ", "lens cannot be empty"),
        ("lens", 42, "lens must be a string"),
    ])
    func `A blank or non-string camera or lens is rejected as an error result`(
        argument: String,
        value: Value,
        message: String
    ) async throws {
        let client = try await connectedClient()

        let (content, isError) = try await client.callTool(name: "search_photos", arguments: [argument: value])

        #expect(isError == true)
        #expect(texts(in: content).first?.contains(message) == true)
    }

    @Test func `A photo carries its path, its camera's make and model, and its lens`() async throws {
        let spy = SpySpotlight(result: [
            SpotlightItem(
                path: "/Pictures/DSCF0001.RAF",
                attributes: [
                    "kMDItemAcquisitionMake": "FUJIFILM",
                    "kMDItemAcquisitionModel": "X-T4",
                    "kMDItemLensModel": "XF16-80mmF4 R OIS WR",
                ]
            )
        ])
        let client = try await connectedClient(spotlight: spy)

        let result = try await client.send(CallTool.request(.init(name: "search_photos", arguments: ["camera": "x-t4"]))).value

        #expect(
            result.structuredContent == [
                "photos": [
                    [
                        "path": "/Pictures/DSCF0001.RAF",
                        "camera": ["make": "FUJIFILM", "model": "X-T4"],
                        "lens": "XF16-80mmF4 R OIS WR",
                    ]
                ],
                "truncated": false,
            ]
        )
    }

    @Test func `A value Spotlight does not have is left out of the photo`() async throws {
        let spy = SpySpotlight(result: [
            SpotlightItem(
                path: "/Pictures/IMG_0001.HEIC",
                attributes: [
                    "kMDItemAcquisitionMake": "Apple",
                    "kMDItemAcquisitionModel": "iPhone 12 mini",
                ]
            ),
            SpotlightItem(
                path: "/Pictures/DSCF0002.RAF",
                attributes: [
                    "kMDItemAcquisitionModel": "X-T4",
                    "kMDItemLensModel": "XF16-80mmF4 R OIS WR",
                ]
            ),
        ])
        let client = try await connectedClient(spotlight: spy)

        let result = try await client.send(CallTool.request(.init(name: "search_photos", arguments: ["camera": "i"]))).value

        #expect(
            result.structuredContent == [
                "photos": [
                    [
                        "path": "/Pictures/IMG_0001.HEIC",
                        "camera": ["make": "Apple", "model": "iPhone 12 mini"],
                    ],
                    [
                        "path": "/Pictures/DSCF0002.RAF",
                        "camera": ["model": "X-T4"],
                        "lens": "XF16-80mmF4 R OIS WR",
                    ],
                ],
                "truncated": false,
            ]
        )
    }

    @Test func `A photo with only a make keeps it in its camera`() async throws {
        let spy = SpySpotlight(result: [
            SpotlightItem(path: "/Pictures/DSCF0003.JPG", attributes: ["kMDItemAcquisitionMake": "FUJIFILM"])
        ])
        let client = try await connectedClient(spotlight: spy)

        let result = try await client.send(CallTool.request(.init(name: "search_photos", arguments: ["camera": "fujifilm"]))).value

        #expect(
            result.structuredContent == [
                "photos": [
                    [
                        "path": "/Pictures/DSCF0003.JPG",
                        "camera": ["make": "FUJIFILM"],
                    ]
                ],
                "truncated": false,
            ]
        )
    }

    @Test func `More matching photos than limit returns limit photos with truncated true`() async throws {
        let spy = SpySpotlight(result: [
            SpotlightItem(path: "/Pictures/DSCF0001.RAF", attributes: ["kMDItemAcquisitionModel": "X-T4"]),
            SpotlightItem(path: "/Pictures/DSCF0002.RAF", attributes: ["kMDItemAcquisitionModel": "X-T4"]),
        ])
        let client = try await connectedClient(spotlight: spy)

        let result = try await client.send(
            CallTool.request(.init(name: "search_photos", arguments: ["camera": "x-t4", "limit": 1]))
        ).value

        #expect(spy.receivedLimit?.value == 1)
        #expect(
            result.structuredContent == [
                "photos": [
                    ["path": "/Pictures/DSCF0001.RAF", "camera": ["model": "X-T4"]]
                ],
                "truncated": true,
            ]
        )
    }

    @Test
    func `search_photos advertises unreadableFolders in its output schema, not required, each entry with path and fix`() async throws {
        let client = try await connectedClient()

        let (tools, _) = try await client.listTools()
        let schema = try #require(toolWithName(tools: tools, name: "search_photos")?.outputSchema?.objectValue)
        let unreadableFolders = try #require(schema["properties"]?.objectValue?["unreadableFolders"]?.objectValue)
        let item = try #require(unreadableFolders["items"]?.objectValue)
        let itemProperties = try #require(item["properties"]?.objectValue)
        let description = try #require(unreadableFolders["description"]?.stringValue)

        #expect(schema["required"] == ["photos", "truncated"])
        #expect(unreadableFolders["type"] == "array")
        #expect(item["type"] == "object")
        #expect(itemProperties["path"]?.objectValue?["type"] == "string")
        #expect(itemProperties["fix"]?.objectValue?["type"] == "string")
        #expect(item["required"] == ["path", "fix"])
        #expect(description.contains("missing from photos"))
    }

    @Test
    func
        `search_photos with ~/Downloads denied by privacy protection returns the photos Spotlight finds and one unreadableFolders entry with the Downloads path and the Files and Folders › Downloads fix`()
        async throws
    {
        let fileSystem = ScriptedFileSystem(failures: [
            "/Users/test/Downloads": .deniedByPrivacyProtection(path: "/Users/test/Downloads")
        ])
        let spy = SpySpotlight(result: [
            SpotlightItem(path: "/Users/test/Pictures/DSCF0001.RAF", attributes: ["kMDItemAcquisitionModel": "X-T4"])
        ])
        let client = try await connectedClient(spotlight: spy, fileSystem: fileSystem, home: "/Users/test")

        let result = try await client.send(CallTool.request(.init(name: "search_photos", arguments: ["camera": "x-t4"]))).value

        #expect(result.isError != true)
        #expect(
            result.structuredContent == [
                "photos": [
                    ["path": "/Users/test/Pictures/DSCF0001.RAF", "camera": ["model": "X-T4"]]
                ],
                "unreadableFolders": [
                    [
                        "path": "/Users/test/Downloads",
                        "fix":
                            "Allow access in System Settings › Privacy & Security › Files and Folders › Downloads, for oxus if it is listed there, otherwise the app that launched oxus",
                    ]
                ],
                "truncated": false,
            ])
    }

    @Test
    func
        `search_photos with all three protected folders denied returns three entries in Downloads, Documents, Desktop order, each naming its own setting`()
        async throws
    {
        let fileSystem = ScriptedFileSystem(failures: [
            "/Users/test/Desktop": .deniedByPrivacyProtection(path: "/Users/test/Desktop"),
            "/Users/test/Documents": .deniedByPrivacyProtection(path: "/Users/test/Documents"),
            "/Users/test/Downloads": .deniedByPrivacyProtection(path: "/Users/test/Downloads"),
        ])
        let client = try await connectedClient(fileSystem: fileSystem, home: "/Users/test")

        let result = try await client.send(CallTool.request(.init(name: "search_photos", arguments: ["camera": "x-t4"]))).value
        let entries = try #require(result.structuredContent?.objectValue?["unreadableFolders"]?.arrayValue)

        #expect(entries.map { $0.objectValue?["path"] } == ["/Users/test/Downloads", "/Users/test/Documents", "/Users/test/Desktop"])
        for (entry, protectedFolder) in zip(entries, ["Downloads", "Documents", "Desktop"]) {
            let fix = try #require(entry.objectValue?["fix"]?.stringValue)
            #expect(fix.contains("System Settings › Privacy & Security › Files and Folders › \(protectedFolder),"))
        }
    }

    @Test func `search_photos with all three protected folders readable returns no unreadableFolders key`() async throws {
        let client = try await connectedClient(fileSystem: ScriptedFileSystem(), home: "/Users/test")

        let result = try await client.send(CallTool.request(.init(name: "search_photos", arguments: ["camera": "x-t4"]))).value

        #expect(result.isError != true)
        #expect(result.structuredContent == ["photos": [], "truncated": false])
    }

    @Test(arguments: [
        FolderError.notFound(path: "/Users/test/Downloads"),
        FolderError.deniedByFilePermissions(path: "/Users/test/Downloads"),
        FolderError.unreadable(path: "/Users/test/Downloads", reason: "Input/output error"),
    ])
    func `For search_photos, a protected folder that is missing, lacks read permission or fails with another reason adds no entry`(
        failure: FolderError
    ) async throws {
        let fileSystem = ScriptedFileSystem(failures: ["/Users/test/Downloads": failure])
        let client = try await connectedClient(fileSystem: fileSystem, home: "/Users/test")

        let result = try await client.send(CallTool.request(.init(name: "search_photos", arguments: ["camera": "x-t4"]))).value

        #expect(result.isError != true)
        #expect(result.structuredContent == ["photos": [], "truncated": false])
    }

    @Test func `search_photos probes the protected folders before Spotlight runs the query`() async throws {
        let fileSystem = ScriptedFileSystem()
        let spotlight = CheckedPathsRecordingSpotlight(fileSystem: fileSystem)
        let client = try await connectedClient(spotlight: spotlight, fileSystem: fileSystem, home: "/Users/test")

        _ = try await client.send(CallTool.request(.init(name: "search_photos", arguments: ["camera": "x-t4"]))).value

        #expect(spotlight.checkedPathsWhenSearched == ["/Users/test/Downloads", "/Users/test/Documents", "/Users/test/Desktop"])
    }

    @Test(
        arguments: [
            [:],
            ["camera": ""],
            ["lens": 42],
            ["camera": "x-t4", "limit": 0],
        ] as [[String: Value]])
    func `A search_photos call with a rejected argument returns its error and probes no protected folder`(
        arguments: [String: Value]
    ) async throws {
        let fileSystem = ScriptedFileSystem()
        let client = try await connectedClient(fileSystem: fileSystem, home: "/Users/test")

        let result = try await client.send(CallTool.request(.init(name: "search_photos", arguments: arguments))).value

        #expect(result.isError == true)
        #expect(fileSystem.checkedPaths.isEmpty)
    }

    @Test func `search_photos returns a single text block that decodes to its structured content, including unreadableFolders`()
        async throws
    {
        let fileSystem = ScriptedFileSystem(failures: [
            "/Users/test/Downloads": .deniedByPrivacyProtection(path: "/Users/test/Downloads")
        ])
        let spy = SpySpotlight(result: [
            SpotlightItem(path: "/Users/test/Pictures/DSCF0001.RAF", attributes: ["kMDItemAcquisitionModel": "X-T4"])
        ])
        let client = try await connectedClient(spotlight: spy, fileSystem: fileSystem, home: "/Users/test")

        let result = try await client.send(CallTool.request(.init(name: "search_photos", arguments: ["camera": "x-t4"]))).value
        let text = try #require(texts(in: result.content).first)
        let mirrored = try JSONDecoder().decode(Value.self, from: Data(text.utf8))

        #expect(result.content.count == 1)
        #expect(result.structuredContent?.objectValue?["unreadableFolders"] != nil)
        #expect(mirrored == result.structuredContent)
    }
}
