import Foundation

struct DesignComponent: Identifiable, Hashable {
    let id: String
    let index: Int
    let title: String
    let summary: String
    let tags: [String]
    /// Shown along the bottom of the component's full-screen stage.
    let hint: String

    static let prismaticDrift = DesignComponent(
        id: "prismatic-drift",
        index: 1,
        title: "Prismatic Drift",
        summary: "A softly distorted chromatic portal rendered entirely in Metal.",
        tags: ["SwiftUI", "Metal", "Shader"],
        hint: "Drag to distort · Double-tap to hide UI"
    )

    static let spectralFold = DesignComponent(
        id: "spectral-fold",
        index: 2,
        title: "Spectral Fold",
        summary: "Sheets of light folding through the dark, split into spectral fringes where they turn.",
        tags: ["SwiftUI", "Metal", "Additive"],
        hint: "Drag to refract · Double-tap to hide UI"
    )

    static let halationField = DesignComponent(
        id: "halation-field",
        index: 3,
        title: "Halation Field",
        summary: "The same folding light, run wide enough that the sheets bleed into one continuous wash.",
        tags: ["SwiftUI", "Metal", "Additive"],
        hint: "Drag to refract · Double-tap to hide UI"
    )

    static let canopyLight = DesignComponent(
        id: "canopy-light",
        index: 4,
        title: "Canopy Light",
        summary: "Backlit leaves overlapping in a crown, their edges splitting the sun into colour.",
        tags: ["SwiftUI", "Metal", "SDF"],
        hint: "Drag to part the leaves · Double-tap to hide UI"
    )

    static let nightMeridian = DesignComponent(
        id: "night-meridian",
        index: 5,
        title: "Night Meridian",
        summary: "A clear sky reduced to atmosphere — the galactic band as a single soft sweep of light.",
        tags: ["SwiftUI", "Metal", "Bokeh"],
        hint: "Drag to pull the sky · Double-tap to hide UI"
    )

    static let library: [DesignComponent] = [
        .prismaticDrift,
        .spectralFold,
        .halationField,
        .canopyLight,
        .nightMeridian
    ]
}
