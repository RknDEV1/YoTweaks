// SPDX-License-Identifier: GPL-3.0-only
// SwiftUI integration for YoTweaks' Hotd0g-backed file and patch services.

import SwiftUI
import UniformTypeIdentifiers

struct FilesAndPatchesView: View {
    @State private var selectedArea = 0
    @State private var containers: [ManagedContainerDescriptor] = []
    @State private var loading = false
    @State private var errorMessage: String?

    var body: some View {
        VStack(spacing: 0) {
            Picker(L("Area"), selection: $selectedArea) {
                Text(L("Files")).tag(0)
                Text(L("Patches")).tag(1)
            }
            .pickerStyle(.segmented)
            .padding(.horizontal)
            .padding(.top, 8)

            if selectedArea == 0 {
                containerList
            } else {
                PatchLibraryView(containers: containers, onRefreshContainers: reloadContainers)
            }
        }
        .background(YoTweaksBackdrop())
        .navigationTitle(L("Files & Patches"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button { reloadContainers() } label: {
                    if loading { ProgressView() } else { Image(systemName: "arrow.clockwise") }
                }
                .disabled(loading)
                .accessibilityLabel(L("Refresh containers"))
            }
        }
        .task { reloadContainers() }
        .alert(L("Files & Patches"), isPresented: Binding(
            get: { errorMessage != nil }, set: { if !$0 { errorMessage = nil } }
        )) {
            Button(L("OK")) { errorMessage = nil }
        } message: { Text(errorMessage ?? "") }
    }

    private var containerList: some View {
        List {
            if containers.isEmpty && !loading {
                ContentUnavailableView(L("No containers found"), systemImage: "externaldrive.badge.questionmark",
                                       description: Text(L("Configure access under Tools → Access, then refresh.")))
            }
            if !containers.filter({ $0.kind == .application }).isEmpty {
                Section(L("App Containers")) {
                    ForEach(containers.filter { $0.kind == .application }) { container in
                        NavigationLink {
                            ContainerFileBrowserView(container: container)
                        } label: {
                            ContainerRow(container: container)
                        }
                    }
                }
            }
            if !containers.filter({ $0.kind == .appGroup }).isEmpty {
                Section {
                    ForEach(containers.filter { $0.kind == .appGroup }) { container in
                        NavigationLink {
                            ContainerFileBrowserView(container: container)
                        } label: {
                            ContainerRow(container: container)
                        }
                    }
                } header: {
                    Text(L("App Groups"))
                } footer: {
                    Text(L("Groups are discovered from container metadata. Only UUID roots whose metadata identifier starts with group. are shown."))
                }
            }
        }
        .scrollContentBackground(.hidden)
    }

    private func reloadContainers() {
        guard !loading else { return }
        loading = true
        errorMessage = nil
        Task {
            let result = await Task.detached(priority: .userInitiated) {
                Result { try PatchContainerStore.discover() }
            }.value
            switch result {
            case .success(let value): containers = value
            case .failure(let error): errorMessage = error.localizedDescription
            }
            loading = false
        }
    }
}

private struct ContainerRow: View {
    let container: ManagedContainerDescriptor
    @Environment(\.colorScheme) private var colorScheme
    @EnvironmentObject private var theme: YoTweaksThemeStore
    var body: some View {
        let accent = YoTweaksTheme.accent(for: colorScheme, palette: theme.palette)
        HStack(spacing: 12) {
            Image(systemName: container.kind == .appGroup ? "person.3.fill" : "shippingbox.fill")
                .foregroundStyle(accent)
                .frame(width: 34, height: 34)
                .background(accent.opacity(0.12), in: RoundedRectangle(cornerRadius: 9))
            VStack(alignment: .leading, spacing: 2) {
                Text(container.displayName).lineLimit(1)
                Text(container.identifier).font(.caption.monospaced()).foregroundStyle(.secondary).lineLimit(1)
            }
            Spacer(minLength: 0)
            Text(container.kindLabel).font(.caption2).foregroundStyle(.secondary)
        }
        .padding(.vertical, 2)
    }
}

