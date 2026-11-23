import SwiftUI
import AppKit

// MARK: - Hex colours

extension Color {
    init(hex: String) {
        var s = hex.trimmingCharacters(in: .whitespacesAndNewlines)
        if s.hasPrefix("#") { s.removeFirst() }
        var v: UInt64 = 0
        Scanner(string: s).scanHexInt64(&v)
        if s.count == 6 {
            self.init(.sRGB,
                      red: Double((v >> 16) & 0xFF) / 255,
                      green: Double((v >> 8) & 0xFF) / 255,
                      blue: Double(v & 0xFF) / 255,
                      opacity: 1)
        } else {
            self.init(.sRGB, red: 0.5, green: 0.5, blue: 0.5, opacity: 1)
        }
    }

    var hexString: String {
        let ns = NSColor(self).usingColorSpace(.sRGB) ?? .gray
        return String(format: "#%02X%02X%02X",
                      Int((ns.redComponent * 255).rounded()),
                      Int((ns.greenComponent * 255).rounded()),
                      Int((ns.blueComponent * 255).rounded()))
    }
}

enum HexMath {
    static func hsb(_ h: Double, _ s: Double, _ b: Double) -> String {
        let c = NSColor(hue: CGFloat(h.truncatingRemainder(dividingBy: 1)), saturation: CGFloat(s), brightness: CGFloat(b), alpha: 1)
        return Color(nsColor: c).hexString
    }
}

// MARK: - Swatch (one light or dark variant of a palette)

struct Swatch: Codable, Hashable {
    var bg: String
    var surface: String
    var sidebar: String
    var sidebarIcon: String
    var text: String
    var muted: String
    var accent: String
    var border: String
    var banner: String

    /// Builds a calm swatch from a tint hue; used for the seasonal palettes.
    static func derived(hue: Double, tint: Double, sidebar: String, accent: String, dark: Bool, banner: String? = nil) -> Swatch {
        if dark {
            return Swatch(bg: HexMath.hsb(hue, tint * 0.9, 0.12),
                          surface: HexMath.hsb(hue, tint * 0.8, 0.165),
                          sidebar: sidebar,
                          sidebarIcon: HexMath.hsb(hue, tint * 0.5, 0.74),
                          text: HexMath.hsb(hue, 0.05, 0.94),
                          muted: HexMath.hsb(hue, tint * 0.45, 0.6),
                          accent: accent,
                          border: HexMath.hsb(hue, tint * 0.6, 0.23),
                          banner: banner ?? HexMath.hsb(hue, tint * 1.4, 0.2))
        }
        return Swatch(bg: HexMath.hsb(hue, tint * 0.55, 0.955),
                      surface: HexMath.hsb(hue, tint * 0.22, 0.99),
                      sidebar: sidebar,
                      sidebarIcon: HexMath.hsb(hue, tint * 0.35, 0.93),
                      text: HexMath.hsb(hue, 0.18, 0.15),
                      muted: HexMath.hsb(hue, tint * 0.9, 0.55),
                      accent: accent,
                      border: HexMath.hsb(hue, tint * 0.75, 0.9),
                      banner: banner ?? HexMath.hsb(hue, tint * 0.9, 0.93))
    }
}

// MARK: - Palettes

struct Palette: Identifiable, Hashable {
    enum Group: String { case everyday = "Everyday", seasonal = "Seasonal & Holiday" }
    let id: String
    let name: String
    let emoji: String
    let group: Group
    let light: Swatch
    let dark: Swatch

    static let all: [Palette] = everyday + seasonal

    static func find(_ id: String) -> Palette { all.first { $0.id == id } ?? all[0] }

