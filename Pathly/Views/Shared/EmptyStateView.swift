import SwiftUI

struct EmptyStateView: View {
    let systemImage: String
    let title: String
    let message: String
    var actionTitle: String?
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
                    Button(actionTitle, action: action)
                        .buttonStyle(.borderedProminent)
                        .tint(PathlyTheme.accent)
                }
            }
        }
    }
}
