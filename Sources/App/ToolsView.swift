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
    @EnvironmentObject private var theme: YoTweaksThemeStore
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
                    ToolRow(icon: "stethoscope", tint: YoTweaksTheme.accent(for: colorScheme, palette: theme.palette),
                            title: L("Test Access"),
                            detail: L("Check the exploit against system folders"))
                }
                NavigationLink {
                    SandboxTokenView()
                } label: {
                    ToolRow(icon: "key.horizontal.fill", tint: YoTweaksTheme.accent(for: colorScheme, palette: theme.palette),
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
                    ToolRow(icon: "creditcard", tint: YoTweaksTheme.accent(for: colorScheme, palette: theme.palette),
                            title: L("Wallet Card Face"),
                            detail: L("Replace pass artwork"))
                }
            }

            Section(L("System")) {
                NavigationLink {
                    LockScreenTool(refreshSpringBoard: { model.respring() })
                } label: {
                    ToolRow(icon: "circle.grid.3x3.fill", tint: YoTweaksTheme.accent(for: colorScheme, palette: theme.palette),
                            title: "Passcode Theme",
                            detail: "Customize system passcode key artwork")
                }
                NavigationLink {
                    DialerThemeTool()
                } label: {
                    ToolRow(icon: "circle.grid.cross.fill", tint: YoTweaksTheme.accent(for: colorScheme, palette: theme.palette),
                            title: L("Dialer Theme"),
                            detail: L("Replace the Phone dialpad key artwork"))
                }
                NavigationLink {
                    ResolutionTool()
                } label: {
                    ToolRow(icon: "rectangle.ratio.3.to.4", tint: YoTweaksTheme.accent(for: colorScheme, palette: theme.palette),
                            title: L("Change Resolution"),
                            detail: L("Set a custom render resolution"))
                }
                NavigationLink {
                    PosterTool()
                } label: {
                    ToolRow(icon: "photo.on.rectangle.angled", tint: YoTweaksTheme.accent(for: colorScheme, palette: theme.palette),
                            title: L("Wallpapers"),
                            detail: L("Apply PosterBoard .tendies packs"))
                }
                NavigationLink {
                    IconThemeTool()
                } label: {
                    ToolRow(icon: "app.badge.checkmark", tint: YoTweaksTheme.accent(for: colorScheme, palette: theme.palette),
                            title: L("Custom App Icons"),
                            detail: L("Replace icons & auto-hide originals"))
                }
                NavigationLink {
                    BadgeTool()
                } label: {
                    ToolRow(icon: "app.badge", tint: YoTweaksTheme.accent(for: colorScheme, palette: theme.palette),
                            title: L("App Badges"),
                            detail: L("Customize or clear Home Screen red badges"))
                }
                NavigationLink {
                    StatusBarTool()
                } label: {
                    ToolRow(icon: "cellularbars", tint: YoTweaksTheme.accent(for: colorScheme, palette: theme.palette),
                            title: L("Status Bar"),
                            detail: L("Carrier, battery and bars (dual-SIM)"))
                }
                NavigationLink {
                    SpringBoardTool(domains: [.camera], titleKey: "Camera")
                } label: {
                    ToolRow(icon: "camera.aperture", tint: YoTweaksTheme.accent(for: colorScheme, palette: theme.palette),
                            title: L("Camera"),
                            detail: L("Hidden camera switches"))
                }
                NavigationLink {
                    SpringBoardTool(domains: [.springboard, .globalPreferences, .sharingd, .coreAnimation, .safari, .pasteboard, .accessibility, .coreMotion, .appStore, .backboardd], titleKey: "System Tweaks")
                } label: {
                    ToolRow(icon: "switch.2", tint: YoTweaksTheme.accent(for: colorScheme, palette: theme.palette),
                            title: L("System Tweaks"),
                            detail: L("Hidden preference toggles"))
                }
                NavigationLink {
                    SystemActionsView()
                } label: {
                    ToolRow(icon: "wrench.and.screwdriver.fill", tint: YoTweaksTheme.accent(for: colorScheme, palette: theme.palette),
                            title: L("System Actions"),
                            detail: L("Screen Time & watchOS compatibility"))
                }
                NavigationLink {
                    CleanerView()
                } label: {
                    ToolRow(icon: "sparkles", tint: YoTweaksTheme.accent(for: colorScheme, palette: theme.palette),
                            title: L("Cleaner"),
                            detail: L("Free app caches and logs"))
                }
                NavigationLink {
                    CallToneTool()
                } label: {
                    ToolRow(icon: "phone.badge.waveform", tint: YoTweaksTheme.accent(for: colorScheme, palette: theme.palette),
                            title: L("Call Recording Tones"),
                            detail: L("Silence the disclosure beeps"))
                }
                NavigationLink {
                    ProfilesTool()
                } label: {
                    ToolRow(icon: "checklist", tint: YoTweaksTheme.accent(for: colorScheme, palette: theme.palette),
                            title: L("Configuration Profiles"),
                            detail: L("Edit restriction & supervision switches"))
                }
            }

            Section {
                Button {
                    model.respring()
                } label: {
                    ToolRow(icon: "arrow.triangle.2.circlepath", tint: YoTweaksTheme.accent(for: colorScheme, palette: theme.palette),
                            title: L("Refresh SpringBoard"),
                            detail: L("Reload the home screen to apply system changes"))
                }
                NavigationLink {
                    SettingsTransfer()
                } label: {
                    ToolRow(icon: "arrow.left.arrow.right", tint: YoTweaksTheme.accent(for: colorScheme, palette: theme.palette),
                            title: L("Transfer settings"),
                            detail: L("Import or export settings and presets"))
                }
                NavigationLink {
                    LogView()
                } label: {
                    ToolRow(icon: "text.alignleft", tint: YoTweaksTheme.accent(for: colorScheme, palette: theme.palette),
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
    @EnvironmentObject private var theme: YoTweaksThemeStore
    @State private var highlightOffset: CGFloat = -1.2

    var body: some View {
        HStack(spacing: 14) {
            BrandMark(size: 64)
                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                .shadow(color: YoTweaksTheme.primaryMetal(for: colorScheme, palette: theme.palette).opacity(0.28), radius: 12, y: 6)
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
            YoTweaksTheme.heroGradient(for: colorScheme, palette: theme.palette)
                .overlay {
                    LinearGradient(
                        colors: [.clear, YoTweaksTheme.primaryMetal(for: colorScheme, palette: theme.palette).opacity(0.20), .clear],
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
                .stroke(YoTweaksTheme.primaryMetal(for: colorScheme, palette: theme.palette).opacity(0.34), lineWidth: 1)
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 3.2).repeatForever(autoreverses: false)) {
                highlightOffset = 1.2
            }
        }
    }
}

// MARK: - YoTweaks redesigned category navigation

private struct YoTweaksHubBackground<Content: View>: View {
    let content: Content
    init(@ViewBuilder content: () -> Content) { self.content = content() }
    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 20) { content }
                .padding(.horizontal, 18)
                .padding(.vertical, 14)
        }
        .background(YoTweaksBackdrop())
        .scrollBounceBehavior(.basedOnSize)
    }
}

