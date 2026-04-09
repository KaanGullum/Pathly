import SwiftUI

struct EmptyStateView: View {
    let systemImage: String
    let title: LocalizedStringKey
    let message: LocalizedStringKey
    var actionTitle: LocalizedStringKey?
    var action: (() -> Void)?

    var body: some View {
        DashboardCard {
            VStack(alignment: .leading, spacing: 12) {
                Image(systemName: systemImage)
                    .font(.system(size: 28, weight: .semibold))
                    .foregroundStyle(PathlyTheme.accent)

                Text(title)
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(PathlyTheme.ink)

                Text(message)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)

                if let actionTitle, let action {
                    Button(action: action) {
                        Text(actionTitle)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(PathlyTheme.accent)
                }
            }
        }
    }
}
