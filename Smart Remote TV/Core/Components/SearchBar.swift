import SwiftUI

struct SearchBar: View {
    @Binding var text: String

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(.secondary)

            TextField("Tìm TV theo tên, hãng hoặc model", text: $text)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()

            Divider()
                .frame(height: 22)

            Image(systemName: "slider.horizontal.3")
                .foregroundStyle(.secondary)

            if !text.isEmpty {
                Button {
                    text = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .liquidCardStyle()
    }
}
