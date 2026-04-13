import SwiftUI

struct MainTabView: View {
    @StateObject private var viewModel: MainTabViewModel
    @StateObject private var homeViewModel: HomeViewModel
    @StateObject private var controlViewModel: ControlViewModel
    @StateObject private var devicesViewModel: DevicesViewModel
    @StateObject private var profileViewModel: ProfileViewModel

    init(
        viewModel: MainTabViewModel,
        homeViewModel: HomeViewModel,
        controlViewModel: ControlViewModel,
        devicesViewModel: DevicesViewModel,
        profileViewModel: ProfileViewModel
    ) {
        _viewModel = StateObject(wrappedValue: viewModel)
        _homeViewModel = StateObject(wrappedValue: homeViewModel)
        _controlViewModel = StateObject(wrappedValue: controlViewModel)
        _devicesViewModel = StateObject(wrappedValue: devicesViewModel)
        _profileViewModel = StateObject(wrappedValue: profileViewModel)
    }

    var body: some View {
        TabView(selection: $viewModel.selectedTab) {
            HomeView(viewModel: homeViewModel)
                .tabItem {
                    Label("Trang chủ", systemImage: "house.fill")
                }
                .tag(MainTab.home)

            ControlView(viewModel: controlViewModel)
                .tabItem {
                    Label("Điều khiển", systemImage: "dot.radiowaves.left.and.right")
                }
                .tag(MainTab.control)

            DevicesView(viewModel: devicesViewModel)
                .tabItem {
                    Label("Thiết bị", systemImage: "tv.fill")
                }
                .tag(MainTab.devices)

            ProfileView(viewModel: profileViewModel)
                .tabItem {
                    Label("Cá nhân", systemImage: "person.crop.circle")
                }
                .tag(MainTab.profile)
        }
        .animation(.spring(response: 0.30, dampingFraction: 0.80), value: viewModel.selectedTab)
    }
}
