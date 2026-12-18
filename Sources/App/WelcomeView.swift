// SPDX-License-Identifier: GPL-3.0-only
//
//  WelcomeView.swift
//  Animated first-run onboarding and disclaimer.
//

import SwiftUI

struct WelcomeView: View {
    @Environment(\.colorScheme) private var colorScheme
    @EnvironmentObject private var theme: YoTweaksThemeStore
    let onContinue: () -> Void
    @State private var page = 0
    @State private var appeared = false

    private let pageCount = 5

    var body: some View {
        ZStack {
            YoTweaksBackdrop()
            TabView(selection: $page) {
                YoTweaksIntroPage(page: 0, icon: "wand.and.stars", title: "Bem-vindo ao YoTweaks", detail: "Uma nova forma de personalizar seu iPhone com segurança, controle e estilo.", accent: theme.palette.swatch)
                    .tag(0)
                YoTweaksIntroPage(page: 1, icon: "lock.shield.fill", title: "Comece pelo acesso", detail: "Escolha uma pasta em On My iPhone e acompanhe cada operação com transparência.", accent: theme.palette.swatch)
                    .tag(1)
                YoTweaksIntroPage(page: 2, icon: "paintpalette.fill", title: "Crie sua identidade", detail: "Personalize ícones, tela de bloqueio, discador, Wallet, badges e sons.", accent: theme.palette.swatch)
                    .tag(2)
                YoTweaksIntroPage(page: 3, icon: "slider.horizontal.3", title: "Explore o sistema", detail: "Ajuste resolução, barra de status, wallpapers, SpringBoard e muito mais.", accent: theme.palette.swatch)
                    .tag(3)
                YoTweaksDisclaimerPage()
                    .tag(4)
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            .animation(.easeInOut(duration: 0.35), value: page)
            .safeAreaInset(edge: .bottom) {
                VStack(spacing: 14) {
                    HStack(spacing: 7) {
                        ForEach(0..<pageCount, id: \.self) { index in
                            Capsule()
                                .fill(index == page ? theme.palette.swatch : Color.primary.opacity(0.14))
                                .frame(width: index == page ? 24 : 7, height: 7)
                                .animation(.spring(response: 0.35), value: page)
                        }
                    }
                    HStack(spacing: 12) {
                        if page > 0 {
                            Button("Voltar") { withAnimation { page -= 1 } }
                                .buttonStyle(.bordered)
                        }
                        Button(page == pageCount - 1 ? "Começar a usar" : "Continuar") {
                            if page == pageCount - 1 { onContinue() }
                            else { withAnimation { page += 1 } }
                        }
                        .fontWeight(.semibold)
                        .buttonStyle(.borderedProminent)
                        .tint(theme.palette.swatch)
                        .controlSize(.large)
                        .frame(maxWidth: .infinity)
                    }
                }
                .padding(.horizontal, 22)
                .padding(.top, 12)
                .padding(.bottom, 8)
                .background(.ultraThinMaterial)
            }
        }
        .preferredColorScheme(theme.colorScheme)
        .interactiveDismissDisabled()
        .onAppear {
            withAnimation(.easeOut(duration: 0.8)) { appeared = true }
        }
    }
}

private struct YoTweaksIntroPage: View {
    let page: Int
    let icon: String
    let title: String
    let detail: String
    let accent: Color
    @State private var orbit = false
    @State private var pulse = false

    var body: some View {
        VStack(spacing: 26) {
            Spacer(minLength: 20)
            ZStack {
                Circle()
                    .fill(accent.opacity(0.10))
                    .frame(width: 250, height: 250)
                    .scaleEffect(pulse ? 1.08 : 0.92)
                Circle()
                    .stroke(accent.opacity(0.24), lineWidth: 1.5)
                    .frame(width: 205, height: 205)
                    .rotationEffect(.degrees(orbit ? 360 : 0))
                Circle()
                    .trim(from: 0.08, to: 0.36)
                    .stroke(accent, style: StrokeStyle(lineWidth: 7, lineCap: .round))
                    .frame(width: 205, height: 205)
                    .rotationEffect(.degrees(orbit ? -360 : 0))
                Image(systemName: icon)
                    .font(.system(size: 58, weight: .bold))
                    .foregroundStyle(accent)
                    .scaleEffect(pulse ? 1.08 : 0.94)
                    .shadow(color: accent.opacity(0.45), radius: 18)
            }
            .frame(height: 270)
            VStack(spacing: 12) {
                Text("0\(page + 1)")
                    .font(.caption.weight(.bold))
                    .tracking(2)
                    .foregroundStyle(accent)
                Text(title)
                    .font(.system(size: 30, weight: .bold, design: .rounded))
                    .multilineTextAlignment(.center)
                Text(detail)
                    .font(.body)
                    .multilineTextAlignment(.center)
                    .foregroundStyle(.secondary)
                    .lineSpacing(4)
                    .padding(.horizontal, 28)
            }
            Spacer()
        }
        .padding(.horizontal, 18)
        .onAppear {
            withAnimation(.linear(duration: 12).repeatForever(autoreverses: false)) { orbit = true }
            withAnimation(.easeInOut(duration: 1.8).repeatForever(autoreverses: true)) { pulse = true }
        }
    }
}

private struct YoTweaksDisclaimerPage: View {
    @Environment(\.colorScheme) private var colorScheme
    @EnvironmentObject private var theme: YoTweaksThemeStore
    @State private var glow = false

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 18) {
                HStack(spacing: 12) {
                    Image(systemName: "checkmark.shield.fill")
                        .font(.title2.weight(.bold))
                        .foregroundStyle(theme.palette.swatch)
                        .scaleEffect(glow ? 1.08 : 0.94)
                    VStack(alignment: .leading, spacing: 3) {
                        Text("Tudo pronto").font(.title2.weight(.bold))
                        Text("Antes de começar, leia estes pontos").font(.subheadline).foregroundStyle(.secondary)
                    }
                }
                .padding(.top, 28)

                YoTweaksOnboardingNotice(icon: "externaldrive.fill", title: "Faça backup", text: "Faça uma cópia do dispositivo antes de modificar arquivos do sistema.")
                YoTweaksOnboardingNotice(icon: "exclamationmark.triangle.fill", title: "Use com atenção", text: "Algumas mudanças podem reiniciar o SpringBoard ou exigir uma nova aplicação.")
                YoTweaksOnboardingNotice(icon: "iphone.gen3", title: "Compatibilidade", text: "Os recursos variam conforme a versão do iOS, o dispositivo e o método de assinatura.")

                Text("O YoTweaks é fornecido sem garantia, sob a licença GNU GPL v3. Use somente em um dispositivo que pertença a você.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .padding(.top, 4)
            }
            .padding(.horizontal, 22)
            .padding(.bottom, 20)
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 1.4).repeatForever(autoreverses: true)) { glow = true }
        }
    }
}

private struct YoTweaksOnboardingNotice: View {
    let icon: String
    let title: String
    let text: String
    @EnvironmentObject private var theme: YoTweaksThemeStore

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon)
                .font(.headline.weight(.bold))
                .foregroundStyle(theme.palette.swatch)
                .frame(width: 38, height: 38)
                .background(theme.palette.swatch.opacity(0.14), in: RoundedRectangle(cornerRadius: 11, style: .continuous))
            VStack(alignment: .leading, spacing: 4) {
                Text(title).font(.subheadline.weight(.semibold))
                Text(text).font(.footnote).foregroundStyle(.secondary).lineSpacing(2)
            }
        }
        .padding(14)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(theme.palette.swatch.opacity(0.16), lineWidth: 1))
    }
}
