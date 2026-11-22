import SwiftUI
import AppKit

/// Bridges toolbar buttons to the NSTextView inside `RichTextEditor`.
final class RichTextController {
    weak var textView: NSTextView?
    var baseFont: NSFont = .systemFont(ofSize: 13.5)

    func toggle(_ trait: NSFontTraitMask) {
        guard let tv = textView else { return }
        let fm = NSFontManager.shared
        let range = tv.selectedRange()
        if range.length == 0 {
            var attrs = tv.typingAttributes
            let f = (attrs[.font] as? NSFont) ?? baseFont
            attrs[.font] = fm.traits(of: f).contains(trait) ? fm.convert(f, toNotHaveTrait: trait) : fm.convert(f, toHaveTrait: trait)
            tv.typingAttributes = attrs
            return
        }
        guard let storage = tv.textStorage, tv.shouldChangeText(in: range, replacementString: nil) else { return }
        var allHave = true
        storage.enumerateAttribute(.font, in: range) { v, _, _ in
            let f = (v as? NSFont) ?? self.baseFont
            if !fm.traits(of: f).contains(trait) { allHave = false }
        }
        storage.beginEditing()
        storage.enumerateAttribute(.font, in: range) { v, r, _ in
            let f = (v as? NSFont) ?? self.baseFont
            storage.addAttribute(.font, value: allHave ? fm.convert(f, toNotHaveTrait: trait) : fm.convert(f, toHaveTrait: trait), range: r)
        }
        storage.endEditing()
        tv.didChangeText()
    }

    func toggleStrike() {
        guard let tv = textView else { return }
        let range = tv.selectedRange()
        if range.length == 0 {
            var attrs = tv.typingAttributes
            let on = (attrs[.strikethroughStyle] as? Int ?? 0) != 0
            attrs[.strikethroughStyle] = on ? 0 : NSUnderlineStyle.single.rawValue
            tv.typingAttributes = attrs
            return
        }
        guard let storage = tv.textStorage, tv.shouldChangeText(in: range, replacementString: nil) else { return }
        var allOn = true
        storage.enumerateAttribute(.strikethroughStyle, in: range) { v, _, _ in if (v as? Int ?? 0) == 0 { allOn = false } }
        storage.beginEditing()
        if allOn { storage.removeAttribute(.strikethroughStyle, range: range) }
        else { storage.addAttribute(.strikethroughStyle, value: NSUnderlineStyle.single.rawValue, range: range) }
        storage.endEditing()
        tv.didChangeText()
    }

    /// Toggles "• " or "1. " prefixes on every paragraph in the selection.
    func toggleList(numbered: Bool) {
        guard let tv = textView, let storage = tv.textStorage else { return }
        let ns = storage.string as NSString
        let paraRange = ns.paragraphRange(for: tv.selectedRange())
        var lines: [String] = []
        ns.substring(with: paraRange).enumerateLines { line, _ in lines.append(line) }
        if lines.isEmpty { lines = [""] }
        let bulletRx = try! NSRegularExpression(pattern: "^(• |\\d+\\. )")
        let allListed = lines.allSatisfy { l in
            let m = bulletRx.firstMatch(in: l, range: NSRange(location: 0, length: (l as NSString).length))
            guard let m else { return false }
            let prefix = (l as NSString).substring(with: m.range)
            return numbered ? prefix != "• " : prefix == "• "
        }
        var n = 0
        let rebuilt = lines.map { l -> String in
            let stripped = bulletRx.stringByReplacingMatches(in: l, range: NSRange(location: 0, length: (l as NSString).length), withTemplate: "")
            if allListed { return stripped }
            n += 1
            return (numbered ? "\(n). " : "• ") + stripped
        }
        let endsWithNewline = ns.substring(with: paraRange).hasSuffix("\n")
        let replacement = rebuilt.joined(separator: "\n") + (endsWithNewline ? "\n" : "")
        let attrs = paraRange.length > 0 ? storage.attributes(at: paraRange.location, effectiveRange: nil) : tv.typingAttributes
        guard tv.shouldChangeText(in: paraRange, replacementString: replacement) else { return }
        storage.replaceCharacters(in: paraRange, with: NSAttributedString(string: replacement, attributes: attrs))
        tv.didChangeText()
        tv.setSelectedRange(NSRange(location: paraRange.location + (replacement as NSString).length - (endsWithNewline ? 1 : 0), length: 0))
    }
}

