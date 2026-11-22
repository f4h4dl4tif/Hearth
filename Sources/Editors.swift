import SwiftUI
import AppKit
import UniformTypeIdentifiers

// MARK: - Media editor

struct MediaEditor: View {
    @Environment(Store.self) private var store
    @Environment(\.theme) private var t
    @Environment(\.dismiss) private var dismiss
    @State var item: MediaItem
    let isNew: Bool
    @State private var cropping: IdentifiedImage?
    @State private var sharing = false
    @State private var confirmDelete = false

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            HStack {
                Text(isNew ? "Add to your shelf" : "Edit").font(t.f(20, .bold)).foregroundStyle(t.text)
                Spacer()
                if !isNew {
                    IconButton(symbol: "square.and.arrow.up", size: 13, help: "Share as a card") { sharing = true }
                }
            }
            HStack(alignment: .top, spacing: 24) {
                VStack(spacing: 10) {
                    CoverView(item: item, corner: 10)
                        .frame(width: 150)
                        .onTapGesture { chooseCover() }
                        .dropDestination(for: URL.self) { urls, _ in
                            if let u = urls.first, let img = NSImage(contentsOf: u) { cropping = IdentifiedImage(image: img); return true }
                            return false
                        }
                        .help("Click or drop an image to set the cover")
                    HStack(spacing: 6) {
                        SoftButton(title: item.coverFile == nil ? "Add cover" : "Change", symbol: "photo") { chooseCover() }
                        if item.coverFile != nil {
                            IconButton(symbol: "trash", size: 11, help: "Remove cover") { item.coverFile = nil }
                        }
                    }
                }
                VStack(alignment: .leading, spacing: 14) {
                    VStack(alignment: .leading, spacing: 6) {
                        FieldLabel("Title")
                        ThemedTextField(placeholder: "What are you into?", text: $item.title, size: 14)
                    }
                    VStack(alignment: .leading, spacing: 6) {
                        FieldLabel(item.type.creatorLabel)
                        ThemedTextField(placeholder: "Optional", text: $item.creator)
                    }
                    VStack(alignment: .leading, spacing: 6) {
                        FieldLabel("Type")
                        FlowChips(options: MediaType.allCases, selection: $item.type)
                    }
                    VStack(alignment: .leading, spacing: 6) {
                        FieldLabel("Status")
                        Segmented(options: MediaStatus.allCases, selection: $item.status) { $0.label }
                    }
                    HStack(spacing: 24) {
                        VStack(alignment: .leading, spacing: 6) {
                            FieldLabel("Rating")
                            StarRating(rating: $item.rating, size: 16)
                        }
                        VStack(alignment: .leading, spacing: 6) {
                            FieldLabel("Progress")
                            ThemedTextField(placeholder: "e.g. Chapter 4, S2 E3, 40%", text: $item.progress)
                        }
                    }
                    VStack(alignment: .leading, spacing: 6) {
                        FieldLabel("Notes")
                        TextEditor(text: $item.notes)
                            .font(t.f(13))
                            .scrollContentBackground(.hidden)
                            .padding(8)
                            .frame(height: 70)
                            .background(RoundedRectangle(cornerRadius: 9, style: .continuous).fill(t.bg))
                            .overlay(RoundedRectangle(cornerRadius: 9, style: .continuous).strokeBorder(t.border, lineWidth: 1))
                    }
                }
            }
            HStack {
                if !isNew {
                    SoftButton(title: "Delete", symbol: "trash", role: .destructive) { confirmDelete = true }
                }
                Spacer()
                SoftButton(title: "Cancel") { dismiss() }.keyboardShortcut(.cancelAction)
                PrimaryButton(title: isNew ? "Add" : "Save") { save() }
                    .keyboardShortcut(.defaultAction)
                    .disabled(item.title.trimmingCharacters(in: .whitespaces).isEmpty)
                    .opacity(item.title.trimmingCharacters(in: .whitespaces).isEmpty ? 0.5 : 1)
            }
        }
        .padding(26)
        .frame(width: 640)
        .background(t.surface)
        .sheet(item: $cropping) { wrapped in
            CropSheet(image: wrapped.image, aspect: 2.0 / 3.0) { result in
                if let result, let name = store.saveImage(result, maxDimension: 900) { item.coverFile = name }
                cropping = nil
            }
            .environment(\.theme, t)
        }
        .sheet(isPresented: $sharing) { ShareCardSheet(item: item).environment(\.theme, t) }
        .confirmationDialog("Delete “\(item.title)”?", isPresented: $confirmDelete) {
            Button("Delete", role: .destructive) {
                store.deleteImage(item.coverFile)
                store.data.media.removeAll { $0.id == item.id }
                dismiss()
            }
        }
    }

    private func chooseCover() { if let img = ImagePicker.pick() { cropping = IdentifiedImage(image: img) } }

    private func save() {
        item.title = item.title.trimmingCharacters(in: .whitespaces)
        if item.status == .finished && item.finishedAt == nil { item.finishedAt = Date() }
        if item.status != .finished { item.finishedAt = nil }
        if let i = store.data.media.firstIndex(where: { $0.id == item.id }) {
            if store.data.media[i].coverFile != item.coverFile { store.deleteImage(store.data.media[i].coverFile) }
            store.data.media[i] = item
        } else {
            store.data.media.insert(item, at: 0)
        }
        dismiss()
    }
}