private struct YoTweaksFeatureCard: View {
    @Environment(\.colorScheme) private var colorScheme
    @EnvironmentObject private var theme: YoTweaksThemeStore
    let icon: String
    let title: String
    let detail: String
    var tint: Color? = nil
    var badge: String? = nil

    private var color: Color { tint ?? YoTweaksTheme.accent(for: colorScheme, palette: theme.palette) }

    var body: some View {
        HStack(spacing: 13) {
            Image(systemName: icon)
                .font(.system(size: 18, weight: .bold))
                .foregroundStyle(color)
                .frame(width: 43, height: 43)
                .background(color.opacity(0.15), in: RoundedRectangle(cornerRadius: 13, style: .continuous))
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 6) {
                    Text(title).font(.subheadline.weight(.semibold)).foregroundStyle(.primary)
                    if let badge { Text(badge).font(.caption2.weight(.bold)).foregroundStyle(color) }
                }
                Text(detail).font(.caption).foregroundStyle(.secondary).lineLimit(2)
            }
            Spacer(minLength: 0)
            Image(systemName: "chevron.right")
                .font(.caption.weight(.bold))
                .foregroundStyle(.tertiary)
        }
        .padding(14)
        .background(YoTweaksTheme.surface(for: colorScheme, palette: theme.palette), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(color.opacity(0.16), lineWidth: 1))
        .shadow(color: .black.opacity(colorScheme == .dark ? 0.16 : 0.06), radius: 12, y: 6)
    }
}