final class NotesTextView: NSTextView {
    var controller: RichTextController?

    override func performKeyEquivalent(with event: NSEvent) -> Bool {
        guard window?.firstResponder === self, event.modifierFlags.contains(.command) else { return super.performKeyEquivalent(with: event) }
        let key = event.charactersIgnoringModifiers?.lowercased()
        let shift = event.modifierFlags.contains(.shift)
        switch (key, shift) {
        case ("b", false): controller?.toggle(.boldFontMask); return true
        case ("i", false): controller?.toggle(.italicFontMask); return true
        case ("x", true): controller?.toggleStrike(); return true
        case ("8", true): controller?.toggleList(numbered: false); return true
        case ("7", true): controller?.toggleList(numbered: true); return true
        default: return super.performKeyEquivalent(with: event)
        }
    }

    /// Continue bullet / numbered lists on Return; end them on an empty item.
    override func insertNewline(_ sender: Any?) {
        guard let storage = textStorage else { return super.insertNewline(sender) }
        let ns = storage.string as NSString
        let sel = selectedRange()
        let para = ns.paragraphRange(for: NSRange(location: sel.location, length: 0))
        let line = ns.substring(with: para).trimmingCharacters(in: .newlines)
        if line.hasPrefix("• ") {
            if line == "• " { replaceLinePrefix(para, length: 2); return }
            super.insertNewline(sender); insertText("• ", replacementRange: selectedRange()); return
        }
        if let m = line.range(of: "^\\d+\\. ", options: .regularExpression) {
            let prefix = String(line[m])
            if line == prefix { replaceLinePrefix(para, length: (prefix as NSString).length); return }
            let num = Int(prefix.dropLast(2)) ?? 0
            super.insertNewline(sender); insertText("\(num + 1). ", replacementRange: selectedRange()); return
        }
        super.insertNewline(sender)
    }

    private func replaceLinePrefix(_ para: NSRange, length: Int) {
        let r = NSRange(location: para.location, length: length)
        if shouldChangeText(in: r, replacementString: "") {
            textStorage?.replaceCharacters(in: r, with: "")
            didChangeText()
        }
    }
}

struct RichTextEditor: NSViewRepresentable {
    @Binding var rtf: Data?
    let controller: RichTextController
    var textColor: NSColor
    var accent: NSColor
    var font: AppFont

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    func makeNSView(context: Context) -> NSScrollView {
        let scroll = NSScrollView()
        scroll.drawsBackground = false
        scroll.hasVerticalScroller = true
        scroll.autohidesScrollers = true
        scroll.borderType = .noBorder

        let tv = NotesTextView()
        tv.controller = controller
        tv.isRichText = true
        tv.allowsUndo = true
        tv.drawsBackground = false
        tv.isAutomaticQuoteSubstitutionEnabled = false
        tv.isAutomaticLinkDetectionEnabled = true
        tv.textContainerInset = NSSize(width: 0, height: 6)
        tv.isVerticallyResizable = true
        tv.isHorizontallyResizable = false
        tv.autoresizingMask = [.width]
        tv.textContainer?.widthTracksTextView = true
        tv.textContainer?.lineFragmentPadding = 0
        tv.delegate = context.coordinator
        let para = NSMutableParagraphStyle(); para.lineSpacing = 3; para.paragraphSpacing = 2
        tv.defaultParagraphStyle = para
        scroll.documentView = tv

        controller.textView = tv
        controller.baseFont = font.nsFont(13.5)
        context.coordinator.load(rtf, into: tv)
        context.coordinator.applyAppearance(to: tv, color: textColor, accent: accent, font: font)
        return scroll
    }

