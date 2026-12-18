// SPDX-License-Identifier: GPL-3.0-only
//
//  AboutView.swift
//

import SwiftUI

struct AboutView: View {
    @Environment(\.colorScheme) private var colorScheme
    @EnvironmentObject private var theme: YoTweaksThemeStore
    var body: some View {
        List {
            Section {
                VStack(spacing: 10) {
                    BrandMark(size: 96)
                        .shadow(color: YoTweaksTheme.primaryMetal(for: colorScheme, palette: theme.palette).opacity(0.28), radius: 16, y: 8)
                    Text(Brand.name).font(.largeTitle.weight(.bold))
                    Text(L("A modern toolbox for your iPhone"))
                        .font(.subheadline).foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity).multilineTextAlignment(.center).padding(.vertical, 14)
            }
            Section {
                LabeledContent(L("Supported OS"), value: Brand.osRange)
                LabeledContent("iOS", value: UIDevice.current.systemVersion)
                LabeledContent(L("Version"), value: "\(Brand.version) (\(Brand.build))")
            }
            Section {
                NavigationLink { DiagnosticsView() } label: {
                    Label(L("Diagnostics"), systemImage: "stethoscope")
                }
            }
            Section {
                Text(L("For learning and research. Rewriting system files is unofficial and may make Wallet, SpringBoard or call recording behave unexpectedly. Originals are backed up first, but use at your own risk."))
                    .font(.footnote).foregroundStyle(.secondary)
                Text(L("This software is provided without warranty, under the GNU GPL v3."))
                    .font(.footnote).foregroundStyle(.secondary)
            } footer: {
                Text(L("Source code and required legal notices are included in the repository."))
                    .font(.caption).foregroundStyle(.secondary)
            }
        }
        .scrollContentBackground(.hidden)
        .background(YoTweaksBackdrop())
        .navigationTitle(L("About"))
    }
}

// MARK: - Diagnostics

struct DiagnosticsView: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var springboard: SpringBoardModel
    @EnvironmentObject private var statusBar: StatusBarModel
    @State private var text = ""
    @State private var running = false
    @State private var copied = false

    var body: some View {
        List {
            Section {
                Button { Task { await run() } } label: {
                    HStack {
                        Label(L("Run diagnostics"), systemImage: "play.circle")
                        Spacer(); if running { ProgressView() }
                    }
                }.disabled(running)
            }
            if !text.isEmpty {
                Section {
                    Text(text).font(.caption2.monospaced()).textSelection(.enabled)
                    Button { UIPasteboard.general.string = text; copied = true; DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { copied = false } } label: {
                        Label(copied ? L("Copied") : L("Copy"), systemImage: copied ? "checkmark" : "doc.on.doc")
                    }
                }
            }
        }.navigationTitle(L("Diagnostics")).navigationBarTitleDisplayMode(.inline)
    }

    private func run() async {
        running = true
        await model.runDiagnostics(); await springboard.runDiagnostics(); await statusBar.runDiagnostics()
        let tone = await Task.detached { ToneStore.shared.diagnostics() }.value
        text = ["# Wallet", model.diagnostics, "\n# SpringBoard", springboard.diagnostics, "\n# Status Bar", statusBar.diagnostics, "\n# Call Tones", tone].joined(separator: "\n")
        running = false
    }
}
