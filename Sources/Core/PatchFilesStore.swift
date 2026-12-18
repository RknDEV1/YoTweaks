// SPDX-License-Identifier: GPL-3.0-only
// File and patch I/O adapted for YoTweaks' existing Hotd0g access layer.
// 3106 patch format/model references are credited in THIRD_PARTY_NOTICES.md.

import CryptoKit
import Darwin
import Foundation

// MARK: - Containers

enum ManagedContainerKind: String, Codable, Hashable {
    case application
    case appGroup
}

struct ManagedContainerDescriptor: Identifiable, Hashable, Codable {
    let identifier: String
    let displayName: String
    let rootPath: String
    let uuid: String
    let kind: ManagedContainerKind

    var id: String { identifier }
    var rootURL: URL { URL(fileURLWithPath: rootPath, isDirectory: true) }
    var kindLabel: String { kind == .appGroup ? "App Group" : "App Container" }
}

struct ManagedFileEntry: Identifiable, Hashable {
    let name: String
    let relativePath: String
    let isDirectory: Bool
    let isSymbolicLink: Bool
    let byteCount: Int64

    var id: String { relativePath }
    var sizeText: String {
        isDirectory ? "Folder" : ByteCountFormatter.string(fromByteCount: byteCount, countStyle: .file)
    }
}

enum PatchFilesError: LocalizedError {
    case access(String)
    case invalidPath
    case unsafeLink
    case notFound
    case notDirectory
    case notFile
    case alreadyExists
    case nameInvalid
    case tooLarge
    case operationFailed(String)
    case missingContainer(String)
    case recoveryRequired

    private var localizationKey: String {
        switch self {
        case .access: return "files.error.access"
        case .invalidPath: return "files.error.invalid_path"
        case .unsafeLink: return "files.error.unsafe_link"
        case .notFound: return "files.error.not_found"
        case .notDirectory: return "files.error.not_directory"
        case .notFile: return "files.error.not_file"
        case .alreadyExists: return "files.error.already_exists"
        case .nameInvalid: return "files.error.name_invalid"
        case .tooLarge: return "files.error.too_large"
        case .operationFailed: return "files.error.operation_failed"
        case .missingContainer: return "files.error.container_missing"
        case .recoveryRequired: return "files.error.recovery_required"
        }
    }

    var errorDescription: String? {
        let message = String(localized: String.LocalizationValue(localizationKey))
        switch self {
        case .access(let detail), .operationFailed(let detail): return String(format: message, detail)
        case .missingContainer(let identifier): return String(format: message, identifier)
        default: return message
        }
    }
}

enum PatchContainerStore {
    static let applicationRoot = "/private/var/mobile/Containers/Data/Application"
    static let appGroupRoot = "/private/var/mobile/Containers/Shared/AppGroup"
    private static let metadataName = ".com.apple.mobile_container_manager.metadata.plist"
    private static let maximumContainersPerRoot = 8_192

    static func discover() throws -> [ManagedContainerDescriptor] {
        var results: [ManagedContainerDescriptor] = []
        results += try discover(root: applicationRoot, kind: .application)
        do { results += try discover(root: appGroupRoot, kind: .appGroup) }
        catch { YoTweaksLog.shared.append("[files] App Group scan unavailable: \(error.localizedDescription)") }
        return results.sorted {
            if $0.kind != $1.kind { return $0.kind == .application }
            return $0.displayName.localizedCaseInsensitiveCompare($1.displayName) == .orderedAscending
        }
    }

    static func resolve(_ identifier: String) throws -> ManagedContainerDescriptor {
        guard let match = try discover().first(where: { $0.identifier == identifier }) else {
            throw PatchFilesError.missingContainer(identifier)
        }
        return match
    }

    private static func discover(root: String, kind: ManagedContainerKind) throws -> [ManagedContainerDescriptor] {
        do { try Hotd0g.grant(root) }
        catch { throw PatchFilesError.access(error.localizedDescription) }
        let names: [String]
        do { names = try FileManager.default.contentsOfDirectory(atPath: root).prefix(maximumContainersPerRoot).map { $0 } }
        catch { throw PatchFilesError.access(error.localizedDescription) }

        var found: [ManagedContainerDescriptor] = []
        for name in names {
            guard UUID(uuidString: name) != nil else { continue }
            let path = root + "/" + name
            guard let rootStat = statPath(path), (rootStat.st_mode & S_IFMT) == S_IFDIR else { continue }
            do { try Hotd0g.grant(path) } catch { continue }
            let metadataPath = path + "/" + metadataName
            guard let bytes = (try? Hotd0g.readOptional(metadataPath)) ?? nil,
                  bytes.count <= 2 * 1_024 * 1_024,
                  let plist = try? PropertyListSerialization.propertyList(from: bytes, options: [], format: nil) as? [String: Any],
                  let identifier = plist["MCMMetadataIdentifier"] as? String,
                  validIdentifier(identifier, kind: kind) else { continue }
            let display = kind == .appGroup ? identifier : IconThemeStore.friendlyName(for: identifier)
            found.append(ManagedContainerDescriptor(
                identifier: identifier,
                displayName: display,
                rootPath: URL(fileURLWithPath: path).standardizedFileURL.path,
                uuid: name,
                kind: kind
            ))
        }
        return found
    }

    private static func validIdentifier(_ value: String, kind: ManagedContainerKind) -> Bool {
        if kind == .appGroup {
            guard value.hasPrefix("group.") else { return false }
        } else if value.hasPrefix("group.") || value.hasPrefix("systemgroup.") {
            return false
        }
        return (try? PatchPathValidator.canonicalBundleIdentifier(value)) == value
    }

