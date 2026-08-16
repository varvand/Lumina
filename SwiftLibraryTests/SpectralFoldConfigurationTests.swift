import Testing
@testable import SwiftLibrary

struct SpectralFoldConfigurationTests {
    @Test("Configuration keeps values inside shader-safe bounds")
    func clampsConfiguration() {
        let low = SpectralFold.Configuration(speed: -1, fold: -2, bloom: -3, grain: 1)

        #expect(low.speed == 0)
        #expect(low.fold == 0)
        #expect(low.bloom == 0.2)
        #expect(low.grain == 0.15)

        let high = SpectralFold.Configuration(speed: 4, fold: 9, bloom: 12, grain: 0.02)

        #expect(high.fold == 2)
        #expect(high.bloom == 3)
        #expect(high.grain == 0.02)
    }

    @Test("Standard preset stays in the slow, filmic range")
    func standardPreset() {
        let configuration = SpectralFold.Configuration.standard

        #expect(configuration.speed > 0)
        #expect(configuration.speed < 1)
        #expect(configuration.bloom > 1)
        #expect(configuration.grain < 0.1)
    }
}
