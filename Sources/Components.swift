import SwiftUI
import AppKit
import UniformTypeIdentifiers

// MARK: - Card

struct CardBox<Content: View>: View {
    @Environment(\.theme) private var t
    var padding: CGFloat = 22
    @ViewBuilder var content: Content

    var body: some View {
        content
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(t.surface))
            .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(t.border, lineWidth: 1))
            .shadow(color: .black.opacity(t.isDark ? 0.22 : 0.035), radius: 12, y: 4)
    }
}

struct SectionLabel: View {
    @Environment(\.theme) private var t
    let text: String
    var color: Color?
    init(_ text: String, color: Color? = nil) { self.text = text; self.color = color }
    var body: some View {
        Text(text.uppercased())
            .font(t.f(10.5, .semibold))
            .tracking(1.3)
            .foregroundStyle(color ?? t.accent)
    }
}

struct CardHeader<Trailing: View>: View {
    let title: String
    @ViewBuilder var trailing: Trailing
    var body: some View {
        HStack {
            SectionLabel(title)
            Spacer()
            trailing
        }
        .padding(.bottom, 14)
    }
}

extension CardHeader where Trailing == EmptyView {
    init(_ title: String) { self.title = title; self.trailing = EmptyView() }
}

struct PageHeader<Trailing: View>: View {
    @Environment(\.theme) private var t
    let title: String
    let subtitle: String
    @ViewBuilder var trailing: Trailing
    var body: some View {
        HStack(alignment: .bottom) {
            VStack(alignment: .leading, spacing: 6) {
                Text(title).font(t.f(34, .bold)).foregroundStyle(t.text)
                Text(subtitle).font(t.quote(15)).foregroundStyle(t.muted)
            }
            Spacer()
            trailing
        }
    }
}

// MARK: - Controls

struct CheckCircle: View {
    @Environment(\.theme) private var t
    var done: Bool
    var size: CGFloat = 17
    var action: () -> Void
    var body: some View {
        Button(action: { withAnimation(.spring(duration: 0.25)) { action() } }) {
            ZStack {
                Circle().strokeBorder(done ? t.accent : t.muted.opacity(0.55), lineWidth: 1.3)
                    .background(Circle().fill(done ? t.accent : .clear))
                if done {
                    Image(systemName: "checkmark").font(.system(size: size * 0.5, weight: .bold)).foregroundStyle(.white)
                }
            }
            .frame(width: size, height: size)
            .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(done ? "Mark not done" : "Mark done")
    }
}

struct CheckSquare: View {
    @Environment(\.theme) private var t
    var done: Bool
    var action: () -> Void
    var body: some View {
        Button(action: { withAnimation(.spring(duration: 0.25)) { action() } }) {
            ZStack {
                RoundedRectangle(cornerRadius: 4, style: .continuous)
                    .strokeBorder(done ? t.accent : t.muted.opacity(0.5), lineWidth: 1.2)
                    .background(RoundedRectangle(cornerRadius: 4, style: .continuous).fill(done ? t.accent : .clear))
                if done { Image(systemName: "checkmark").font(.system(size: 8.5, weight: .bold)).foregroundStyle(.white) }
            }
            .frame(width: 15, height: 15)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

struct ListBadge: View {
    let list: TaskList?
    var body: some View {
        Text(list?.initial ?? "•")
            .font(.system(size: 9, weight: .bold))
            .foregroundStyle(.white)
            .frame(width: 17, height: 17)
            .background(RoundedRectangle(cornerRadius: 4, style: .continuous).fill(Color(hex: list?.colorHex ?? "#8A877E")))
            .help(list?.name ?? "")
    }
}

struct Pill: View {
    @Environment(\.theme) private var t
    let text: String
    var tint: Color?
    var body: some View {
        Text(text)
            .font(t.f(10.5, .medium))
            .foregroundStyle(tint ?? t.muted)
            .padding(.horizontal, 7).padding(.vertical, 2.5)
            .background(Capsule().fill((tint ?? t.text).opacity(0.08)))
    }
}

struct LinkButton: View {
    @Environment(\.theme) private var t
    let title: String
    var action: () -> Void
    init(_ title: String, action: @escaping () -> Void) { self.title = title; self.action = action }
    var body: some View {
        Button(action: action) {
            Text(title).font(t.f(12, .medium)).foregroundStyle(t.accent).underline(true, color: t.accent.opacity(0.5))
        }
        .buttonStyle(.plain)
        .onHover { $0 ? NSCursor.pointingHand.push() : NSCursor.pop() }
    }
}

struct IconButton: View {
    @Environment(\.theme) private var t
    let symbol: String
    var size: CGFloat = 12
    var help: String = ""
    var tint: Color?
    var action: () -> Void
    @State private var hover = false
    var body: some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: size, weight: .medium))
                .foregroundStyle(tint ?? (hover ? t.text : t.muted))
                .frame(width: size + 14, height: size + 14)
                .background(RoundedRectangle(cornerRadius: 7, style: .continuous).fill(hover ? t.subtle : .clear))
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { hover = $0 }
        .help(help)
    }
}

struct PrimaryButton: View {
    @Environment(\.theme) private var t
    let title: String
    var symbol: String?
    var action: () -> Void
    @State private var hover = false
    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                if let symbol { Image(systemName: symbol).font(.system(size: 11, weight: .semibold)) }
                Text(title).font(t.f(13, .semibold))
            }
            .foregroundStyle(t.isDark ? Color.black.opacity(0.85) : .white)
            .padding(.horizontal, 16).padding(.vertical, 8)
            .background(Capsule().fill(t.accent.opacity(hover ? 0.88 : 1)))
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .onHover { hover = $0 }
    }
}

