import SwiftUI

/// A slowly morphing, procedural field of prismatic light.
///
/// The companion `PrismaticDrift.metal` file must belong to the same app target.
struct PrismaticDrift: View {
    struct Configuration: Equatable, Sendable {
        var speed: Float
        var distortion: Float
        var glow: Float
        var grain: Float

        static let standard = Configuration(
            speed: 0.46,
            distortion: 1.18,
            glow: 1.0,
            grain: 0.055
        )

        static let thumbnail = Configuration(
            speed: 0.38,
            distortion: 1.05,
            glow: 1.05,
            grain: 0.045
        )

        init(
            speed: Float = 0.46,
            distortion: Float = 1.18,
            glow: Float = 1.0,
            grain: Float = 0.055
        ) {
            self.speed = max(0, speed)
            self.distortion = max(0, distortion)
            self.glow = max(0, glow)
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
                        ShaderLibrary.prismaticDrift(
                            .float2(proxy.size),
                            .float(time),
                            .float(configuration.distortion),
                            .float(configuration.glow),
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

#Preview("Prismatic Drift") {
    PrismaticDrift()
        .ignoresSafeArea()
}
