import Foundation

public struct ContentBundle: Codable, Sendable {
    public let version: Int
    public let exportedAt: String
    public let sections: [SectionDef]
    public let tracks: [Track]
    public let roadmapStages: [RoadmapStage]
    public let diagnosticAxes: [DiagnosticAxisDef]
    public let diagnosticBuckets: [DiagnosticBucket]
    public let lessons: [Lesson]
    public let questions: [Question]
}

public struct SectionDef: Codable, Sendable, Identifiable, Hashable {
    public let id: String
    public let title: String
    public let tracks: [String]
}

public struct Track: Codable, Sendable, Identifiable, Hashable {
    public let id: String
    public let title: String
    public let description: String
    public let art: String
    public let emoji: String
}

public struct RoadmapStage: Codable, Sendable, Identifiable, Hashable {
    public let code: String
    public let id: String
    public let title: String
    public let subtitle: String
    public let tracks: [String]
}

public struct DiagnosticAxisDef: Codable, Sendable, Identifiable, Hashable {
    public let id: String
    public let label: String
    public let shortLabel: String
    public let tracks: [String]
}

public struct DiagnosticBucket: Codable, Sendable, Hashable {
    public let tracks: [String]
    public let count: Int
}

public struct SourceLink: Codable, Sendable, Hashable, Identifiable {
    public var id: String { url }
    public let title: String
    public let url: String
}

public enum LessonBlock: Codable, Sendable, Hashable {
    case paragraph(String)
    case heading(String)
    case list([String])
    case life(String)
    case term(term: String, text: String)
    case image(image: String, caption: String)
    case compare(bad: String, good: String, caption: String)

    private enum CodingKeys: String, CodingKey {
        case type, text, items, term, image, caption, bad, good
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let type = try c.decode(String.self, forKey: .type)
        switch type {
        case "p":
            self = .paragraph(try c.decode(String.self, forKey: .text))
        case "h":
            self = .heading(try c.decode(String.self, forKey: .text))
        case "list":
            self = .list(try c.decode([String].self, forKey: .items))
        case "life":
            self = .life(try c.decode(String.self, forKey: .text))
        case "term":
            self = .term(
                term: try c.decode(String.self, forKey: .term),
                text: try c.decode(String.self, forKey: .text)
            )
        case "image":
            self = .image(
                image: try c.decode(String.self, forKey: .image),
                caption: try c.decode(String.self, forKey: .caption)
            )
        case "compare":
            self = .compare(
                bad: try c.decode(String.self, forKey: .bad),
                good: try c.decode(String.self, forKey: .good),
                caption: try c.decode(String.self, forKey: .caption)
            )
        default:
            self = .paragraph(try c.decodeIfPresent(String.self, forKey: .text) ?? "")
        }
    }

    public func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        switch self {
        case .paragraph(let text):
            try c.encode("p", forKey: .type)
            try c.encode(text, forKey: .text)
        case .heading(let text):
            try c.encode("h", forKey: .type)
            try c.encode(text, forKey: .text)
        case .list(let items):
            try c.encode("list", forKey: .type)
            try c.encode(items, forKey: .items)
        case .life(let text):
            try c.encode("life", forKey: .type)
            try c.encode(text, forKey: .text)
        case .term(let term, let text):
            try c.encode("term", forKey: .type)
            try c.encode(term, forKey: .term)
            try c.encode(text, forKey: .text)
        case .image(let image, let caption):
            try c.encode("image", forKey: .type)
            try c.encode(image, forKey: .image)
            try c.encode(caption, forKey: .caption)
        case .compare(let bad, let good, let caption):
            try c.encode("compare", forKey: .type)
            try c.encode(bad, forKey: .bad)
            try c.encode(good, forKey: .good)
            try c.encode(caption, forKey: .caption)
        }
    }
}

public struct Lesson: Codable, Sendable, Identifiable, Hashable {
    public let id: String
    public let track: String
    public let title: String
    public let description: String
    public let topics: [String]
    public let blocks: [LessonBlock]
    public let takeaways: [String]
    public let practice: [String]
    public let sources: [SourceLink]

    public var readingMinutes: Int {
        var words = title.split(separator: " ").count + description.split(separator: " ").count
        for block in blocks {
            switch block {
            case .paragraph(let t), .heading(let t), .life(let t):
                words += t.split(separator: " ").count
            case .list(let items):
                words += items.reduce(0) { $0 + $1.split(separator: " ").count }
            case .term(let term, let text):
                words += term.split(separator: " ").count + text.split(separator: " ").count
            case .image(_, let caption), .compare(_, _, let caption):
                words += caption.split(separator: " ").count + 15
            }
        }
        return max(1, Int(ceil(Double(words) / 180.0)))
    }
}

public enum QuestionKind: String, Codable, Sendable, Hashable {
    case choice
    case imageChoice = "image-choice"
    case hotspot
    case order
    case multi
    case spot
    case slider
    case match

    public var localizedLabel: String {
        localizedLabel(lang: "ru")
    }

