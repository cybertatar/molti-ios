import SwiftUI
import UIKit

enum CustomAvatarStorage {
    static var fileURL: URL {
        let dir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        return dir.appendingPathComponent("uxtrainer_custom_avatar.jpg")
    }

    static func save(_ data: Data) -> Bool {
        guard let image = UIImage(data: data),
              let jpeg = image.jpegData(compressionQuality: 0.85) else {
            return false
        }
        do {
            try jpeg.write(to: fileURL, options: .atomic)
            return true
        } catch {
            return false
        }
    }

    static func loadImage() -> UIImage? {
        guard let data = try? Data(contentsOf: fileURL) else { return nil }
        return UIImage(data: data)
    }

    static func remove() {
        try? FileManager.default.removeItem(at: fileURL)
    }
}

struct AvatarView: View {
    let avatarKey: String
    let customImage: UIImage?
    let size: CGFloat
    var isCircle: Bool = true

    var body: some View {
        Group {
            if avatarKey == "custom", let customImage {
                Image(uiImage: customImage)
                    .resizable()
                    .scaledToFill()
            } else {
                Image(avatarKey == "custom" ? "KeglMint" : avatarKey)
                    .interpolation(.none)
                    .resizable()
                    .scaledToFill()
            }
        }
        .frame(width: size, height: size)
        .clipShape(isCircle ? AnyShape(Circle()) : AnyShape(RoundedRectangle(cornerRadius: size * 0.24, style: .continuous)))
        .overlay {
            if isCircle {
                Circle().strokeBorder(Color.primary.opacity(0.12), lineWidth: 0.75)
            } else {
                RoundedRectangle(cornerRadius: size * 0.24, style: .continuous)
                    .strokeBorder(Color.primary.opacity(0.10), lineWidth: 0.75)
            }
        }
    }
}
