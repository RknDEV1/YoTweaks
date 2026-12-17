// SPDX-License-Identifier: GPL-3.0-only
//
//  YoTweaksTheme.swift
//  Adaptive color system and visual language for YoTweaks.
//

import SwiftUI

#if !WIDGET_EXTENSION
enum YoTweaksPalette: String, CaseIterable, Identifiable {
    case graphite
    case ocean
    case violet
    case emerald
    case sunset
    case rose

    var id: String { rawValue }

    var title: String {
        switch self {
        case .graphite: return "Graphite"
        case .ocean: return "Ocean"
        case .violet: return "Violet"
        case .emerald: return "Emerald"
        case .sunset: return "Sunset"
        case .rose: return "Rose"
        }
    }

    var icon: String {
        switch self {
        case .graphite: return "circle.lefthalf.filled"
        case .ocean: return "water.waves"
        case .violet: return "sparkles"
        case .emerald: return "leaf.fill"
        case .sunset: return "sunset.fill"
        case .rose: return "heart.fill"
        }
    }

    var swatch: Color {
        switch self {
        case .graphite: return Color(red: 0.72, green: 0.75, blue: 0.80)
        case .ocean: return Color(red: 0.16, green: 0.60, blue: 0.96)
        case .violet: return Color(red: 0.62, green: 0.38, blue: 0.98)
        case .emerald: return Color(red: 0.16, green: 0.72, blue: 0.50)
        case .sunset: return Color(red: 0.96, green: 0.48, blue: 0.22)
        case .rose: return Color(red: 0.94, green: 0.32, blue: 0.58)
        }
    }
}

@MainActor
final class YoTweaksThemeStore: ObservableObject {
    @Published var palette: YoTweaksPalette {
        didSet { UserDefaults.standard.set(palette.rawValue, forKey: Self.paletteKey) }
    }
    @Published var appearance: String {
        didSet { UserDefaults.standard.set(appearance, forKey: Self.appearanceKey) }
    }

    static let paletteKey = "YoTweaks.palette"
    static let appearanceKey = "YoTweaks.appearance"

    init() {
        palette = YoTweaksPalette(rawValue: UserDefaults.standard.string(forKey: Self.paletteKey) ?? "graphite") ?? .graphite
        appearance = UserDefaults.standard.string(forKey: Self.appearanceKey) ?? "system"
    }

    var colorScheme: ColorScheme? {
        switch appearance {
        case "light": return .light
        case "dark": return .dark
        default: return nil
        }
    }

    func cycleAppearance() {
        appearance = appearance == "system" ? "light" : appearance == "light" ? "dark" : "system"
    }

    var appearanceTitle: String {
        switch appearance {
        case "light": return "Claro"
        case "dark": return "Escuro"
        default: return "Sistema"
        }
    }
}
#endif

enum YoTweaksTheme {
    static func background(for scheme: ColorScheme) -> Color {
        background(for: scheme, palette: .graphite)
    }

    static func background(for scheme: ColorScheme, palette: YoTweaksPalette) -> Color {
        if scheme == .dark {
            switch palette {
            case .graphite: return Color(red: 0.055, green: 0.060, blue: 0.070)
            case .ocean: return Color(red: 0.025, green: 0.075, blue: 0.13)
            case .violet: return Color(red: 0.075, green: 0.045, blue: 0.13)
            case .emerald: return Color(red: 0.025, green: 0.095, blue: 0.075)
            case .sunset: return Color(red: 0.13, green: 0.055, blue: 0.035)
            case .rose: return Color(red: 0.13, green: 0.035, blue: 0.075)
            }
        }
        switch palette {
        case .graphite: return Color(red: 0.965, green: 0.955, blue: 0.935)
        case .ocean: return Color(red: 0.93, green: 0.97, blue: 1.0)
        case .violet: return Color(red: 0.97, green: 0.94, blue: 1.0)
        case .emerald: return Color(red: 0.92, green: 0.985, blue: 0.95)
        case .sunset: return Color(red: 1.0, green: 0.95, blue: 0.91)
        case .rose: return Color(red: 1.0, green: 0.93, blue: 0.96)
        }
    }

    static func surface(for scheme: ColorScheme) -> Color { surface(for: scheme, palette: .graphite) }

    static func surface(for scheme: ColorScheme, palette: YoTweaksPalette) -> Color {
        scheme == .dark ? Color.white.opacity(0.085) : Color.white.opacity(0.72)
    }

    static func primaryMetal(for scheme: ColorScheme) -> Color { primaryMetal(for: scheme, palette: .graphite) }

    static func primaryMetal(for scheme: ColorScheme, palette: YoTweaksPalette) -> Color {
        scheme == .dark ? palette.swatch : palette.swatch.opacity(0.82)
    }

    static func accent(for scheme: ColorScheme) -> Color { accent(for: scheme, palette: .graphite) }

    static func accent(for scheme: ColorScheme, palette: YoTweaksPalette) -> Color {
        scheme == .dark ? palette.swatch : palette.swatch.opacity(0.88)
    }

    static func heroGradient(for scheme: ColorScheme) -> LinearGradient { heroGradient(for: scheme, palette: .graphite) }

    static func heroGradient(for scheme: ColorScheme, palette: YoTweaksPalette) -> LinearGradient {
        let base = background(for: scheme, palette: palette)
        return LinearGradient(
            colors: [palette.swatch.opacity(scheme == .dark ? 0.30 : 0.18), base, palette.swatch.opacity(scheme == .dark ? 0.18 : 0.10)],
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
    #if !WIDGET_EXTENSION
    @EnvironmentObject private var theme: YoTweaksThemeStore
    #endif

    var body: some View {
        #if !WIDGET_EXTENSION
        let palette = theme.palette
        #else
        let palette = YoTweaksPalette.graphite
        #endif
        ZStack {
            YoTweaksTheme.background(for: colorScheme, palette: palette)
            RadialGradient(
                colors: [YoTweaksTheme.primaryMetal(for: colorScheme, palette: palette).opacity(colorScheme == .dark ? 0.18 : 0.12), .clear],
                center: .topTrailing,
                startRadius: 10,
                endRadius: 430
            )
            LinearGradient(
                colors: [.clear, YoTweaksTheme.primaryMetal(for: colorScheme, palette: palette).opacity(colorScheme == .dark ? 0.06 : 0.08)],
                startPoint: .top,
                endPoint: .bottom
            )
        }
        .ignoresSafeArea()
    }
}