    static func verifyCurrent(_ descriptor: ManagedContainerDescriptor) throws -> ManagedContainerDescriptor {
        let latest = try resolve(descriptor.identifier)
        guard latest.kind == descriptor.kind,
              latest.uuid == descriptor.uuid,
              canonical(latest.rootPath) == canonical(descriptor.rootPath) else {
            throw PatchFilesError.missingContainer(descriptor.identifier)
        }
        return latest
    }

    static func canonical(_ path: String) -> String {
        var value = URL(fileURLWithPath: path).standardizedFileURL.path
        if value == "/var" || value.hasPrefix("/var/") { value = "/private" + value }
        return value
    }
}

// MARK: - Safe file operations

enum ContainerFileStore {
    static let maximumImportBytes = 256 * 1_024 * 1_024
    static let maximumTreeBytes: Int64 = 512 * 1_024 * 1_024
    private static let maximumNameBytes = 255

    /// Reads a Files/provider URL without trusting its reported size or
    /// allowing an unbounded Data(contentsOf:) allocation.
    static func readExternal(_ url: URL, limit: Int) throws -> Data {
        let access = url.startAccessingSecurityScopedResource()
        defer { if access { url.stopAccessingSecurityScopedResource() } }
        let values = try url.resourceValues(forKeys: [.isDirectoryKey])
        guard values.isDirectory != true else { throw PatchFilesError.notFile }
        let handle = try FileHandle(forReadingFrom: url)
        defer { try? handle.close() }
        var output = Data()
        while let chunk = try handle.read(upToCount: min(1_048_576, limit - output.count + 1)), !chunk.isEmpty {
            output.append(chunk)
            if output.count > limit { throw PatchFilesError.tooLarge }
        }
        return output
    }

    static func list(_ descriptor: ManagedContainerDescriptor, relativeDirectory: String) throws -> [ManagedFileEntry] {
        let current = try PatchContainerStore.verifyCurrent(descriptor)
        let directory = try resolve(relativeDirectory, in: current, allowRoot: true)
        guard let directoryStat = statPath(directory.path) else { throw PatchFilesError.notFound }
        guard (directoryStat.st_mode & S_IFMT) == S_IFDIR else { throw PatchFilesError.notDirectory }
        do { try Hotd0g.grant(directory.path) }
        catch { throw PatchFilesError.access(error.localizedDescription) }
        let names: [String]
        do { names = try FileManager.default.contentsOfDirectory(atPath: directory.path) }
        catch { throw PatchFilesError.operationFailed(error.localizedDescription) }
        return names.compactMap { name in
            guard let childRelative = try? join(relativeDirectory, name),
                  let child = try? resolve(childRelative, in: current, allowRoot: false),
                  let st = statPath(child.path) else { return nil }
            let type = st.st_mode & S_IFMT
            return ManagedFileEntry(
                name: name,
                relativePath: childRelative,
                isDirectory: type == S_IFDIR,
                isSymbolicLink: type == S_IFLNK,
                byteCount: type == S_IFREG ? Int64(st.st_size) : 0
            )
        }.sorted {
            if $0.isDirectory != $1.isDirectory { return $0.isDirectory }
            return $0.name.localizedStandardCompare($1.name) == .orderedAscending
        }
    }

    static func read(_ descriptor: ManagedContainerDescriptor, relativePath: String, limit: Int = maximumImportBytes) throws -> Data {
        let current = try PatchContainerStore.verifyCurrent(descriptor)
        let target = try resolve(relativePath, in: current, allowRoot: false)
        try validateExistingPath(relativePath, under: current, allowMissingLeaf: false)
        guard let st = statPath(target.path), (st.st_mode & S_IFMT) == S_IFREG else {
            throw PatchFilesError.notFile
        }
        guard st.st_size >= 0, st.st_size <= limit else { throw PatchFilesError.tooLarge }
        do { try Hotd0g.grant(target.deletingLastPathComponent().path) }
        catch { throw PatchFilesError.access(error.localizedDescription) }
        guard let data = try Hotd0g.readOptional(target.path) else { throw PatchFilesError.notFound }
        return data
    }

    static func createFolder(_ descriptor: ManagedContainerDescriptor, in relativeDirectory: String, name rawName: String) throws {
        let name = try validatedName(rawName)
        let current = try PatchContainerStore.verifyCurrent(descriptor)
        let parent = try resolve(relativeDirectory, in: current, allowRoot: true)
        try validateExistingPath(relativeDirectory, under: current, allowMissingLeaf: false)
        guard isDirectory(parent.path) else { throw PatchFilesError.notDirectory }
        let destination = parent.appendingPathComponent(name, isDirectory: true)
        guard statPath(destination.path) == nil else { throw PatchFilesError.alreadyExists }
        do { try Hotd0g.grant(parent.path) } catch { throw PatchFilesError.access(error.localizedDescription) }
        guard mkdir(destination.path, 0o755) == 0 else { throw PatchFilesError.operationFailed(String(cString: strerror(errno))) }
    }

    static func importData(_ data: Data, named rawName: String, into relativeDirectory: String, descriptor: ManagedContainerDescriptor) throws {
        guard data.count <= maximumImportBytes else { throw PatchFilesError.tooLarge }
        let name = try validatedName(rawName)
        let current = try PatchContainerStore.verifyCurrent(descriptor)
        let parent = try resolve(relativeDirectory, in: current, allowRoot: true)
        try validateExistingPath(relativeDirectory, under: current, allowMissingLeaf: false)
        guard isDirectory(parent.path) else { throw PatchFilesError.notDirectory }
        let target = parent.appendingPathComponent(name, isDirectory: false)
        guard statPath(target.path) == nil else { throw PatchFilesError.alreadyExists }
        try createExclusiveFile(at: target.path, data: data)
        guard let check = try Hotd0g.readOptional(target.path), digest(check) == digest(data) else {
            try? Hotd0g.remove(target.path)
            throw PatchFilesError.operationFailed("a verificação pós-escrita falhou")
        }
    }

