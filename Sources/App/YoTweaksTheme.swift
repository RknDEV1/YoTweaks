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
        if scheme == .dark {
            switch palette {
            case .graphite: return Color(red: 0.12, green: 0.13, blue: 0.15).opacity(0.94)
            case .ocean: return Color(red: 0.06, green: 0.16, blue: 0.23).opacity(0.92)
            case .violet: return Color(red: 0.15, green: 0.09, blue: 0.23).opacity(0.92)
            case .emerald: return Color(red: 0.06, green: 0.18, blue: 0.15).opacity(0.92)
            case .sunset: return Color(red: 0.22, green: 0.11, blue: 0.07).opacity(0.92)
            case .rose: return Color(red: 0.22, green: 0.07, blue: 0.14).opacity(0.92)
            }
        }
        switch palette {
        case .graphite: return Color(red: 0.985, green: 0.98, blue: 0.965)
        case .ocean: return Color(red: 0.91, green: 0.965, blue: 0.995)
        case .violet: return Color(red: 0.965, green: 0.93, blue: 0.995)
        case .emerald: return Color(red: 0.90, green: 0.975, blue: 0.935)
        case .sunset: return Color(red: 1.0, green: 0.935, blue: 0.89)
        case .rose: return Color(red: 1.0, green: 0.91, blue: 0.95)
        }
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
            colors: [palette.swatch.opacity(scheme == .dark ? 0.42 : 0.28), base, palette.swatch.opacity(scheme == .dark ? 0.24 : 0.16)],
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
            YoTweaksAnimatedAtmosphere(palette: palette, isDark: colorScheme == .dark)
            RadialGradient(
                colors: [YoTweaksTheme.primaryMetal(for: colorScheme, palette: palette).opacity(colorScheme == .dark ? 0.28 : 0.22), .clear],
                center: .topTrailing,
                startRadius: 10,
                endRadius: 430
            )
            RadialGradient(
                colors: [.clear, YoTweaksTheme.accent(for: colorScheme, palette: palette).opacity(colorScheme == .dark ? 0.10 : 0.14)],
                center: .bottomLeading,
                startRadius: 30,
                endRadius: 560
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

private struct YoTweaksAnimatedAtmosphere: View {
    let palette: YoTweaksPalette
    let isDark: Bool

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 24.0)) { (timeline: TimelineViewDefaultContext) in
            Canvas { context, size in
                let time = timeline.date.timeIntervalSinceReferenceDate
                let glowOpacity = isDark ? 0.24 : 0.19
                let speed: Double
                let orbit: CGFloat

                switch palette {
                case .graphite: speed = 0.22; orbit = 0.16
                case .ocean: speed = 0.42; orbit = 0.24
                case .violet: speed = 0.34; orbit = 0.20
                case .emerald: speed = 0.28; orbit = 0.19
                case .sunset: speed = 0.25; orbit = 0.22
                case .rose: speed = 0.38; orbit = 0.21
                }

                var glow = context
                glow.addFilter(.blur(radius: 34))
                for index in 0..<4 {
                    let seed = Double(index) * 1.77
                    let angle = time * speed + seed
                    let x = size.width * (0.18 + CGFloat(index % 2) * 0.62) + cos(angle) * size.width * orbit
                    let y = size.height * (0.18 + CGFloat(index / 2) * 0.58) + sin(angle * 0.83) * size.height * orbit
                    let diameter = size.width * (0.34 - CGFloat(index) * 0.035)
                    let rect = CGRect(x: x - diameter / 2, y: y - diameter / 2, width: diameter, height: diameter)
                    glow.fill(Path(ellipseIn: rect), with: .color(palette.swatch.opacity(glowOpacity - Double(index) * 0.025)))
                }

                switch palette {
                case .ocean:
                    for row in 0..<3 {
                        var wave = Path()
                        let baseline = size.height * (0.34 + CGFloat(row) * 0.22)
                        for step in 0...24 {
                            let x = size.width * CGFloat(step) / 24
                            let y = baseline + sin(time * 0.8 + Double(step) * 0.48 + Double(row)) * 9
                            if step == 0 { wave.move(to: CGPoint(x: x, y: y)) } else { wave.addLine(to: CGPoint(x: x, y: y)) }
                        }
                        context.stroke(wave, with: .color(palette.swatch.opacity(isDark ? 0.18 : 0.12)), lineWidth: 1.2)
                    }
                case .violet, .rose:
                    for index in 0..<12 {
                        let seed = Double(index) * 2.41
                        let x = (sin(time * 0.18 + seed) * 0.5 + 0.5) * size.width
                        let y = (cos(time * 0.15 + seed * 0.7) * 0.5 + 0.5) * size.height
                        let radius = CGFloat(1.2 + Double(index % 3))
                        context.fill(Path(ellipseIn: CGRect(x: x, y: y, width: radius, height: radius)), with: .color(palette.swatch.opacity(isDark ? 0.58 : 0.30)))
                    }
                case .emerald:
                    for index in 0..<7 {
                        let seed = Double(index) * 1.93
                        let x = (sin(time * 0.12 + seed) * 0.5 + 0.5) * size.width
                        let y = (cos(time * 0.10 + seed) * 0.5 + 0.5) * size.height
                        var leaf = Path()
                        leaf.move(to: CGPoint(x: x, y: y))
                        leaf.addQuadCurve(to: CGPoint(x: x + 15, y: y - 8), control: CGPoint(x: x + 11, y: y + 4))
                        context.stroke(leaf, with: .color(palette.swatch.opacity(isDark ? 0.22 : 0.16)), lineWidth: 1.4)
                    }
                case .sunset:
                    var horizon = Path()
                    horizon.move(to: CGPoint(x: 0, y: size.height * 0.72))
                    for step in 0...20 {
                        let x = size.width * CGFloat(step) / 20
                        let y = size.height * 0.72 + sin(time * 0.28 + Double(step) * 0.38) * 7
                        horizon.addLine(to: CGPoint(x: x, y: y))
                    }
                    context.stroke(horizon, with: .color(palette.swatch.opacity(isDark ? 0.20 : 0.14)), lineWidth: 1.5)
                case .graphite:
                    for index in 0..<3 {
                        let y = size.height * (0.24 + CGFloat(index) * 0.25) + sin(time * 0.30 + Double(index)) * 12
                        var reflection = Path()
                        reflection.move(to: CGPoint(x: -20, y: y))
                        reflection.addLine(to: CGPoint(x: size.width + 20, y: y + size.width * 0.16))
                        context.stroke(reflection, with: .color(palette.swatch.opacity(isDark ? 0.11 : 0.08)), lineWidth: 1.0)
                    }
                }
            }
            .allowsHitTesting(false)
            .accessibilityHidden(true)
        }
    }
}
