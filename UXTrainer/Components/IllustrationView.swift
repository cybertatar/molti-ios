import SwiftUI
import UXTrainerCore
import WebKit

struct IllustrationView: View {
    let illustration: Illustration
    var interactiveZones: Bool = false
    var selectedZones: Set<String> = []
    var correctZones: Set<String> = []
    var wrongZones: Set<String> = []
    var onZoneTap: ((String) -> Void)?

    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        let aspect = max(0.3, illustration.w / max(1, illustration.h))

        ZStack {
            WireframeSVGWebView(illustration: illustration, isDark: colorScheme == .dark)
                .allowsHitTesting(false)

            if interactiveZones, let zones = illustration.zones, !zones.isEmpty {
                GeometryReader { geo in
                    ForEach(Array(zones.keys.sorted()), id: \.self) { zoneKey in
                        if let rect = zones[zoneKey], rect.count == 4 {
                            let x = (rect[0] / illustration.w) * geo.size.width
                            let y = (rect[1] / illustration.h) * geo.size.height
                            let w = max(28, (rect[2] / illustration.w) * geo.size.width)
                            let h = max(28, (rect[3] / illustration.h) * geo.size.height)

                            let isSelected = selectedZones.contains(zoneKey)
                            let isCorrect = correctZones.contains(zoneKey)
                            let isWrong = wrongZones.contains(zoneKey)

                            Button {
                                onZoneTap?(zoneKey)
                            } label: {
                                RoundedRectangle(cornerRadius: 8, style: .continuous)
                                    .fill(zoneFill(selected: isSelected, correct: isCorrect, wrong: isWrong))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                                            .strokeBorder(
                                                zoneStroke(selected: isSelected, correct: isCorrect, wrong: isWrong),
                                                style: StrokeStyle(
                                                    lineWidth: (isSelected || isCorrect || isWrong) ? 2.5 : 1.2,
                                                    dash: (isSelected || isCorrect || isWrong) ? [] : [4, 3]
                                                )
                                            )
                                    )
                            }
                            .buttonStyle(.plain)
                            .frame(width: w, height: h)
                            .position(x: x + w / 2, y: y + h / 2)
                        }
                    }
                }
            }
        }
        .aspectRatio(aspect, contentMode: .fit)
        .accessibilityLabel(illustration.alt)
    }

    private func zoneFill(selected: Bool, correct: Bool, wrong: Bool) -> Color {
        if correct { return BrandPalette.success.opacity(0.28) }
        if wrong { return BrandPalette.coral.opacity(0.28) }
        if selected { return BrandPalette.accent.opacity(0.24) }
        return Color.primary.opacity(0.03)
    }

    private func zoneStroke(selected: Bool, correct: Bool, wrong: Bool) -> Color {
        if correct { return BrandPalette.success }
        if wrong { return BrandPalette.coral }
        if selected { return BrandPalette.accent }
        return Color.primary.opacity(0.18)
    }
}

