import SwiftUI

struct LibraryView: View {
    private let components = DesignComponent.library

    var body: some View {
        NavigationStack {
            ZStack {
                LibraryBackdrop()

                ScrollView {
                    LazyVStack(spacing: 22) {
                        libraryHeader

                        ForEach(components) { component in
                            NavigationLink(value: component) {
                                ComponentCard(component: component)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 18)
                    .padding(.top, 20)
                    .padding(.bottom, 44)
                }
                .scrollIndicators(.hidden)
            }
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: DesignComponent.self) { component in
                ComponentDetailView(component: component, hint: component.hint) {
                    switch component.id {
                    case DesignComponent.spectralFold.id:
                        SpectralFold()
                    case DesignComponent.halationField.id:
                        HalationField()
                    case DesignComponent.canopyLight.id:
                        CanopyLight()
                    case DesignComponent.nightMeridian.id:
                        NightMeridian()
                    default:
                        PrismaticDrift()
                    }
                }
            }
        }
        .tint(.white)
    }

    private var libraryHeader: some View {
        VStack(alignment: .leading, spacing: 9) {
            HStack(alignment: .firstTextBaseline) {
                Text("SWIFT / DESIGN")
                    .font(.system(size: 12, weight: .semibold, design: .monospaced))
                    .tracking(1.8)
                    .foregroundStyle(.white.opacity(0.48))

                Spacer()

                Text(String(format: "%02d", components.count))
                    .font(.system(size: 12, weight: .medium, design: .monospaced))
                    .foregroundStyle(.white.opacity(0.36))
            }

            Text("Component\nLibrary")
                .font(.system(size: 46, weight: .medium, design: .rounded))
                .tracking(-2.1)
                .foregroundStyle(.white)

            Text("A living archive of interface experiments, motion studies, and small visual obsessions.")
                .font(.system(size: 15, weight: .regular))
                .foregroundStyle(.white.opacity(0.55))
                .lineSpacing(3)
                .padding(.top, 3)
                .padding(.bottom, 10)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct LibraryBackdrop: View {
    var body: some View {
        ZStack {
            Color(red: 0.035, green: 0.035, blue: 0.042)

            RadialGradient(
                colors: [Color.indigo.opacity(0.14), .clear],
                center: .topTrailing,
                startRadius: 10,
                endRadius: 520
            )

            LinearGradient(
                colors: [.clear, Color.black.opacity(0.28)],
                startPoint: .top,
                endPoint: .bottom
            )
        }
        .ignoresSafeArea()
    }
}

#Preview {
    LibraryView()
        .preferredColorScheme(.dark)
}

