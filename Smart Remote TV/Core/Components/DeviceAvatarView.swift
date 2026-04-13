import SwiftUI

struct DeviceAvatarView: View {
    var body: some View {
        Circle()
            .fill(AppGradients.brand)
            .frame(width: 46, height: 46)
            .overlay {
                Image(systemName: "tv.fill")
                    .foregroundStyle(.white)
            }
    }
}
