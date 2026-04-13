import SwiftUI

struct SegmentedDisplayToggle: View {
    @Binding var isGrid: Bool

    var body: some View {
        Picker("Display", selection: $isGrid) {
            Text("List").tag(false)
            Text("Grid").tag(true)
        }
        .pickerStyle(.segmented)
    }
}