private struct WireframeSVGWebView: UIViewRepresentable {
    let illustration: Illustration
    let isDark: Bool

    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        let webView = WKWebView(frame: .zero, configuration: config)
        webView.isOpaque = false
        webView.backgroundColor = .clear
        webView.scrollView.isScrollEnabled = false
        webView.scrollView.bounces = false
        webView.scrollView.backgroundColor = .clear
        return webView
    }

    func updateUIView(_ webView: WKWebView, context: Context) {
        let html = Self.buildHTML(for: illustration, isDark: isDark)
        if context.coordinator.lastHTML != html {
            context.coordinator.lastHTML = html
            webView.loadHTMLString(html, baseURL: nil)
        }
    }

    func makeCoordinator() -> Coordinator { Coordinator() }

    final class Coordinator {
        var lastHTML: String = ""
    }

    private static func buildHTML(for ill: Illustration, isDark: Bool) -> String {
        let bg = isDark ? "#141519" : "#f4f6fa"
        let surface = isDark ? "#1e2026" : "#ffffff"
        let text = isDark ? "#f1f4f9" : "#181c26"
        let accent = isDark ? "#4f8bff" : "#3b82f6"
        let accentText = "#ffffff"
        let danger = "#ef5350"
        let success = "#26c485"

        return """
        <!doctype html>
        <html>
        <head>
        <meta name="viewport" content="width=device-width, initial-scale=1.0, maximum-scale=1.0, user-scalable=no">
        <style>
        :root {
          --bg: \(bg);
          --surface: \(surface);
          --text: \(text);
          --accent: \(accent);
          --accent-text: \(accentText);
          --danger: \(danger);
          --success: \(success);
        }
        * { box-sizing: border-box; margin: 0; padding: 0; }
        html, body { background: transparent; width: 100%; height: 100%; overflow: hidden; font-family: -apple-system, BlinkMacSystemFont, "SF Pro Text", sans-serif; }
        .wf {
          --wf-screen: var(--bg);
          --wf-card: var(--surface);
          --wf-block: color-mix(in srgb, var(--text) 10%, var(--surface));
          --wf-line: color-mix(in srgb, var(--text) 24%, var(--surface));
          --wf-text: color-mix(in srgb, var(--text) 62%, var(--surface));
          --wf-muted: color-mix(in srgb, var(--text) 40%, var(--surface));
          --wf-ink: var(--text);
          --wf-warning: #f5a623;
          width: 100%; height: 100%; display: flex; align-items: center; justify-content: center;
        }
        .wf svg { width: 100%; height: 100%; display: block; }
        .wf .wf-screen { fill: var(--wf-screen); stroke: var(--wf-line); stroke-width: 1; }
        .wf .wf-card { fill: var(--wf-card); stroke: var(--wf-line); stroke-width: 1; }
        .wf .wf-tile { fill: var(--wf-screen); }
        .wf .wf-block { fill: var(--wf-block); }
        .wf .wf-ink-shape { fill: var(--wf-text); }
        .wf .wf-field { fill: var(--wf-card); stroke: var(--wf-line); stroke-width: 1; }
        .wf .wf-field-focus { fill: var(--wf-card); stroke: var(--accent); stroke-width: 1.6; }
        .wf .wf-field-error { fill: var(--wf-card); stroke: var(--danger); stroke-width: 1.6; }
        .wf .wf-field-success { fill: var(--wf-card); stroke: var(--success); stroke-width: 1.6; }
        .wf .wf-accent { fill: var(--accent); }
        .wf .wf-accent-soft { fill: color-mix(in srgb, var(--accent) 70%, var(--surface)); }
        .wf .wf-on-accent-soft { fill: color-mix(in srgb, var(--accent-text) 28%, transparent); }
        .wf .wf-danger { fill: var(--danger); }
        .wf .wf-danger-soft { fill: color-mix(in srgb, var(--danger) 16%, var(--surface)); }
        .wf .wf-success { fill: var(--success); }
        .wf .wf-warning-shape { fill: var(--wf-warning); }
        .wf .wf-toast { fill: var(--wf-ink); }
        .wf .wf-scrim { fill: #000; opacity: 0.45; }
        .wf .wf-ripple { fill: none; stroke: var(--accent); stroke-width: 1.5; opacity: 0.35; }
        .wf .wf-lens { fill: color-mix(in srgb, var(--accent) 10%, transparent); stroke: var(--wf-ink); stroke-width: 2.5; }
        .wf .wf-outline-shape { fill: none; stroke: var(--wf-ink); stroke-width: 2.5; }
        .wf .wf-finger { fill: var(--wf-card); stroke: var(--wf-ink); stroke-width: 1.4; stroke-linejoin: round; }
        .wf .wf-cursor { fill: var(--wf-ink); stroke: var(--wf-card); stroke-width: 1.2; stroke-linejoin: round; }
        .wf .wf-divider { stroke: var(--wf-line); stroke-width: 1; }
        .wf .wf-swatch { stroke: var(--wf-line); stroke-width: 1; }
        .wf [class^='wf-stroke'] { fill: none; stroke-width: 1.6; stroke-linecap: round; stroke-linejoin: round; }
        .wf .wf-stroke { stroke: var(--wf-ink); }
        .wf .wf-stroke-bold { stroke: var(--wf-ink); stroke-width: 3; }
        .wf .wf-stroke-muted { stroke: var(--wf-line); stroke-width: 2; }
        .wf .wf-stroke-accent { stroke: var(--accent); }
        .wf .wf-stroke-accent-bold { stroke: var(--accent); stroke-width: 3; }
        .wf .wf-stroke-on-accent { stroke: var(--accent-text); stroke-width: 2; }
        .wf .wf-stroke-on-accent-thin { stroke: var(--accent-text); stroke-width: 1; opacity: 0.7; }
        .wf .wf-stroke-success { stroke: var(--success); stroke-width: 2.2; }
        .wf .wf-stroke-danger { stroke: var(--danger); stroke-width: 2.2; }
        .wf .wf-stroke-warning { stroke: var(--wf-warning); fill: var(--wf-warning); }
        .wf .wf-dash-accent { stroke: var(--accent); stroke-width: 1.6; stroke-dasharray: 4 4; }
        .wf .wf-dash-muted { stroke: var(--wf-muted); stroke-width: 1.6; stroke-dasharray: 4 4; }
        .wf text { font-family: inherit; }
        .wf .wf-t-ink { fill: var(--wf-ink); }
        .wf .wf-t-text { fill: var(--wf-text); }
        .wf .wf-t-muted { fill: var(--wf-muted); }
        .wf .wf-t-accent { fill: var(--accent); }
        .wf .wf-t-on-accent { fill: var(--accent-text); }
        .wf .wf-t-danger { fill: var(--danger); }
        .wf .wf-t-inverse { fill: var(--wf-card); }
        .wf .wf-t-accent-inverse { fill: color-mix(in srgb, var(--accent) 60%, var(--wf-card)); }
        .wf .wf-thumb-zone { fill: color-mix(in srgb, var(--success) 18%, transparent); }
        .wf .wf-t-success { fill: var(--success); }
        .wf .wf-surface-container { fill: color-mix(in srgb, var(--accent) 6%, var(--wf-card)); }
        .wf .wf-tonal { fill: color-mix(in srgb, var(--accent) 22%, var(--wf-card)); }
        .wf .wf-stroke-on-tonal { stroke: color-mix(in srgb, var(--accent) 70%, var(--wf-ink)); stroke-width: 1.8; }
        .wf .wf-t-on-tonal { fill: color-mix(in srgb, var(--accent) 70%, var(--wf-ink)); }
        .wf .wf-glass { fill: color-mix(in srgb, var(--wf-card) 70%, transparent); stroke: var(--wf-line); stroke-width: 1; }
        .wf .wf-line-shape { fill: var(--wf-line); }
        .wf .wf-t-faint { fill: color-mix(in srgb, var(--wf-ink) 14%, var(--wf-screen)); }
        .wf .wf-focus-ring { fill: none; stroke: var(--accent); stroke-width: 2.5; }
        .wf .wf-stroke-danger-bold { stroke: var(--danger); stroke-width: 3; }
        .wf .wf-stroke-danger-dash { stroke: var(--danger); stroke-width: 3; stroke-dasharray: 6 4; }
        .wf .wf-sym-ink { fill: var(--wf-ink); }
        .wf .wf-sym-ink-stroke { stroke: var(--wf-ink); stroke-width: 3; stroke-linecap: round; fill: none; }
        </style>
        </head>
        <body>
        <div class="wf">
          <svg viewBox="0 0 \(ill.w) \(ill.h)" xmlns="http://www.w3.org/2000/svg">\(ill.body)</svg>
        </div>
        </body>
        </html>
        """
    }
}
