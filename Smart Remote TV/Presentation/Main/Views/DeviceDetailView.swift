//
//  DeviceDetailView.swift
//  Smart Remote TV
//
//  Created by Tran Cong Thanh on 13/4/26.
//

import SwiftUI

struct DeviceDetailView: View {
    @StateObject var viewModel: DeviceDetailViewModel

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                DeviceCardView(device: viewModel.device)

                LiquidCard {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Device Info")
                            .font(AppTypography.title)
                        Text("Brand/Model: \(viewModel.device.brandModelText)")
                        Text("IP: \(viewModel.device.ipAddress)")
                        Text("State: \(viewModel.device.connectionState.rawValue)")
                        Text("Last Connected: \(viewModel.device.lastConnectedAt?.formatted(date: .abbreviated, time: .shortened) ?? "Never")")
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }

                LiquidCard {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Alias")
                            .font(AppTypography.title)

                        TextField("Alias", text: $viewModel.alias)
                            .textFieldStyle(.roundedBorder)

                        Button("Save Alias") {
                            viewModel.applyAlias()
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }

                LiquidCard {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Remote Type")
                            .font(AppTypography.title)

                        Picker("Remote Type", selection: $viewModel.selectedRemoteType) {
                            ForEach(viewModel.device.supportedRemoteTypes) { type in
                                Text(type.title).tag(type)
                            }
                        }
                        .pickerStyle(.segmented)
                        .onChange(of: viewModel.selectedRemoteType) { _, newValue in
                            viewModel.selectRemoteType(newValue)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }

                HStack(spacing: 12) {
                    Button(viewModel.device.connectionState.isConnectedLike ? "Disconnect" : "Connect") {
                        if viewModel.device.connectionState.isConnectedLike {
                            viewModel.disconnect()
                        } else {
                            viewModel.connect()
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(AppGradients.action)
                    .foregroundStyle(.white)
                    .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))

                    Button(viewModel.device.isSaved ? "Unsave" : "Save") {
                        viewModel.toggleSaved()
                    }
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.white.opacity(0.14))
                    .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                }

                Button(viewModel.device.isFavorite ? "Unfavorite" : "Favorite") {
                    viewModel.toggleFavorite()
                }
            }
            .padding(20)
        }
        .navigationTitle(viewModel.device.displayName)
        .alert("Error", isPresented: .constant(viewModel.errorMessage != nil)) {
            Button("OK") { viewModel.errorMessage = nil }
        } message: {
            Text(viewModel.errorMessage ?? "")
        }
    }
}