private struct YoTweaksSectionTitle: View {
    @Environment(\.colorScheme) private var colorScheme
    @EnvironmentObject private var theme: YoTweaksThemeStore
    let eyebrow: String
    let title: String
    let detail: String
    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(eyebrow.uppercased()).font(.caption.weight(.bold)).tracking(1.4)
                .foregroundStyle(YoTweaksTheme.accent(for: colorScheme, palette: theme.palette))
            Text(title).font(.largeTitle.weight(.bold)).foregroundStyle(.primary)
            Text(detail).font(.subheadline).foregroundStyle(.secondary)
        }
    }
}

struct YoTweaksDashboardView: View {
    @Environment(\.colorScheme) private var colorScheme
    @EnvironmentObject private var theme: YoTweaksThemeStore
    @Binding var selectedTab: Int
    @State private var showThemes = false

    var body: some View {
        YoTweaksHubBackground {
            HStack {
                BrandMark(size: 48)
                VStack(alignment: .leading, spacing: 2) {
                    Text("YoTweaks").font(.title3.weight(.bold))
                    Text("Seu iPhone. Suas regras.").font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
                Button { showThemes = true } label: {
                    Image(systemName: theme.palette.icon)
                        .font(.headline.weight(.bold))
                        .foregroundStyle(theme.palette.swatch)
                        .frame(width: 42, height: 42)
                        .background(theme.palette.swatch.opacity(0.16), in: Circle())
                }
                .accessibilityLabel("Trocar tema")
            }

            YoTweaksSectionTitle(eyebrow: "Painel", title: "Tudo no seu lugar.", detail: "Escolha uma área para começar uma ação.")

            HStack(spacing: 12) {
                YoTweaksDashboardTile(icon: "lock.shield.fill", title: "Acesso", color: theme.palette.swatch) { selectedTab = 1 }
                YoTweaksDashboardTile(icon: "paintpalette.fill", title: "Visual", color: theme.palette.swatch) { selectedTab = 2 }
                YoTweaksDashboardTile(icon: "slider.horizontal.3", title: "Sistema", color: theme.palette.swatch) { selectedTab = 3 }
            }

            VStack(alignment: .leading, spacing: 10) {
                Text("Ações rápidas").font(.headline)
                NavigationLink { ResolutionTool() } label: {
                    YoTweaksFeatureCard(icon: "rectangle.ratio.3.to.4", title: "Resolução", detail: "Ajuste a renderização do dispositivo")
                }
                NavigationLink { IconThemeTool() } label: {
                    YoTweaksFeatureCard(icon: "app.badge.checkmark", title: "Ícones personalizados", detail: "Aplique uma identidade visual aos apps")
                }
                NavigationLink { SpringBoardTool(domains: [.springboard, .globalPreferences, .sharingd, .coreAnimation, .safari, .pasteboard, .accessibility, .coreMotion, .appStore, .backboardd], titleKey: "System Tweaks") } label: {
                    YoTweaksFeatureCard(icon: "switch.2", title: "Ajustes do sistema", detail: "Controles avançados do SpringBoard")
                }
            }
        }
        .navigationTitle("Início")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showThemes) { YoTweaksThemePickerView() }
    }
}

private struct YoTweaksDashboardTile: View {
    let icon: String
    let title: String
    let color: Color
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            VStack(spacing: 8) {
                Image(systemName: icon).font(.title3.weight(.bold)).foregroundStyle(color)
                Text(title).font(.caption.weight(.semibold)).foregroundStyle(.primary)
            }
            .frame(maxWidth: .infinity).frame(height: 82)
            .background(color.opacity(0.12), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(color.opacity(0.22), lineWidth: 1))
        }
        .buttonStyle(.plain)
    }
}