struct SoftButton: View {
    @Environment(\.theme) private var t
    let title: String
    var symbol: String?
    var role: ButtonRole?
    var action: () -> Void
    @State private var hover = false
    var body: some View {
        Button(role: role, action: action) {
            HStack(spacing: 6) {
                if let symbol { Image(systemName: symbol).font(.system(size: 11, weight: .medium)) }
                Text(title).font(t.f(12.5, .medium))
            }
            .foregroundStyle(role == .destructive ? Color.red.opacity(0.85) : t.text)
            .padding(.horizontal, 13).padding(.vertical, 7)
            .background(Capsule().fill(hover ? t.subtle.opacity(2) : t.subtle))
            .overlay(Capsule().strokeBorder(t.border, lineWidth: 1))
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .onHover { hover = $0 }
    }
}

/// Text field that adds an item on Return and clears itself.
struct AddField: View {
    @Environment(\.theme) private var t
    let placeholder: String
    var onCommit: (String) -> Void
    @State private var text = ""
    @FocusState private var focused: Bool
    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "plus").font(.system(size: 11, weight: .semibold)).foregroundStyle(focused ? t.accent : t.muted)
            TextField(placeholder, text: $text)
                .textFieldStyle(.plain)
                .font(t.f(13))
                .foregroundStyle(t.text)
                .focused($focused)
                .onSubmit {
                    onCommit(text)
                    text = ""
                    focused = true
                }
        }
        .padding(.vertical, 7).padding(.horizontal, 10)
        .background(RoundedRectangle(cornerRadius: 9, style: .continuous).fill(focused ? t.subtle : .clear))
        .overlay(RoundedRectangle(cornerRadius: 9, style: .continuous).strokeBorder(focused ? t.accent.opacity(0.5) : t.border.opacity(0.0), lineWidth: 1))
    }
}

struct ThemedTextField: View {
    @Environment(\.theme) private var t
    let placeholder: String
    @Binding var text: String
    var size: CGFloat = 13
    var body: some View {
        TextField(placeholder, text: $text)
            .textFieldStyle(.plain)
            .font(t.f(size))
            .foregroundStyle(t.text)
            .padding(.vertical, 8).padding(.horizontal, 11)
            .background(RoundedRectangle(cornerRadius: 9, style: .continuous).fill(t.bg))
            .overlay(RoundedRectangle(cornerRadius: 9, style: .continuous).strokeBorder(t.border, lineWidth: 1))
    }
}

struct FieldLabel: View {
    @Environment(\.theme) private var t
    let text: String
    init(_ text: String) { self.text = text }
    var body: some View {
        Text(text).font(t.f(11.5, .semibold)).foregroundStyle(t.muted)
    }
}

