// SPDX-License-Identifier: GPL-3.0-only
//
//  YoTweaksTheme.swift
//  Neutral metallic visual language for light and dark appearances.
//

import SwiftUI

enum YoTweaksTheme {
    static func background(for scheme: ColorScheme) -> Color {
        scheme == .dark ? Color(red: 0.055, green: 0.060, blue: 0.070) : Color(red: 0.965, green: 0.955, blue: 0.935)
    }

    static func surface(for scheme: ColorScheme) -> Color {
        scheme == .dark ? Color(red: 0.105, green: 0.110, blue: 0.125) : Color.white.opacity(0.78)
    }

    static func primaryMetal(for scheme: ColorScheme) -> Color {
        scheme == .dark ? Color(red: 0.82, green: 0.84, blue: 0.87) : Color(red: 0.27, green: 0.28, blue: 0.30)
    }

    static func accent(for scheme: ColorScheme) -> Color {
        scheme == .dark ? Color(red: 0.76, green: 0.78, blue: 0.82) : Color(red: 0.32, green: 0.34, blue: 0.37)
    }

    static func heroGradient(for scheme: ColorScheme) -> LinearGradient {
        if scheme == .dark {
            return LinearGradient(
                colors: [Color(red: 0.20, green: 0.21, blue: 0.24), Color(red: 0.08, green: 0.09, blue: 0.11), Color(red: 0.28, green: 0.29, blue: 0.31)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        }
        return LinearGradient(
            colors: [Color(red: 0.98, green: 0.97, blue: 0.95), Color(red: 0.86, green: 0.84, blue: 0.80), Color(red: 0.98, green: 0.97, blue: 0.94)],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    static func heroForeground(for scheme: ColorScheme) -> Color {
        scheme == .dark ? Color(red: 0.94, green: 0.95, blue: 0.97) : Color(red: 0.12, green: 0.13, blue: 0.15)
    }

    static func heroSecondary(for scheme: ColorScheme) -> Color {
        scheme == .dark ? Color.white.opacity(0.68) : Color.black.opacity(0.58)
    }
}

struct YoTweaksBackdrop: View {
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        ZStack {
            YoTweaksTheme.background(for: colorScheme)
            RadialGradient(
                colors: [YoTweaksTheme.primaryMetal(for: colorScheme).opacity(colorScheme == .dark ? 0.10 : 0.08), .clear],
                center: .topTrailing,
                startRadius: 10,
                endRadius: 430
            )
            LinearGradient(
                colors: [.clear, YoTweaksTheme.primaryMetal(for: colorScheme).opacity(colorScheme == .dark ? 0.035 : 0.06)],
                startPoint: .top,
                endPoint: .bottom
            )
        }
        .ignoresSafeArea()
    }
}