    static let everyday: [Palette] = [
        Palette(id: "default", name: "Default", emoji: "🌾", group: .everyday,
                light: Swatch(bg: "#F4F0E8", surface: "#FBF9F4", sidebar: "#6B7A66", sidebarIcon: "#E9EDE4", text: "#23241F", muted: "#8A877E", accent: "#C49A3C", border: "#E8E2D5", banner: "#E6E8EE"),
                dark: Swatch(bg: "#1E1F1C", surface: "#292A26", sidebar: "#171815", sidebarIcon: "#B9B6AC", text: "#EEEBE3", muted: "#8F8C83", accent: "#D4A94A", border: "#363733", banner: "#252B39")),
        Palette(id: "slate", name: "Slate", emoji: "🪨", group: .everyday,
                light: Swatch(bg: "#EEF0F2", surface: "#FAFBFC", sidebar: "#5C6672", sidebarIcon: "#E6EAEE", text: "#20252B", muted: "#7F8792", accent: "#5A7FA6", border: "#DDE2E8", banner: "#E3E9F0"),
                dark: Swatch(bg: "#1B1F24", surface: "#252A31", sidebar: "#15181C", sidebarIcon: "#A9B2BD", text: "#E8ECF0", muted: "#8A939E", accent: "#7FA3C9", border: "#333A43", banner: "#23303F")),
        Palette(id: "rose", name: "Rose", emoji: "🌹", group: .everyday,
                light: Swatch(bg: "#F6EDEE", surface: "#FDF9F9", sidebar: "#8A5A6A", sidebarIcon: "#F3E4E8", text: "#2C2125", muted: "#957F85", accent: "#B4566F", border: "#EBDADE", banner: "#F1E1E5"),
                dark: Swatch(bg: "#221A1C", surface: "#2D2326", sidebar: "#1A1315", sidebarIcon: "#C4A9B0", text: "#F1E6E8", muted: "#9C858B", accent: "#D97A93", border: "#3D2F33", banner: "#3A2229")),
        Palette(id: "dusk", name: "Dusk", emoji: "🌆", group: .everyday,
                light: Swatch(bg: "#EFEDF4", surface: "#FBFAFD", sidebar: "#625C7E", sidebarIcon: "#E7E4F0", text: "#24222E", muted: "#858196", accent: "#7B68B0", border: "#E0DCEA", banner: "#E6E2F2"),
                dark: Swatch(bg: "#1C1B24", surface: "#26252F", sidebar: "#15141B", sidebarIcon: "#ADA8C2", text: "#ECEAF3", muted: "#8E8AA1", accent: "#A492D8", border: "#34323F", banner: "#2A2640")),
        Palette(id: "botanical", name: "Botanical", emoji: "🌿", group: .everyday,
                light: Swatch(bg: "#EEF2EA", surface: "#FAFCF8", sidebar: "#3F5E4A", sidebarIcon: "#E1EBDF", text: "#1F2A22", muted: "#7B8A7F", accent: "#4F8A5B", border: "#DCE5D8", banner: "#E2ECDF"),
                dark: Swatch(bg: "#1A201B", surface: "#232B24", sidebar: "#141915", sidebarIcon: "#A5B8A8", text: "#E6EEE6", muted: "#879789", accent: "#D9824A", border: "#313A32", banner: "#263325")),
        Palette(id: "tide", name: "Tide", emoji: "🌊", group: .everyday,
                light: Swatch(bg: "#ECF2F3", surface: "#F9FCFC", sidebar: "#3E6770", sidebarIcon: "#DFECEE", text: "#1C2A2D", muted: "#768A8E", accent: "#2F8C99", border: "#D7E4E6", banner: "#DDEDF0"),
                dark: Swatch(bg: "#172024", surface: "#202B30", sidebar: "#11181B", sidebarIcon: "#9DB6BC", text: "#E3EEF0", muted: "#82989D", accent: "#4FB3C0", border: "#2D3B40", banner: "#1F3A42")),
        Palette(id: "linen", name: "Linen", emoji: "🧺", group: .everyday,
                light: .derived(hue: 0.09, tint: 0.09, sidebar: "#8C7B68", accent: "#A9774A", dark: false),
                dark: .derived(hue: 0.09, tint: 0.09, sidebar: "#16130F", accent: "#C99668", dark: true)),
        Palette(id: "matcha", name: "Matcha", emoji: "🍵", group: .everyday,
                light: .derived(hue: 0.24, tint: 0.12, sidebar: "#78895A", accent: "#6E8B3D", dark: false),
                dark: .derived(hue: 0.24, tint: 0.12, sidebar: "#121610", accent: "#A3C46A", dark: true)),
        Palette(id: "peach", name: "Peach", emoji: "🍑", group: .everyday,
                light: .derived(hue: 0.05, tint: 0.12, sidebar: "#C07A5E", accent: "#D27350", dark: false),
                dark: .derived(hue: 0.05, tint: 0.12, sidebar: "#1A1210", accent: "#F09A78", dark: true)),
        Palette(id: "mocha", name: "Mocha", emoji: "☕", group: .everyday,
                light: .derived(hue: 0.07, tint: 0.14, sidebar: "#6F5646", accent: "#9C6B45", dark: false),
                dark: .derived(hue: 0.07, tint: 0.14, sidebar: "#140F0C", accent: "#C8946A", dark: true)),
        Palette(id: "ink", name: "Ink", emoji: "🖋️", group: .everyday,
                light: Swatch(bg: "#F2F2F0", surface: "#FCFCFB", sidebar: "#3A3A38", sidebarIcon: "#E4E4E1", text: "#1C1C1B", muted: "#83837F", accent: "#2E2E2C", border: "#E1E1DD", banner: "#E9E9E6"),
                dark: Swatch(bg: "#141414", surface: "#1E1E1E", sidebar: "#0E0E0E", sidebarIcon: "#A8A8A5", text: "#EDEDEB", muted: "#8A8A87", accent: "#E8E8E4", border: "#2E2E2E", banner: "#262626")),
    ]