    func updateNSView(_ scroll: NSScrollView, context: Context) {
        guard let tv = scroll.documentView as? NSTextView else { return }
        context.coordinator.parent = self
        if rtf != context.coordinator.lastData {
            context.coordinator.load(rtf, into: tv)
        }
        context.coordinator.applyAppearance(to: tv, color: textColor, accent: accent, font: font)
    }

    final class Coordinator: NSObject, NSTextViewDelegate {
        var parent: RichTextEditor
        var lastData: Data?
        private var lastColor: NSColor?
        private var lastFont: AppFont?

        init(_ p: RichTextEditor) { parent = p }

        func load(_ data: Data?, into tv: NSTextView) {
            lastData = data
            let attr: NSAttributedString
            if let data, let a = NSAttributedString(rtf: data, documentAttributes: nil) { attr = a } else { attr = NSAttributedString(string: "") }
            tv.textStorage?.setAttributedString(attr)
            lastColor = nil; lastFont = nil
        }

        func applyAppearance(to tv: NSTextView, color: NSColor, accent: NSColor, font: AppFont) {
            tv.insertionPointColor = accent
            tv.selectedTextAttributes = [.backgroundColor: accent.withAlphaComponent(0.25)]
            guard let storage = tv.textStorage else { return }
            let full = NSRange(location: 0, length: storage.length)
            if lastFont != font {
                let base = font.nsFont(13.5)
                let fm = NSFontManager.shared
                storage.beginEditing()
                storage.enumerateAttribute(.font, in: full) { v, r, _ in
                    let old = (v as? NSFont) ?? base
                    var f = base
                    let traits = fm.traits(of: old)
                    if traits.contains(.boldFontMask) { f = fm.convert(f, toHaveTrait: .boldFontMask) }
                    if traits.contains(.italicFontMask) { f = fm.convert(f, toHaveTrait: .italicFontMask) }
                    storage.addAttribute(.font, value: f, range: r)
                }
                storage.endEditing()
                parent.controller.baseFont = base
                lastFont = font
            }
            if lastColor != color {
                storage.addAttribute(.foregroundColor, value: color, range: full)
                lastColor = color
            }
            var typing = tv.typingAttributes
            typing[.foregroundColor] = color
            if typing[.font] == nil { typing[.font] = font.nsFont(13.5) }
            tv.typingAttributes = typing
        }

        func textDidChange(_ notification: Notification) {
            guard let tv = notification.object as? NSTextView, let storage = tv.textStorage else { return }
            let range = NSRange(location: 0, length: storage.length)
            let copy = NSMutableAttributedString(attributedString: storage)
            copy.removeAttribute(.foregroundColor, range: range)
            let data = try? copy.data(from: range, documentAttributes: [.documentType: NSAttributedString.DocumentType.rtf])
            lastData = data
            parent.rtf = data
        }
    }
}

/// Notes card body: the toolbar plus the editor.
struct NotesEditor: View {
    @Environment(Store.self) private var store
    @Environment(\.theme) private var t
    @State private var controller = RichTextController()
    var height: CGFloat = 230

    var body: some View {
        @Bindable var store = store
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 2) {
                tool("bold", "Bold (⌘B)") { controller.toggle(.boldFontMask) }
                tool("italic", "Italic (⌘I)") { controller.toggle(.italicFontMask) }
                tool("strikethrough", "Strikethrough (⇧⌘X)") { controller.toggleStrike() }
                Rectangle().fill(t.border).frame(width: 1, height: 14).padding(.horizontal, 6)
                tool("list.bullet", "Bulleted list (⇧⌘8)") { controller.toggleList(numbered: false) }
                tool("list.number", "Numbered list (⇧⌘7)") { controller.toggleList(numbered: true) }
                Spacer()
            }
            .padding(.bottom, 4)
            .overlay(alignment: .bottom) { Rectangle().fill(t.border).frame(height: 1) }

            RichTextEditor(rtf: $store.data.notesRTF, controller: controller,
                           textColor: NSColor(t.text), accent: NSColor(t.accent), font: t.font)
                .frame(minHeight: height)
        }
    }

    private func tool(_ symbol: String, _ help: String, _ action: @escaping () -> Void) -> some View {
        IconButton(symbol: symbol, size: 11, help: help, action: action)
    }
}
