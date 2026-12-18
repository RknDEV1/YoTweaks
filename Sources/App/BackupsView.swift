// SPDX-License-Identifier: GPL-3.0-only
//
//  BackupsView.swift
//  Originals backed up before each change, across tools.
//

import SwiftUI

private enum BackupConfirmation {
    case card
    case patch
    case file
}

struct BackupsView: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var springboard: SpringBoardModel
    @EnvironmentObject private var statusBar: StatusBarModel
    @EnvironmentObject private var tones: ToneModel
    @State private var confirmRestore: BackupEntry?
    @State private var patchTransactions: [PatchTransactionRecord] = []
    @State private var pendingPatchRestore: PatchTransactionRecord?
    @State private var pendingConfirmation: BackupConfirmation?
    @State private var patchError: String?
    @State private var fileOperationBackups: [FileOperationBackupRecord] = []
    @State private var pendingFileRestore: FileOperationBackupRecord?
    @State private var fileBackupError: String?

    var body: some View {
        List {
            if !model.backups.isEmpty {
                Section(L("Wallet Card Face")) {
                    ForEach(model.backups) { entry in
                        BackupRow(entry: entry) {
                            confirmRestore = entry
                            pendingConfirmation = .card
                        } onDelete: {
                            model.deleteBackup(entry)
                        }
                    }
                }
            }

            if statusBar.hasBackup {
                Section(L("Status Bar")) {
                    Button {
                        Task { await statusBar.restoreOriginal() }
                    } label: {
                        Label(L("Restore original status bar"), systemImage: "arrow.uturn.backward")
                    }
                    .disabled(statusBar.busy)
                }
            }

            if springboard.hasBackup(for: [.camera]) {
                Section(L("Camera")) {
                    Button {
                        Task { await springboard.restoreOriginal(domains: [.camera]) }
                    } label: {
                        Label(L("Restore original preferences"), systemImage: "arrow.uturn.backward")
                    }
                    .disabled(springboard.busy)
                }
            }

            if springboard.hasBackup(for: [.springboard, .globalPreferences]) {
                Section(L("System Tweaks")) {
                    Button {
                        Task { await springboard.restoreOriginal(domains: [.springboard, .globalPreferences]) }
                    } label: {
                        Label(L("Restore original preferences"), systemImage: "arrow.uturn.backward")
                    }
                    .disabled(springboard.busy)
                }
            }

            if tones.hasBackup {
                Section(L("Call Recording Tones")) {
                    Button {
                        Task { await tones.restore() }
                    } label: {
                        Label(L("Restore original tones"), systemImage: "arrow.uturn.backward")
                    }
                    .disabled(tones.busy || tones.locked == true)
                }
            }

            if !fileOperationBackups.isEmpty {
                Section {
                    ForEach(fileOperationBackups) { backup in
                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                Text(L(backup.operation)).font(.headline)
                                Spacer()
                                Text(backup.isDirectory ? L("Folder") : L("File"))
                                    .font(.caption).foregroundStyle(.secondary)
                            }
                            Text(backup.displayPath).font(.caption.monospaced()).textSelection(.enabled)
                            Text("\(backup.createdAt.formatted(date: .abbreviated, time: .shortened)) · \(ByteCountFormatter.string(fromByteCount: backup.byteCount, countStyle: .file))")
                                .font(.caption2).foregroundStyle(.secondary)
                            Button {
                                restoreFileBackup(backup, overwrite: false)
                            } label: {
                                Label(L("Restore file backup"), systemImage: "arrow.uturn.backward")
                            }
                        }
                        .padding(.vertical, 4)
                    }
                } header: {
                    Text(L("File operation backups"))
                } footer: {
                    Text(L("Snapshots are created before rename, move, and delete operations. They remain in app storage until removed with the app data."))
                }
            }

            if !patchTransactions.isEmpty {
                Section {
                    ForEach(patchTransactions) { transaction in
                        VStack(alignment: .leading, spacing: 7) {
                            HStack {
                                Text(transaction.projectName).font(.headline)
                                Spacer()
                                Text(patchStatusLabel(transaction.status))
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(transaction.status == .recoveryNeeded ? .orange : .secondary)
                            }
                            Text("\(transaction.createdAt.formatted(date: .abbreviated, time: .shortened)) · \(transaction.entries.count) " + L("files"))
                                .font(.caption).foregroundStyle(.secondary)
                            if transaction.status == .applied {
                                Button {
                                    pendingPatchRestore = transaction
                                    restorePatch(transaction, allowChanged: false)
                                } label: {
                                    Label(L("Restore original files"), systemImage: "arrow.uturn.backward")
                                }
                            } else if transaction.status == .prepared || transaction.status == .recoveryNeeded {
                                Button {
                                    pendingPatchRestore = transaction
                                    restorePatch(transaction, allowChanged: true)
                                } label: {
                                    Label(L("Recover from saved backup"), systemImage: "cross.case")
                                }
                                .tint(.orange)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                } header: {
                    Text(L("File and patch backups"))
                } footer: {
                    Text(L("Patch journals and original file snapshots remain in YoTweaks storage until you remove the app data. If a restore fails, the journal is kept for another recovery attempt."))
                }
            }

            if let patchError {
                Section(L("Patch recovery")) {
                    Text(patchError).foregroundStyle(.red)
                }
            }

            if let fileBackupError {
                Section(L("File backup recovery")) {
                    Text(fileBackupError).foregroundStyle(.red)
                }
            }

            if model.backups.isEmpty && !statusBar.hasBackup && !springboard.hasBackup && !tones.hasBackup && patchTransactions.isEmpty && fileOperationBackups.isEmpty {
                Section {
                    VStack(spacing: 8) {
                        Image(systemName: "clock.arrow.circlepath")
                            .font(.system(size: 32, weight: .light))
                            .foregroundStyle(.secondary)
                        Text(L("No backups yet")).font(.headline)
                        Text(L("Every change backs up the original file here first."))
                            .font(.footnote).foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 24)
                    .listRowBackground(Color.clear)
                }
            }
        }
        .navigationTitle(L("Backups"))
        .task { loadPatchTransactions(); loadFileOperationBackups() }
        .confirmationDialog(confirmationTitle, isPresented: Binding(
            get: { pendingConfirmation != nil },
            set: { if !$0 { pendingConfirmation = nil } }
        ), titleVisibility: .visible) {
            switch pendingConfirmation {
            case .some(.card):
                Button(L("Restore")) {
                    if let entry = confirmRestore { Task { await model.restore(entry) } }
                    pendingConfirmation = nil
                }
            case .some(.patch):
                Button(L("Force restore original files"), role: .destructive) {
                    if let pendingPatchRestore { restorePatch(pendingPatchRestore, allowChanged: true) }
                    pendingConfirmation = nil
                }
            case .some(.file):
                Button(L("Replace current item"), role: .destructive) {
                    if let pendingFileRestore { restoreFileBackup(pendingFileRestore, overwrite: true) }
                    pendingConfirmation = nil
                }
            case nil:
                EmptyView()
            }
            Button(L("Cancel"), role: .cancel) {
                pendingConfirmation = nil
                confirmRestore = nil
                pendingPatchRestore = nil
                pendingFileRestore = nil
            }
        } message: {
            Text(confirmationMessage)
        }
    }

    private func patchStatusLabel(_ status: PatchTransactionStatus) -> String {
        switch status {
        case .prepared: return L("Recovery pending")
        case .applied: return L("Applied")
        case .rolledBack: return L("Rolled back")
        case .restored: return L("Restored")
        case .recoveryNeeded: return L("Recovery needed")
        }
    }

    private var confirmationTitle: String {
        switch pendingConfirmation {
        case .some(.card): return L("Restore this card?")
        case .some(.patch): return L("Restore files that changed after the patch?")
        case .some(.file): return L("Replace the current item with this backup?")
        case nil: return L("Confirm")
        }
    }

    private var confirmationMessage: String {
        switch pendingConfirmation {
        case .some(.card): return L("Puts the original pre-write artwork files back.")
        case .some(.patch): return L("These targets no longer match the patch's applied hashes. Force restore will overwrite their current contents with the saved originals.")
        case .some(.file): return L("The current item will first be saved as another backup, then replaced with this snapshot.")
        case nil: return ""
        }
    }

    private func loadPatchTransactions() {
        Task {
            let value = await Task.detached(priority: .utility) {
                PatchTransactionStore.transactions()
            }.value
            patchTransactions = value
        }
    }

    private func loadFileOperationBackups() {
        Task {
            fileOperationBackups = await Task.detached(priority: .utility) {
                FileOperationBackupStore.records()
            }.value
        }
    }

    private func restoreFileBackup(_ backup: FileOperationBackupRecord, overwrite: Bool) {
        fileBackupError = nil
        Task {
            do {
                try await Task.detached(priority: .userInitiated) {
                    try FileOperationBackupStore.restore(backup.id, overwrite: overwrite)
                }.value
                pendingFileRestore = nil
                loadFileOperationBackups()
            } catch let error as PatchFilesError {
                if case .alreadyExists = error, !overwrite {
                    pendingFileRestore = backup
                    pendingConfirmation = .file
                } else {
                    fileBackupError = error.localizedDescription
                }
            } catch {
                fileBackupError = error.localizedDescription
            }
        }
    }

    private func restorePatch(_ transaction: PatchTransactionRecord, allowChanged: Bool) {
        patchError = nil
        Task {
            do {
                try await Task.detached(priority: .userInitiated) {
                    try PatchTransactionStore.restore(transaction.id, allowChangedTargets: allowChanged)
                }.value
                pendingPatchRestore = nil
                loadPatchTransactions()
            } catch let error as PatchPackageError {
                if case .restoreTargetsChanged = error, !allowChanged {
                    pendingConfirmation = .patch
                } else {
                    patchError = error.localizedDescription
                }
                loadPatchTransactions()
            } catch {
                patchError = error.localizedDescription
                loadPatchTransactions()
            }
        }
    }
}