private struct TransferRequest: Identifiable {
    let id = UUID()
    let source: ManagedContainerDescriptor
    let path: String
    let move: Bool
}

struct ContainerFileBrowserView: View {
    let container: ManagedContainerDescriptor
    var relativeDirectory = ""
    @Environment(\.colorScheme) private var colorScheme
    @EnvironmentObject private var theme: YoTweaksThemeStore

    @State private var entries: [ManagedFileEntry] = []
    @State private var loading = false
    @State private var importing = false
    @State private var newFolderPresented = false
    @State private var newFolderName = ""
    @State private var renameTarget: ManagedFileEntry?
    @State private var renameName = ""
    @State private var deleteTarget: ManagedFileEntry?
    @State private var transferRequest: TransferRequest?
    @State private var errorMessage: String?
    @State private var export: TemporaryExport?

    var body: some View {
        List {
            if loading && entries.isEmpty { ProgressView(L("Loading files…")) }
            if entries.isEmpty && !loading {
                ContentUnavailableView(L("Empty folder"), systemImage: "folder", description: Text(relativeDirectory.isEmpty ? container.identifier : relativeDirectory))
            }
            ForEach(entries) { entry in
                row(entry)
            }
        }
        .scrollContentBackground(.hidden)
        .background(YoTweaksBackdrop())
        .navigationTitle(relativeDirectory.isEmpty ? container.displayName : URL(fileURLWithPath: relativeDirectory).lastPathComponent)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItemGroup(placement: .topBarTrailing) {
                Button { importing = true } label: { Image(systemName: "square.and.arrow.down") }
                    .accessibilityLabel(L("Import file"))
                Menu {
                    Button { newFolderName = ""; newFolderPresented = true } label: {
                        Label(L("New folder"), systemImage: "folder.badge.plus")
                    }
                    Button { refresh() } label: { Label(L("Refresh"), systemImage: "arrow.clockwise") }
                } label: { Image(systemName: "ellipsis.circle") }
            }
        }
        .task { refresh() }
        .fileImporter(isPresented: $importing, allowedContentTypes: [.data]) { result in
            Task {
                do {
                    let url = try result.get()
                    let data = try await Task.detached(priority: .userInitiated) {
                        let access = url.startAccessingSecurityScopedResource()
                        defer { if access { url.stopAccessingSecurityScopedResource() } }
                        let values = try url.resourceValues(forKeys: [.fileSizeKey, .isDirectoryKey])
                        guard values.isDirectory != true, (values.fileSize ?? 0) <= ContainerFileStore.maximumImportBytes else {
                            throw PatchFilesError.tooLarge
                        }
                        return try Data(contentsOf: url, options: [.mappedIfSafe])
                    }.value
                    try await runStore { try ContainerFileStore.importData(data, named: url.lastPathComponent, into: relativeDirectory, descriptor: container) }
                    refresh()
                } catch { errorMessage = error.localizedDescription }
            }
        }
        .alert(L("New folder"), isPresented: $newFolderPresented) {
            TextField(L("Folder name"), text: $newFolderName)
            Button(L("Cancel"), role: .cancel) {}
            Button(L("Create")) {
                Task { do { try await runStore { try ContainerFileStore.createFolder(container, in: relativeDirectory, name: newFolderName) }; refresh() }
                    catch { errorMessage = error.localizedDescription } }
            }
        }
        .alert(L("Rename"), isPresented: Binding(get: { renameTarget != nil }, set: { if !$0 { renameTarget = nil } })) {
            TextField(L("New name"), text: $renameName)
            Button(L("Cancel"), role: .cancel) { renameTarget = nil }
            Button(L("Rename")) {
                guard let target = renameTarget else { return }
                Task { do { _ = try await runStore { try ContainerFileStore.rename(container, relativePath: target.relativePath, to: renameName) }; renameTarget = nil; refresh() }
                    catch { errorMessage = error.localizedDescription } }
            }
        }
        .confirmationDialog(L("Delete this item?"), isPresented: Binding(get: { deleteTarget != nil }, set: { if !$0 { deleteTarget = nil } }), titleVisibility: .visible) {
            Button(L("Delete"), role: .destructive) {
                guard let target = deleteTarget else { return }
                Task { do { try await runStore { try ContainerFileStore.delete(container, relativePath: target.relativePath) }; deleteTarget = nil; refresh() }
                    catch { errorMessage = error.localizedDescription } }
            }
            Button(L("Cancel"), role: .cancel) { deleteTarget = nil }
        } message: { Text(L("This removes the item from the selected container.")) }
        .sheet(item: $transferRequest) { request in
            FileTransferDestinationPicker(request: request) { result in
                transferRequest = nil
                if let result { errorMessage = result }
                refresh()
            }
        }
        .sheet(item: $export) { ShareSheet(export: $0) }
        .alert(L("File operation"), isPresented: Binding(get: { errorMessage != nil }, set: { if !$0 { errorMessage = nil } })) {
            Button(L("OK")) { errorMessage = nil }
        } message: { Text(errorMessage ?? "") }
    }

    @ViewBuilder
    private func row(_ entry: ManagedFileEntry) -> some View {
        let label = HStack(spacing: 10) {
            Image(systemName: entry.isSymbolicLink ? "link" : (entry.isDirectory ? "folder.fill" : "doc"))
                .foregroundStyle(entry.isSymbolicLink ? Color.orange : (entry.isDirectory ? YoTweaksTheme.accent(for: colorScheme, palette: theme.palette) : Color.secondary))
                .frame(width: 22)
            VStack(alignment: .leading, spacing: 2) {
                Text(entry.name).lineLimit(1)
                Text(entry.isSymbolicLink ? L("Symbolic link — unsupported") : entry.sizeText)
                    .font(.caption).foregroundStyle(.secondary)
            }
        }
        if entry.isDirectory && !entry.isSymbolicLink {
            NavigationLink {
                ContainerFileBrowserView(container: container, relativeDirectory: entry.relativePath)
            } label: { label }
                .contextMenu { fileActions(entry) }
        } else if !entry.isSymbolicLink {
            NavigationLink {
                FilePreviewView(container: container, entry: entry)
            } label: { label }
                .contextMenu { fileActions(entry) }
        } else {
            label.contextMenu { fileActions(entry) }
        }
    }

    @ViewBuilder
    private func fileActions(_ entry: ManagedFileEntry) -> some View {
        if !entry.isSymbolicLink {
            Button { Task { await exportItem(entry) } } label: { Label(L("Export"), systemImage: "square.and.arrow.up") }
            Button { renameTarget = entry; renameName = entry.name } label: { Label(L("Rename"), systemImage: "pencil") }
            Button { transferRequest = TransferRequest(source: container, path: entry.relativePath, move: false) } label: { Label(L("Copy to…"), systemImage: "doc.on.doc") }
            Button { transferRequest = TransferRequest(source: container, path: entry.relativePath, move: true) } label: { Label(L("Move to…"), systemImage: "folder") }
            Button(role: .destructive) { deleteTarget = entry } label: { Label(L("Delete"), systemImage: "trash") }
        }
    }

    private func refresh() {
        guard !loading else { return }
        loading = true
        Task {
            do { entries = try await Task.detached(priority: .userInitiated) { try ContainerFileStore.list(container, relativeDirectory: relativeDirectory) }.value }
            catch { errorMessage = error.localizedDescription }
            loading = false
        }
    }

    private func exportItem(_ entry: ManagedFileEntry) async {
        do {
            guard !entry.isDirectory else { throw PatchFilesError.notFile }
            let data = try await Task.detached(priority: .userInitiated) { try ContainerFileStore.read(container, relativePath: entry.relativePath) }.value
            export = try TemporaryExport(data: data, name: entry.name)
        } catch { errorMessage = error.localizedDescription }
    }

    private func runStore<T: Sendable>(_ operation: @escaping @Sendable () throws -> T) async throws -> T {
        try await Task.detached(priority: .userInitiated, operation: operation).value
    }
}

