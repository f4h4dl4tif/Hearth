import SwiftUI
import AppKit

/// Liquid Glass theme support (macOS 26+). With the setting off every surface keeps its original solid look.
enum GlassSupport {
    static var available: Bool {
        if #available(macOS 26, *) { return true }
        return false
    }
}

/// A floating surface: the original solid fill + hairline (+ optional shadow), or Liquid Glass when the theme is on.
struct GlassSurface<S: InsettableShape>: ViewModifier {
    @Environment(\.theme) private var t
    let shape: S
    let fill: Color
    let stroke: Color
    var tint: Color? = nil
    var shadow: Color = .clear
    var shadowRadius: CGFloat = 0
    var shadowY: CGFloat = 0

    func body(content: Content) -> some View {
        if t.glass, #available(macOS 26, *) {
            // In light mode a whisper of the palette's card colour keeps the glass warm instead of grey.
            let base: Glass = t.isDark ? .regular : .regular.tint(t.surface.opacity(0.45))
            content.glassEffect(tint.map { Glass.regular.tint($0) } ?? base, in: shape)
        } else {
            content
                .background(shape.fill(fill))
                .overlay(shape.strokeBorder(stroke, lineWidth: 1))
                .shadow(color: shadow, radius: shadowRadius, y: shadowY)
        }
    }
}

extension View {
    func glassSurface<S: InsettableShape>(_ shape: S, fill: Color, stroke: Color, tint: Color? = nil,
                                          shadow: Color = .clear, shadowRadius: CGFloat = 0, shadowY: CGFloat = 0) -> some View {
        modifier(GlassSurface(shape: shape, fill: fill, stroke: stroke, tint: tint, shadow: shadow, shadowRadius: shadowRadius, shadowY: shadowY))
    }
}

/// The icon rail: the palette's solid sidebar colour, or a floating glass rail tinted with that colour.
struct SidebarSurface: ViewModifier {
    @Environment(\.theme) private var t

    func body(content: Content) -> some View {
        if t.glass, #available(macOS 26, *) {
            content
                .glassEffect(.regular.tint(t.sidebar.opacity(t.isDark ? 0.55 : 0.22)), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                // Starts below the traffic lights so they sit on the backdrop, not clipped by the rail's corner.
                .padding(.top, 36).padding(.bottom, 8).padding(.leading, 8)
        } else {
            content.background(t.sidebar)
        }
    }
}

/// Soft backdrop in the palette's own colours, so the glass cards have something to refract.
struct HearthBackdrop: View {
    @Environment(\.theme) private var t

    var body: some View {
        ZStack {
            t.bg
            GeometryReader { g in
                let w = g.size.width, h = g.size.height
                Circle().fill(t.accent.opacity(t.isDark ? 0.22 : 0.30)).frame(width: w * 0.5).blur(radius: 110)
                    .position(x: w * 0.82, y: h * 0.12)
                Circle().fill(t.sidebar.opacity(t.isDark ? 0.55 : 0.28)).frame(width: w * 0.55).blur(radius: 120)
                    .position(x: w * 0.12, y: h * 0.78)
                Circle().fill(t.banner.opacity(t.isDark ? 0.9 : 0.9)).frame(width: w * 0.45).blur(radius: 100)
                    .position(x: w * 0.45, y: h * 0.45)
            }
        }
    }
}

/// Toggle row shown in Settings › Appearance.
struct GlassThemeRow: View {
    @Environment(Store.self) private var store
    @Environment(\.theme) private var t

    var body: some View {
        @Bindable var store = store
        HStack(alignment: .firstTextBaseline) {
            FieldLabel("Liquid Glass").frame(width: 110, alignment: .leading)
            VStack(alignment: .leading, spacing: 4) {
                Toggle("Liquid Glass theme", isOn: $store.data.settings.glass)
                    .toggleStyle(.switch).controlSize(.small)
                    .font(t.f(12.5)).foregroundStyle(t.text)
                    .disabled(!GlassSupport.available)
                Text(GlassSupport.available
                     ? "Turns cards, the sidebar and banners into Liquid Glass over a soft backdrop in your palette."
                     : "Requires macOS 26 or later.")
                    .font(t.f(11.5)).foregroundStyle(t.muted)
            }
        }
    }
}