struct YoTweaksAccessView: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.colorScheme) private var colorScheme
    @EnvironmentObject private var theme: YoTweaksThemeStore
    @State private var showCarrierPicker = false
    var body: some View {
        YoTweaksHubBackground {
            YoTweaksSectionTitle(eyebrow: "Acesso", title: "Conecte o YoTweaks.", detail: "Prepare o acesso seguro às pastas do sistema.")
            Button { showCarrierPicker = true } label: {
                YoTweaksFeatureCard(icon: model.hasCarrier ? "checkmark.shield.fill" : "folder.badge.plus", title: model.hasCarrier ? "Acesso configurado" : "Configurar acesso", detail: model.carrierDetail, tint: model.hasCarrier ? .green : .orange)
            }
            Button { model.testAccess() } label: {
                YoTweaksFeatureCard(icon: "stethoscope", title: "Testar acesso", detail: "Verifique o acesso às pastas do sistema")
            }
            NavigationLink { SandboxTokenView() } label: {
                YoTweaksFeatureCard(icon: "key.horizontal.fill", title: "Token Sandbox", detail: "Execute com qualquer Bundle ID")
            }
            Text("O YoTweaks usa apenas o identificador FileProvider da pasta escolhida; o conteúdo dela nunca é lido.")
                .font(.footnote).foregroundStyle(.secondary).padding(.horizontal, 4)
        }
        .navigationTitle("Acesso")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showCarrierPicker) { CarrierFolderPicker { url in model.setCarrier(url) }.ignoresSafeArea() }
        .alert(L("Access"), isPresented: Binding(get: { model.accessTestResult != nil || model.carrierError != nil }, set: { if !$0 { model.accessTestResult = nil; model.carrierError = nil } })) {
            Button(L("OK")) { model.accessTestResult = nil; model.carrierError = nil }
        } message: { Text(model.accessTestResult ?? model.carrierError ?? "") }
    }
}