private struct FilePreviewView: View {
    let container: ManagedContainerDescriptor
    let entry: ManagedFileEntry
    @State private var data: Data?
    @State private var errorMessage: String?
    @State private var export: TemporaryExport?

    private var text: String? { data.flatMap { String(data: $0, encoding: .utf8) } }

    var body: some View {
        Group {
            if let errorMessage {
                ContentUnavailableView(L("Preview unavailable"), systemImage: "doc.questionmark", description: Text(errorMessage))
            } else if let data {
                if let text {
                    ScrollView { Text(text).font(.system(.caption, design: .monospaced)).textSelection(.enabled).frame(maxWidth: .infinity, alignment: .leading).padding() }
                } else {
                    ScrollView { Text(data.prefix(4_096).map { String(format: "%02X", $0) }.joined(separator: " ")).font(.system(.caption, design: .monospaced)).textSelection(.enabled).padding() }
                }
            } else { ProgressView(L("Reading file…")) }
        }
        .navigationTitle(entry.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button { if let data { export = try? TemporaryExport(data: data, name: entry.name) } } label: { Image(systemName: "square.and.arrow.up") }
            }
        }
        .task {
            do { data = try await Task.detached(priority: .userInitiated) { try ContainerFileStore.read(container, relativePath: entry.relativePath, limit: 2 * 1_024 * 1_024) }.value }
            catch { errorMessage = error.localizedDescription }
        }
        .sheet(item: $export) { ShareSheet(export: $0) }
    }
}