    static func rename(_ descriptor: ManagedContainerDescriptor, relativePath: String, to rawName: String) throws -> String {
        let name = try validatedName(rawName)
        let current = try PatchContainerStore.verifyCurrent(descriptor)
        let source = try resolve(relativePath, in: current, allowRoot: false)
        try validateExistingPath(relativePath, under: current, allowMissingLeaf: false)
        guard let st = statPath(source.path), (st.st_mode & S_IFMT) != S_IFLNK else { throw PatchFilesError.unsafeLink }
        let parent = source.deletingLastPathComponent()
        let dest = parent.appendingPathComponent(name, isDirectory: (st.st_mode & S_IFMT) == S_IFDIR)
        if source.path == dest.path { return relativePath }
        guard statPath(dest.path) == nil else { throw PatchFilesError.alreadyExists }
        try FileOperationBackupStore.createSnapshot(container: current, relativePath: relativePath, operation: "Rename")
        do { try Hotd0g.grant(parent.path) } catch { throw PatchFilesError.access(error.localizedDescription) }
        guard renameatx_np(AT_FDCWD, source.path, AT_FDCWD, dest.path, UInt32(RENAME_EXCL)) == 0 else {
            throw PatchFilesError.operationFailed(String(cString: strerror(errno)))
        }
        let parentRelative = (relativePath as NSString).deletingLastPathComponent
        return try join(parentRelative == "." ? "" : parentRelative, name)
    }

    static func delete(_ descriptor: ManagedContainerDescriptor, relativePath: String) throws {
        let current = try PatchContainerStore.verifyCurrent(descriptor)
        let target = try resolve(relativePath, in: current, allowRoot: false)
        try validateExistingPath(relativePath, under: current, allowMissingLeaf: false)
        try FileOperationBackupStore.createSnapshot(container: current, relativePath: relativePath, operation: "Delete")
        try removeTree(target.path)
    }

    static func copyOrMove(
        from sourceDescriptor: ManagedContainerDescriptor,
        relativePath: String,
        to destinationDescriptor: ManagedContainerDescriptor,
        relativeDirectory: String,
        move: Bool
    ) throws {
        let sourceContainer = try PatchContainerStore.verifyCurrent(sourceDescriptor)
        let destinationContainer = try PatchContainerStore.verifyCurrent(destinationDescriptor)
        let source = try resolve(relativePath, in: sourceContainer, allowRoot: false)
        let destinationDir = try resolve(relativeDirectory, in: destinationContainer, allowRoot: true)
        try validateExistingPath(relativePath, under: sourceContainer, allowMissingLeaf: false)
        try validateExistingPath(relativeDirectory, under: destinationContainer, allowMissingLeaf: false)
        guard isDirectory(destinationDir.path) else { throw PatchFilesError.notDirectory }
        let destination = destinationDir.appendingPathComponent(source.lastPathComponent)
        guard statPath(destination.path) == nil else { throw PatchFilesError.alreadyExists }
        if isDirectory(source.path),
           (destination.path == source.path || destination.path.hasPrefix(source.path + "/")) {
            throw PatchFilesError.invalidPath
        }
        var copiedBytes: Int64 = 0
        try copyTree(source.path, to: destination.path, byteCount: &copiedBytes)
        guard move else { return }
        do {
            try FileOperationBackupStore.createSnapshot(container: sourceContainer, relativePath: relativePath, operation: "Move")
            try removeTree(source.path)
        }
        catch {
            try? removeTree(destination.path)
            throw error
        }
    }

    static func resolve(_ relativePath: String, in descriptor: ManagedContainerDescriptor, allowRoot: Bool) throws -> URL {
        let root = URL(fileURLWithPath: PatchContainerStore.canonical(descriptor.rootPath), isDirectory: true).standardizedFileURL
        let path: String
        if relativePath.isEmpty { path = root.path }
        else {
            let canonical = try PatchPathValidator.canonicalRelativePath(relativePath)
            path = root.appendingPathComponent(canonical, isDirectory: false).standardizedFileURL.path
        }
        guard allowRoot ? path == root.path || path.hasPrefix(root.path + "/") : path.hasPrefix(root.path + "/") else {
            throw PatchFilesError.invalidPath
        }
        return URL(fileURLWithPath: path)
    }

    static func validateExistingPath(_ relativePath: String, under descriptor: ManagedContainerDescriptor, allowMissingLeaf: Bool) throws {
        let target = try resolve(relativePath, in: descriptor, allowRoot: true)
        guard target.path == descriptor.rootPath || target.path.hasPrefix(descriptor.rootPath + "/") else { throw PatchFilesError.invalidPath }
        var cursor = descriptor.rootPath
        guard let rootStat = statPath(cursor), (rootStat.st_mode & S_IFMT) == S_IFDIR else { throw PatchFilesError.notFound }
        let pieces = relativePath.isEmpty ? [] : try PatchPathValidator.canonicalRelativePath(relativePath).split(separator: "/").map(String.init)
        for (index, piece) in pieces.enumerated() {
            cursor += "/" + piece
            guard let st = statPath(cursor) else {
                if allowMissingLeaf && index == pieces.count - 1 { return }
                throw PatchFilesError.notFound
            }
            let kind = st.st_mode & S_IFMT
            guard kind != S_IFLNK else { throw PatchFilesError.unsafeLink }
            if index < pieces.count - 1 && kind != S_IFDIR { throw PatchFilesError.notDirectory }
            if index == pieces.count - 1 && kind != S_IFDIR && kind != S_IFREG { throw PatchFilesError.unsafeLink }
        }
    }

