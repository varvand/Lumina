import Testing
@testable import SwiftLibrary

struct PrismaticDriftConfigurationTests {
    @Test("Configuration keeps values inside shader-safe bounds")
    func clampsConfiguration() {
        let configuration = PrismaticDrift.Configuration(
            speed: -1,
            distortion: -2,
            glow: -3,
            grain: 1
        )

        #expect(configuration.speed == 0)
        #expect(configuration.distortion == 0)
        #expect(configuration.glow == 0)
        #expect(configuration.grain == 0.15)
    }

    @Test("Standard preset is intentionally slow and subtle")
    func standardPreset() {
        let configuration = PrismaticDrift.Configuration.standard

        #expect(configuration.speed > 0)
        #expect(configuration.speed < 0.5)
        #expect(configuration.distortion < 1.5)
        #expect(configuration.grain < 0.1)
    }
}
