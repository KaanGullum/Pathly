import SwiftUI

struct MetricTile: View {
    let title: LocalizedStringKey
    let value: LocalizedStringKey
    var subtitle: LocalizedStringKey? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)

            Text(value)
                .font(.title2.weight(.bold))
                .foregroundStyle(PathlyTheme.ink)

            if let subtitle {
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(PathlyTheme.accentSoft.opacity(0.6), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }
}
