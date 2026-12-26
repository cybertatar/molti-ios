import SwiftUI
import UIKit

enum MoltiMood: String, CaseIterable, Sendable {
    case idle
    case happy
    case celebrate
    case fire
    case oops
    case angry
    case sad
    case sleep
    case thinking
    case love
    case ux
    case qa
}

private struct MoltiFrameStep: Decodable, Sendable {
    let id: String
    let ms: Int
}

private struct MoltiManifest: Decodable, Sendable {
    let staticFrames: [String: String]
    let loops: [String: [[MoltiFrameStep]]]
    let transitions: [String: [String: [MoltiFrameStep]]]
}

@MainActor
private final class MoltiManifestStore {
    static let shared = MoltiManifestStore()

    private let manifest: MoltiManifest?
    private var imageCache: [String: UIImage] = [:]

    private init() {
        let url = Bundle.main.url(forResource: "molti_manifest", withExtension: "json", subdirectory: "molti")
            ?? Bundle.main.url(forResource: "molti_manifest", withExtension: "json")
        if let url,
           let data = try? Data(contentsOf: url),
           let decoded = try? JSONDecoder().decode(MoltiManifest.self, from: data) {
            self.manifest = decoded
        } else {
            self.manifest = nil
        }
    }

    func staticFrame(for mood: MoltiMood) -> String {
        manifest?.staticFrames[mood.rawValue] ?? "\(mood.rawValue)_01"
    }

    func transition(from: MoltiMood?, to: MoltiMood) -> [(id: String, ms: Int)] {
        let key = from?.rawValue ?? "_none"
        let steps = manifest?.transitions[key]?[to.rawValue] ?? []
        return steps.map { ($0.id, $0.ms) }
    }

    func loop(for mood: MoltiMood, tick: Int) -> [(id: String, ms: Int)] {
        guard let variants = manifest?.loops[mood.rawValue], !variants.isEmpty else {
            return [(staticFrame(for: mood), 1000)]
        }
        return variants[tick % variants.count].map { ($0.id, $0.ms) }
    }

    func image(named id: String) -> UIImage? {
        if let cached = imageCache[id] { return cached }
        let url = Bundle.main.url(forResource: id, withExtension: "png", subdirectory: "molti")
            ?? Bundle.main.url(forResource: id, withExtension: "png")
        guard let url, let img = UIImage(contentsOfFile: url.path) else { return nil }
        imageCache[id] = img
        return img
    }
}

struct MoltiView: View {
    let mood: MoltiMood
    var size: CGFloat = 92
    var interactive: Bool = false

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var currentFrameId: String = "idle_01"
    @State private var overrideMood: MoltiMood? = nil
    @State private var previousMood: MoltiMood? = nil
    @State private var tapTimestamps: [Date] = []

    private var activeMood: MoltiMood {
        overrideMood ?? mood
    }

    var body: some View {
        Group {
            if let uiImage = MoltiManifestStore.shared.image(named: currentFrameId)
                ?? MoltiManifestStore.shared.image(named: MoltiManifestStore.shared.staticFrame(for: activeMood)) {
                Image(uiImage: uiImage)
                    .resizable()
                    .scaledToFit()
            } else {
                Circle()
                    .fill(BrandPalette.accent.opacity(0.22))
                    .overlay(Text("M").font(.headline.weight(.bold)).foregroundStyle(BrandPalette.accent))
            }
        }
        .frame(width: size, height: size)
        .contentShape(Rectangle())
        .accessibilityLabel("Мольти")
        .onTapGesture {
            guard interactive else { return }
            Haptics.tap()
            let now = Date()
            tapTimestamps = tapTimestamps.filter { now.timeIntervalSince($0) < 1.5 }
            tapTimestamps.append(now)

            let next: MoltiMood
            if activeMood == .sleep || activeMood == .fire {
                tapTimestamps.removeAll()
                next = .idle
            } else if tapTimestamps.count >= 3 {
                tapTimestamps.removeAll()
                next = .fire
            } else if activeMood == .idle {
                next = .happy
            } else if activeMood == .happy {
                next = .celebrate
            } else {
                next = .idle
            }
            overrideMood = next
        }
        .onChange(of: mood) { _, _ in
            overrideMood = nil
        }
        .task(id: activeMood) {
            let store = MoltiManifestStore.shared
            let target = activeMood
            let from = previousMood
            previousMood = target

            if reduceMotion {
                currentFrameId = store.staticFrame(for: target)
                return
            }

            let intro = store.transition(from: from, to: target)
            for step in intro {
                guard !Task.isCancelled else { return }
                currentFrameId = step.id
                try? await Task.sleep(for: .milliseconds(max(40, step.ms)))
            }

            var tick = 0
            while !Task.isCancelled {
                let seq = store.loop(for: target, tick: tick)
                tick += 1
                for step in seq {
                    guard !Task.isCancelled else { return }
                    currentFrameId = step.id
                    try? await Task.sleep(for: .milliseconds(max(40, step.ms)))
                }
            }
        }
    }
}
