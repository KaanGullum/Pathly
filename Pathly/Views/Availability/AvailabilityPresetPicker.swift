import SwiftUI

struct AvailabilityPresetPicker: View {
    let onSelect: (AvailabilityTemplate) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Quick presets")
                .font(.headline)

            Text("Start with a routine instead of building every day from scratch. You can still tweak blocks after.")
                .font(.subheadline)
                .foregroundStyle(.secondary)

            ForEach(AvailabilityTemplate.allCases) { template in
                Button {
                    onSelect(template)
                } label: {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(template.title)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(PathlyTheme.ink)

                        Text(template.detail)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(14)
                    .background(
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .fill(PathlyTheme.accentSoft.opacity(0.72))
                    )
                }
                .buttonStyle(.plain)
            }
        }
    }
}
