import SwiftUI

struct RadarAxisEntry: Identifiable, Equatable {
    let id: String
    let label: String
    let fullLabel: String
    let value: Double // 0.0 ... 1.0
    let hasData: Bool
    let answeredCount: Int
    let totalCount: Int

    init(
        id: String,
        label: String,
        fullLabel: String? = nil,
        value: Double,
        hasData: Bool = true,
        answeredCount: Int = 0,
        totalCount: Int = 0
    ) {
        self.id = id
        self.label = label
        self.fullLabel = fullLabel ?? label
        self.value = value
        self.hasData = hasData
        self.answeredCount = answeredCount
        self.totalCount = totalCount
    }

    var pct: Int {
        Int(round(value * 100))
    }

    var coveragePct: Int {
        guard totalCount > 0 else { return 0 }
        return Int(round(Double(answeredCount) / Double(totalCount) * 100))
    }

    var statusLabel: String {
        statusLabel(lang: "ru")
    }

    func statusLabel(lang: String) -> String {
        if lang == "en" {
            if !hasData { return "Not started" }
            if pct >= 80 { return "Strong" }
            if pct >= 55 { return "Solid" }
            return "Growth area"
        }
        if !hasData { return "Не начато" }
        if pct >= 80 { return "Сильно" }
        if pct >= 55 { return "Уверенно" }
        return "Зона роста"
    }

    var statusColor: Color {
        if !hasData { return .secondary }
        if pct >= 80 { return BrandPalette.success }
        if pct >= 55 { return BrandPalette.accent }
        return BrandPalette.amber
    }
}

/// Interactive Oura / Apple Health–inspired 6-axis Skill Radar.
/// Features soft concentric rings, radial glow fill, glowing contour, and tap-to-inspect axes.
struct SkillRadarChart: View {
    let entries: [RadarAxisEntry]
    @Binding var selectedAxisId: String?
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    init(entries: [RadarAxisEntry], selectedAxisId: Binding<String?> = .constant(nil)) {
        self.entries = entries
        self._selectedAxisId = selectedAxisId
    }