    static func validatedName(_ raw: String) throws -> String {
        let name = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty, name != ".", name != "..", !name.contains("/"), !name.contains("\\"),
              name.utf8.count <= maximumNameBytes,
              !name.unicodeScalars.contains(where: CharacterSet.controlCharacters.contains) else {
            throw PatchFilesError.nameInvalid
        }
        return name
    }

    static func writeExistingOrCreate(_ data: Data, to path: String) throws {
        if let st = statPath(path) {
            guard (st.st_mode & S_IFMT) == S_IFREG else { throw PatchFilesError.unsafeLink }
            try Hotd0g.write(path, data)
        } else {
            try createExclusiveFile(at: path, data: data)
        }
    }

    static func createExclusiveFile(at path: String, data: Data) throws {
        let parent = (path as NSString).deletingLastPathComponent
        try Hotd0g.grant(parent)
        let descriptor = open(path, O_WRONLY | O_CREAT | O_EXCL | O_NOFOLLOW, 0o644)
        guard descriptor >= 0 else {
            if errno == EEXIST { throw PatchFilesError.alreadyExists }
            throw PatchFilesError.operationFailed(String(cString: strerror(errno)))
        }
        var completed = true
        var writeError: Int32 = 0
        data.withUnsafeBytes { buffer in
            var remaining = buffer.count
            var address = buffer.baseAddress
            while remaining > 0 {
                let written = Darwin.write(descriptor, address, remaining)
                if written < 0 && errno == EINTR { continue }
                if written <= 0 { completed = false; writeError = errno; break }
                remaining -= written
                address = address?.advanced(by: written)
            }
        }
        if completed && fsync(descriptor) != 0 { completed = false; writeError = errno }
        let closeResult = close(descriptor)
        if closeResult != 0 && completed { completed = false; writeError = errno }
        guard completed else {
            try? Hotd0g.remove(path)
            throw PatchFilesError.operationFailed(String(cString: strerror(writeError == 0 ? EIO : writeError)))
        }
    }

    private static func join(_ parent: String, _ name: String) throws -> String {
        let safe = try validatedName(name)
        return parent.isEmpty ? safe : parent + "/" + safe
    }

    private static func isDirectory(_ path: String) -> Bool {
        guard let st = statPath(path) else { return false }
        return (st.st_mode & S_IFMT) == S_IFDIR
    }

    private static func copyTree(_ source: String, to destination: String, byteCount: inout Int64, depth: Int = 0) throws {
        guard depth < 128 else { throw PatchFilesError.tooLarge }
        guard let st = statPath(source) else { throw PatchFilesError.notFound }
        let type = st.st_mode & S_IFMT
        guard type != S_IFLNK else { throw PatchFilesError.unsafeLink }
        if type == S_IFDIR {
            try Hotd0g.grant((destination as NSString).deletingLastPathComponent)
            guard mkdir(destination, 0o755) == 0 else { throw PatchFilesError.operationFailed(String(cString: strerror(errno))) }
            do {
                try Hotd0g.grant(source)
                let names = try FileManager.default.contentsOfDirectory(atPath: source)
                for name in names {
                    let childSource = source + "/" + name
                    let childDestination = destination + "/" + name
                    try copyTree(childSource, to: childDestination, byteCount: &byteCount, depth: depth + 1)
                }
            } catch {
                try? removeTree(destination)
                throw error
            }
        } else if type == S_IFREG {
            let parent = (destination as NSString).deletingLastPathComponent
            guard st.st_size >= 0, Int64(st.st_size) <= maximumTreeBytes - byteCount else { throw PatchFilesError.tooLarge }
            try Hotd0g.grant(source)
            guard let data = try Hotd0g.readOptional(source), Int64(data.count) <= maximumTreeBytes - byteCount else { throw PatchFilesError.tooLarge }
            try createExclusiveFile(at: destination, data: data)
            byteCount += Int64(data.count)
            do {
                try Hotd0g.grant(parent)
                guard let copied = try Hotd0g.readOptional(destination), digest(copied) == digest(data) else {
                    throw PatchFilesError.operationFailed("a cópia não passou na verificação")
                }
            } catch {
                try? Hotd0g.remove(destination)
                throw error
            }
        } else {
            throw PatchFilesError.unsafeLink
        }
    }

    static func removeTree(_ path: String, depth: Int = 0) throws {
        guard depth < 128 else { throw PatchFilesError.tooLarge }
        guard let st = statPath(path) else { return }
        let type = st.st_mode & S_IFMT
        guard type != S_IFLNK else { throw PatchFilesError.unsafeLink }
        if type == S_IFDIR {
            do { try Hotd0g.grant(path) } catch { throw PatchFilesError.access(error.localizedDescription) }
            let names = try FileManager.default.contentsOfDirectory(atPath: path)
            for name in names { try removeTree(path + "/" + name, depth: depth + 1) }
            guard rmdir(path) == 0 else { throw PatchFilesError.operationFailed(String(cString: strerror(errno))) }
        } else if type == S_IFREG {
            try Hotd0g.remove(path)
        } else {
            throw PatchFilesError.unsafeLink
        }
    }
}

struct FileOperationBackupRecord: Codable, Identifiable, Hashable {
    let id: UUID
    let createdAt: Date
    let operation: String
    let identifier: String
    let containerUUID: String
    let containerKind: ManagedContainerKind
    let relativePath: String
    let isDirectory: Bool
    let byteCount: Int64

    var displayPath: String { "\(identifier)/\(relativePath)" }
}