struct FlowChips: View {
    let options: [MediaType]
    @Binding var selection: MediaType
    var body: some View {
        HStack(spacing: 6) {
            ForEach(options) { o in
                Chip(title: o.label, symbol: o.symbol, selected: selection == o) { selection = o }
            }
        }
    }
}

// MARK: - Crop

/// Pan and zoom an image inside a fixed frame, then crop to that frame.
struct CropSheet: View {
    @Environment(\.theme) private var t
    let image: NSImage
    let aspect: CGFloat
    var onDone: (NSImage?) -> Void

    @State private var zoom: CGFloat = 1
    @State private var offset: CGSize = .zero
    @State private var dragStart: CGSize = .zero

    private var box: CGSize {
        aspect >= 1 ? CGSize(width: 440, height: 440 / aspect) : CGSize(width: 420 * aspect, height: 420)
    }

    private var pixelSize: CGSize {
        if let cg = image.cgImage(forProposedRect: nil, context: nil, hints: nil) { return CGSize(width: cg.width, height: cg.height) }
        return image.size
    }

    private var baseScale: CGFloat { max(box.width / pixelSize.width, box.height / pixelSize.height) }

    var body: some View {
        VStack(spacing: 18) {
            Text("Crop").font(t.f(18, .bold)).foregroundStyle(t.text).frame(maxWidth: .infinity, alignment: .leading)
            ZStack {
                Image(nsImage: image)
                    .resizable()
                    .frame(width: pixelSize.width * baseScale * zoom, height: pixelSize.height * baseScale * zoom)
                    .offset(offset)
            }
            .frame(width: box.width, height: box.height)
            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).strokeBorder(.white.opacity(0.8), lineWidth: 2))
            .overlay(grid)
            .contentShape(Rectangle())
            .gesture(
                DragGesture()
                    .onChanged { v in offset = clamp(CGSize(width: dragStart.width + v.translation.width, height: dragStart.height + v.translation.height)) }
                    .onEnded { _ in dragStart = offset }
            )
            .background(Color.black.opacity(0.85).clipShape(RoundedRectangle(cornerRadius: 10)))

            HStack(spacing: 10) {
                Image(systemName: "minus.magnifyingglass").foregroundStyle(t.muted)
                Slider(value: Binding(get: { zoom }, set: { zoom = $0; offset = clamp(offset); dragStart = offset }), in: 1...4)
                    .tint(t.accent)
                Image(systemName: "plus.magnifyingglass").foregroundStyle(t.muted)
            }
            .frame(width: max(260, box.width))
            Text("Drag to reposition").font(t.f(11.5)).foregroundStyle(t.muted)