private struct FileTransferDestinationPicker: View {
    let request: TransferRequest
    let onFinish: (String?) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var containers: [ManagedContainerDescriptor] = []
    @State private var errorMessage: String?
    @State private var busy = false

    var body: some View {
        NavigationStack {
            List {
                ForEach(containers) { container in
                    NavigationLink {
                        ContainerDirectoryDestination(container: container, path: "") { destination, path in
                            perform(to: destination, path: path)
                        }
                    } label: { ContainerRow(container: container) }
                }
                if let errorMessage { Text(errorMessage).foregroundStyle(.red) }
                if busy { ProgressView() }
            }
            .navigationTitle(request.move ? L("Move to…") : L("Copy to…"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .topBarTrailing) { Button(L("Cancel")) { dismiss() } } }
            .task { containers = (try? await Task.detached { try PatchContainerStore.discover() }.value) ?? [] }
        }
    }

    private func perform(to destination: ManagedContainerDescriptor, path: String) {
        guard !busy else { return }
        busy = true
        Task {
            do {
                try await Task.detached(priority: .userInitiated) {
                    try ContainerFileStore.copyOrMove(from: request.source, relativePath: request.path, to: destination, relativeDirectory: path, move: request.move)
                }.value
                dismiss()
                onFinish(nil)
            } catch {
                busy = false
                errorMessage = error.localizedDescription
            }
        }
    }
}

private struct ContainerDirectoryDestination: View {
    let container: ManagedContainerDescriptor
    let path: String
    let onSelect: (ManagedContainerDescriptor, String) -> Void
    @State private var entries: [ManagedFileEntry] = []
    @State private var message: String?

    var body: some View {
        List {
            Button { onSelect(container, path) } label: {
                Label(L("Choose this folder"), systemImage: "checkmark.circle.fill")
            }
            ForEach(entries.filter { $0.isDirectory && !$0.isSymbolicLink }) { entry in
                NavigationLink {
                    ContainerDirectoryDestination(container: container, path: entry.relativePath, onSelect: onSelect)
                } label: { Label(entry.name, systemImage: "folder.fill") }
            }
            if let message { Text(message).foregroundStyle(.red) }
        }
        .navigationTitle(path.isEmpty ? container.displayName : URL(fileURLWithPath: path).lastPathComponent)
        .task {
            do { entries = try await Task.detached { try ContainerFileStore.list(container, relativeDirectory: path) }.value }
            catch { message = error.localizedDescription }
        }
    }
}

private struct PatchLibraryView: View {
    let containers: [ManagedContainerDescriptor]
    let onRefreshContainers: () -> Void
    @State private var packageURLs: [URL] = []
    @State private var importing = false
    @State private var creating = false
    @State private var errorMessage: String?
    @State private var busy = false

