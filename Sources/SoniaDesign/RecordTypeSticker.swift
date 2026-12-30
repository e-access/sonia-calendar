import SoniaCore
import SwiftUI

/// The coloured rounded square of a record type. A first version, which the design system package replaces.
public struct RecordTypeSticker: View {
    private let type: RecordType
    private let size: CGFloat

    public init(_ type: RecordType, size: CGFloat = 30) {
        self.type = type
        self.size = size
    }

    public var body: some View {
        RoundedRectangle(cornerRadius: size * 0.3, style: .continuous)
            .fill(Color(hex: type.color))
            .overlay {
                Image(systemName: type.symbol)
                    .font(.system(size: size * 0.46, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
            }
            .frame(width: size, height: size)
            .accessibilityHidden(true)
    }
}

nonisolated extension Color {
    /// A colour from 0xRRGGBB.
    public init(hex: Int) {
        self.init(red: Double(hex >> 16 & 255) / 255, green: Double(hex >> 8 & 255) / 255, blue: Double(hex & 255) / 255)
    }
}
