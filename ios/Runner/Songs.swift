import AVFoundation
import Flutter
import MediaPlayer
import ShazamKit
import UIKit

/// The song Apple's Music app plays, for the Dart `ChannelNowPlaying`. iOS
/// tells an app about no other player; those are recognised by their sound,
/// see `SongEarBridge`.
///
/// `com.lumifx/now_playing`: `hasAccess` -> Bool, `requestAccess` asks (or
/// opens the settings, once refused). `com.lumifx/now_playing/events`: a
/// map about once a second and at every change, nil when nothing plays.
class NowPlayingBridge: NSObject, FlutterPlugin, FlutterStreamHandler {
  private static let coverSize = CGSize(width: 96, height: 96)

  private var sink: FlutterEventSink?
  private var timer: Timer?
  private var coverOf: String?

  /// Made only once allowed: iOS would ask at the first look otherwise.
  private lazy var player = MPMusicPlayerController.systemMusicPlayer

  static func register(with registrar: FlutterPluginRegistrar) {
    let bridge = NowPlayingBridge()
    registrar.addMethodCallDelegate(
      bridge,
      channel: FlutterMethodChannel(
        name: "com.lumifx/now_playing", binaryMessenger: registrar.messenger()))
    FlutterEventChannel(
      name: "com.lumifx/now_playing/events", binaryMessenger: registrar.messenger()
    ).setStreamHandler(bridge)
  }

  private var allowed: Bool { MPMediaLibrary.authorizationStatus() == .authorized }

  func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    switch call.method {
    case "hasAccess":
      result(allowed)
    case "requestAccess":
      if MPMediaLibrary.authorizationStatus() == .notDetermined {
        MPMediaLibrary.requestAuthorization { _ in
          DispatchQueue.main.async { result(nil) }
        }
      } else {
        if !allowed, let settings = URL(string: UIApplication.openSettingsURLString) {
          UIApplication.shared.open(settings)
        }
        result(nil)
      }
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  func onListen(withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink)
    -> FlutterError?
  {
    guard allowed else {
      return FlutterError(code: "no_access", message: "Not allowed to read Music", details: nil)
    }
    sink = events
    coverOf = nil
    let center = NotificationCenter.default
    center.addObserver(
      self, selector: #selector(tell),
      name: .MPMusicPlayerControllerNowPlayingItemDidChange, object: player)
    center.addObserver(
      self, selector: #selector(tell),
      name: .MPMusicPlayerControllerPlaybackStateDidChange, object: player)
    player.beginGeneratingPlaybackNotifications()
    // Moving to another point of the song is told to no one.
    timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
      self?.tell()
    }
    tell()
    return nil
  }

  func onCancel(withArguments arguments: Any?) -> FlutterError? {
    guard sink != nil else { return nil }
    sink = nil
    timer?.invalidate()
    timer = nil
    NotificationCenter.default.removeObserver(self)
    player.endGeneratingPlaybackNotifications()
    return nil
  }

  @objc private func tell() {
    guard let sink = sink else { return }
    guard let item = player.nowPlayingItem, let title = item.title, !title.isEmpty else {
      sink(nil)
      return
    }
    let artist = item.artist ?? item.albumArtist ?? ""
    let position = player.currentPlaybackTime
    var event: [String: Any] = [
      "title": title,
      "artist": artist,
      "album": item.albumTitle ?? "",
      "durationMs": milliseconds(item.playbackDuration),
      "positionMs": milliseconds(position),
      "playing": player.playbackState == .playing,
      "speed": 1.0,
    ]
    // Once for each song: only its colours are wanted.
    let song = "\(title)\n\(artist)"
    if song != coverOf,
      let data = item.artwork?.image(at: NowPlayingBridge.coverSize)?.pngData()
    {
      event["cover"] = FlutterStandardTypedData(bytes: data)
      coverOf = song
    }
    sink(event)
  }

  private func milliseconds(_ time: TimeInterval) -> Int {
    time.isFinite && time > 0 ? Int(time * 1000) : 0
  }
}