/// Segmented control styled to the theme.
struct Segmented<T: Hashable>: View {
    @Environment(\.theme) private var t
    let options: [T]
    @Binding var selection: T
    let label: (T) -> String
    var body: some View {
        HStack(spacing: 2) {
            ForEach(options, id: \.self) { opt in
                let on = opt == selection
                Button { withAnimation(.easeInOut(duration: 0.15)) { selection = opt } } label: {
                    Text(label(opt))
                        .font(t.f(12.5, on ? .semibold : .medium))
                        .foregroundStyle(on ? t.text : t.muted)
                        .padding(.horizontal, 14).padding(.vertical, 6)
                        .background(Capsule().fill(on ? t.surface : .clear).shadow(color: .black.opacity(on ? 0.08 : 0), radius: 3, y: 1))
                        .contentShape(Capsule())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(3)
        .background(Capsule().fill(t.subtle))
    }
}

struct Chip: View {
    @Environment(\.theme) private var t
    let title: String
    var symbol: String?
    var selected: Bool
    var action: () -> Void
    var body: some View {
        Button(action: action) {
            HStack(spacing: 5) {
                if let symbol { Image(systemName: symbol).font(.system(size: 10.5)) }
                Text(title).font(t.f(12, .medium))
            }
            .foregroundStyle(selected ? t.accent : t.muted)
            .padding(.horizontal, 11).padding(.vertical, 5)
            .background(Capsule().fill(selected ? t.accent.opacity(0.12) : .clear))
            .overlay(Capsule().strokeBorder(selected ? t.accent.opacity(0.45) : t.border, lineWidth: 1))
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
    }
}

struct StarRating: View {
    @Environment(\.theme) private var t
    @Binding var rating: Int
    var size: CGFloat = 14
    var editable = true
    var body: some View {
        HStack(spacing: 2) {
            ForEach(1...5, id: \.self) { i in
                Image(systemName: i <= rating ? "star.fill" : "star")
                    .font(.system(size: size))
                    .foregroundStyle(i <= rating ? t.accent : t.muted.opacity(0.45))
                    .onTapGesture { if editable { rating = (rating == i ? 0 : i) } }
            }
        }
    }
}

struct EmptyHint: View {
    @Environment(\.theme) private var t
    let text: String
    var body: some View {
        Text(text).font(t.quote(13)).foregroundStyle(t.muted).padding(.vertical, 6)
    }
}

/// Row with a soft hover highlight.
struct HoverRow<Content: View>: View {
    @Environment(\.theme) private var t
    @ViewBuilder var content: (Bool) -> Content
    @State private var hover = false
    var body: some View {
        content(hover)
            .padding(.vertical, 5).padding(.horizontal, 8)
            .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(hover ? t.subtle : .clear))
            .onHover { hover = $0 }
    }
}

// MARK: - Logo

struct HearthLogo: View {
    var size: CGFloat = 28
    var accent: Color = Color(hex: "#D4A94A")
    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: size * 0.28, style: .continuous)
                .fill(LinearGradient(colors: [accent.opacity(0.95), accent.opacity(0.7)], startPoint: .top, endPoint: .bottom))
            HearthMark()
                .fill(.white.opacity(0.95))
                .padding(size * 0.2)
        }
        .frame(width: size, height: size)
    }
}

/// An arched fireplace with a flame: the Hearth mark.
struct HearthMark: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        let w = r.width, h = r.height
        // Arch outline (thick ring)
        let outer = Path { a in
            a.move(to: CGPoint(x: r.minX, y: r.maxY))
            a.addLine(to: CGPoint(x: r.minX, y: r.minY + h * 0.45))
            a.addArc(center: CGPoint(x: r.midX, y: r.minY + h * 0.45), radius: w / 2, startAngle: .degrees(180), endAngle: .degrees(0), clockwise: false)
            a.addLine(to: CGPoint(x: r.maxX, y: r.maxY))
            a.closeSubpath()
        }
        let inset = w * 0.16
        let inner = Path { a in
            a.move(to: CGPoint(x: r.minX + inset, y: r.maxY))
            a.addLine(to: CGPoint(x: r.minX + inset, y: r.minY + h * 0.45))
            a.addArc(center: CGPoint(x: r.midX, y: r.minY + h * 0.45), radius: w / 2 - inset, startAngle: .degrees(180), endAngle: .degrees(0), clockwise: false)
            a.addLine(to: CGPoint(x: r.maxX - inset, y: r.maxY))
            a.closeSubpath()
        }
        p.addPath(outer.subtracting(inner))
        // Flame
        let fx = r.midX, fb = r.maxY - h * 0.06, ft = r.minY + h * 0.38
        var flame = Path()
        flame.move(to: CGPoint(x: fx, y: ft))
        flame.addCurve(to: CGPoint(x: fx, y: fb), control1: CGPoint(x: fx + w * 0.3, y: ft + h * 0.22), control2: CGPoint(x: fx + w * 0.22, y: fb))
        flame.addCurve(to: CGPoint(x: fx, y: ft), control1: CGPoint(x: fx - w * 0.22, y: fb), control2: CGPoint(x: fx - w * 0.16, y: ft + h * 0.26))
        return p.union(flame)
    }
}

