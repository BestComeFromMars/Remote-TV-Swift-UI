//
//  DeviceDetailViewModel.swift
//  Smart Remote TV
//
//  Created by Tran Cong Thanh on 13/4/26.
//

import Foundation
internal import Combine

@MainActor
final class DeviceDetailViewModel: ObservableObject {
    @Published var device: TVDevice
    @Published var selectedRemoteType: RemoteType
    @Published var alias: String
    @Published var isBusy = false
    @Published var errorMessage: String?

    private let connectionService: DeviceConnectionServiceProtocol
    private let storageService: DeviceStorageServiceProtocol

    init(
        device: TVDevice,
        connectionService: DeviceConnectionServiceProtocol,
        storageService: DeviceStorageServiceProtocol
    ) {
        self.device = device
        self.connectionService = connectionService
        self.storageService = storageService
        self.selectedRemoteType = device.supportedRemoteTypes.contains(device.brand.suggestedRemoteType) ? device.brand.suggestedRemoteType : (device.supportedRemoteTypes.first ?? .basic)
        self.alias = device.alias ?? ""
    }

    func connect() {
        Task {
            isBusy = true
            defer { isBusy = false }

            do {
                device = try await connectionService.connect(to: device)
            } catch {
                errorMessage = error.localizedDescription
            }
        }
    }

    func disconnect() {
        Task {
            isBusy = true
            defer { isBusy = false }

            do {
                device = try await connectionService.disconnect(from: device)
            } catch {
                errorMessage = error.localizedDescription
            }
        }
    }

    func toggleSaved() {
        device.isSaved.toggle()
        persistPreference()
    }

    func toggleFavorite() {
        device.isFavorite.toggle()
        persistPreference()
    }

    func applyAlias() {
        device.alias = alias.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? nil : alias
        persistPreference()
    }

    func selectRemoteType(_ type: RemoteType) {
        guard device.supportedRemoteTypes.contains(type) else {
            errorMessage = "Thiết bị không hỗ trợ remote type này"
            return
        }
        selectedRemoteType = type
        persistPreference()
    }

    private func persistPreference() {
        let existingFavorites = (try? storageService.loadPreferences()[device.id]?.favoriteCommands)
            ?? DevicePreference.defaultFavoriteCommands

        let preference = DevicePreference(
            id: device.id,
            alias: device.alias,
            isSaved: device.isSaved,
            isFavorite: device.isFavorite,
            defaultRemoteType: selectedRemoteType,
            favoriteCommands: existingFavorites
        )

        do {
            try storageService.savePreference(preference)
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