    static let seasonal: [Palette] = [
        Palette(id: "sakura", name: "Sakura", emoji: "🌸", group: .seasonal,
                light: .derived(hue: 0.95, tint: 0.1, sidebar: "#C98BA0", accent: "#D46A8E", dark: false),
                dark: .derived(hue: 0.95, tint: 0.1, sidebar: "#1A1115", accent: "#F2A0BC", dark: true)),
        Palette(id: "pastel-egg", name: "Spring Egg", emoji: "🐣", group: .seasonal,
                light: .derived(hue: 0.15, tint: 0.12, sidebar: "#9DB8A6", accent: "#C6A23A", dark: false),
                dark: .derived(hue: 0.15, tint: 0.1, sidebar: "#141611", accent: "#E8CB6A", dark: true)),
        Palette(id: "sunflower", name: "Sunflower", emoji: "🌻", group: .seasonal,
                light: .derived(hue: 0.12, tint: 0.16, sidebar: "#7D6A2E", accent: "#D9A21B", dark: false),
                dark: .derived(hue: 0.12, tint: 0.14, sidebar: "#16130A", accent: "#F2C14A", dark: true)),
        Palette(id: "citrus", name: "Summer Citrus", emoji: "🍋", group: .seasonal,
                light: .derived(hue: 0.17, tint: 0.14, sidebar: "#5E8A54", accent: "#E08A1E", dark: false),
                dark: .derived(hue: 0.17, tint: 0.12, sidebar: "#10150E", accent: "#F5AE4A", dark: true)),
        Palette(id: "harvest", name: "Harvest", emoji: "🍂", group: .seasonal,
                light: .derived(hue: 0.07, tint: 0.16, sidebar: "#8A4F2E", accent: "#C0622C", dark: false),
                dark: .derived(hue: 0.07, tint: 0.16, sidebar: "#170E09", accent: "#E5874E", dark: true)),
        Palette(id: "pumpkin", name: "Pumpkin Night", emoji: "🎃", group: .seasonal,
                light: .derived(hue: 0.75, tint: 0.07, sidebar: "#3F3550", accent: "#E0711F", dark: false),
                dark: .derived(hue: 0.75, tint: 0.14, sidebar: "#0F0C14", accent: "#F28A33", dark: true, banner: "#2A1D12")),
        Palette(id: "frost", name: "Frost", emoji: "❄️", group: .seasonal,
                light: .derived(hue: 0.57, tint: 0.09, sidebar: "#7E97AC", accent: "#4F86B8", dark: false),
                dark: .derived(hue: 0.6, tint: 0.2, sidebar: "#0C1119", accent: "#8CC0EE", dark: true)),
        Palette(id: "holly", name: "Holly", emoji: "🎄", group: .seasonal,
                light: .derived(hue: 0.38, tint: 0.1, sidebar: "#2F5A43", accent: "#B8333A", dark: false),
                dark: .derived(hue: 0.38, tint: 0.16, sidebar: "#0C1510", accent: "#E25A5F", dark: true, banner: "#3A1A1C")),
        Palette(id: "lunar", name: "Lunar New Year", emoji: "🏮", group: .seasonal,
                light: .derived(hue: 0.02, tint: 0.1, sidebar: "#9E2B2B", accent: "#C9952B", dark: false),
                dark: .derived(hue: 0.0, tint: 0.2, sidebar: "#180A0A", accent: "#E8B547", dark: true)),
        Palette(id: "sweetheart", name: "Sweetheart", emoji: "💌", group: .seasonal,
                light: .derived(hue: 0.97, tint: 0.12, sidebar: "#B04A63", accent: "#D63A5E", dark: false),
                dark: .derived(hue: 0.97, tint: 0.16, sidebar: "#1A0C11", accent: "#FF7090", dark: true)),
        Palette(id: "shamrock", name: "Shamrock", emoji: "☘️", group: .seasonal,
                light: .derived(hue: 0.36, tint: 0.12, sidebar: "#3C7A4E", accent: "#2E9A55", dark: false),
                dark: .derived(hue: 0.36, tint: 0.16, sidebar: "#0B150F", accent: "#5CCB84", dark: true)),
    ]
}

// MARK: - Fonts

enum AppFont: String, Codable, CaseIterable, Identifiable {
    case classic, rounded, serif, avenir, futura, georgia, palatino, typewriter, mono, handwritten
    var id: String { rawValue }

    var label: String {
        switch self {
        case .classic: return "Classic Sans"
        case .rounded: return "Soft Rounded"
        case .serif: return "New York"
        case .avenir: return "Avenir Next"
        case .futura: return "Futura"
        case .georgia: return "Georgia"
        case .palatino: return "Palatino"
        case .typewriter: return "Typewriter"
        case .mono: return "Mono"
        case .handwritten: return "Noteworthy"
        }
    }