enum FileOperationBackupStore {
    static let maximumSnapshotBytes: Int64 = 512 * 1_024 * 1_024

    static var root: URL {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("YoTweaks/FileBackups", isDirectory: true)
    }

    static func records() -> [FileOperationBackupRecord] {
        guard let directories = try? FileManager.default.contentsOfDirectory(
            at: root, includingPropertiesForKeys: [.isDirectoryKey], options: [.skipsHiddenFiles]
        ) else { return [] }
        return directories.compactMap { directory in
            guard let data = try? Data(contentsOf: directory.appendingPathComponent("record.plist")),
                  let record = try? PropertyListDecoder().decode(FileOperationBackupRecord.self, from: data),
                  directory.lastPathComponent == record.id.uuidString else { return nil }
            return record
        }.sorted { $0.createdAt > $1.createdAt }
    }

    @discardableResult
    static func createSnapshot(
        container: ManagedContainerDescriptor,
        relativePath: String,
        operation: String
    ) throws -> FileOperationBackupRecord {
        let current = try PatchContainerStore.verifyCurrent(container)
        let source = try ContainerFileStore.resolve(relativePath, in: current, allowRoot: false)
        try ContainerFileStore.validateExistingPath(relativePath, under: current, allowMissingLeaf: false)
        guard let sourceStat = statPath(source.path) else { throw PatchFilesError.notFound }
        let sourceType = sourceStat.st_mode & S_IFMT
        guard sourceType == S_IFDIR || sourceType == S_IFREG else { throw PatchFilesError.unsafeLink }
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        let id = UUID()
        let directory = root.appendingPathComponent(id.uuidString, isDirectory: true)
        let payload = directory.appendingPathComponent("payload", isDirectory: sourceType == S_IFDIR)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: false)
        var bytes: Int64 = 0
        do {
            try copyOut(source.path, to: payload, byteCount: &bytes)
            let record = FileOperationBackupRecord(
                id: id, createdAt: Date(), operation: operation,
                identifier: current.identifier, containerUUID: current.uuid,
                containerKind: current.kind, relativePath: relativePath,
                isDirectory: sourceType == S_IFDIR, byteCount: bytes
            )
            let encoder = PropertyListEncoder()
            encoder.outputFormat = .binary
            try encoder.encode(record).write(to: directory.appendingPathComponent("record.plist"), options: .atomic)
            return record
        } catch {
            try? FileManager.default.removeItem(at: directory)
            throw error
        }
    }

    static func restore(_ id: UUID, overwrite: Bool = false) throws {
        guard let record = records().first(where: { $0.id == id }) else { throw PatchFilesError.notFound }
        guard record.byteCount >= 0, record.byteCount <= maximumSnapshotBytes else { throw PatchFilesError.operationFailed("o tamanho registrado do backup é inválido") }
        guard let descriptor = try PatchContainerStore.discover().first(where: {
            $0.identifier == record.identifier && $0.uuid == record.containerUUID && $0.kind == record.containerKind
        }) else { throw PatchFilesError.missingContainer(record.identifier) }
        let target = try ContainerFileStore.resolve(record.relativePath, in: descriptor, allowRoot: false)
        let parentRelative = (record.relativePath as NSString).deletingLastPathComponent
        try ContainerFileStore.validateExistingPath(parentRelative == "." ? "" : parentRelative, under: descriptor, allowMissingLeaf: false)
        try ContainerFileStore.validateExistingPath(record.relativePath, under: descriptor, allowMissingLeaf: true)
        if statPath(target.path) != nil {
            guard overwrite else { throw PatchFilesError.alreadyExists }
            try createSnapshot(container: descriptor, relativePath: record.relativePath, operation: "Before restore")
            try ContainerFileStore.removeTree(target.path)
        }
        let payload = root.appendingPathComponent(id.uuidString, isDirectory: true).appendingPathComponent("payload")
        var written: Int64 = 0
        do {
            try copyIn(payload, to: target, byteCount: &written)
            guard written == record.byteCount else { throw PatchFilesError.operationFailed("o backup não passou na verificação de tamanho") }
        } catch {
            try? ContainerFileStore.removeTree(target.path)
            throw error
        }
    }

    private static func copyOut(_ source: String, to destination: URL, byteCount: inout Int64, depth: Int = 0) throws {
        guard depth < 128 else { throw PatchFilesError.tooLarge }
        guard let sourceStat = statPath(source) else { throw PatchFilesError.notFound }
        let type = sourceStat.st_mode & S_IFMT
        guard type != S_IFLNK else { throw PatchFilesError.unsafeLink }
        if type == S_IFDIR {
            try FileManager.default.createDirectory(at: destination, withIntermediateDirectories: false)
            try Hotd0g.grant(source)
            for name in try FileManager.default.contentsOfDirectory(atPath: source) {
                let safeName = try ContainerFileStore.validatedName(name)
                try copyOut(source + "/" + safeName, to: destination.appendingPathComponent(safeName), byteCount: &byteCount, depth: depth + 1)
            }
        } else if type == S_IFREG {
            guard sourceStat.st_size >= 0, Int64(sourceStat.st_size) <= maximumSnapshotBytes - byteCount else { throw PatchFilesError.tooLarge }
            try Hotd0g.grant((source as NSString).deletingLastPathComponent)
            guard let data = try Hotd0g.readOptional(source), Int64(data.count) <= maximumSnapshotBytes - byteCount else { throw PatchFilesError.tooLarge }
            try data.write(to: destination, options: .atomic)
            byteCount += Int64(data.count)
        } else { throw PatchFilesError.unsafeLink }
    }

    private static func copyIn(_ source: URL, to destination: URL, byteCount: inout Int64, depth: Int = 0) throws {
        guard depth < 128 else { throw PatchFilesError.tooLarge }
        var sourceStat = stat()
        guard lstat(source.path, &sourceStat) == 0 else { throw PatchFilesError.notFound }
        let type = sourceStat.st_mode & S_IFMT
        guard type != S_IFLNK else { throw PatchFilesError.unsafeLink }
        if type == S_IFDIR {
            try Hotd0g.grant(destination.deletingLastPathComponent().path)
            guard mkdir(destination.path, 0o755) == 0 else { throw PatchFilesError.operationFailed(String(cString: strerror(errno))) }
            for name in try FileManager.default.contentsOfDirectory(atPath: source.path) {
                let safeName = try ContainerFileStore.validatedName(name)
                try copyIn(source.appendingPathComponent(safeName), to: destination.appendingPathComponent(safeName), byteCount: &byteCount, depth: depth + 1)
            }
        } else if type == S_IFREG {
            guard sourceStat.st_size >= 0, Int64(sourceStat.st_size) <= maximumSnapshotBytes - byteCount else { throw PatchFilesError.tooLarge }
            let data = try Data(contentsOf: source, options: [.mappedIfSafe])
            guard Int64(data.count) <= maximumSnapshotBytes - byteCount else { throw PatchFilesError.tooLarge }
            try ContainerFileStore.createExclusiveFile(at: destination.path, data: data)
            guard let check = try Hotd0g.readOptional(destination.path), digest(check) == digest(data) else {
                throw PatchFilesError.operationFailed("a restauração não passou na verificação")
            }
            byteCount += Int64(data.count)
        } else { throw PatchFilesError.unsafeLink }
    }
}

