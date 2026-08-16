import SwiftUI

/// A clear night sky reduced to atmosphere: the galactic band as one smooth
/// sweep of light over deep blue, and nothing else in the frame.
///
/// The companion `NightMeridian.metal` file must belong to the same app target.
struct NightMeridian: View {
    struct Configuration: Equatable, Sendable {
        /// How quickly the sky wheels.
        var speed: Float
        /// How far it wanders, and with it the width of the chromatic rims.
        var drift: Float
        /// Exposure fed into the filmic rolloff — how hot the sweep burns.
        var bloom: Float
        var grain: Float

        static let standard = Configuration(
            speed: 0.45,
            drift: 1.0,
            bloom: 1.25,
            grain: 0.05
        )

        static let thumbnail = Configuration(
            speed: 0.36,
            drift: 0.95,
            bloom: 1.3,
            grain: 0.042
        )

        init(
            speed: Float = 0.45,
            drift: Float = 1.0,
            bloom: Float = 1.25,
            grain: Float = 0.05
        ) {
            self.speed = max(0, speed)
            self.drift = min(max(0, drift), 2)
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
                        ShaderLibrary.nightMeridian(
                            .float2(proxy.size),
                            .float(time),
                            .float(configuration.drift),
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

#Preview("Night Meridian") {
    NightMeridian()
        .ignoresSafeArea()
}
