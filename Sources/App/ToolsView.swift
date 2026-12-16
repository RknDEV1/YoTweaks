// SPDX-License-Identifier: GPL-3.0-only
//
//  ToolsView.swift
//  The Tools home: one row per tool.
//

import SwiftUI
import UniformTypeIdentifiers
import UIKit

struct ToolsView: View {
    @Environment(\.colorScheme) private var colorScheme
    @EnvironmentObject private var model: AppModel
    @State private var showCarrierPicker = false

    var body: some View {
        List {
            Section {
                YoTweaksHero()
                    .listRowInsets(EdgeInsets(top: 10, leading: 0, bottom: 12, trailing: 0))
                    .listRowBackground(Color.clear)
            }
            Section {
                Button {
                    showCarrierPicker = true
                } label: {
                    ToolRow(icon: model.hasCarrier ? "checkmark.shield.fill" : "folder.badge.plus",
                            tint: model.hasCarrier ? .green : .orange,
                            title: model.hasCarrier ? L("Carrier Folder") : L("Set Up Access"),
                            detail: model.carrierDetail)
                }
                .sheet(isPresented: $showCarrierPicker) {
                    CarrierFolderPicker { url in
                        model.setCarrier(url)
                    }
                    .ignoresSafeArea()
                }
                Button {
                    model.testAccess()
                } label: {
                    ToolRow(icon: "stethoscope", tint: YoTweaksTheme.accent(for: colorScheme),
                            title: L("Test Access"),
                            detail: L("Check the exploit against system folders"))
                }
                NavigationLink {
                    SandboxTokenView()
                } label: {
                    ToolRow(icon: "key.horizontal.fill", tint: YoTweaksTheme.accent(for: colorScheme),
                            title: L("Sandbox Token"),
                            detail: L("Run under any Bundle ID with a blobswap token"))
                }
            } header: {
                Label(L("Access"), systemImage: "lock.open")
            } footer: {
                if !model.hasCarrier {
                    Text(L("Pick any folder under On My iPhone. YoTweaks only uses its FileProvider identifier; its contents are never read."))
                        .font(.footnote)
                }
            }

            Section(L("Wallet")) {
                NavigationLink {
                    WalletCardTool()
                } label: {
                    ToolRow(icon: "creditcard", tint: YoTweaksTheme.accent(for: colorScheme),
                            title: L("Wallet Card Face"),
                            detail: L("Replace pass artwork"))
                }
            }

            Section(L("System")) {
                NavigationLink {
                    LockScreenTool(refreshSpringBoard: { model.respring() })
                } label: {
                    ToolRow(icon: "circle.grid.3x3.fill", tint: YoTweaksTheme.accent(for: colorScheme),
                            title: "Passcode Theme",
                            detail: "Customize system passcode key artwork")
                }
                NavigationLink {
                    DialerThemeTool()
                } label: {
                    ToolRow(icon: "circle.grid.cross.fill", tint: YoTweaksTheme.accent(for: colorScheme),
                            title: L("Dialer Theme"),
                            detail: L("Replace the Phone dialpad key artwork"))
                }
                NavigationLink {
                    ResolutionTool()
                } label: {
                    ToolRow(icon: "rectangle.ratio.3.to.4", tint: YoTweaksTheme.accent(for: colorScheme),
                            title: L("Change Resolution"),
                            detail: L("Set a custom render resolution"))
                }
                NavigationLink {
                    PosterTool()
                } label: {
                    ToolRow(icon: "photo.on.rectangle.angled", tint: YoTweaksTheme.accent(for: colorScheme),
                            title: L("Wallpapers"),
                            detail: L("Apply PosterBoard .tendies packs"))
                }
                NavigationLink {
                    IconThemeTool()
                } label: {
                    ToolRow(icon: "app.badge.checkmark", tint: YoTweaksTheme.accent(for: colorScheme),
                            title: L("Custom App Icons"),
                            detail: L("Replace icons & auto-hide originals"))
                }
                NavigationLink {
                    BadgeTool()
                } label: {
                    ToolRow(icon: "app.badge", tint: YoTweaksTheme.accent(for: colorScheme),
                            title: L("App Badges"),
                            detail: L("Customize or clear Home Screen red badges"))
                }
                NavigationLink {
                    StatusBarTool()
                } label: {
                    ToolRow(icon: "cellularbars", tint: YoTweaksTheme.accent(for: colorScheme),
                            title: L("Status Bar"),
                            detail: L("Carrier, battery and bars (dual-SIM)"))
                }
                NavigationLink {
                    SpringBoardTool(domains: [.camera], titleKey: "Camera")
                } label: {
                    ToolRow(icon: "camera.aperture", tint: YoTweaksTheme.accent(for: colorScheme),
                            title: L("Camera"),
                            detail: L("Hidden camera switches"))
                }
                NavigationLink {
                    SpringBoardTool(domains: [.springboard, .globalPreferences, .sharingd, .coreAnimation, .safari, .pasteboard, .accessibility, .coreMotion, .appStore, .backboardd], titleKey: "System Tweaks")
                } label: {
                    ToolRow(icon: "switch.2", tint: YoTweaksTheme.accent(for: colorScheme),
                            title: L("System Tweaks"),
                            detail: L("Hidden preference toggles"))
                }
                NavigationLink {
                    SystemActionsView()
                } label: {
                    ToolRow(icon: "wrench.and.screwdriver.fill", tint: YoTweaksTheme.accent(for: colorScheme),
                            title: L("System Actions"),
                            detail: L("Screen Time & watchOS compatibility"))
                }
                NavigationLink {
                    CleanerView()
                } label: {
                    ToolRow(icon: "sparkles", tint: YoTweaksTheme.accent(for: colorScheme),
                            title: L("Cleaner"),
                            detail: L("Free app caches and logs"))
                }
                NavigationLink {
                    CallToneTool()
                } label: {
                    ToolRow(icon: "phone.badge.waveform", tint: YoTweaksTheme.accent(for: colorScheme),
                            title: L("Call Recording Tones"),
                            detail: L("Silence the disclosure beeps"))
                }
                NavigationLink {
                    ProfilesTool()
                } label: {
                    ToolRow(icon: "checklist", tint: YoTweaksTheme.accent(for: colorScheme),
                            title: L("Configuration Profiles"),
                            detail: L("Edit restriction & supervision switches"))
                }
            }

            Section {
                Button {
                    model.respring()
                } label: {
                    ToolRow(icon: "arrow.triangle.2.circlepath", tint: YoTweaksTheme.accent(for: colorScheme),
                            title: L("Refresh SpringBoard"),
                            detail: L("Reload the home screen to apply system changes"))
                }
                NavigationLink {
                    SettingsTransfer()
                } label: {
                    ToolRow(icon: "arrow.left.arrow.right", tint: YoTweaksTheme.accent(for: colorScheme),
                            title: L("Transfer settings"),
                            detail: L("Import or export settings and presets"))
                }
                NavigationLink {
                    LogView()
                } label: {
                    ToolRow(icon: "text.alignleft", tint: YoTweaksTheme.accent(for: colorScheme),
                            title: L("Session Log"),
                            detail: L("What each operation did"))
                }
            }
        }
        .scrollContentBackground(.hidden)
        .background(YoTweaksBackdrop())
        .navigationTitle(Brand.name)
        .alert(L("Access"), isPresented: Binding(
            get: { model.accessTestResult != nil || model.carrierError != nil },
            set: { if !$0 { model.accessTestResult = nil; model.carrierError = nil } }
        )) {
            Button(L("OK")) { model.accessTestResult = nil; model.carrierError = nil }
        } message: {
            Text(model.accessTestResult ?? model.carrierError ?? "")
        }
    }
}