    private var familyName: String? {
        switch self {
        case .avenir: return "Avenir Next"
        case .futura: return "Futura"
        case .georgia: return "Georgia"
        case .palatino: return "Palatino"
        case .typewriter: return "American Typewriter"
        case .handwritten: return "Noteworthy"
        default: return nil
        }
    }

    func font(_ size: CGFloat, _ weight: Font.Weight = .regular) -> Font {
        switch self {
        case .classic: return .system(size: size, weight: weight, design: .default)
        case .rounded: return .system(size: size, weight: weight, design: .rounded)
        case .serif: return .system(size: size, weight: weight, design: .serif)
        case .mono: return .system(size: size * 0.94, weight: weight, design: .monospaced)
        default: return .custom(familyName!, size: size).weight(weight)
        }
    }

    func nsFont(_ size: CGFloat) -> NSFont {
        switch self {
        case .classic: return .systemFont(ofSize: size)
        case .rounded:
            let d = NSFont.systemFont(ofSize: size).fontDescriptor.withDesign(.rounded)
            return d.flatMap { NSFont(descriptor: $0, size: size) } ?? .systemFont(ofSize: size)
        case .serif:
            let d = NSFont.systemFont(ofSize: size).fontDescriptor.withDesign(.serif)
            return d.flatMap { NSFont(descriptor: $0, size: size) } ?? .systemFont(ofSize: size)
        case .mono: return .monospacedSystemFont(ofSize: size * 0.94, weight: .regular)
        default:
            return NSFontManager.shared.font(withFamily: familyName!, traits: [], weight: 5, size: size) ?? .systemFont(ofSize: size)
        }
    }
}

// MARK: - Theme (resolved for the current light/dark mode)

struct Theme {
    var swatch: Swatch
    var font: AppFont
    var isDark: Bool
    /// Liquid Glass theme on (only ever true on macOS 26+).
    var glass = false

    var bg: Color { Color(hex: swatch.bg) }
    var surface: Color { Color(hex: swatch.surface) }
    var sidebar: Color { Color(hex: swatch.sidebar) }
    var sidebarIcon: Color { Color(hex: swatch.sidebarIcon) }
    var text: Color { Color(hex: swatch.text) }
    var muted: Color { Color(hex: swatch.muted) }
    var accent: Color { Color(hex: swatch.accent) }
    var border: Color { Color(hex: swatch.border) }
    var banner: Color { Color(hex: swatch.banner) }
    var subtle: Color { text.opacity(isDark ? 0.06 : 0.045) }
    /// Rail icon colour: on the light glass rail the palette's pale sidebar icons would vanish, so use ink instead.
    var railIcon: Color { glass && !isDark ? text.opacity(0.72) : sidebarIcon }
    var railHighlight: Color { glass && !isDark ? text.opacity(0.08) : Color.white.opacity(0.14) }
    var railHover: Color { glass && !isDark ? text.opacity(0.05) : Color.white.opacity(0.07) }

    func f(_ size: CGFloat, _ weight: Font.Weight = .regular) -> Font { font.font(size, weight) }
    func quote(_ size: CGFloat) -> Font { .system(size: size, weight: .regular, design: .serif).italic() }

    static let fallback = Theme(swatch: Palette.all[0].light, font: .classic, isDark: false)
}

private struct ThemeKey: EnvironmentKey { static let defaultValue = Theme.fallback }

extension EnvironmentValues {
    var theme: Theme {
        get { self[ThemeKey.self] }
        set { self[ThemeKey.self] = newValue }
    }
}

enum AppearanceMode: String, Codable, CaseIterable, Identifiable {
    case system, light, dark
    var id: String { rawValue }
    var label: String { rawValue.capitalized }
    var scheme: ColorScheme? {
        switch self { case .system: return nil; case .light: return .light; case .dark: return .dark }
    }
}

/// Small set of colours used for list badges, journal ink etc.
enum Swatches {
    static let lists = ["#A0573D", "#B0577A", "#5A7FA6", "#4F8A5B", "#C49A3C", "#7B68B0", "#2F8C99", "#8A877E"]
    static let ink = ["", "#3B3A36", "#2E5E8C", "#7A3E5B", "#3F6B4A", "#9C5A2E"]
    static let paper = ["", "#FBF6EA", "#F3F6F0", "#F6F0F4", "#EEF3F6", "#2A2926"]
    static let covers: [(String, String)] = [
        ("#D9A86C", "#8C4F2B"), ("#7FA3C9", "#2E4A6B"), ("#C98BA0", "#6E2F48"), ("#9DB88A", "#3E5E33"),
        ("#B7A2DA", "#4A3A78"), ("#E5B04A", "#9A5A1C"), ("#6FB7B8", "#245657"), ("#E08A6E", "#7A2F22"),
    ]
}