            HStack {
                Spacer()
                SoftButton(title: "Cancel") { onDone(nil) }.keyboardShortcut(.cancelAction)
                PrimaryButton(title: "Use Photo") { onDone(crop()) }.keyboardShortcut(.defaultAction)
            }
        }
        .padding(24)
        .frame(width: max(box.width + 48, 360))
        .background(t.surface)
    }

    private var grid: some View {
        GeometryReader { g in
            Path { p in
                for i in 1..<3 {
                    let x = g.size.width * CGFloat(i) / 3, y = g.size.height * CGFloat(i) / 3
                    p.move(to: CGPoint(x: x, y: 0)); p.addLine(to: CGPoint(x: x, y: g.size.height))
                    p.move(to: CGPoint(x: 0, y: y)); p.addLine(to: CGPoint(x: g.size.width, y: y))
                }
            }
            .stroke(.white.opacity(0.25), lineWidth: 0.5)
        }
        .allowsHitTesting(false)
    }

    private func clamp(_ o: CGSize) -> CGSize {
        let w = pixelSize.width * baseScale * zoom, h = pixelSize.height * baseScale * zoom
        let mx = max(0, (w - box.width) / 2), my = max(0, (h - box.height) / 2)
        return CGSize(width: min(mx, max(-mx, o.width)), height: min(my, max(-my, o.height)))
    }

    private func crop() -> NSImage? {
        guard let cg = image.cgImage(forProposedRect: nil, context: nil, hints: nil) else { return nil }
        let scale = baseScale * zoom                     // screen points per image pixel
        let cw = box.width / scale, ch = box.height / scale
        let cx = pixelSize.width / 2 - offset.width / scale
        let cy = pixelSize.height / 2 - offset.height / scale
        let rect = CGRect(x: cx - cw / 2, y: cy - ch / 2, width: cw, height: ch).integral
            .intersection(CGRect(origin: .zero, size: pixelSize))
        guard let out = cg.cropping(to: rect) else { return nil }
        return NSImage(cgImage: out, size: NSSize(width: out.width, height: out.height))
    }
}

// MARK: - Share card

struct ShareCardSheet: View {
    @Environment(Store.self) private var store
    @Environment(\.theme) private var t
    @Environment(\.dismiss) private var dismiss
    let item: MediaItem
    @State private var copied = false

    var body: some View {
        VStack(spacing: 18) {
            Text("Share as a card").font(t.f(18, .bold)).foregroundStyle(t.text).frame(maxWidth: .infinity, alignment: .leading)
            ShareCard(item: item, cover: store.image(item.coverFile), theme: t)
                .shadow(color: .black.opacity(0.15), radius: 14, y: 6)
            Text("No links, no tracking. Just an image you can send anywhere.").font(t.quote(12.5)).foregroundStyle(t.muted)
            HStack {
                SoftButton(title: "Close") { dismiss() }.keyboardShortcut(.cancelAction)
                Spacer()
                SoftButton(title: copied ? "Copied" : "Copy", symbol: copied ? "checkmark" : "doc.on.doc") { copy() }
                SoftButton(title: "Save…", symbol: "arrow.down.to.line") { save() }
                if let img = render() {
                    ShareLink(item: Image(nsImage: img), preview: SharePreview(item.title, image: Image(nsImage: img))) {
                        HStack(spacing: 6) {
                            Image(systemName: "square.and.arrow.up").font(.system(size: 11, weight: .semibold))
                            Text("Share").font(t.f(13, .semibold))
                        }
                        .foregroundStyle(t.isDark ? Color.black.opacity(0.85) : .white)
                        .padding(.horizontal, 16).padding(.vertical, 8)
                        .background(Capsule().fill(t.accent))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(24)
        .frame(width: 440)
        .background(t.surface)
    }

    @MainActor private func render() -> NSImage? {
        let r = ImageRenderer(content: ShareCard(item: item, cover: store.image(item.coverFile), theme: t))
        r.scale = 2
        return r.nsImage
    }

    private func copy() {
        guard let img = render() else { return }
        NSPasteboard.general.clearContents()
        NSPasteboard.general.writeObjects([img])
        copied = true
    }

    private func save() {
        guard let img = render(), let tiff = img.tiffRepresentation, let rep = NSBitmapImageRep(data: tiff),
              let png = rep.representation(using: .png, properties: [:]) else { return }
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.png]
        panel.nameFieldStringValue = "\(item.title).png"
        if panel.runModal() == .OK, let url = panel.url { try? png.write(to: url) }
    }
}

/// The card itself; rendered on screen and into an image.
struct ShareCard: View {
    let item: MediaItem
    let cover: NSImage?
    let theme: Theme

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 6) {
                Image(systemName: item.type.symbol).font(.system(size: 11, weight: .semibold))
                Text(headline.uppercased()).font(.system(size: 10.5, weight: .semibold)).tracking(1.3)
            }
            .foregroundStyle(theme.accent)
            Group {
                if let cover {
                    Color.clear.aspectRatio(2.0 / 3.0, contentMode: .fit)
                        .overlay { Image(nsImage: cover).resizable().scaledToFill() }
                } else {
                    GeneratedCover(item: item).aspectRatio(2.0 / 3.0, contentMode: .fit)
                }
            }
            .frame(width: 190)
            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            .frame(maxWidth: .infinity)
            VStack(alignment: .leading, spacing: 4) {
                Text(item.title).font(theme.f(20, .bold)).foregroundStyle(theme.text)
                if !item.creator.isEmpty { Text(item.creator).font(theme.f(13)).foregroundStyle(theme.muted) }
            }
            HStack {
                if item.rating > 0 {
                    HStack(spacing: 2) {
                        ForEach(1...5, id: \.self) { i in
                            Image(systemName: i <= item.rating ? "star.fill" : "star").font(.system(size: 11))
                                .foregroundStyle(i <= item.rating ? theme.accent : theme.muted.opacity(0.4))
                        }
                    }
                }
                Spacer()
                HStack(spacing: 4) {
                    HearthLogo(size: 14, accent: theme.accent)
                    Text("Hearth").font(.system(size: 10.5, weight: .semibold)).foregroundStyle(theme.muted)
                }
            }
        }
        .padding(24)
        .frame(width: 320)
        .background(RoundedRectangle(cornerRadius: 22, style: .continuous).fill(theme.surface))
        .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).strokeBorder(theme.border, lineWidth: 1))
        .padding(10)
    }

    private var headline: String {
        switch item.status {
        case .enjoying: return "Currently enjoying"
        case .finished: return "Just finished"
        case .upNext: return "Up next"
        case .paused: return "On pause"
        }
    }
}

