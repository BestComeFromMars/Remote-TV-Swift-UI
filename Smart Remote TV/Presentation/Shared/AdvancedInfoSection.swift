import SwiftUI

struct AdvancedInfoSection: View {
    let session: AuthSession?

    var body: some View {
        LiquidCard {
            VStack(alignment: .leading, spacing: 14) {
                Text("Thông tin phiên")
                    .font(AppTypography.title)

                if let session {
                    HStack {
                        Label(session.username, systemImage: "person.fill")
                        Spacer()
                    }

                    HStack {
                        Label(
                            session.loggedInAt.formatted(date: .abbreviated, time: .shortened),
                            systemImage: "clock.fill"
                        )
                        Spacer()
                    }

                    Text("Phiên đang hoạt động")
                        .font(.caption)
                        .foregroundStyle(AppColors.success)
                } else {
                    Text("Đang dùng ở chế độ khách")
                        .foregroundStyle(.secondary)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}
