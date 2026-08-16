import SwiftUI

/// Broad sheets of light bleeding through one another — the same folding
/// geometry as `SpectralFold`, run wide enough that the sheets stop reading as
/// separate strands and become a single continuous wash.
///
/// The companion `HalationField.metal` file must belong to the same app target.
struct HalationField: View {
    struct Configuration: Equatable, Sendable {
        /// How quickly the sheets fold.
        var speed: Float
        /// Depth of the folds, and with it the width of the spectral fringes.
        var fold: Float
        /// Exposure fed into the filmic rolloff — how hot the overlaps burn.
        var bloom: Float
        var grain: Float

        static let standard = Configuration(
            speed: 0.5,
            fold: 1.0,
            bloom: 1.55,
            grain: 0.05
        )

        static let thumbnail = Configuration(
            speed: 0.4,
            fold: 0.95,
            bloom: 1.6,
            grain: 0.042
        )

        init(
            speed: Float = 0.5,
            fold: Float = 1.0,
            bloom: Float = 1.55,
            grain: Float = 0.05
        ) {
            self.speed = max(0, speed)
            self.fold = min(max(0, fold), 2)
            self.bloom = min(max(0.2, bloom), 3)
            self.grain = min(max(0, grain), 0.15)
        }
    }

    private let configuration: Configuration
    private let startDate = Date()

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var touchLocation = CGPoint.zero
    @State private var previousTouchLocation: CGPoint?
    @State private var touchVelocity = CGSize.zero
    @State private var isTouching = false
    @State private var releasedAt: Date?

    init(configuration: Configuration = .standard) {
        self.configuration = configuration
    }

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 60.0, paused: reduceMotion)) { timeline in
            let elapsed = Float(timeline.date.timeIntervalSince(startDate))
            let time = reduceMotion ? Float.zero : elapsed * configuration.speed
            let touchPoint = CGSize(width: touchLocation.x, height: touchLocation.y)
            let velocity = touchVelocity
            let touchStrength = touchStrength(at: timeline.date)

            Rectangle()
                .visualEffect { content, proxy in
                    content.colorEffect(
                        ShaderLibrary.halationField(
                            .float2(proxy.size),
                            .float(time),
                            .float(configuration.fold),
                            .float(configuration.bloom),
                            .float(configuration.grain),
                            .float2(touchPoint),
                            .float2(velocity),
                            .float(touchStrength)
                        )
                    )
                }
        }
        .background(Color.black)
        .contentShape(Rectangle())
        .gesture(touchGesture)
        .accessibilityHidden(true)
    }

    private var touchGesture: some Gesture {
        DragGesture(minimumDistance: 0, coordinateSpace: .local)
            .onChanged { value in
                if let previousTouchLocation {
                    let delta = CGSize(
                        width: value.location.x - previousTouchLocation.x,
                        height: value.location.y - previousTouchLocation.y
                    )
                    touchVelocity = CGSize(
                        width: touchVelocity.width * 0.55 + delta.width * 0.45,
                        height: touchVelocity.height * 0.55 + delta.height * 0.45
                    )
                } else {
                    touchVelocity = .zero
                }

                touchLocation = value.location
                previousTouchLocation = value.location
                releasedAt = nil
                isTouching = true
            }
            .onEnded { value in
                touchLocation = value.location
                previousTouchLocation = nil
                releasedAt = .now
                isTouching = false
            }
    }

    private func touchStrength(at date: Date) -> Float {
        if isTouching {
            return 1
        }
        guard let releasedAt else {
            return 0
        }
        let elapsed = max(0, date.timeIntervalSince(releasedAt))
        return Float(exp(-elapsed * 2.8))
    }
}

#Preview("Halation Field") {
    HalationField()
        .ignoresSafeArea()
}
