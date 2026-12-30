import SwiftUI

/// Applies a system font whose point size follows the user's Dynamic Type
/// setting. The design sizes in the app are authored for the default (Large)
/// content size; `@ScaledMetric` scales them relative to `.body`.
private struct ScaledSystemFont: ViewModifier {
    @ScaledMetric private var size: CGFloat
    private let weight: Font.Weight
    private let design: Font.Design

    init(size: CGFloat, weight: Font.Weight, design: Font.Design) {
        _size = ScaledMetric(wrappedValue: size, relativeTo: .body)
        self.weight = weight
        self.design = design
    }

    func body(content: Content) -> some View {
        content
            .font(.system(size: size, weight: weight, design: design))
            .fontWeight(weight)
    }
}

extension View {
    func fontRegular(size: CGFloat, design: Font.Design = .rounded) -> some View {
        modifier(ScaledSystemFont(size: size, weight: .regular, design: design))
    }

    func fontMedium(size: CGFloat, design: Font.Design = .rounded) -> some View {
        modifier(ScaledSystemFont(size: size, weight: .medium, design: design))
    }

    func fontSemibold(size: CGFloat, design: Font.Design = .rounded) -> some View {
        modifier(ScaledSystemFont(size: size, weight: .semibold, design: design))
    }
}

/// Subtle tactile press feedback for custom-styled buttons, CTAs, and interactive cards.
/// Honors Reduce Motion by falling back to an opacity-only press state.
struct TactilePressButtonStyle: ButtonStyle {
    var pressedScale: CGFloat = 0.97
    var pressedOpacity: Double = 0.92

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed && !reduceMotion ? pressedScale : 1.0)
            .opacity(configuration.isPressed ? pressedOpacity : 1.0)
            .animation(.easeOut(duration: configuration.isPressed ? 0.08 : 0.16), value: configuration.isPressed)
    }
}