// MARK: - Local package library

enum PatchPackageLibrary {
    static let maximumPackageBytes = 128 * 1_024 * 1_024

    static var directory: URL {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("YoTweaks/PatchPackages", isDirectory: true)
    }

    static func ensureDirectory() throws {
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    }

    static func importPackage(data: Data, filename: String) throws -> URL {
        guard data.count <= maximumPackageBytes else { throw PatchFilesError.tooLarge }
        let ext = URL(fileURLWithPath: filename).pathExtension.lowercased()
        guard ext == "3105" || ext == "3106" else { throw PatchPackageError.unsupportedFormat }
        _ = try PatchPackageCodec.inspect(data)
        try ensureDirectory()
        let safeName = filename.replacingOccurrences(of: "/", with: "_")
        var destination = directory.appendingPathComponent(safeName)
        if FileManager.default.fileExists(atPath: destination.path) {
            destination = directory.appendingPathComponent("\(UUID().uuidString).\(ext)")
        }
        try data.write(to: destination, options: .atomic)
        return destination
    }

    static func packages() -> [URL] {
        guard let urls = try? FileManager.default.contentsOfDirectory(
            at: directory, includingPropertiesForKeys: [.fileSizeKey, .contentModificationDateKey],
            options: [.skipsHiddenFiles]
        ) else { return [] }
        return urls.filter { ["3105", "3106"].contains($0.pathExtension.lowercased()) }
            .sorted { $0.lastPathComponent.localizedCaseInsensitiveCompare($1.lastPathComponent) == .orderedAscending }
    }

    static func read(_ url: URL) throws -> Data {
        try ContainerFileStore.readExternal(url, limit: maximumPackageBytes)
    }
}

// MARK: - Journaled patch transactions

enum PatchTransactionStatus: String, Codable {
    case prepared
    case applied
    case rolledBack
    case restored
    case recoveryNeeded
}

struct PatchTransactionEntry: Codable, Identifiable {
    let id: UUID
    let bundleID: String
    let relativePath: String
    let containerUUID: String
    let originalExisted: Bool
    let backupFilename: String?
    let originalDigest: Data?
    let appliedDigest: Data
}

struct PatchTransactionRecord: Codable, Identifiable {
    let id: UUID
    let projectID: UUID
    let projectName: String
    let createdAt: Date
    var status: PatchTransactionStatus
    var completedWrites: Int
    var inProgressIndex: Int?
    let entries: [PatchTransactionEntry]
}

enum PatchTransactionStore {
    private static let transactionLock = NSLock()

    static var root: URL {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("YoTweaks/PatchBackups", isDirectory: true)
    }

    static func transactions() -> [PatchTransactionRecord] {
        guard let dirs = try? FileManager.default.contentsOfDirectory(
            at: root, includingPropertiesForKeys: [.isDirectoryKey], options: [.skipsHiddenFiles]
        ) else { return [] }
        return dirs.compactMap { dir in
            let url = dir.appendingPathComponent("journal.plist")
            guard let data = try? Data(contentsOf: url),
                  let value = try? PropertyListDecoder().decode(PatchTransactionRecord.self, from: data) else { return nil }
            return value
        }.sorted { $0.createdAt > $1.createdAt }
    }

