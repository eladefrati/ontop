import Foundation
import Testing

/// `tools/build-commit.sh`, which the Makefile runs to stamp the built Info.plist.
struct BuildCommitTests {
    private static let script = URL(filePath: #filePath)
        .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        .appending(path: "tools/build-commit.sh")

    @discardableResult
    private func run(_ executable: String, _ arguments: [String], in directory: URL) throws -> String {
        let process = Process()
        process.executableURL = URL(filePath: executable)
        process.arguments = arguments
        process.currentDirectoryURL = directory
        let output = Pipe()
        process.standardOutput = output
        process.standardError = FileHandle.nullDevice
        try process.run()
        process.waitUntilExit()
        let data = output.fileHandleForReading.readDataToEndOfFile()
        return String(decoding: data, as: UTF8.self).trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func git(_ arguments: String..., in directory: URL) throws -> String {
        try run("/usr/bin/git", arguments, in: directory)
    }

    private func commit(_ directory: URL) throws -> String {
        try run("/bin/sh", [Self.script.path], in: directory)
    }

    /// A repo with one committed file; removed when the test ends.
    private func withRepo(_ body: (URL) throws -> Void) throws {
        let directory = FileManager.default.temporaryDirectory.appending(path: "ontop-build-commit-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        try git("init", "-q", in: directory)
        try Data("a\n".utf8).write(to: directory.appending(path: "a.txt"))
        try git("add", "a.txt", in: directory)
        try git("-c", "user.name=test", "-c", "user.email=test@example.com", "commit", "-q", "-m", "a", in: directory)
        try body(directory)
    }

    @Test func aCleanTreeGivesTheShortCommit() throws {
        try withRepo { directory in
            let head = try git("rev-parse", "--short", "HEAD", in: directory)
            #expect(try commit(directory) == head)
        }
    }

    @Test func aChangedFileMarksItDirty() throws {
        try withRepo { directory in
            try Data("b\n".utf8).write(to: directory.appending(path: "a.txt"))
            let head = try git("rev-parse", "--short", "HEAD", in: directory)
            #expect(try commit(directory) == head + "-dirty")
        }
    }

    @Test func anUntrackedFileMarksItDirty() throws {
        try withRepo { directory in
            try Data("c\n".utf8).write(to: directory.appending(path: "c.txt"))
            let head = try git("rev-parse", "--short", "HEAD", in: directory)
            #expect(try commit(directory) == head + "-dirty")
        }
    }

    @Test func outsideARepoItPrintsNothing() throws {
        let directory = FileManager.default.temporaryDirectory.appending(path: "ontop-build-commit-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        #expect(try commit(directory) == "")
    }
}