    public func localizedLabel(lang: String) -> String {
        if lang == "en" {
            switch self {
            case .choice: "Single choice"
            case .imageChoice: "Pick the layout"
            case .hotspot: "Tap the issue"
            case .order: "Put in order"
            case .multi: "Select all that apply"
            case .spot: "Spot all issues"
            case .slider: "Set on scale"
            case .match: "Match pairs"
            }
        } else {
            switch self {
            case .choice: "Выбор ответа"
            case .imageChoice: "Выбор макета"
            case .hotspot: "Тапни на проблему"
            case .order: "Расставь по порядку"
            case .multi: "Выбери все верные"
            case .spot: "Найди все проблемы"
            case .slider: "Выставь на шкале"
            case .match: "Сопоставь пары"
            }
        }
    }
}

public struct Question: Codable, Sendable, Identifiable, Hashable {
    public let id: String
    public let kind: QuestionKind
    public let track: String
    public let topic: String
    public let text: String
    public let summary: String
    public let explanation: String
    public let fix: String?
    public let links: [SourceLink]
    public let author: String?
    public let image: String?

    // Choice / ImageChoice / Multi
    public let options: [String]?
    public let correctIndex: Int?
    public let correctIndices: [Int]?
    public let images: Bool?

    // Hotspot / Spot
    public let zone: String?
    public let zones: [String]?

    // Order
    public let items: [String]?

    // Slider
    public let min: Double?
    public let max: Double?
    public let step: Double?
    public let unit: String?
    public let target: Double?
    public let tolerance: Double?

    // Match
    public let pairs: [[String]]?

    private enum CodingKeys: String, CodingKey {
        case id, kind, track, topic, text, summary, explanation, fix, links, author, image
        case options, correct, images, zone, zones, items
        case min, max, step, unit, target, tolerance, pairs
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(String.self, forKey: .id)
        kind = try c.decodeIfPresent(QuestionKind.self, forKey: .kind) ?? .choice
        track = try c.decode(String.self, forKey: .track)
        topic = try c.decode(String.self, forKey: .topic)
        text = try c.decode(String.self, forKey: .text)
        summary = try c.decode(String.self, forKey: .summary)
        explanation = try c.decode(String.self, forKey: .explanation)
        fix = try c.decodeIfPresent(String.self, forKey: .fix)
        links = try c.decodeIfPresent([SourceLink].self, forKey: .links) ?? []
        author = try c.decodeIfPresent(String.self, forKey: .author)
        image = try c.decodeIfPresent(String.self, forKey: .image)

        options = try c.decodeIfPresent([String].self, forKey: .options)
        images = try c.decodeIfPresent(Bool.self, forKey: .images)

        if let single = try? c.decodeIfPresent(Int.self, forKey: .correct) {
            correctIndex = single
            correctIndices = nil
        } else if let multi = try? c.decodeIfPresent([Int].self, forKey: .correct) {
            correctIndex = nil
            correctIndices = multi
        } else {
            correctIndex = nil
            correctIndices = nil
        }

        zone = try c.decodeIfPresent(String.self, forKey: .zone)
        zones = try c.decodeIfPresent([String].self, forKey: .zones)
        items = try c.decodeIfPresent([String].self, forKey: .items)
        min = try c.decodeIfPresent(Double.self, forKey: .min)
        max = try c.decodeIfPresent(Double.self, forKey: .max)
        step = try c.decodeIfPresent(Double.self, forKey: .step)
        unit = try c.decodeIfPresent(String.self, forKey: .unit)
        target = try c.decodeIfPresent(Double.self, forKey: .target)
        tolerance = try c.decodeIfPresent(Double.self, forKey: .tolerance)
        pairs = try c.decodeIfPresent([[String]].self, forKey: .pairs)
    }

    public func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(id, forKey: .id)
        try c.encode(kind, forKey: .kind)
        try c.encode(track, forKey: .track)
        try c.encode(topic, forKey: .topic)
        try c.encode(text, forKey: .text)
        try c.encode(summary, forKey: .summary)
        try c.encode(explanation, forKey: .explanation)
        try c.encodeIfPresent(fix, forKey: .fix)
        try c.encode(links, forKey: .links)
        try c.encodeIfPresent(author, forKey: .author)
        try c.encodeIfPresent(image, forKey: .image)
        try c.encodeIfPresent(options, forKey: .options)
        if let correctIndex {
            try c.encode(correctIndex, forKey: .correct)
        } else if let correctIndices {
            try c.encode(correctIndices, forKey: .correct)
        }
        try c.encodeIfPresent(images, forKey: .images)
        try c.encodeIfPresent(zone, forKey: .zone)
        try c.encodeIfPresent(zones, forKey: .zones)
        try c.encodeIfPresent(items, forKey: .items)
        try c.encodeIfPresent(min, forKey: .min)
        try c.encodeIfPresent(max, forKey: .max)
        try c.encodeIfPresent(step, forKey: .step)
        try c.encodeIfPresent(unit, forKey: .unit)
        try c.encodeIfPresent(target, forKey: .target)
        try c.encodeIfPresent(tolerance, forKey: .tolerance)
        try c.encodeIfPresent(pairs, forKey: .pairs)
    }
}

public struct Illustration: Codable, Sendable, Hashable {
    public let w: Double
    public let h: Double
    public let body: String
    public let zones: [String: [Double]]?
    public let alt: String
}