    private var packageContentTypes: [UTType] {
        let types = ["3105", "3106"].compactMap { UTType(filenameExtension: $0, conformingTo: .data) }
        return types.isEmpty ? [.data] : types
    }

    var body: some View {
        List {
            Section {
                Button { importing = true } label: { Label(L("Import .3105 or .3106 package"), systemImage: "square.and.arrow.down") }
                Button { onRefreshContainers(); creating = true } label: { Label(L("Create patch package"), systemImage: "plus.square.dashed") }
                    .disabled(containers.isEmpty)
            } footer: {
                Text(L("Packages use the shared 3105PATCH envelope. Imported .3105 and .3106 files are both accepted; new packages may be saved with either extension."))
            }
            if packageURLs.isEmpty {
                ContentUnavailableView(L("No patch packages"), systemImage: "shippingbox", description: Text(L("Import a package or create one from a replacement file.")))
            } else {
                Section(L("Patch Library")) {
                    ForEach(packageURLs, id: \.path) { url in
                        NavigationLink {
                            PatchPackageDetailView(packageURL: url)
                        } label: {
                            VStack(alignment: .leading, spacing: 3) {
                                Text(url.deletingPathExtension().lastPathComponent).lineLimit(1)
                                Text(".\(url.pathExtension) · \(url.lastPathComponent)").font(.caption).foregroundStyle(.secondary).lineLimit(1)
                            }
                        }
                    }
                    .onDelete(perform: deletePackages)
                }
            }
            if busy { ProgressView() }
        }
        .scrollContentBackground(.hidden)
        .task { loadPackages() }
        .fileImporter(isPresented: $importing, allowedContentTypes: packageContentTypes) { result in
            Task {
                do {
                    let url = try result.get()
                    let data = try await Task.detached(priority: .userInitiated) {
                        let access = url.startAccessingSecurityScopedResource()
                        defer { if access { url.stopAccessingSecurityScopedResource() } }
                        let values = try url.resourceValues(forKeys: [.fileSizeKey, .isDirectoryKey])
                        guard values.isDirectory != true, (values.fileSize ?? 0) <= PatchPackageLibrary.maximumPackageBytes else { throw PatchFilesError.tooLarge }
                        return try Data(contentsOf: url, options: [.mappedIfSafe])
                    }.value
                    _ = try PatchPackageLibrary.importPackage(data: data, filename: url.lastPathComponent)
                    loadPackages()
                } catch { errorMessage = error.localizedDescription }
            }
        }
        .sheet(isPresented: $creating) {
            NewPatchPackageView(containers: containers) { loadPackages() }
        }
        .alert(L("Patch Library"), isPresented: Binding(get: { errorMessage != nil }, set: { if !$0 { errorMessage = nil } })) {
            Button(L("OK")) { errorMessage = nil }
        } message: { Text(errorMessage ?? "") }
    }

    private func loadPackages() { packageURLs = PatchPackageLibrary.packages() }
    private func deletePackages(at offsets: IndexSet) {
        for index in offsets where packageURLs.indices.contains(index) {
            try? FileManager.default.removeItem(at: packageURLs[index])
        }
        loadPackages()
    }
}

private struct NewPatchPackageView: View {
    let containers: [ManagedContainerDescriptor]
    let onCreated: () -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var name = ""
    @State private var author = ""
    @State private var selectedIdentifier = ""
    @State private var relativePath = ""
    @State private var replacementData: Data?
    @State private var replacementName = ""
    @State private var password = ""
    @State private var isPrivate = false
    @State private var extensionValue = "3106"
    @State private var importing = false
    @State private var errorMessage: String?
    @State private var export: TemporaryExport?