/// Recognises the music in the room with ShazamKit, for the Dart
/// `ChannelSongRecogniser`. The sound comes from Dart, where Music Sync
/// listens anyway; ShazamKit makes a fingerprint of it on the iPhone, and
/// only that reaches Apple.
///
/// Needs the ShazamKit service switched on for the app's identifier in the
/// Apple developer account (docs/RELEASE.md); without it every try ends in
/// an error, which Dart takes as "not here".
///
/// `com.lumifx/song_ear`: `begin`, `hear` {pcm, rate}, `end`.
/// `com.lumifx/song_ear/events`: {title, artist, positionMs, cover?}.
class SongEarBridge: NSObject, FlutterPlugin, FlutterStreamHandler, SHSessionDelegate {
  /// Never longer than this for the cover: the song goes on meanwhile.
  private static let coverWait: TimeInterval = 2.5

  private var sink: FlutterEventSink?
  private var session: SHSession?
  private var heard: AVAudioFramePosition = 0

  static func register(with registrar: FlutterPluginRegistrar) {
    let bridge = SongEarBridge()
    registrar.addMethodCallDelegate(
      bridge,
      channel: FlutterMethodChannel(
        name: "com.lumifx/song_ear", binaryMessenger: registrar.messenger()))
    FlutterEventChannel(
      name: "com.lumifx/song_ear/events", binaryMessenger: registrar.messenger()
    ).setStreamHandler(bridge)
  }

  func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    switch call.method {
    case "begin":
      let session = SHSession()
      session.delegate = self
      self.session = session
      heard = 0
      result(nil)
    case "hear":
      if let arguments = call.arguments as? [String: Any],
        let pcm = arguments["pcm"] as? FlutterStandardTypedData,
        let rate = arguments["rate"] as? Int
      {
        hear(pcm.data, rate: Double(rate))
      }
      result(nil)
    case "end":
      session?.delegate = nil
      session = nil
      result(nil)
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  func onListen(withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink)
    -> FlutterError?
  {
    sink = events
    return nil
  }

  func onCancel(withArguments arguments: Any?) -> FlutterError? {
    sink = nil
    return nil
  }

  private func hear(_ data: Data, rate: Double) {
    let count = data.count / 2
    guard let session = session, count > 0,
      let format = AVAudioFormat(standardFormatWithSampleRate: rate, channels: 1),
      let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(count)),
      let samples = buffer.floatChannelData?[0]
    else { return }
    data.withUnsafeBytes { raw in
      for i in 0..<count {
        let sample = Int16(littleEndian: raw.loadUnaligned(fromByteOffset: i * 2, as: Int16.self))
        samples[i] = Float(sample) / 32768
      }
    }
    buffer.frameLength = AVAudioFrameCount(count)
    session.matchStreamingBuffer(buffer, at: AVAudioTime(sampleTime: heard, atRate: rate))
    heard += AVAudioFramePosition(count)
  }

  // MARK: SHSessionDelegate, on a queue of ShazamKit's own

  func session(_ session: SHSession, didFind match: SHMatch) {
    guard let song = match.mediaItems.first, let title = song.title else { return }
    let position = song.predictedCurrentMatchOffset
    let at = ProcessInfo.processInfo.systemUptime
    let artist = song.artist ?? ""
    let told: (Data?) -> Void = { [weak self] cover in
      DispatchQueue.main.async {
        guard let self = self, self.session === session else { return }
        let since = ProcessInfo.processInfo.systemUptime - at
        var event: [String: Any] = [
          "title": title,
          "artist": artist,
          "positionMs": Int(max(0, position + since) * 1000),
        ]
        if let cover = cover {
          event["cover"] = FlutterStandardTypedData(bytes: cover)
        }
        self.sink?(event)
      }
    }
    guard let artwork = song.artworkURL else {
      told(nil)
      return
    }
    let request = URLRequest(
      url: artwork, cachePolicy: .returnCacheDataElseLoad,
      timeoutInterval: SongEarBridge.coverWait)
    URLSession.shared.dataTask(with: request) { data, response, _ in
      let found = (response as? HTTPURLResponse)?.statusCode == 200
      told(found ? data : nil)
    }.resume()
  }

  func session(
    _ session: SHSession, didNotFindMatchFor signature: SHSignature, error: Error?
  ) {
    // Without an error it just does not know the song, or not yet.
    guard let error = error else { return }
    DispatchQueue.main.async { [weak self] in
      guard let self = self, self.session === session else { return }
      self.sink?(
        FlutterError(code: "unavailable", message: error.localizedDescription, details: nil))
    }
  }
}