    static func apply(_ project: PatchProject) throws -> PatchTransactionRecord {
        transactionLock.lock()
        defer { transactionLock.unlock() }
        try PatchPackageCodec.validate(project)
        // Never silently apply a schema outside the verified replacement model.
        guard project.sourceSchemaVersion.map({
            PatchPackageCodec.supportsReplacementApplication(schemaVersion: $0)
        }) ?? true else {
            throw PatchPackageError.unsupportedVersion
        }
        guard !project.rules.isEmpty else { throw PatchPackageError.invalidProject }
        let descriptors = try PatchContainerStore.discover()
        let byID = Dictionary(uniqueKeysWithValues: descriptors.map { ($0.identifier, $0) })
        let activeTargets = Set(transactions().filter { $0.status == .applied || $0.status == .prepared || $0.status == .recoveryNeeded }
            .flatMap { $0.entries.map { $0.bundleID + "\0" + $0.relativePath } })

        var seen = Set<String>()
        var staged: [(PatchRule, ManagedContainerDescriptor, URL, Data?)] = []
        var originalBytes: Int64 = 0
        var replacementBytes: Int64 = 0
        for rule in project.rules {
            let key = rule.bundleID + "\0" + rule.relativePath
            guard seen.insert(key).inserted, !activeTargets.contains(key) else { throw PatchPackageError.duplicateTarget }
            guard Int64(rule.replacementData.count) <= Int64(PatchPackageLibrary.maximumPackageBytes) - replacementBytes else {
                throw PatchFilesError.tooLarge
            }
            replacementBytes += Int64(rule.replacementData.count)
            guard let descriptor = byID[rule.bundleID] else { throw PatchPackageError.targetAppUnavailable(rule.bundleID) }
            let path = try PatchPathValidator.canonicalRelativePath(rule.relativePath)
            let target = try ContainerFileStore.resolve(path, in: descriptor, allowRoot: false)
            let parentRelative = (path as NSString).deletingLastPathComponent
            try ContainerFileStore.validateExistingPath(parentRelative == "." ? "" : parentRelative, under: descriptor, allowMissingLeaf: false)
            try ContainerFileStore.validateExistingPath(path, under: descriptor, allowMissingLeaf: true)
            do { try Hotd0g.grant(target.deletingLastPathComponent().path) }
            catch { throw PatchFilesError.access(error.localizedDescription) }
            let original = try Hotd0g.readOptional(target.path)
            if let original, original.count > ContainerFileStore.maximumImportBytes { throw PatchFilesError.tooLarge }
            if let original {
                guard Int64(original.count) <= FileOperationBackupStore.maximumSnapshotBytes - originalBytes else {
                    throw PatchFilesError.tooLarge
                }
                originalBytes += Int64(original.count)
            }
            staged.append((rule, descriptor, target, original))
        }

        let transactionID = UUID()
        let transactionDirectory = root.appendingPathComponent(transactionID.uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: transactionDirectory, withIntermediateDirectories: true)
        var entries: [PatchTransactionEntry] = []
        do {
            for (rule, descriptor, _, original) in staged {
                let backupName = original == nil ? nil : "\(rule.id.uuidString).original"
                if let original, let backupName {
                    try original.write(to: transactionDirectory.appendingPathComponent(backupName), options: .atomic)
                }
                entries.append(PatchTransactionEntry(
                    id: rule.id,
                    bundleID: rule.bundleID,
                    relativePath: rule.relativePath,
                    containerUUID: descriptor.uuid,
                    originalExisted: original != nil,
                    backupFilename: backupName,
                    originalDigest: original.map(digest),
                    appliedDigest: digest(rule.replacementData)
                ))
            }
        } catch {
            try? FileManager.default.removeItem(at: transactionDirectory)
            throw error
        }
        var record = PatchTransactionRecord(
            id: transactionID, projectID: project.id, projectName: project.name,
            createdAt: Date(), status: .prepared, completedWrites: 0, inProgressIndex: nil, entries: entries
        )
        do { try save(record, to: transactionDirectory) }
        catch {
            try? FileManager.default.removeItem(at: transactionDirectory)
            throw error
        }

        var attemptedWrites = 0
        do {
            for (index, (rule, descriptor, target, _)) in staged.enumerated() {
                _ = try PatchContainerStore.verifyCurrent(descriptor)
                let entry = entries[index]
                let current = try Hotd0g.readOptional(target.path)
                if let current {
                    guard entry.originalExisted, entry.originalDigest == digest(current) else {
                        throw PatchPackageError.restoreTargetsChanged([rule.bundleID + "/" + rule.relativePath])
                    }
                    record.inProgressIndex = index
                    try save(record, to: transactionDirectory)
                    attemptedWrites = index + 1
                    try Hotd0g.write(target.path, rule.replacementData)
                } else {
                    guard !entry.originalExisted else {
                        throw PatchPackageError.restoreTargetsChanged([rule.bundleID + "/" + rule.relativePath])
                    }
                    record.inProgressIndex = index
                    try save(record, to: transactionDirectory)
                    try ContainerFileStore.createExclusiveFile(at: target.path, data: rule.replacementData)
                    attemptedWrites = index + 1
                }
                guard let readBack = try Hotd0g.readOptional(target.path), digest(readBack) == entries[index].appliedDigest else {
                    throw PatchPackageError.applyFailed
                }
                record.completedWrites = index + 1
                record.inProgressIndex = nil
                try save(record, to: transactionDirectory)
            }
            record.status = .applied
            try save(record, to: transactionDirectory)
            YoTweaksLog.shared.append("[patch] applied \(project.name) targets=\(entries.count) tx=\(transactionID.uuidString)")
            return record
        } catch {
            var rollbackFailed = false
            for entry in entries.prefix(attemptedWrites).reversed() {
                do { try restoreOriginal(entry, transactionDirectory: transactionDirectory, descriptors: try PatchContainerStore.discover()) }
                catch { rollbackFailed = true }
            }
            if !rollbackFailed {
                record.completedWrites = 0
                record.inProgressIndex = nil
            }
            record.status = rollbackFailed ? .recoveryNeeded : .rolledBack
            do { try save(record, to: transactionDirectory) }
            catch { throw PatchFilesError.recoveryRequired }
            YoTweaksLog.shared.append("[patch] apply failed; rollback=\(rollbackFailed ? "incomplete" : "complete") tx=\(transactionID.uuidString)")
            if rollbackFailed { throw PatchFilesError.recoveryRequired }
            if let patchError = error as? PatchPackageError { throw patchError }
            throw PatchPackageError.applyFailed
        }
    }

