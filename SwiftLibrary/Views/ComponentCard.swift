import SwiftUI

struct ComponentCard: View {
    let component: DesignComponent

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            preview
                .aspectRatio(3 / 4, contentMode: .fit)
                .allowsHitTesting(false)
                .overlay(alignment: .topLeading) {
                    Text(String(format: "%02d", component.index))
                        .font(.system(size: 12, weight: .semibold, design: .monospaced))
                        .foregroundStyle(.white.opacity(0.72))
                        .padding(16)
                }
                .overlay(alignment: .topTrailing) {
                    Image(systemName: "arrow.up.right")
                        .font(.system(size: 12, weight: .semibold))
                        .frame(width: 34, height: 34)
                        .background(.black.opacity(0.22), in: Circle())
                        .foregroundStyle(.white.opacity(0.9))
                        .padding(12)
                }

            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .firstTextBaseline) {
                    Text(component.title)
                        .font(.system(size: 24, weight: .medium, design: .rounded))
                        .tracking(-0.6)

                    Spacer()

                    Text("2026")
                        .font(.system(size: 11, weight: .medium, design: .monospaced))
                        .foregroundStyle(.white.opacity(0.34))
                }

                Text(component.summary)
                    .font(.system(size: 14))
                    .foregroundStyle(.white.opacity(0.52))
                    .lineSpacing(2)

                HStack(spacing: 7) {
                    ForEach(component.tags, id: \.self) { tag in
                        Text(tag.uppercased())
                            .font(.system(size: 9, weight: .semibold, design: .monospaced))
                            .tracking(0.7)
                            .foregroundStyle(.white.opacity(0.55))
                            .padding(.horizontal, 9)
                            .padding(.vertical, 6)
                            .background(.white.opacity(0.055), in: Capsule())
                    }
                }
            }
            .padding(18)
        }
        .background(Color.white.opacity(0.045))
        .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .stroke(.white.opacity(0.08), lineWidth: 1)
        }
        .contentShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
    }

    @ViewBuilder
    private var preview: some View {
        switch component.id {
        case DesignComponent.spectralFold.id:
            SpectralFold(configuration: .thumbnail)
        case DesignComponent.halationField.id:
            HalationField(configuration: .thumbnail)
        case DesignComponent.canopyLight.id:
            CanopyLight(configuration: .thumbnail)
        case DesignComponent.nightMeridian.id:
            NightMeridian(configuration: .thumbnail)
        default:
            PrismaticDrift(configuration: .thumbnail)
        }
    }
}
