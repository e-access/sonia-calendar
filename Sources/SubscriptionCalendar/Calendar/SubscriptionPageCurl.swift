import SwiftUI

/// Peel the printed face around a moving, slightly diagonal cylinder. The paper's
/// reverse travels over the binding while the next month's page stays stationary.
struct SubscriptionPageCurl: View, Animatable {
    var progress: CGFloat
    let paper: Color
    let face: CGImage

    var animatableData: CGFloat {
        get { progress }
        set { progress = newValue }
    }

    var body: some View {
        GeometryReader { proxy in
            let size = CGSize(width: proxy.size.width, height: proxy.size.width * CGFloat(face.height) / CGFloat(face.width))
            // Allow the page to travel above the rings and cast a shadow outside the card.
            let top = size.height * 0.67
            Canvas { context, _ in
                guard let rings = context.resolveSymbol(id: 0) else { return }
                context.translateBy(x: 32, y: top)
                drawPage(in: &context, size: size, rings: rings)
            } symbols: {
                CalendarBinding().frame(width: size.width).tag(0)
            }
            .frame(width: size.width + 64, height: size.height + top + 32)
            .offset(x: -32, y: -top)
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func drawPage(in context: inout GraphicsContext, size: CGSize, rings: GraphicsContext.ResolvedSymbol) {
        let p = min(1, max(0, progress))
        let image = context.resolve(Image(decorative: face, scale: 1))
        let lift = min(1, p / 0.8)
        let fold = size.height * pow(1 - lift, 1.5)
        let tilt = Angle.degrees(-7 * min(1, p * 8) * pow(1 - p, 0.9))
        let radius = min(44, fold * 0.7) * min(1, p * 7)
        let reverse = max(0, (p - 0.18) / 0.82)
        let height = min(166, size.height * 0.54) * pow(max(0, sin(.pi * pow(reverse, 1.2))), 1.35)
        let width = size.width * (1 + 0.055 * sin(.pi * p))

        context.translateBy(x: size.width / 2, y: fold)
        context.rotate(by: tilt)
        context.addFilter(.shadow(color: .black.opacity(0.23 * sin(.pi * p)), radius: 9, y: 8))
        context.drawLayer { layer in
            // Work in fold coordinates. Each strip maps an equal arc of paper to
            // its projected height. Only the curling edge needs subdivision.
            func strip(from y: CGFloat, to end: CGFloat, source: CGFloat, scale: CGFloat) {
                var slice = layer
                let rect = CGRect(x: -width, y: y, width: width * 2, height: end - y + 0.35)
                slice.clip(to: Path(rect), style: FillStyle(antialiased: false))
                slice.translateBy(x: 0, y: y - source * scale)
                slice.scaleBy(x: 1, y: scale)
                slice.rotate(by: -tilt)
                slice.draw(image, in: CGRect(x: -size.width / 2, y: -fold, width: size.width, height: size.height))
            }

            if fold > 0 {
                strip(from: -size.height * 1.2, to: -radius, source: -size.height * 1.2, scale: 1)
                if radius > 0 {
                    let step = CGFloat.pi / 24
                    for index in 0..<12 {
                        let angle = CGFloat(index) * step
                        let y = radius * (sin(angle) - 1)
                        let end = radius * (sin(angle + step) - 1)
                        strip(from: y, to: end, source: radius * (angle - 1), scale: (end - y) / (radius * step))
                    }
                }
            }

            func drawRings() {
                var fixed = layer
                fixed.rotate(by: -tilt)
                fixed.draw(rings, at: CGPoint(x: 0, y: -fold - 8), anchor: .top)
            }

            // The binding is covered only while the reverse of the sheet passes over it.
            if fold > 8 { drawRings() }
            if height > 0 {
                let rect = CGRect(x: -width / 2, y: -height, width: width, height: height + 0.5)
                let back = Path(roundedRect: rect, cornerSize: CGSize(width: 22, height: min(22, height / 2)), style: .continuous)
                layer.fill(back, with: .color(paper))
                layer.fill(back, with: .linearGradient(Gradient(stops: [
                    .init(color: .black.opacity(0.13 * reverse), location: 0),
                    .init(color: .white.opacity(0.055), location: 0.32),
                    .init(color: .black.opacity(0.04), location: 0.68),
                    .init(color: .black.opacity(0.22), location: 1)
                ]), startPoint: CGPoint(x: 0, y: -height), endPoint: .zero))
            }
            if fold <= 8 { drawRings() }
        }
    }
}
