import AVFoundation
import Foundation
import MediaPlayer

enum PlaybackStatus: Equatable {
    case stopped
    case connecting
    case playing
    case ended
    case failed(String)

    var label: String {
        switch self {
        case .stopped: return "Stopped"
        case .connecting: return "Connecting…"
        case .playing: return "Playing"
        case .ended: return "Stream ended"
        case .failed(let message): return message
        }
    }

    var isActive: Bool {
        switch self {
        case .connecting, .playing: return true
        default: return false
        }
    }
}

@MainActor
final class RadioPlayer: ObservableObject {
    @Published private(set) var current: Station?
    @Published private(set) var status: PlaybackStatus = .stopped
    @Published var volume: Float = 0.5 {
        didSet { player?.volume = volume }
    }

    private var player: AVPlayer?
    private var statusObserver: NSKeyValueObservation?
    private var timeControlObserver: NSKeyValueObservation?
    private var endObserver: NSObjectProtocol?
    private var failObserver: NSObjectProtocol?
    private let api = RadioBrowserAPI.shared

    static func configureAudioSession() {
        let session = AVAudioSession.sharedInstance()
        do {
            try session.setCategory(.playback, mode: .default, options: [])
            try session.setActive(true)
        } catch {
            // Playback can still be attempted; the system will surface routing issues.
        }
    }

    init() {
        configureRemoteCommands()
    }

    func play(_ station: Station) {
        stopInternal(resetStation: false)
        current = station
        status = .connecting
        updateNowPlaying()

        guard let url = URL(string: station.url) else {
            status = .failed("This stream URL is invalid.")
            return
        }

        Self.configureAudioSession()
        let item = AVPlayerItem(url: url)
        let player = AVPlayer(playerItem: item)
        player.volume = volume
        player.automaticallyWaitsToMinimizeStalling = true
        self.player = player
        observe(item: item, player: player)
        player.play()

        Task {
            await api.registerClick(stationuuid: station.stationuuid)
        }
    }

    func stop() {
        stopInternal(resetStation: false)
        status = .stopped
        updateNowPlaying()
    }

    func retry() {
        guard let current else { return }
        play(current)
    }

    private func observe(item: AVPlayerItem, player: AVPlayer) {
        statusObserver = item.observe(\.status, options: [.initial, .new]) { [weak self] item, _ in
            Task { @MainActor in
                self?.handleItemStatus(item)
            }
        }
        timeControlObserver = player.observe(\.timeControlStatus, options: [.initial, .new]) { [weak self] player, _ in
            Task { @MainActor in
                self?.handleTimeControl(player)
            }
        }
        endObserver = NotificationCenter.default.addObserver(
            forName: .AVPlayerItemDidPlayToEndTime,
            object: item,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                guard let self, self.player?.currentItem === item else { return }
                self.status = .ended
                self.updateNowPlaying()
            }
        }
        failObserver = NotificationCenter.default.addObserver(
            forName: .AVPlayerItemFailedToPlayToEndTime,
            object: item,
            queue: .main
        ) { [weak self] notification in
            Task { @MainActor in
                guard let self, self.player?.currentItem === item else { return }
                let error = notification.userInfo?[AVPlayerItemFailedToPlayToEndTimeErrorKey] as? Error
                self.status = .failed(error?.localizedDescription ?? "Connection lost or unavailable. Retry this station.")
                self.updateNowPlaying()
            }
        }
    }

    private func handleItemStatus(_ item: AVPlayerItem) {
        guard player?.currentItem === item else { return }
        if item.status == .failed {
            status = .failed(item.error?.localizedDescription ?? "This stream format is not supported. Try another station.")
            updateNowPlaying()
        }
    }

    private func handleTimeControl(_ player: AVPlayer) {
        guard self.player === player else { return }
        switch player.timeControlStatus {
        case .playing:
            status = .playing
        case .waitingToPlayAtSpecifiedRate:
            if !isFailed {
                status = .connecting
            }
        case .paused:
            break
        @unknown default:
            break
        }
        updateNowPlaying()
    }

    private var isFailed: Bool {
        if case .failed = status { return true }
        return false
    }

    private func stopInternal(resetStation: Bool) {
        statusObserver = nil
        timeControlObserver = nil
        if let endObserver { NotificationCenter.default.removeObserver(endObserver) }
        if let failObserver { NotificationCenter.default.removeObserver(failObserver) }
        endObserver = nil
        failObserver = nil
        player?.pause()
        player?.replaceCurrentItem(with: nil)
        player = nil
        if resetStation { current = nil }
    }

    private func configureRemoteCommands() {
        let center = MPRemoteCommandCenter.shared()
        center.playCommand.addTarget { [weak self] _ in
            Task { @MainActor in
                guard let self, let station = self.current else { return }
                if self.status != .playing { self.play(station) }
            }
            return .success
        }
        center.pauseCommand.addTarget { [weak self] _ in
            Task { @MainActor in self?.stop() }
            return .success
        }
        center.stopCommand.addTarget { [weak self] _ in
            Task { @MainActor in self?.stop() }
            return .success
        }
        center.togglePlayPauseCommand.addTarget { [weak self] _ in
            Task { @MainActor in
                guard let self else { return }
                if self.status.isActive {
                    self.stop()
                } else if let station = self.current {
                    self.play(station)
                }
            }
            return .success
        }
    }

    private func updateNowPlaying() {
        var info: [String: Any] = [
            MPNowPlayingInfoPropertyIsLiveStream: true,
            MPNowPlayingInfoPropertyPlaybackRate: status == .playing ? 1.0 : 0.0
        ]
        if let current {
            info[MPMediaItemPropertyTitle] = current.name
            info[MPMediaItemPropertyArtist] = current.country.isEmpty ? "Internet radio" : current.country
        }
        MPNowPlayingInfoCenter.default().nowPlayingInfo = current == nil ? nil : info
    }
}