    var body: some View {
        NavigationStack {
            Form {
                Section(L("Package")) {
                    TextField(L("Patch name"), text: $name)
                    TextField(L("Author"), text: $author)
                    Picker(L("Export extension"), selection: $extensionValue) {
                        Text(".3106").tag("3106")
                        Text(".3105").tag("3105")
                    }
                    Toggle(L("Private patch"), isOn: $isPrivate)
                    if isPrivate { Text(L("Private packages require a password and keep payload content encrypted." )).font(.footnote).foregroundStyle(.secondary) }
                    SecureField(L("Password (optional; required for private patches)"), text: $password)
                }
                Section {
                    Picker(L("Container"), selection: $selectedIdentifier) {
                        ForEach(containers) { container in
                            Text("\(container.kind == .appGroup ? "[Group] " : "")\(container.displayName) · \(container.identifier)")
                                .tag(container.identifier)
                        }
                    }
                    TextField(L("Relative destination path"), text: $relativePath)
                        .textInputAutocapitalization(.never).autocorrectionDisabled()
                    Button {
                        importing = true
                    } label: {
                        Label(replacementData == nil ? L("Choose replacement file") : replacementName, systemImage: "doc.badge.plus")
                    }
                    if let replacementData {
                        Text(ByteCountFormatter.string(fromByteCount: Int64(replacementData.count), countStyle: .file))
                            .font(.caption).foregroundStyle(.secondary)
                    }
                } header: {
                    Text(L("Target"))
                } footer: {
                    Text(L("The destination must be relative to the container root. Parent folders must already exist; symbolic links are rejected."))
                }
                if let errorMessage { Section { Text(errorMessage).foregroundStyle(.red) } }
            }
            .navigationTitle(L("Create patch"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) { Button(L("Cancel")) { dismiss() } }
                ToolbarItem(placement: .topBarTrailing) { Button(L("Save")) { savePackage() }.disabled(replacementData == nil || selectedIdentifier.isEmpty || relativePath.isEmpty) }
            }
            .onAppear { if selectedIdentifier.isEmpty { selectedIdentifier = containers.first?.identifier ?? "" } }
            .fileImporter(isPresented: $importing, allowedContentTypes: [.data]) { result in
                Task {
                    do {
                        let url = try result.get()
                        replacementData = try await Task.detached(priority: .userInitiated) {
                            let access = url.startAccessingSecurityScopedResource()
                            defer { if access { url.stopAccessingSecurityScopedResource() } }
                            let v = try url.resourceValues(forKeys: [.fileSizeKey, .isDirectoryKey])
                            guard v.isDirectory != true, (v.fileSize ?? 0) <= ContainerFileStore.maximumImportBytes else { throw PatchFilesError.tooLarge }
                            return try Data(contentsOf: url, options: [.mappedIfSafe])
                        }.value
                        replacementName = url.lastPathComponent
                    } catch { errorMessage = error.localizedDescription }
                }
            }
            .sheet(item: $export) { ShareSheet(export: $0) }
        }
    }

    private func savePackage() {
        guard let replacementData else { return }
        do {
            let safeName = name.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !safeName.isEmpty else { throw PatchPackageError.invalidProject }
            let project = PatchProject(
                name: safeName,
                author: author,
                isPrivate: isPrivate,
                bundleIdentifiers: [selectedIdentifier],
                rules: [PatchRule(bundleID: selectedIdentifier,
                                  relativePath: relativePath,
                                  replacementFilename: replacementName,
                                  replacementData: replacementData)]
            )
            let encoded = try PatchPackageCodec.encodeNew(project: project, password: password.isEmpty ? nil : password)
            let filename = safeFileName(safeName) + "." + extensionValue
            let url = try PatchPackageLibrary.importPackage(data: encoded.data, filename: filename)
            onCreated()
            export = try TemporaryExport(data: encoded.data, name: url.lastPathComponent)
        } catch { errorMessage = error.localizedDescription }
    }

    private func safeFileName(_ raw: String) -> String {
        let allowed = CharacterSet.alphanumerics.union(CharacterSet(charactersIn: "-_"))
        return String(raw.unicodeScalars.map { allowed.contains($0) ? Character($0) : "_" })
    }
}

private struct PatchPackageDetailView: View {
    let packageURL: URL
    @State private var summary: PatchPackageSummary?
    @State private var project: PatchProject?
    @State private var password = ""
    @State private var errorMessage: String?
    @State private var isBusy = false
    @State private var transaction: PatchTransactionRecord?