// MARK: - Images

enum ImagePicker {
    static func pick() -> NSImage? {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.image]
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        guard panel.runModal() == .OK, let url = panel.url else { return nil }
        return NSImage(contentsOf: url)
    }

    static func pickMany() -> [NSImage] {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.image]
        panel.allowsMultipleSelection = true
        guard panel.runModal() == .OK else { return [] }
        return panel.urls.compactMap { NSImage(contentsOf: $0) }
    }
}

/// Generated cover for media without a photo.
struct GeneratedCover: View {
    let item: MediaItem
    var body: some View {
        let pair = Swatches.covers[abs((item.title + item.type.rawValue).hashValue2 / 7) % Swatches.covers.count]
        ZStack(alignment: .topLeading) {
            LinearGradient(colors: [Color(hex: pair.0), Color(hex: pair.1)], startPoint: .topLeading, endPoint: .bottomTrailing)
            VStack(alignment: .leading, spacing: 4) {
                Image(systemName: item.type.symbol).font(.system(size: 11, weight: .semibold)).foregroundStyle(.white.opacity(0.75))
                Spacer(minLength: 0)
                Text(item.title)
                    .font(.system(size: 15, weight: .bold, design: .serif))
                    .foregroundStyle(.white)
                    .lineLimit(4)
                    .minimumScaleFactor(0.6)
                if !item.creator.isEmpty {
                    Text(item.creator).font(.system(size: 9, weight: .medium)).foregroundStyle(.white.opacity(0.8)).lineLimit(1)
                }
            }
            .padding(10)
        }
    }
}

extension String {
    /// Stable hash (Swift's hashValue is randomised per launch).
    var hashValue2: Int {
        var h: UInt64 = 5381
        for b in utf8 { h = (h &* 33) &+ UInt64(b) }
        return Int(truncatingIfNeeded: h & 0x7FFF_FFFF)
    }
}

struct CoverView: View {
    @Environment(Store.self) private var store
    let item: MediaItem
    var corner: CGFloat = 8
    var body: some View {
        Color.clear
            .aspectRatio(2.0 / 3.0, contentMode: .fit)
            .overlay {
                if let img = store.image(item.coverFile) {
                    Image(nsImage: img).resizable().scaledToFill()
                } else {
                    GeneratedCover(item: item)
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: corner, style: .continuous))
            .overlay(alignment: .bottomLeading) {
                Image(systemName: item.type.symbol)
                    .font(.system(size: 8.5, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(width: 18, height: 18)
                    .background(Circle().fill(.black.opacity(0.4)))
                    .padding(6)
                    .opacity(store.image(item.coverFile) == nil ? 0 : 1)
            }
            .shadow(color: .black.opacity(0.12), radius: 4, y: 2)
    }
}

// MARK: - Emoji field

struct EmojiField: View {
    @Environment(\.theme) private var t
    @Binding var emoji: String
    var size: CGFloat = 18
    var body: some View {
        TextField("🙂", text: Binding(get: { emoji }, set: { emoji = String($0.suffix(1)) }))
            .textFieldStyle(.plain)
            .font(.system(size: size))
            .multilineTextAlignment(.center)
            .frame(width: size + 20, height: size + 16)
            .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(t.bg))
            .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous).strokeBorder(t.border, lineWidth: 1))
            .help("Type or pick an emoji (⌃⌘Space)")
    }
}

// MARK: - Sheet chrome

struct SheetChrome<Content: View>: View {
    @Environment(\.theme) private var t
    let title: String
    var width: CGFloat = 520
    @ViewBuilder var content: Content
    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text(title).font(t.f(20, .bold)).foregroundStyle(t.text)
            content
        }
        .padding(26)
        .frame(width: width)
        .background(t.surface)
    }
}