// MARK: - Countdown editor

struct CountdownEditor: View {
    @Environment(Store.self) private var store
    @Environment(\.theme) private var t
    @State var countdown: Countdown
    let isNew: Bool
    var onClose: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(isNew ? "New countdown" : "Edit countdown").font(t.f(16, .bold)).foregroundStyle(t.text)
            HStack(spacing: 10) {
                EmojiField(emoji: $countdown.emoji)
                ThemedTextField(placeholder: "What are you looking forward to?", text: $countdown.title)
            }
            DatePicker("When", selection: $countdown.date, displayedComponents: [.date, .hourAndMinute])
                .font(t.f(12.5))
            ThemedTextField(placeholder: "Banner note (optional)", text: $countdown.note)
            Toggle("Show a banner on Home in the final week", isOn: $countdown.showBanner)
                .font(t.f(12.5))
                .toggleStyle(.checkbox)
            HStack {
                if !isNew {
                    SoftButton(title: "Delete", symbol: "trash", role: .destructive) {
                        store.data.countdowns.removeAll { $0.id == countdown.id }; onClose()
                    }
                }
                Spacer()
                SoftButton(title: "Cancel") { onClose() }.keyboardShortcut(.cancelAction)
                PrimaryButton(title: isNew ? "Add" : "Save") {
                    guard !countdown.title.trimmingCharacters(in: .whitespaces).isEmpty else { return }
                    if let i = store.data.countdowns.firstIndex(where: { $0.id == countdown.id }) {
                        if store.data.countdowns[i].date != countdown.date { countdown.dismissedBanner = false }
                        store.data.countdowns[i] = countdown
                    } else { store.data.countdowns.append(countdown) }
                    onClose()
                }
                .keyboardShortcut(.defaultAction)
            }
        }
        .padding(20)
        .frame(width: 380)
        .background(t.surface)
    }
}

// MARK: - Link editor

struct LinkEditor: View {
    @Environment(Store.self) private var store
    @Environment(\.theme) private var t
    @State var link: QuickLink
    let isNew: Bool
    var onClose: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(isNew ? "New quick link" : "Edit link").font(t.f(16, .bold)).foregroundStyle(t.text)
            HStack(spacing: 10) {
                EmojiField(emoji: $link.emoji)
                ThemedTextField(placeholder: "Name", text: $link.name)
            }
            ThemedTextField(placeholder: "example.com", text: $link.url)
            HStack {
                Spacer()
                SoftButton(title: "Cancel") { onClose() }.keyboardShortcut(.cancelAction)
                PrimaryButton(title: isNew ? "Add" : "Save") {
                    link.name = link.name.trimmingCharacters(in: .whitespaces)
                    link.url = link.url.trimmingCharacters(in: .whitespaces)
                    guard !link.url.isEmpty else { return }
                    if link.name.isEmpty {
                        link.name = URL(string: link.url.contains("://") ? link.url : "https://" + link.url)?.host?.replacingOccurrences(of: "www.", with: "") ?? link.url
                    }
                    if let i = store.data.quickLinks.firstIndex(where: { $0.id == link.id }) { store.data.quickLinks[i] = link }
                    else { store.data.quickLinks.append(link) }
                    onClose()
                }
                .keyboardShortcut(.defaultAction)
            }
        }
        .padding(20)
        .frame(width: 360)
        .background(t.surface)
    }
}
