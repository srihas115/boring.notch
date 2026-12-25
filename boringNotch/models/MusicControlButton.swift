//
//  MusicControlButton.swift
//  boringNotch
//
//  Created by Alexander on 2025-11-16.
//

import Defaults

enum MusicControlButton: String, CaseIterable, Identifiable, Codable, Defaults.Serializable {
    case shuffle
    case previous
    case playPause
    case next
    case repeatMode
    case volume
    case favorite
    case goBackward
    case goForward
    case none

    var id: String { rawValue }

    static let defaultLayout: [MusicControlButton] = [
        .none,
        .previous,
        .playPause,
        .next,
        .none
    ]

    static let minSlotCount: Int = 3
    static let maxSlotCount: Int = 5

    static let pickerOptions: [MusicControlButton] = [
        .shuffle,
        .previous,
        .playPause,
        .next,
        .repeatMode,
        .favorite,
        .volume,
        .goBackward,
        .goForward
    ]

    static let supportedSkipSymbolIntervals: Set<Int> = [5, 10, 15, 30, 45, 60, 75, 90]

    static func backwardIconName(for seconds: Int) -> String {
        let clamped = max(1, seconds)
        return supportedSkipSymbolIntervals.contains(clamped) ? "gobackward.\(clamped)" : "gobackward"
    }

    static func forwardIconName(for seconds: Int) -> String {
        let clamped = max(1, seconds)
        return supportedSkipSymbolIntervals.contains(clamped) ? "goforward.\(clamped)" : "goforward"
    }

    var label: String {
        switch self {
        case .shuffle:
            return "Shuffle"
        case .previous:
            return "Previous"
        case .playPause:
            return "Play/Pause"
        case .next:
            return "Next"
        case .repeatMode:
            return "Repeat"
        case .volume:
            return "Volume"
        case .favorite:
            return "Favorite"
        case .goBackward:
            return "Backward \(max(1, Defaults[.skipInterval]))s"
        case .goForward:
            return "Forward \(max(1, Defaults[.skipInterval]))s"
        case .none:
            return "Empty slot"
        }
    }

    func label(for skipInterval: Int) -> String {
        let interval = max(1, skipInterval)
        switch self {
        case .goBackward:
            return "Backward \(interval)s"
        case .goForward:
            return "Forward \(interval)s"
        default:
            return label
        }
    }

    var iconName: String {
        switch self {
        case .shuffle:
            return "shuffle"
        case .previous:
            return "backward.fill"
        case .playPause:
            return "playpause"
        case .next:
            return "forward.fill"
        case .repeatMode:
            return "repeat"
        case .volume:
            return "speaker.wave.2.fill"
        case .favorite:
            return "heart"
        case .goBackward:
            return Self.backwardIconName(for: Defaults[.skipInterval])
        case .goForward:
            return Self.forwardIconName(for: Defaults[.skipInterval])
        case .none:
            return ""
        }
    }

    func iconName(for skipInterval: Int) -> String {
        switch self {
        case .goBackward:
            return Self.backwardIconName(for: skipInterval)
        case .goForward:
            return Self.forwardIconName(for: skipInterval)
        default:
            return iconName
        }
    }

    var prefersLargeScale: Bool {
        self == .playPause
    }
}