    static func restore(_ id: UUID, allowChangedTargets: Bool = false) throws {
        transactionLock.lock()
        defer { transactionLock.unlock() }
        let (record, directory) = try load(id)
        guard record.status == .applied || record.status == .prepared || record.status == .recoveryNeeded else {
            throw PatchPackageError.restoreFailed
        }
        let recoveryCount: Int
        if record.status == .applied {
            recoveryCount = record.entries.count
        } else {
            let inProgressCount = (record.inProgressIndex ?? -1) + 1
            recoveryCount = min(record.entries.count, max(record.completedWrites, inProgressCount))
        }
        let entriesToRestore = Array(record.entries.prefix(recoveryCount))
        let descriptors = try PatchContainerStore.discover()
        let byID = Dictionary(uniqueKeysWithValues: descriptors.map { ($0.identifier, $0) })
        var changes: [String] = []
        var current: [(PatchTransactionEntry, ManagedContainerDescriptor, URL, Data?)] = []
        for entry in entriesToRestore {
            guard let descriptor = byID[entry.bundleID], descriptor.uuid == entry.containerUUID else {
                throw PatchPackageError.targetAppUnavailable(entry.bundleID)
            }
            let target = try ContainerFileStore.resolve(entry.relativePath, in: descriptor, allowRoot: false)
            try ContainerFileStore.validateExistingPath(entry.relativePath, under: descriptor, allowMissingLeaf: true)
            try Hotd0g.grant(target.deletingLastPathComponent().path)
            let currentData = try Hotd0g.readOptional(target.path)
            if record.status == .applied {
                if let currentData {
                    if digest(currentData) != entry.appliedDigest { changes.append(entry.bundleID + "/" + entry.relativePath) }
                } else { changes.append(entry.bundleID + "/" + entry.relativePath) }
            }
            current.append((entry, descriptor, target, currentData))
        }
        if !changes.isEmpty && !allowChangedTargets { throw PatchPackageError.restoreTargetsChanged(changes) }

        let recoveryDirectory = directory.appendingPathComponent("recovery-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: recoveryDirectory, withIntermediateDirectories: false)
        for (index, (_, _, _, data)) in current.enumerated() {
            if let data { try data.write(to: recoveryDirectory.appendingPathComponent("\(index).current"), options: .atomic) }
        }
        do {
            for (entry, _, target, _) in current.reversed() {
                try restoreOriginal(entry, transactionDirectory: directory, descriptors: descriptors)
                _ = target
            }
            var updated = record
            updated.status = .restored
            updated.inProgressIndex = nil
            try save(updated, to: directory)
            try? FileManager.default.removeItem(at: recoveryDirectory)
            YoTweaksLog.shared.append("[patch] restored tx=\(id.uuidString)")
        } catch {
            var rollbackFailed = false
            for (_, (_, _, target, data)) in current.enumerated() {
                do {
                    if let data { try ContainerFileStore.writeExistingOrCreate(data, to: target.path) }
                    else if statPath(target.path) != nil { try Hotd0g.remove(target.path) }
                } catch { rollbackFailed = true }
            }
            var updated = record
            updated.status = .recoveryNeeded
            do { try save(updated, to: directory) }
            catch { throw PatchFilesError.recoveryRequired }
            if rollbackFailed { throw PatchFilesError.recoveryRequired }
            throw PatchPackageError.restoreFailed
        }
    }

    private static func restoreOriginal(_ entry: PatchTransactionEntry, transactionDirectory: URL, descriptors: [ManagedContainerDescriptor]) throws {
        guard let descriptor = descriptors.first(where: { $0.identifier == entry.bundleID }),
              descriptor.uuid == entry.containerUUID else { throw PatchPackageError.restoreFailed }
        let target = try ContainerFileStore.resolve(entry.relativePath, in: descriptor, allowRoot: false)
        try ContainerFileStore.validateExistingPath(entry.relativePath, under: descriptor, allowMissingLeaf: true)
        try Hotd0g.grant(target.deletingLastPathComponent().path)
        if entry.originalExisted {
            guard let filename = entry.backupFilename, let expected = entry.originalDigest else { throw PatchPackageError.restoreFailed }
            let backupURL = transactionDirectory.appendingPathComponent(filename)
            let original = try Data(contentsOf: backupURL, options: [.mappedIfSafe])
            guard digest(original) == expected else { throw PatchPackageError.restoreFailed }
            try ContainerFileStore.writeExistingOrCreate(original, to: target.path)
            guard let readBack = try Hotd0g.readOptional(target.path), digest(readBack) == expected else { throw PatchPackageError.restoreFailed }
        } else if statPath(target.path) != nil {
            try Hotd0g.remove(target.path)
        }
    }

    private static func load(_ id: UUID) throws -> (PatchTransactionRecord, URL) {
        let directory = root.appendingPathComponent(id.uuidString, isDirectory: true)
        let data = try Data(contentsOf: directory.appendingPathComponent("journal.plist"))
        let record = try PropertyListDecoder().decode(PatchTransactionRecord.self, from: data)
        guard record.id == id else { throw PatchPackageError.restoreFailed }
        return (record, directory)
    }

    private static func save(_ record: PatchTransactionRecord, to directory: URL) throws {
        let encoder = PropertyListEncoder()
        encoder.outputFormat = .binary
        try encoder.encode(record).write(to: directory.appendingPathComponent("journal.plist"), options: .atomic)
    }
}

private func statPath(_ path: String) -> stat? {
    var value = stat()
    guard lstat(path, &value) == 0 else { return nil }
    return value
}

private func digest(_ data: Data) -> Data { Data(SHA256.hash(data: data)) }