struct BackupRow: View {
    let entry: BackupEntry
    let onRestore: () -> Void
    let onDelete: () -> Void
    @State private var artwork: UIImage?
    @State private var showingPreview = false

    var body: some View {
        HStack(spacing: 12) {
            Button {
                showingPreview = true
            } label: {
                if let artwork {
                    Image(uiImage: artwork)
                        .resizable()
                        .scaledToFit()
                        .frame(width: 62, height: 42)
                        .clipShape(RoundedRectangle(cornerRadius: 5))
                } else {
                    Image(systemName: "photo")
                        .frame(width: 62, height: 42)
                }
            }
            .buttonStyle(.borderless)
            .accessibilityLabel(L("Preview"))
            VStack(alignment: .leading, spacing: 2) {
                Text(entry.cardName).lineLimit(1)
                Text("\(dateString(entry.createdAt)) · " + String(format: L("%d files"), entry.fileCount))
                    .font(.caption).foregroundStyle(.secondary)
            }
            Spacer()
            Button(L("Restore"), action: onRestore)
                .font(.footnote.weight(.medium))
                .buttonStyle(.borderless)
        }
        .task(id: entry.id) {
            let selected = entry
            let preview = await Task.detached(priority: .utility) { () -> UIImage? in
                guard let bytes = CardStore.shared.backupArtwork(selected),
                      let image = Skins.image(fromArt: bytes),
                      let data = Skins.thumbnail(fromImage: image, maxDimension: 800) else {
                    return nil
                }
                return UIImage(data: data)
            }.value
            if !Task.isCancelled {
                artwork = preview
            }
        }
        .sheet(isPresented: $showingPreview) {
            NavigationStack {
                VStack(spacing: 18) {
                    Text(entry.cardName).font(.headline)
                    Text(entry.createdAt.formatted()).foregroundStyle(.secondary)
                    if let artwork {
                        Image(uiImage: artwork).resizable().scaledToFit()
                    } else {
                        Label(L("Preview unavailable"), systemImage: "photo")
                    }
                }
                .padding()
                .navigationTitle(L("Preview"))
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    Button(L("Done")) {
                        showingPreview = false
                    }
                }
            }
        }
        .swipeActions {
            Button(role: .destructive, action: onDelete) {
                Label(L("Delete"), systemImage: "trash")
            }
        }
    }

    private func dateString(_ date: Date) -> String {
        let f = DateFormatter()
        f.dateFormat = "MM-dd HH:mm"
        return f.string(from: date)
    }

}
