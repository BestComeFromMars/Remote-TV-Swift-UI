import SwiftUI

struct ControlView: View {
    @StateObject var viewModel: ControlViewModel
    @Environment(\.colorScheme) private var colorScheme
    @State private var composedText = ""
    @State private var showFavoriteEditor = false
    @State private var draftFavoriteCommands: [RemoteCommand] = []

    private let favoriteColumns = [
        GridItem(.flexible(), spacing: 12),
        GridItem(.flexible(), spacing: 12),
        GridItem(.flexible(), spacing: 12),
        GridItem(.flexible(), spacing: 12)
    ]

    var body: some View {
        ZStack {
            AppGradients.background(for: colorScheme)
                .ignoresSafeArea()

            AppGradients.glow
                .ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                LazyVStack(spacing: 18) {
                    headerSection
                    devicePickerSection
                    selectedDeviceSection
                    remotePadSection
                    favoriteActionsSection
                    textKeyboardSection
                    numberPadSection
                }
                .padding(20)
                .padding(.bottom, 28)
            }
        }
        .task {
            viewModel.onAppear()
        }
        .sheet(isPresented: $showFavoriteEditor) {
            FavoriteCommandsEditor(
                commands: RemoteCommand.editableFavorites,
                selection: $draftFavoriteCommands,
                onSave: {
                    viewModel.updateFavoriteCommands(draftFavoriteCommands)
                    showFavoriteEditor = false
                }
            )
            .presentationDetents([.medium, .large])
        }
        .navigationBarTitleDisplayMode(.inline)
    }

    private var headerSection: some View {
        LiquidCard(padding: 20) {
            VStack(alignment: .leading, spacing: 14) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Điều khiển")
                            .font(AppTypography.hero)
                        Text("Kết nối nhiều TV trong cùng mạng và chuyển nhanh giữa các thiết bị")
                            .foregroundStyle(.secondary)
                    }

                    Spacer()

                    Button {
                        Task { await viewModel.refreshDevices() }
                    } label: {
                        Label(viewModel.isScanning ? "Đang quét" : "Làm mới", systemImage: "arrow.clockwise")
                            .font(.subheadline.weight(.semibold))
                    }
                    .disabled(viewModel.isScanning || viewModel.isBusy)
                }

                HStack(spacing: 10) {
                    statChip(icon: "tv", text: "\(viewModel.devices.count) thiết bị")
                    statChip(icon: "link", text: "\(viewModel.connectedDevices.count) đang kết nối")
                }

                if let successMessage = viewModel.successMessage {
                    messageCard(text: successMessage, color: AppColors.success)
                }

                if let errorMessage = viewModel.errorMessage {
                    messageCard(text: errorMessage, color: AppColors.danger)
                }
            }
        }
    }

    @ViewBuilder
    private var devicePickerSection: some View {
        if viewModel.devices.isEmpty && viewModel.isScanning {
            LiquidCard {
                ProgressView("Đang dò TV trong LAN...")
                    .frame(maxWidth: .infinity)
            }
        } else if viewModel.devices.isEmpty {
            EmptyStateView(
                title: "Chưa tìm thấy TV",
                subtitle: "Bật TV, đảm bảo cùng mạng Wi‑Fi và quét lại để bắt đầu điều khiển."
            )
            .frame(maxWidth: .infinity)
        } else {
            LiquidCard(padding: 18) {
                VStack(alignment: .leading, spacing: 14) {
                    HStack {
                        Text("Chọn TV")
                            .font(AppTypography.title)
                        Spacer()
                        if !viewModel.connectedDevices.isEmpty {
                            Text("Có thể giữ nhiều kết nối cùng lúc")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 12) {
                            ForEach(viewModel.devices) { device in
                                devicePill(device)
                            }
                        }
                        .padding(.vertical, 2)
                    }
                }
            }
        }
    }

    @ViewBuilder
    private var selectedDeviceSection: some View {
        if let device = viewModel.selectedDevice {
            VStack(spacing: 14) {
                DeviceCardView(device: device)

                LiquidCard {
                    VStack(alignment: .leading, spacing: 14) {
                        HStack {
                            Text("Kiểu remote")
                                .font(AppTypography.title)
                            Spacer()
                            Text(device.controlProtocol.displayName)
                                .font(.caption.weight(.semibold))
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .background(Color.white.opacity(0.14))
                                .clipShape(Capsule())
                        }

                        Picker("Remote Type", selection: $viewModel.selectedRemoteType) {
                            ForEach(device.supportedRemoteTypes) { type in
                                Text(type.title).tag(type)
                            }
                        }
                        .pickerStyle(.segmented)
                        .onChange(of: viewModel.selectedRemoteType) { _, newValue in
                            viewModel.changeRemoteType(newValue)
                        }

                        HStack(spacing: 12) {
                            if viewModel.connectedDevices.contains(where: { $0.id == device.id }) {
                                LiquidButton(icon: "link.badge.minus", title: "Ngắt kết nối", tint: AppGradients.danger) {
                                    viewModel.disconnectSelectedDevice()
                                }
                            } else {
                                LiquidButton(icon: "link.badge.plus", title: device.controlProtocol.requiresPairing ? "Ghép nối TV" : "Kết nối TV") {
                                    viewModel.connectSelectedDevice()
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    private var remotePadSection: some View {
        LiquidCard(padding: 20) {
            VStack(spacing: 18) {
                HStack {
                    Text("Điều khiển chính")
                        .font(AppTypography.subtitle)
                    Spacer()
                    compactButton(icon: "speaker.slash.fill") { viewModel.send(.mute) }
                }

                VolumeScrubberView(
                    title: "Âm lượng",
                    subtitle: "Kéo ngang để tăng hoặc giảm"
                ) { delta in
                    guard delta != 0 else { return }
                    let command: RemoteCommand = delta > 0 ? .volumeUp : .volumeDown
                    for _ in 0..<abs(delta) {
                        viewModel.send(command)
                    }
                }

                HStack(spacing: 12) {
                    LiquidButton(icon: "arrow.uturn.backward", title: nil, isCircular: true) {
                        viewModel.send(.back)
                    }

                    Spacer()

                    LiquidButton(icon: "house.fill", title: nil, isCircular: true) {
                        viewModel.send(.home)
                    }

                    LiquidButton(icon: "line.3.horizontal", title: nil, isCircular: true) {
                        viewModel.send(.menu)
                    }
                }

                RemotePadView { command in
                    if let mapped = mapTVCommandToRemoteCommand(command) {
                        viewModel.send(mapped)
                    }
                }

                HStack(spacing: 12) {
                    LiquidButton(icon: "chevron.up.circle.fill", title: "CH +") {
                        viewModel.send(.channelUp)
                    }
                    LiquidButton(icon: "chevron.down.circle.fill", title: "CH -") {
                        viewModel.send(.channelDown)
                    }
                    LiquidButton(icon: "gearshape.fill", title: "Info") {
                        viewModel.send(.info)
                    }
                }

                RemoteMediaBarView { command in
                    if let mapped = mapTVCommandToRemoteCommand(command) {
                        viewModel.send(mapped)
                    }
                }
            }
        }
    }

    private var favoriteActionsSection: some View {
        LiquidCard {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Text("Nút tuỳ chỉnh")
                        .font(AppTypography.title)
                    Spacer()
                    Button {
                        draftFavoriteCommands = viewModel.favoriteCommands
                        showFavoriteEditor = true
                    } label: {
                        Label("Sửa", systemImage: "slider.horizontal.3")
                            .font(.subheadline.weight(.semibold))
                    }
                }

                LazyVGrid(columns: favoriteColumns, spacing: 12) {
                    ForEach(viewModel.favoriteCommands, id: \.self) { command in
                        Button {
                            viewModel.send(command)
                        } label: {
                            VStack(spacing: 8) {
                                Image(systemName: command.icon)
                                    .font(.system(size: 18, weight: .semibold))
                                Text(command.title)
                                    .font(.caption.weight(.semibold))
                                    .multilineTextAlignment(.center)
                                    .lineLimit(2)
                            }
                            .frame(maxWidth: .infinity, minHeight: 72)
                            .padding(.vertical, 8)
                            .background(
                                RoundedRectangle(cornerRadius: 20, style: .continuous)
                                    .fill(Color.white.opacity(0.18))
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 20, style: .continuous)
                                    .strokeBorder(Color.white.opacity(0.18), lineWidth: 1)
                            )
                        }
                        .buttonStyle(PressableScaleStyle())
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private var textKeyboardSection: some View {
        LiquidCard {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Text("Bàn phím chữ")
                        .font(AppTypography.title)
                    Spacer()
                    if let device = viewModel.selectedDevice {
                        Text(device.controlProtocol.displayName)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }

                TextField("Nhập chữ để gửi vào ô đang focus trên TV", text: $composedText)
                    .textInputAutocapitalization(.never)
                    .disableAutocorrection(true)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 12)
                    .background(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .fill(Color.white.opacity(0.18))
                    )

                LetterKeyboardView(
                    text: $composedText,
                    onSend: {
                        let text = composedText.trimmingCharacters(in: .whitespacesAndNewlines)
                        guard !text.isEmpty else { return }
                        viewModel.sendText(text)
                        composedText = ""
                    }
                )

                Text("Tính năng nhập chữ hoạt động tốt nhất khi trên TV đang có ô nhập văn bản được focus.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var numberPadSection: some View {
        LiquidCard {
            VStack(alignment: .leading, spacing: 14) {
                Text("Bàn phím số")
                    .font(AppTypography.title)

                RemoteNumberPadView { command in
                    if let mapped = mapTVCommandToRemoteCommand(command) {
                        viewModel.send(mapped)
                    }
                }
            }
        }
    }

    private func devicePill(_ device: TVDevice) -> some View {
        let isSelected = viewModel.selectedDevice?.id == device.id
        let isConnected = viewModel.connectedDevices.contains(where: { $0.id == device.id })

        return Button {
            viewModel.setDevice(device)
        } label: {
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 8) {
                    Circle()
                        .fill(isConnected ? AppColors.success : (device.isConnectable ? AppColors.warning : AppColors.danger))
                        .frame(width: 10, height: 10)

                    Text(device.displayName)
                        .font(.subheadline.weight(.semibold))
                        .lineLimit(1)
                }

                Text(device.networkEndpointText)
                    .font(.caption)
                    .foregroundStyle(isSelected ? Color.white.opacity(0.9) : Color.secondary)
                    .lineLimit(1)
            }
            .frame(width: 170, alignment: .leading)
            .padding(14)
            .background(isSelected ? AppGradients.action : LinearGradient(colors: [Color.white.opacity(0.48), Color.white.opacity(0.22)], startPoint: .topLeading, endPoint: .bottomTrailing))
            .foregroundStyle(isSelected ? Color.white : Color.primary)
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    private func compactButton(icon: String, action: @escaping () -> Void) -> some View {
        LiquidButton(icon: icon, title: nil, isCircular: true, action: action)
            .frame(width: 56)
    }

    private func statChip(icon: String, text: String) -> some View {
        HStack(spacing: 8) {
            Image(systemName: icon)
            Text(text)
        }
        .font(.caption.weight(.semibold))
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(Color.white.opacity(0.14))
        .clipShape(Capsule())
    }

    private func messageCard(text: String, color: Color) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Circle()
                .fill(color)
                .frame(width: 10, height: 10)
                .padding(.top, 4)
            Text(text)
                .font(.subheadline)
                .foregroundStyle(color)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(12)
        .background(color.opacity(0.12))
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private func mapTVCommandToRemoteCommand(_ command: TVCommand) -> RemoteCommand? {
        switch command {
        case .power: return .power
        case .volumeUp: return .volumeUp
        case .volumeDown: return .volumeDown
        case .channelUp: return .channelUp
        case .channelDown: return .channelDown
        case .mute: return .mute
        case .home: return .home
        case .back: return .back
        case .menu: return .menu
        case .source: return .source
        case .up: return .up
        case .down: return .down
        case .left: return .left
        case .right: return .right
        case .ok: return .ok
        case .previous: return .previous
        case .next: return .next
        case .number0: return .number0
        case .number1: return .number1
        case .number2: return .number2
        case .number3: return .number3
        case .number4: return .number4
        case .number5: return .number5
        case .number6: return .number6
        case .number7: return .number7
        case .number8: return .number8
        case .number9: return .number9
        case .playPause: return .play
        case .microphone: return .voice
        }
    }
}

private struct VolumeScrubberView: View {
    let title: String
    let subtitle: String
    let onStep: (Int) -> Void

    @State private var knobOffset: CGFloat = 0
    @State private var lastStep = 0

    var body: some View {
        GeometryReader { proxy in
            let width = proxy.size.width
            let maxOffset = max((width - 64) / 2, 40)

            ZStack {
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .fill(Color.white.opacity(0.14))

                HStack {
                    Image(systemName: "speaker.wave.1.fill")
                    Spacer()
                    VStack(spacing: 4) {
                        Text(title)
                            .font(.subheadline.weight(.semibold))
                        Text(subtitle)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Image(systemName: "speaker.wave.3.fill")
                }
                .padding(.horizontal, 18)

                Circle()
                    .fill(AppGradients.action)
                    .frame(width: 44, height: 44)
                    .overlay(
                        Image(systemName: "line.3.horizontal.decrease")
                            .foregroundStyle(.white)
                            .font(.system(size: 16, weight: .bold))
                    )
                    .offset(x: knobOffset)
                    .gesture(
                        DragGesture(minimumDistance: 0)
                            .onChanged { value in
                                let proposed = min(max(value.translation.width, -maxOffset), maxOffset)
                                knobOffset = proposed
                                let currentStep = Int(proposed / 24)
                                if currentStep != lastStep {
                                    onStep(currentStep - lastStep)
                                    lastStep = currentStep
                                }
                            }
                            .onEnded { _ in
                                withAnimation(.spring(response: 0.24, dampingFraction: 0.82)) {
                                    knobOffset = 0
                                }
                                lastStep = 0
                            }
                    )
            }
        }
        .frame(height: 68)
    }
}

private struct LetterKeyboardView: View {
    @Binding var text: String
    let onSend: () -> Void

    private let rows: [[String]] = [
        Array("QWERTYUIOP").map(String.init),
        Array("ASDFGHJKL").map(String.init),
        Array("ZXCVBNM").map(String.init)
    ]

    var body: some View {
        VStack(spacing: 10) {
            ForEach(0..<rows.count, id: \.self) { rowIndex in
                HStack(spacing: 8) {
                    Spacer(minLength: rowIndex == 1 ? 12 : 0)
                    ForEach(rows[rowIndex], id: \.self) { letter in
                        key(letter) {
                            text.append(letter.lowercased())
                        }
                    }
                    Spacer(minLength: rowIndex == 1 ? 12 : 0)
                }
            }

            HStack(spacing: 10) {
                key("Xoá") {
                    guard text.isEmpty == false else { return }
                    text.removeLast()
                }
                .frame(width: 78)

                key("Space") {
                    text.append(" ")
                }
                .frame(maxWidth: .infinity)

                key("Clear") {
                    text = ""
                }
                .frame(width: 78)
            }

            HStack(spacing: 10) {
                key(".") { text.append(".") }
                    .frame(width: 58)
                key("_") { text.append("_") }
                    .frame(width: 58)
                key("-") { text.append("-") }
                    .frame(width: 58)

                Button(action: onSend) {
                    HStack(spacing: 8) {
                        Image(systemName: "paperplane.fill")
                        Text("Gửi chữ")
                    }
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(AppGradients.action)
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                }
                .buttonStyle(PressableScaleStyle())
                .disabled(text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
        }
    }

    private func key(_ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.subheadline.weight(.semibold))
                .frame(maxWidth: .infinity, minHeight: 42)
                .background(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(Color.white.opacity(0.18))
                )
        }
        .buttonStyle(PressableScaleStyle())
    }
}

private struct FavoriteCommandsEditor: View {
    let commands: [RemoteCommand]
    @Binding var selection: [RemoteCommand]
    let onSave: () -> Void
    @Environment(\.dismiss) private var dismiss

    private let columns = [GridItem(.adaptive(minimum: 120), spacing: 12)]

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 16) {
                    Text("Chọn tối đa 8 nút để ghim lên màn hình điều khiển. Thứ tự bạn chọn sẽ là thứ tự hiển thị.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)

                    LazyVGrid(columns: columns, spacing: 12) {
                        ForEach(commands, id: \.self) { command in
                            Button {
                                toggle(command)
                            } label: {
                                HStack(spacing: 10) {
                                    Image(systemName: command.icon)
                                    Text(command.title)
                                        .font(.subheadline.weight(.semibold))
                                        .multilineTextAlignment(.leading)
                                    Spacer()
                                    Image(systemName: selection.contains(command) ? "checkmark.circle.fill" : "circle")
                                }
                                .foregroundStyle(selection.contains(command) ? Color.white : Color.primary)
                                .padding(14)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(selection.contains(command) ? AppGradients.action : LinearGradient(colors: [Color.white.opacity(0.48), Color.white.opacity(0.22)], startPoint: .topLeading, endPoint: .bottomTrailing))
                                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .padding(20)
            }
            .navigationTitle("Tuỳ chỉnh nút")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Đóng") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Lưu") { onSave() }
                }
            }
        }
    }

    private func toggle(_ command: RemoteCommand) {
        if let index = selection.firstIndex(of: command) {
            selection.remove(at: index)
        } else if selection.count < 8 {
            selection.append(command)
        }
    }
}
