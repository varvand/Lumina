# Swift Design Library

A private iOS catalog for collecting small SwiftUI design experiments.

| # | Component | What it is |
| --- | --- | --- |
| 01 | **Prismatic Drift** | A soft chromatic portal — a hard silhouette lit from within, matched to a defocused reference photograph. |
| 02 | **Spectral Fold** | Thin sheets of light folding through the dark, splitting into spectral fringes where they turn. |
| 03 | **Halation Field** | The same folding light run wide, so the sheets bleed into one continuous wash. |
| 04 | **Canopy Light** | Backlit leaves overlapping in a crown, their edges splitting the sun into colour. |
| 05 | **Night Meridian** | A clear sky reduced to atmosphere — the galactic band as a single soft sweep of light. |

## Open the app

1. Run `xcodegen generate` from the repository root.
2. Open `SwiftLibrary.xcodeproj`.
3. Select an iPhone simulator and run the `SwiftLibrary` scheme.

Run `xcodegen generate` again whenever you add files — the project is generated
from `project.yml` and is not meant to be edited by hand.

## Sharing a component

Each experiment lives in its own folder under `SwiftLibrary/Components`, and
each is a pair of files: a SwiftUI view plus its stitchable Metal shader.

- `PrismaticDrift.swift` / `PrismaticDrift.metal`
- `SpectralFold.swift` / `SpectralFold.metal`
- `HalationField.swift` / `HalationField.metal`
- `CanopyLight.swift` / `CanopyLight.metal`
- `NightMeridian.swift` / `NightMeridian.metal`

To share one, copy its folder and add the Metal file to the recipient app
target. Every Metal helper is prefixed with its component's name because all
`.metal` files in a target link into a single default library — two components
sharing a helper name would collide, so the folders deliberately repeat a little
geometry rather than depend on each other.

## Adding a component

1. Add the folder under `SwiftLibrary/Components`.
2. Add a `DesignComponent` entry in `SwiftLibrary/Models/DesignComponent.swift`.
3. Add cases to the switches in `ComponentCard` and `LibraryView`.
4. Run `xcodegen generate`.

The full-screen stage (`ComponentDetailView`) is shared, so a new component only
supplies its own view and its bottom-of-screen hint.