    var body: some View {
        List {
            if let summary {
                Section(L("Package info")) {
                    LabeledContent(L("Format version"), value: "v\(summary.schemaVersion)")
                    LabeledContent(L("Password protected"), value: summary.isPasswordProtected ? L("Yes") : L("No"))
                    if !PatchPackageCodec.supportsReplacementApplication(schemaVersion: summary.schemaVersion) {
                        Text(String(format: L("Schema %d is recognized at the envelope level, but its payload semantics have no verified decoder in YoTweaks. The app will not interpret it as legacy file replacements or apply it. All package filenames ending in .3105 or .3106 are accepted; only verified schemas can be opened and applied."), summary.schemaVersion))
                            .font(.footnote).foregroundStyle(.orange)
                    }
                }
            }
            if project == nil,
               let summary,
               PatchPackageCodec.supportsReplacementApplication(schemaVersion: summary.schemaVersion) {
                Section(L("Unlock")) {
                    SecureField(L("Package password"), text: $password)
                    Button(L("Unlock package")) { unlock() }.disabled(isBusy)
                }
            }
            if let project {
                Section(L("Patch details")) {
                    LabeledContent(L("Name"), value: project.name)
                    LabeledContent(L("Author"), value: project.author.isEmpty ? L("Unknown") : project.author)
                    LabeledContent(L("Files to replace"), value: "\(project.rules.count)")
                    ForEach(project.rules) { rule in
                        VStack(alignment: .leading, spacing: 3) {
                            Text(rule.bundleID).font(.caption.monospaced()).foregroundStyle(.secondary)
                            Text(rule.relativePath).font(.footnote.monospaced()).textSelection(.enabled)
                            Text("\(rule.replacementFilename) · \(ByteCountFormatter.string(fromByteCount: Int64(rule.replacementData.count), countStyle: .file))")
                                .font(.caption2).foregroundStyle(.secondary)
                        }
                    }
                    Text(L("Original files are backed up locally before each write. Rollback and restore are available in Backups."))
                        .font(.footnote).foregroundStyle(.secondary)
                    Button {
                        apply(project)
                    } label: {
                        if isBusy { ProgressView() } else { Label(L("Apply patch"), systemImage: "checkmark.shield") }
                    }
                    .disabled(isBusy || (project.sourceSchemaVersion.map {
                        !PatchPackageCodec.supportsReplacementApplication(schemaVersion: $0)
                    } ?? false))
                }
            }
            if let transaction {
                Section(L("Applied")) {
                    Text("\(transaction.projectName) · \(transaction.entries.count) " + L("files"))
                    Text(L("Open More → Backups to restore or recover this transaction."))
                        .font(.footnote).foregroundStyle(.secondary)
                }
            }
            if let errorMessage { Section { Text(errorMessage).foregroundStyle(.red) } }
        }
        .navigationTitle(packageURL.deletingPathExtension().lastPathComponent)
        .navigationBarTitleDisplayMode(.inline)
        .task { load() }
    }

    private func load() {
        do {
            let bytes = try PatchPackageLibrary.read(packageURL)
            let result = try PatchPackageCodec.inspect(bytes)
            summary = result
            if !result.isPasswordProtected,
               PatchPackageCodec.supportsReplacementApplication(schemaVersion: result.schemaVersion) {
                project = try PatchPackageCodec.decode(bytes, password: nil).project
            }
        } catch { errorMessage = error.localizedDescription }
    }

    private func unlock() {
        isBusy = true
        let packagePassword = password
        Task {
            do {
                let url = packageURL
                let value = try await Task.detached(priority: .userInitiated) {
                    let bytes = try PatchPackageLibrary.read(url)
                    return try PatchPackageCodec.decode(bytes, password: packagePassword).project
                }.value
                project = value
                errorMessage = nil
            } catch { errorMessage = error.localizedDescription }
            isBusy = false
        }
    }

    private func apply(_ project: PatchProject) {
        isBusy = true
        errorMessage = nil
        Task {
            do {
                transaction = try await Task.detached(priority: .userInitiated) { try PatchTransactionStore.apply(project) }.value
            } catch { errorMessage = error.localizedDescription }
            isBusy = false
        }
    }
}