    var body: some View {
        GeometryReader { geo in
            let size = min(geo.size.width, geo.size.height)
            let center = CGPoint(x: geo.size.width / 2, y: geo.size.height / 2)
            let radius = size * 0.31
            let count = max(3, entries.count)

            ZStack {
                // Subtle ambient radial halo behind center
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [
                                BrandPalette.accent.opacity(colorScheme == .dark ? 0.14 : 0.08),
                                Color.clear,
                            ],
                            center: .center,
                            startRadius: 2,
                            endRadius: radius * 1.15
                        )
                    )
                    .frame(width: radius * 2.3, height: radius * 2.3)
                    .position(center)

                // Soft circular rings (33%, 66%, 100%)
                ForEach([0.33, 0.66, 1.0], id: \.self) { scale in
                    Circle()
                        .stroke(
                            Color.primary.opacity(scale == 1.0 ? 0.12 : 0.06),
                            style: StrokeStyle(lineWidth: 1, dash: scale == 1.0 ? [] : [3, 4])
                        )
                        .frame(width: radius * 2 * scale, height: radius * 2 * scale)
                        .position(center)
                }

                // Subtle spokes + highlighted active spoke
                ForEach(Array(entries.enumerated()), id: \.element.id) { idx, entry in
                    let isSelected = selectedAxisId == entry.id
                    Path { p in
                        p.move(to: center)
                        p.addLine(to: point(center: center, radius: radius, index: idx, total: count))
                    }
                    .stroke(
                        isSelected ? BrandPalette.accent.opacity(0.65) : Color.primary.opacity(0.06),
                        lineWidth: isSelected ? 1.6 : 1
                    )
                }

                // Radial gradient polygon fill (stronger near outer edge, airy near center)
                smoothDataPath(center: center, radius: radius)
                    .fill(
                        RadialGradient(
                            colors: [
                                BrandPalette.accent.opacity(colorScheme == .dark ? 0.10 : 0.06),
                                BrandPalette.accent.opacity(colorScheme == .dark ? 0.42 : 0.30),
                            ],
                            center: .center,
                            startRadius: 4,
                            endRadius: radius
                        )
                    )

                // Luminous perimeter stroke
                smoothDataPath(center: center, radius: radius)
                    .stroke(
                        BrandPalette.accent,
                        style: StrokeStyle(lineWidth: 2.2, lineCap: .round, lineJoin: .round)
                    )
                    .shadow(color: BrandPalette.accent.opacity(colorScheme == .dark ? 0.45 : 0.20), radius: 7)

                // Vertex markers + interactive axis labels
                ForEach(Array(entries.enumerated()), id: \.element.id) { idx, entry in
                    let isSelected = selectedAxisId == entry.id
                    let r = radius * (entry.hasData ? max(0.14, min(1.0, entry.value)) : 0.10)
                    let valuePt = point(center: center, radius: r, index: idx, total: count)

                    // Vertex halo + dot
                    ZStack {
                        if isSelected {
                            Circle()
                                .fill(BrandPalette.accent.opacity(0.24))
                                .frame(width: 22, height: 22)
                        }
                        if entry.hasData {
                            Circle()
                                .fill(Color(.secondarySystemGroupedBackground))
                                .frame(width: isSelected ? 11 : 9, height: isSelected ? 11 : 9)
                            Circle()
                                .fill(BrandPalette.accent)
                                .frame(width: isSelected ? 7 : 6, height: isSelected ? 7 : 6)
                        } else {
                            Circle()
                                .fill(Color(.secondarySystemGroupedBackground))
                                .frame(width: 8, height: 8)
                            Circle()
                                .strokeBorder(Color.secondary.opacity(0.55), lineWidth: 1.5)
                                .frame(width: 8, height: 8)
                        }
                    }
                    .position(valuePt)

                    // Tappable label (44pt accessible hit target)
                    let labelPt = point(center: center, radius: radius + 34, index: idx, total: count)
                    Button {
                        Haptics.select()
                        if reduceMotion {
                            selectedAxisId = entry.id
                        } else {
                            withAnimation(.snappy(duration: 0.22)) {
                                selectedAxisId = entry.id
                            }
                        }
                    } label: {
                        VStack(spacing: 1) {
                            Text(entry.label)
                                .font(.caption2.weight(isSelected ? .bold : .semibold))
                                .foregroundStyle(isSelected ? BrandPalette.accent : .primary)
                            Text(entry.hasData ? "\(entry.pct)%" : "—")
                                .font(.caption2.monospacedDigit())
                                .foregroundStyle(isSelected ? BrandPalette.accent : .secondary)
                        }
                        .padding(.horizontal, 8)
                        .padding(.vertical, 5)
                        .background(
                            isSelected ? BrandPalette.accent.opacity(0.12) : Color.clear,
                            in: Capsule()
                        )
                        .frame(minWidth: 44, minHeight: 44)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(entry.hasData ? "\(entry.fullLabel): \(entry.pct)%" : "\(entry.fullLabel): не начато")
                    .accessibilityAddTraits(isSelected ? .isSelected : [])
                    .position(labelPt)
                }
            }
        }
        .frame(height: 256)
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Радар навыков")
    }

    private var accessibilitySummary: String {
        let parts = entries.map { e in
            e.hasData ? "\(e.fullLabel): \(e.pct)%" : "\(e.fullLabel): не начато"
        }
        return "Радар навыков. " + parts.joined(separator: ", ")
    }

    private func angle(index: Int, total: Int) -> Double {
        (Double(index) / Double(total)) * 2.0 * .pi - .pi / 2.0
    }

    private func point(center: CGPoint, radius: CGFloat, index: Int, total: Int) -> CGPoint {
        let a = angle(index: index, total: total)
        return CGPoint(
            x: center.x + CGFloat(cos(a)) * radius,
            y: center.y + CGFloat(sin(a)) * radius
        )
    }

    /// Slightly softened closed polygon with rounded vertices for an organic, high-craft silhouette.
    private func smoothDataPath(center: CGPoint, radius: CGFloat) -> Path {
        let total = max(3, entries.count)
        let pts: [CGPoint] = entries.enumerated().map { i, entry in
            let r = radius * (entry.hasData ? max(0.14, min(1.0, entry.value)) : 0.10)
            return point(center: center, radius: r, index: i, total: total)
        }
        guard pts.count >= 3 else { return Path() }

        return Path { path in
            let n = pts.count
            for i in 0..<n {
                let prev = pts[(i - 1 + n) % n]
                let curr = pts[i]
                let next = pts[(i + 1) % n]

                let p1 = CGPoint(x: curr.x + (prev.x - curr.x) * 0.14, y: curr.y + (prev.y - curr.y) * 0.14)
                let p2 = CGPoint(x: curr.x + (next.x - curr.x) * 0.14, y: curr.y + (next.y - curr.y) * 0.14)

                if i == 0 {
                    path.move(to: p1)
                } else {
                    path.addLine(to: p1)
                }
                path.addQuadCurve(to: p2, control: curr)
            }
            path.closeSubpath()
        }
    }
}
