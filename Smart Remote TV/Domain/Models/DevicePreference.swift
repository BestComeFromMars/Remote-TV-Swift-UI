//
//  DevicePreference.swift
//  Smart Remote TV
//
//  Created by Tran Cong Thanh on 13/4/26.
//

import Foundation

struct DevicePreference: Identifiable, Codable, Equatable {
    let id: UUID
    var alias: String?
    var isSaved: Bool
    var isFavorite: Bool
    var defaultRemoteType: RemoteType
    var favoriteCommands: [RemoteCommand]

    static let defaultFavoriteCommands: [RemoteCommand] = [
        .power,
        .mute,
        .source,
        .settings,
        .play,
        .pause,
        .info,
        .guide
    ]

    init(
        id: UUID,
        alias: String? = nil,
        isSaved: Bool = false,
        isFavorite: Bool = false,
        defaultRemoteType: RemoteType = .basic,
        favoriteCommands: [RemoteCommand] = DevicePreference.defaultFavoriteCommands
    ) {
        self.id = id
        self.alias = alias
        self.isSaved = isSaved
        self.isFavorite = isFavorite
        self.defaultRemoteType = defaultRemoteType
        self.favoriteCommands = favoriteCommands
    }

    enum CodingKeys: String, CodingKey {
        case id
        case alias
        case isSaved
        case isFavorite
        case defaultRemoteType
        case favoriteCommands
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(UUID.self, forKey: .id)
        alias = try container.decodeIfPresent(String.self, forKey: .alias)
        isSaved = try container.decodeIfPresent(Bool.self, forKey: .isSaved) ?? false
        isFavorite = try container.decodeIfPresent(Bool.self, forKey: .isFavorite) ?? false
        defaultRemoteType = try container.decodeIfPresent(RemoteType.self, forKey: .defaultRemoteType) ?? .basic
        favoriteCommands = try container.decodeIfPresent([RemoteCommand].self, forKey: .favoriteCommands) ?? DevicePreference.defaultFavoriteCommands
    }
}