struct ToolRow: View {
    let icon: String
    let tint: Color
    let title: String
    let detail: String
    @AppStorage(IconStyleSetting.key) private var useGlassIcons = false

    var body: some View {
        HStack(spacing: 12) {
            iconBadge
            VStack(alignment: .leading, spacing: 2) {
                Text(title).foregroundStyle(.primary)
                Text(detail).font(.caption).foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 2)
    }

    @ViewBuilder
    private var iconBadge: some View {
        if useGlassIcons {
            // Liquid Glass badge: a translucent glass surface tinted by the tool.
            Image(systemName: icon)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(tint)
                .frame(width: 30, height: 30)
                .facetGlassSurface(cornerRadius: 8, tint: tint.opacity(0.35))
        } else {
            Image(systemName: icon)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 30, height: 30)
                .background(tint, in: RoundedRectangle(cornerRadius: 7, style: .continuous))
        }
    }
}


/// Folder picker for the blobswap carrier. Uses UIDocumentPickerViewController
/// directly (`asCopy: false`) instead of SwiftUI's `.fileImporter`, so the
/// folder chosen under "On My iPhone" keeps its FileProvider identifier. The
/// SwiftUI importer can return a URL whose bookmark lacks that identifier,
/// which makes Hotd0g.saveCarrier reject an otherwise valid carrier folder.
private struct CarrierFolderPicker: UIViewControllerRepresentable {
    let onPick: @MainActor (URL) -> Void

    func makeCoordinator() -> Coordinator { Coordinator(onPick: onPick) }

    func makeUIViewController(context: Context) -> UIDocumentPickerViewController {
        let picker = UIDocumentPickerViewController(forOpeningContentTypes: [.folder], asCopy: false)
        picker.allowsMultipleSelection = false
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ controller: UIDocumentPickerViewController, context: Context) {}

    @MainActor
    final class Coordinator: NSObject, UIDocumentPickerDelegate {
        private let onPick: @MainActor (URL) -> Void
        private var completed = false

        init(onPick: @escaping @MainActor (URL) -> Void) { self.onPick = onPick }

        func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
            guard !completed, let url = urls.first else { return }
            completed = true
            onPick(url)
        }
    }
}


private struct YoTweaksHero: View {
    @Environment(\.colorScheme) private var colorScheme
    @State private var highlightOffset: CGFloat = -1.2

    var body: some View {
        HStack(spacing: 14) {
            BrandMark(size: 64)
                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                .shadow(color: YoTweaksTheme.primaryMetal(for: colorScheme).opacity(0.28), radius: 12, y: 6)
            VStack(alignment: .leading, spacing: 4) {
                Text(Brand.name)
                    .font(.title2.weight(.bold))
                    .foregroundStyle(YoTweaksTheme.heroForeground(for: colorScheme))
                Text(L("Your iPhone, your rules."))
                    .font(.subheadline)
                    .foregroundStyle(YoTweaksTheme.heroSecondary(for: colorScheme))
            }
            Spacer(minLength: 0)
        }
        .padding(18)
        .background {
            YoTweaksTheme.heroGradient(for: colorScheme)
                .overlay {
                    LinearGradient(
                        colors: [.clear, YoTweaksTheme.primaryMetal(for: colorScheme).opacity(0.16), .clear],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                    .frame(width: 72)
                    .rotationEffect(.degrees(18))
                    .offset(x: highlightOffset * 420)
                    .blendMode(.screen)
                }
                .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        }
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .stroke(YoTweaksTheme.primaryMetal(for: colorScheme).opacity(0.28), lineWidth: 1)
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 3.2).repeatForever(autoreverses: false)) {
                highlightOffset = 1.2
            }
        }
    }
}
