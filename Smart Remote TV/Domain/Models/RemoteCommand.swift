//
//  RemoteCommand.swift
//  Smart Remote TV
//
//  Created by Tran Cong Thanh on 13/4/26.
//

import Foundation

enum RemoteCommand: String, Codable, CaseIterable {
    case power
    case volumeUp
    case volumeDown
    case channelUp
    case channelDown
    case mute
    case home
    case back
    case menu
    case source
    case up
    case down
    case left
    case right
    case ok

    case netflix
    case youtube
    case primeVideo
    case browser
    case settings
    case voice

    case subtitle
    case info
    case guide
    case exit
    case play
    case pause
    case stop
    case next
    case previous
    case rewind
    case fastForward

    case number0
    case number1
    case number2
    case number3
    case number4
    case number5
    case number6
    case number7
    case number8
    case number9

    var title: String {
        switch self {
        case .power: return "Nguồn"
        case .volumeUp: return "Tăng âm"
        case .volumeDown: return "Giảm âm"
        case .channelUp: return "Kênh +"
        case .channelDown: return "Kênh -"
        case .mute: return "Tắt tiếng"
        case .home: return "Home"
        case .back: return "Back"
        case .menu: return "Menu"
        case .source: return "Source"
        case .up: return "Lên"
        case .down: return "Xuống"
        case .left: return "Trái"
        case .right: return "Phải"
        case .ok: return "OK"
        case .netflix: return "Netflix"
        case .youtube: return "YouTube"
        case .primeVideo: return "Prime Video"
        case .browser: return "Browser"
        case .settings: return "Cài đặt"
        case .voice: return "Giọng nói"
        case .subtitle: return "Phụ đề"
        case .info: return "Thông tin"
        case .guide: return "Guide"
        case .exit: return "Thoát"
        case .play: return "Play"
        case .pause: return "Pause"
        case .stop: return "Stop"
        case .next: return "Next"
        case .previous: return "Prev"
        case .rewind: return "Rewind"
        case .fastForward: return "Fast Forward"
        case .number0: return "0"
        case .number1: return "1"
        case .number2: return "2"
        case .number3: return "3"
        case .number4: return "4"
        case .number5: return "5"
        case .number6: return "6"
        case .number7: return "7"
        case .number8: return "8"
        case .number9: return "9"
        }
    }

    var icon: String {
        switch self {
        case .power: return "power"
        case .volumeUp: return "speaker.wave.3.fill"
        case .volumeDown: return "speaker.wave.1.fill"
        case .channelUp: return "chevron.up.circle.fill"
        case .channelDown: return "chevron.down.circle.fill"
        case .mute: return "speaker.slash.fill"
        case .home: return "house.fill"
        case .back: return "arrow.uturn.backward"
        case .menu: return "line.3.horizontal"
        case .source: return "rectangle.portrait.on.rectangle.portrait"
        case .up: return "chevron.up"
        case .down: return "chevron.down"
        case .left: return "chevron.left"
        case .right: return "chevron.right"
        case .ok: return "checkmark.circle.fill"
        case .netflix: return "tv.fill"
        case .youtube: return "play.rectangle.fill"
        case .primeVideo: return "sparkles.tv.fill"
        case .browser: return "globe"
        case .settings: return "gearshape.fill"
        case .voice: return "mic.fill"
        case .subtitle: return "captions.bubble.fill"
        case .info: return "info.circle.fill"
        case .guide: return "list.bullet.rectangle.portrait"
        case .exit: return "xmark.circle.fill"
        case .play: return "play.fill"
        case .pause: return "pause.fill"
        case .stop: return "stop.fill"
        case .next: return "forward.fill"
        case .previous: return "backward.fill"
        case .rewind: return "gobackward.10"
        case .fastForward: return "goforward.10"
        case .number0, .number1, .number2, .number3, .number4, .number5, .number6, .number7, .number8, .number9:
            return "circle.grid.3x3.fill"
        }
    }

    var canBeFavorite: Bool {
        switch self {
        case .up, .down, .left, .right, .ok,
             .number0, .number1, .number2, .number3, .number4,
             .number5, .number6, .number7, .number8, .number9:
            return false
        default:
            return true
        }
    }

    static let editableFavorites: [RemoteCommand] = Self.allCases.filter(\.canBeFavorite)
}