struct YoTweaksCustomizeView: View {
    var body: some View {
        YoTweaksHubBackground {
            YoTweaksSectionTitle(eyebrow: "Visual", title: "Personalize tudo.", detail: "Ícones, telas, sons e aparência em uma única área.")
            NavigationLink { IconThemeTool() } label: { YoTweaksFeatureCard(icon: "app.badge.checkmark", title: "Ícones personalizados", detail: "Substitua ícones e oculte os originais") }
            NavigationLink { LockScreenTool(refreshSpringBoard: {}) } label: { YoTweaksFeatureCard(icon: "circle.grid.3x3.fill", title: "Tela de bloqueio", detail: "Personalize as teclas do código") }
            NavigationLink { DialerThemeTool() } label: { YoTweaksFeatureCard(icon: "circle.grid.cross.fill", title: "Discador", detail: "Troque a arte das teclas do telefone") }
            NavigationLink { WalletCardTool() } label: { YoTweaksFeatureCard(icon: "creditcard.fill", title: "Wallet", detail: "Atualize a aparência dos cartões") }
            NavigationLink { BadgeTool() } label: { YoTweaksFeatureCard(icon: "app.badge.fill", title: "Emblemas", detail: "Personalize ou limpe os badges") }
            NavigationLink { CallToneTool() } label: { YoTweaksFeatureCard(icon: "phone.badge.waveform.fill", title: "Sons de chamada", detail: "Controle os bipes de aviso") }
        }
        .navigationTitle("Visual")
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct YoTweaksSystemView: View {
    @EnvironmentObject private var model: AppModel
    var body: some View {
        YoTweaksHubBackground {
            YoTweaksSectionTitle(eyebrow: "Sistema", title: "Ajustes avançados.", detail: "Ferramentas organizadas para cada parte do iOS.")
            NavigationLink { StatusBarTool() } label: { YoTweaksFeatureCard(icon: "cellularbars", title: "Barra de status", detail: "Operadora, bateria e sinal") }
            NavigationLink { PosterTool() } label: { YoTweaksFeatureCard(icon: "photo.on.rectangle.angled", title: "Papéis de parede", detail: "Aplique pacotes PosterBoard") }
            NavigationLink { SpringBoardTool(domains: [.camera], titleKey: "Camera") } label: { YoTweaksFeatureCard(icon: "camera.aperture", title: "Câmera", detail: "Controles ocultos da câmera") }
            NavigationLink { ResolutionTool() } label: { YoTweaksFeatureCard(icon: "rectangle.ratio.3.to.4", title: "Resolução", detail: "Defina uma resolução personalizada") }
            NavigationLink { SpringBoardTool(domains: [.springboard, .globalPreferences, .sharingd, .coreAnimation, .safari, .pasteboard, .accessibility, .coreMotion, .appStore, .backboardd], titleKey: "System Tweaks") } label: { YoTweaksFeatureCard(icon: "switch.2", title: "Ajustes ocultos", detail: "Alterne preferências avançadas") }
            NavigationLink { SystemActionsView() } label: { YoTweaksFeatureCard(icon: "wrench.and.screwdriver.fill", title: "Ações do sistema", detail: "Screen Time e compatibilidade watchOS") }
            NavigationLink { CleanerView() } label: { YoTweaksFeatureCard(icon: "sparkles", title: "Limpeza", detail: "Libere caches e logs") }
            NavigationLink { FilesAndPatchesView() } label: {
                YoTweaksFeatureCard(icon: "folder.badge.gearshape", title: "Arquivos e patches",
                                    detail: "App Containers, App Groups, arquivos e pacotes .3105/.3106")
            }
            NavigationLink { ProfilesTool() } label: { YoTweaksFeatureCard(icon: "checklist", title: "Perfis", detail: "Edite restrições e supervisão") }
            Button { model.respring() } label: { YoTweaksFeatureCard(icon: "arrow.triangle.2.circlepath", title: "Atualizar SpringBoard", detail: "Recarregue a tela inicial") }
        }
        .navigationTitle("Sistema")
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct YoTweaksMoreView: View {
    @State private var showThemes = false
    var body: some View {
        YoTweaksHubBackground {
            YoTweaksSectionTitle(eyebrow: "Mais", title: "Controle do app.", detail: "Backups, aparência, logs e informações.")
            Button { showThemes = true } label: { YoTweaksFeatureCard(icon: "paintbrush.pointed.fill", title: "Temas e aparência", detail: "Escolha cores e modo claro/escuro") }
            NavigationLink { BackupsView() } label: { YoTweaksFeatureCard(icon: "clock.arrow.circlepath", title: "Backups", detail: "Restaure configurações anteriores") }
            NavigationLink { SettingsView() } label: { YoTweaksFeatureCard(icon: "gearshape.fill", title: "Configurações", detail: "Preferências do YoTweaks") }
            NavigationLink { SettingsTransfer() } label: { YoTweaksFeatureCard(icon: "arrow.left.arrow.right", title: "Transferir configurações", detail: "Importe ou exporte presets") }
            NavigationLink { LogView() } label: { YoTweaksFeatureCard(icon: "text.alignleft", title: "Log da sessão", detail: "Veja todas as operações executadas") }
            NavigationLink { AboutView() } label: { YoTweaksFeatureCard(icon: "info.circle.fill", title: "Sobre o YoTweaks", detail: "Versão, licença e diagnósticos") }
        }
        .navigationTitle("Mais")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showThemes) { YoTweaksThemePickerView() }
    }
}

struct YoTweaksThemePickerView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var colorScheme
    @EnvironmentObject private var theme: YoTweaksThemeStore

    var body: some View {
        NavigationStack {
            YoTweaksHubBackground {
                YoTweaksSectionTitle(eyebrow: "Aparência", title: "Escolha sua atmosfera.", detail: "As preferências ficam salvas neste dispositivo.")
                VStack(alignment: .leading, spacing: 10) {
                    Text("Paleta de cores").font(.headline)
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                        ForEach(YoTweaksPalette.allCases) { palette in
                            Button { withAnimation(.easeInOut(duration: 0.2)) { theme.palette = palette } } label: {
                                HStack(spacing: 10) {
                                    Circle().fill(palette.swatch).frame(width: 24, height: 24)
                                    Text(palette.title).font(.subheadline.weight(.semibold))
                                    Spacer()
                                    if theme.palette == palette { Image(systemName: "checkmark.circle.fill") }
                                }
                                .foregroundStyle(.primary)
                                .padding(12)
                                .background(palette.swatch.opacity(theme.palette == palette ? 0.22 : 0.10), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                                .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(palette.swatch.opacity(0.30), lineWidth: 1))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                VStack(alignment: .leading, spacing: 10) {
                    Text("Modo de aparência").font(.headline)
                    HStack(spacing: 8) {
                        ForEach(["system", "light", "dark"], id: \.self) { mode in
                            let item: (title: String, icon: String) = {
                                switch mode {
                                case "light": return ("Claro", "sun.max.fill")
                                case "dark": return ("Escuro", "moon.fill")
                                default: return ("Sistema", "circle.lefthalf.filled")
                                }
                            }()
                            Button { withAnimation { theme.appearance = mode } } label: {
                                Label(item.title, systemImage: item.icon).font(.caption.weight(.semibold)).frame(maxWidth: .infinity).padding(.vertical, 11)
                            }
                            .buttonStyle(.plain)
                            .foregroundStyle(theme.appearance == mode ? .white : .primary)
                            .background(theme.appearance == mode ? theme.palette.swatch : YoTweaksTheme.surface(for: colorScheme, palette: theme.palette), in: Capsule())
                        }
                    }
                }
            }
            .navigationTitle("Temas")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .topBarTrailing) { Button("OK") { dismiss() } } }
        }
        .presentationDetents([.medium, .large])
    }
}
