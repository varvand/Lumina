import SwiftUI

/// Full-bleed stage for a component, with chrome that can be dismissed so the
/// piece can be looked at on its own.
struct ComponentDetailView<Content: View>: View {
    let component: DesignComponent
    let hint: String
    @ViewBuilder let content: () -> Content

    @Environment(\.dismiss) private var dismiss
    @State private var chromeVisible = true

    var body: some View {
        ZStack {
            content()
                .ignoresSafeArea()
                .onTapGesture(count: 2) {
                    withAnimation(.easeInOut(duration: 0.25)) {
                        chromeVisible.toggle()
                    }
                }

            if chromeVisible {
                VStack {
                    HStack {
                        Button(action: dismiss.callAsFunction) {
                            Image(systemName: "chevron.left")
                                .font(.system(size: 14, weight: .semibold))
                                .frame(width: 42, height: 42)
                                .background(.black.opacity(0.28), in: Circle())
                                .overlay {
                                    Circle().stroke(.white.opacity(0.14), lineWidth: 1)
                                }
                        }
                        .accessibilityLabel("Back to library")

                        Spacer()

                        Text("\(component.title.uppercased()) / \(String(format: "%02d", component.index))")
                            .font(.system(size: 10, weight: .semibold, design: .monospaced))
                            .tracking(1.3)
                            .padding(.horizontal, 14)
                            .frame(height: 42)
                            .background(.black.opacity(0.28), in: Capsule())
                            .overlay {
                                Capsule().stroke(.white.opacity(0.14), lineWidth: 1)
                            }
                    }
                    .foregroundStyle(.white.opacity(0.9))
                    .padding(.horizontal, 16)
                    .padding(.top, 8)

                    Spacer()

                    Text(hint)
                        .font(.system(size: 10, weight: .medium, design: .monospaced))
                        .tracking(0.6)
                        .foregroundStyle(.white.opacity(0.58))
                        .padding(.horizontal, 14)
                        .frame(height: 36)
                        .background(.black.opacity(0.28), in: Capsule())
                        .overlay {
                            Capsule().stroke(.white.opacity(0.12), lineWidth: 1)
                        }
                        .padding(.bottom, 14)
                }
                .transition(.opacity)
            }
        }
        .toolbar(.hidden, for: .navigationBar)
        .statusBarHidden(!chromeVisible)
    }
}

#Preview {
    ComponentDetailView(
        component: .spectralFold,
        hint: "Drag to refract · Double-tap to hide UI"
    ) {
        SpectralFold()
    }
    .preferredColorScheme(.dark)
}
