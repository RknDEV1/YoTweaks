// SPDX-License-Identifier: GPL-3.0-only
//
//  RootView.swift
//  YoTweaks root navigation organized by function category.
//

import SwiftUI

struct RootView: View {
    @Environment(\.colorScheme) private var colorScheme
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var theme: YoTweaksThemeStore
    @EnvironmentObject private var springboard: SpringBoardModel
    @EnvironmentObject private var statusBar: StatusBarModel
    @EnvironmentObject private var tones: ToneModel
    @EnvironmentObject private var iconTheme: IconThemeModel
    @EnvironmentObject private var badges: BadgeModel
    @AppStorage("Facet.acceptedWelcome.v2") private var acceptedWelcome = false
    @State private var tab = 0

    private var activeOperation: (title: String, log: [String])? {
        if model.busy { return (model.busyTitle, model.log) }
        if springboard.busy { return (springboard.busyTitle, springboard.log) }
        if statusBar.busy { return (statusBar.busyTitle, statusBar.log) }
        if tones.busy { return (tones.busyTitle, tones.log) }
        if iconTheme.busy { return (iconTheme.busyTitle, iconTheme.log) }
        if badges.busy { return (badges.busyTitle, badges.log) }
        return nil
    }

    var body: some View {
        TabView(selection: $tab) {
            NavigationStack { YoTweaksDashboardView(selectedTab: $tab) }
                .tabItem { Label("Início", systemImage: "sparkles") }
                .tag(0)
            NavigationStack { YoTweaksAccessView() }
                .tabItem { Label("Acesso", systemImage: "lock.shield.fill") }
                .tag(1)
            NavigationStack { YoTweaksCustomizeView() }
                .tabItem { Label("Visual", systemImage: "paintpalette.fill") }
                .tag(2)
            NavigationStack { YoTweaksSystemView() }
                .tabItem { Label("Sistema", systemImage: "slider.horizontal.3") }
                .tag(3)
            NavigationStack { YoTweaksMoreView() }
                .tabItem { Label("Mais", systemImage: "ellipsis.circle.fill") }
                .tag(4)
        }
        .tint(YoTweaksTheme.accent(for: colorScheme, palette: theme.palette))
        .preferredColorScheme(theme.colorScheme)
        .background(YoTweaksBackdrop())
        .toolbarBackground(.visible, for: .tabBar)
        .toolbarBackground(YoTweaksTheme.surface(for: colorScheme, palette: theme.palette), for: .tabBar)
        .overlay {
            if let activeOperation {
                BusyOverlay(title: activeOperation.title.isEmpty ? L("Working…") : activeOperation.title, log: activeOperation.log)
                    .zIndex(20)
            }
        }
        .task { await model.bootstrap() }
        .sheet(isPresented: Binding(get: { !acceptedWelcome }, set: { _ in })) {
            WelcomeView { acceptedWelcome = true }
        }
        .fullScreenCover(isPresented: $model.isRespringing) {
            NeoSpringView()
        }
        .onAppear {
            if RespringBridge.consumePending() { model.respring() }
        }
        .onReceive(NotificationCenter.default.publisher(for: .facetTriggerRespring)) { _ in
            _ = RespringBridge.consumePending()
            model.respring()
        }
    }
}

/// App icon rendered as a small rounded logo for headers.
struct BrandMark: View {
    var size: CGFloat = 44
    var body: some View {
        Image("AppMark")
            .resizable()
            .frame(width: size, height: size)
            .clipShape(RoundedRectangle(cornerRadius: size * 0.22, style: .continuous))
            .accessibilityHidden(true)
    }
}
