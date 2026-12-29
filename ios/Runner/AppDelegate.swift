import CoreLocation
import CryptoKit
import EventKit
import Flutter
import UIKit
import UniformTypeIdentifiers
import WatchConnectivity
import WidgetKit

#if canImport(ActivityKit)
  import ActivityKit
#endif

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    // Woken in the background by crossing the circle around home: the
    // location manager's delegate must exist before the event arrives.
    HomeAwayBridge.shared.start()
    // Woken by a tap on the watch, too.
    WatchBridge.shared.start()
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "LumiFXWidgetData") {
      WidgetData.register(with: registrar)
      WatchBridge.shared.attach(registrar.messenger())
    }
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "LumiFXLiveActivity") {
      LiveActivityBridge.register(with: registrar)
    }
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "LumiFXCalendar") {
      CalendarBridge.register(with: registrar)
    }
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "LumiFXHomeAway") {
      HomeAwayBridge.register(with: registrar)
    }
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "LumiFXFiles") {
      FilesBridge.register(with: registrar)
    }
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "LumiFXNowPlaying") {
      NowPlayingBridge.register(with: registrar)
    }
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "LumiFXSongEar") {
      SongEarBridge.register(with: registrar)
    }
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "LumiFXNearby") {
      NearbyBridge.register(with: registrar)
    }
  }
}

/// `com.lumifx/nearby`: opens what the app may do in the phone's settings,
/// for a user who has not let it use Bluetooth. (On Android it also tells
/// whether the location is on; an iPhone finds lamps without it.)
class NearbyBridge: NSObject, FlutterPlugin {
  static func register(with registrar: FlutterPluginRegistrar) {
    let channel = FlutterMethodChannel(
      name: "com.lumifx/nearby", binaryMessenger: registrar.messenger())
    registrar.addMethodCallDelegate(NearbyBridge(), channel: channel)
  }

  func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    switch call.method {
    case "openApp":
      if let settings = URL(string: UIApplication.openSettingsURLString) {
        UIApplication.shared.open(settings)
      }
      result(nil)
    default:
      result(FlutterMethodNotImplemented)
    }
  }
}

/// The home-screen widget's content, sent by the app over
/// `com.lumifx/widgets`: written to the app group the widget extension
/// reads (ios/LumiFXWidget), then the widget is reloaded. Without the app
/// group (the extension is not set up yet, see docs/IOS_WIDGET.md) this
/// does nothing.
class WidgetData: NSObject, FlutterPlugin {
  static let appGroup = "group.com.lumifx.lumifx"

  static func register(with registrar: FlutterPluginRegistrar) {
    let channel = FlutterMethodChannel(
      name: "com.lumifx/widgets", binaryMessenger: registrar.messenger())
    registrar.addMethodCallDelegate(WidgetData(), channel: channel)
  }

  func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    switch call.method {
    case "update":
      break
    case "updateCountdowns":
      saveCountdowns(call.arguments as? [String: Any])
      result(nil)
      return
    case "canPin":
      // On iPhone only the user adds a widget.
      result(false)
      return
    default:
      result(FlutterMethodNotImplemented)
      return
    }
    if let arguments = call.arguments,
      let data = try? JSONSerialization.data(withJSONObject: arguments),
      let json = String(data: data, encoding: .utf8)
    {
      WatchBridge.shared.send(json)
      if let defaults = UserDefaults(suiteName: WidgetData.appGroup) {
        defaults.set(json, forKey: "content")
        WidgetCenter.shared.reloadTimelines(ofKind: "LumiFXFavorites")
      }
    }
    result(nil)
  }

  /// The days waited for and their pictures, for CountdownWidget.swift.
  private func saveCountdowns(_ arguments: [String: Any]?) {
    let files = FileManager.default
    guard
      let content = arguments?["content"] as? String,
      let defaults = UserDefaults(suiteName: WidgetData.appGroup),
      let group = files.containerURL(
        forSecurityApplicationGroupIdentifier: WidgetData.appGroup)
    else { return }
    let folder = group.appendingPathComponent("countdowns", isDirectory: true)
    // Those of days no longer waited for go, too.
    try? files.removeItem(at: folder)
    try? files.createDirectory(at: folder, withIntermediateDirectories: true)
    for (id, png) in arguments?["pictures"] as? [String: FlutterStandardTypedData] ?? [:] {
      let safe = String(
        id.map { $0.isASCII && ($0.isLetter || $0.isNumber) || $0 == "-" ? $0 : "_" })
      try? png.data.write(to: folder.appendingPathComponent("\(safe).png"), options: .atomic)
    }
    defaults.set(content, forKey: "countdowns")
    WidgetCenter.shared.reloadTimelines(ofKind: "LumiFXCountdown")
  }
}

/// The iPhone's side of the Apple Watch app (ios/LumiFXWatch,
/// docs/WATCH.md): the favourites go to the watch, links come back from it
/// and reach the app like any other `lumifx://` link.
class WatchBridge: NSObject, WCSessionDelegate {
  static let shared = WatchBridge()

  /// An effect plays on the lights, also with the phone locked.
  var playing = false

  private var navigation: FlutterMethodChannel?

  /// The last favourites; nil until the app is up and can take a link.
  private var content: String?

  /// Asked for while LumiFX slept: iOS lets no one open it from the watch,
  /// so it is done when the user does, soon after.
  private var waiting: (link: String, since: Date)?

  func start() {
    guard WCSession.isSupported() else { return }
    WCSession.default.delegate = self
    WCSession.default.activate()
    NotificationCenter.default.addObserver(
      self, selector: #selector(opened),
      name: UIApplication.didBecomeActiveNotification, object: nil)
  }

  func attach(_ messenger: FlutterBinaryMessenger) {
    navigation = FlutterMethodChannel(
      name: "flutter/navigation", binaryMessenger: messenger,
      codec: FlutterJSONMethodCodec.sharedInstance())
  }

  /// The watch keeps the last one, also when it is away now.
  func send(_ json: String) {
    let starting = content == nil
    content = json
    if starting {
      opened()
    }
    guard WCSession.isSupported() else { return }
    let session = WCSession.default
    if session.activationState == .activated && session.isWatchAppInstalled {
      try? session.updateApplicationContext(["content": json])
    }
  }

  @objc private func opened() {
    guard content != nil, UIApplication.shared.applicationState != .background else { return }
    if let waiting = waiting, waiting.since.timeIntervalSinceNow > -120 {
      open(waiting.link)
    }
    waiting = nil
  }

  private func open(_ link: String) {
    navigation?.invokeMethod("pushRouteInformation", arguments: ["location": link])
  }

  func session(
    _ session: WCSession, didReceiveMessage message: [String: Any],
    replyHandler: @escaping ([String: Any]) -> Void
  ) {
    DispatchQueue.main.async {
      guard let link = message["open"] as? String, link.hasPrefix("lumifx://app/") else {
        replyHandler(["done": false])
        return
      }
      // Asleep in the background it would be suspended halfway.
      let able =
        self.content != nil
        && (self.playing || UIApplication.shared.applicationState != .background)
      if able {
        self.open(link)
      } else {
        self.waiting = (link, Date())
      }
      replyHandler(["done": able])
    }
  }

  func session(
    _ session: WCSession, activationDidCompleteWith state: WCSessionActivationState,
    error: Error?
  ) {
    sendAgain()
  }

  /// The watch app was just installed, or another watch is on the wrist.
  func sessionWatchStateDidChange(_ session: WCSession) {
    sendAgain()
  }

  func sessionDidBecomeInactive(_ session: WCSession) {}

  func sessionDidDeactivate(_ session: WCSession) {
    session.activate()
  }

  private func sendAgain() {
    DispatchQueue.main.async {
      if let content = self.content {
        self.send(content)
      }
    }
  }
}

#if canImport(ActivityKit)
  /// The effect playing, for the lock screen and the Dynamic Island. The
  /// widget extension declares the same type (ios/LumiFXWidget/
  /// PlayingLiveActivity.swift) to draw it: keep the two alike.
  @available(iOS 16.1, *)
  struct PlayingAttributes: ActivityAttributes {
    public struct ContentState: Codable, Hashable {
      var effect: String
      var room: String
      var playing: Bool
      var colors: [Int]
    }

    var stopLabel: String
  }
#endif

/// `com.lumifx/live_activity`: `update` shows (or updates) the effect
/// playing as a Live Activity, `end` takes it away. Without iOS 16.1, or
/// with Live Activities switched off, it answers false and does nothing.
class LiveActivityBridge: NSObject, FlutterPlugin {
  static func register(with registrar: FlutterPluginRegistrar) {
    let channel = FlutterMethodChannel(
      name: "com.lumifx/live_activity", binaryMessenger: registrar.messenger())
    registrar.addMethodCallDelegate(LiveActivityBridge(), channel: channel)
  }

  func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    WatchBridge.shared.playing = call.method == "update"
    #if canImport(ActivityKit)
      guard #available(iOS 16.1, *) else {
        result(false)
        return
      }
      switch call.method {
      case "update":
        result(update(call.arguments as? [String: Any] ?? [:]))
      case "end":
        end()
        result(nil)
      default:
        result(FlutterMethodNotImplemented)
      }
    #else
      result(false)
    #endif
  }

  #if canImport(ActivityKit)
    @available(iOS 16.1, *)
    private func update(_ arguments: [String: Any]) -> Bool {
      guard ActivityAuthorizationInfo().areActivitiesEnabled else { return false }
      let state = PlayingAttributes.ContentState(
        effect: arguments["effect"] as? String ?? "LumiFX",
        room: arguments["room"] as? String ?? "",
        playing: arguments["playing"] as? Bool ?? true,
        colors: (arguments["colors"] as? [NSNumber])?.map { $0.intValue } ?? []
      )
      if let activity = Activity<PlayingAttributes>.activities.first {
        Task {
          if #available(iOS 16.2, *) {
            await activity.update(ActivityContent(state: state, staleDate: nil))
          } else {
            await activity.update(using: state)
          }
        }
        return true
      }
      let attributes = PlayingAttributes(stopLabel: arguments["stopLabel"] as? String ?? "Stop")
      do {
        if #available(iOS 16.2, *) {
          _ = try Activity.request(
            attributes: attributes, content: ActivityContent(state: state, staleDate: nil))
        } else {
          _ = try Activity.request(attributes: attributes, contentState: state)
        }
        return true
      } catch {
        return false
      }
    }

    @available(iOS 16.1, *)
    private func end() {
      for activity in Activity<PlayingAttributes>.activities {
        Task {
          if #available(iOS 16.2, *) {
            await activity.end(nil, dismissalPolicy: .immediate)
          } else {
            await activity.end(dismissalPolicy: .immediate)
          }
        }
      }
    }
  #endif
}

/// `com.lumifx/calendar`: the phone's appointments, read only, for the
/// lights before an appointment. `events` lists those starting between
/// `from` and `to` (milliseconds) with their title, start and whether they
/// last all day. Only the times reach the bridge.
class CalendarBridge: NSObject, FlutterPlugin {
  private let store = EKEventStore()

  static func register(with registrar: FlutterPluginRegistrar) {
    let channel = FlutterMethodChannel(
      name: "com.lumifx/calendar", binaryMessenger: registrar.messenger())
    registrar.addMethodCallDelegate(CalendarBridge(), channel: channel)
  }

  private var granted: Bool {
    let status = EKEventStore.authorizationStatus(for: .event)
    if #available(iOS 17.0, *) {
      return status == .fullAccess
    }
    return status == .authorized
  }

  func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    switch call.method {
    case "hasAccess":
      result(granted)
    case "requestAccess":
      if granted {
        result(true)
        return
      }
      let done: (Bool, Error?) -> Void = { allowed, _ in
        DispatchQueue.main.async { result(allowed) }
      }
      if #available(iOS 17.0, *) {
        store.requestFullAccessToEvents(completion: done)
      } else {
        store.requestAccess(to: .event, completion: done)
      }
    case "events":
      guard granted,
        let arguments = call.arguments as? [String: Any],
        let from = (arguments["from"] as? NSNumber)?.doubleValue,
        let to = (arguments["to"] as? NSNumber)?.doubleValue
      else {
        result([])
        return
      }
      let predicate = store.predicateForEvents(
        withStart: Date(timeIntervalSince1970: from / 1000),
        end: Date(timeIntervalSince1970: to / 1000), calendars: nil)
      let events = store.events(matching: predicate)
        .sorted { $0.startDate < $1.startDate }
        .prefix(50)
      result(
        events.map { event -> [String: Any] in
          [
            "title": event.title ?? "",
            "start": Int64(event.startDate.timeIntervalSince1970 * 1000),
            "allDay": event.isAllDay,
          ]
        })
    default:
      result(FlutterMethodNotImplemented)
    }
  }
}

/// `com.lumifx/files`: files the user keeps where they like, through the
/// system's document picker. `save` puts a copy of `path` in the place
/// chosen; `open` copies the file chosen to `path`; both answer false when
/// the user goes back. `share` hands a text to another app.
class FilesBridge: NSObject, FlutterPlugin, UIDocumentPickerDelegate {
  /// The call waiting for the picker, and where to put the file chosen
  /// (nil while saving).
  private var pending: FlutterResult?
  private var destination: URL?

  static func register(with registrar: FlutterPluginRegistrar) {
    let channel = FlutterMethodChannel(
      name: "com.lumifx/files", binaryMessenger: registrar.messenger())
    registrar.addMethodCallDelegate(FilesBridge(), channel: channel)
  }

  func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    let arguments = call.arguments as? [String: Any] ?? [:]
    guard let presenter = FilesBridge.presenter else {
      result(FlutterError(code: "picker", message: "No window", details: nil))
      return
    }
    switch call.method {
    case "save", "open":
      guard let path = arguments["path"] as? String else {
        result(FlutterError(code: "path", message: "No path", details: nil))
        return
      }
      let url = URL(fileURLWithPath: path)
      let saving = call.method == "save"
      let picker =
        saving
        ? UIDocumentPickerViewController(forExporting: [url], asCopy: true)
        : UIDocumentPickerViewController(forOpeningContentTypes: [.data], asCopy: true)
      answer(false)
      pending = result
      destination = saving ? nil : url
      picker.delegate = self
      presenter.present(picker, animated: true)
    case "share":
      let sheet = UIActivityViewController(
        activityItems: [arguments["text"] as? String ?? ""], applicationActivities: nil)
      // On an iPad the sheet needs a place to come from.
      sheet.popoverPresentationController?.sourceView = presenter.view
      sheet.popoverPresentationController?.sourceRect = CGRect(
        x: presenter.view.bounds.midX, y: presenter.view.bounds.midY, width: 1, height: 1)
      presenter.present(sheet, animated: true)
      result(true)
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  private func answer(_ value: Any) {
    pending?(value)
    pending = nil
    destination = nil
  }

  func documentPicker(
    _ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]
  ) {
    guard let to = destination else {
      answer(true)
      return
    }
    guard let from = urls.first else {
      answer(false)
      return
    }
    do {
      let files = FileManager.default
      if files.fileExists(atPath: to.path) {
        try files.removeItem(at: to)
      }
      try files.moveItem(at: from, to: to)
      answer(true)
    } catch {
      answer(FlutterError(code: "copy", message: error.localizedDescription, details: nil))
    }
  }

  func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) {
    answer(false)
  }

  private static var presenter: UIViewController? {
    let windows = UIApplication.shared.connectedScenes
      .compactMap { $0 as? UIWindowScene }
      .flatMap { $0.windows }
    var top = (windows.first { $0.isKeyWindow } ?? windows.first)?.rootViewController
    while let next = top?.presentedViewController {
      top = next
    }
    return top
  }
}

/// Leaving and coming home with the app closed: region monitoring around
/// home, and on crossing it this phone tells the bridge itself (its own
/// presence sensor; the last one out switches every light off; after dark
/// the hall lights up), as `leftHome`/`cameHome` do in Dart.
/// `com.lumifx/home_away`: permission, where the phone is, the settings.
class HomeAwayBridge: NSObject, FlutterPlugin, CLLocationManagerDelegate,
  URLSessionDelegate
{
  static let shared = HomeAwayBridge()
  private static let region = "lumifx.home"
  private static let service = "com.lumifx.home_away"

  private var manager: CLLocationManager?
  private var accessReply: FlutterResult?
  private var locationReply: FlutterResult?
  private var pinned: (fingerprint: String, bridgeId: String)?

  static func register(with registrar: FlutterPluginRegistrar) {
    let channel = FlutterMethodChannel(
      name: "com.lumifx/home_away", binaryMessenger: registrar.messenger())
    registrar.addMethodCallDelegate(shared, channel: channel)
  }

  func start() {
    guard manager == nil else { return }
    let manager = CLLocationManager()
    manager.delegate = self
    self.manager = manager
  }

  func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    start()
    switch call.method {
    case "requestAccess":
      accessReply?(false)
      accessReply = result
      manager?.requestAlwaysAuthorization()
      if manager?.authorizationStatus != .notDetermined {
        answerAccess()
      }
    case "currentLocation":
      locationReply?(nil)
      locationReply = result
      manager?.requestLocation()
    case "configure":
      if let config = call.arguments as? [String: Any],
        let data = try? JSONSerialization.data(withJSONObject: config)
      {
        Self.save(data)
      } else {
        Self.save(nil)
      }
      watch()
      result(nil)
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  private func answerAccess() {
    guard let reply = accessReply else { return }
    accessReply = nil
    // "While using" is not enough: iOS would not wake the app at the circle.
    reply(manager?.authorizationStatus == .authorizedAlways)
  }

  func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
    answerAccess()
    watch()
  }

  func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
    guard let reply = locationReply, let location = locations.last else { return }
    locationReply = nil
    reply([
      "latitude": location.coordinate.latitude,
      "longitude": location.coordinate.longitude,
    ])
  }

  func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
    locationReply?(nil)
    locationReply = nil
  }

  /// Watches the circle around home, or stops without settings.
  private func watch() {
    guard let manager = manager else { return }
    let watched = manager.monitoredRegions.first { $0.identifier == Self.region }
    func stop() {
      if let watched = watched { manager.stopMonitoring(for: watched) }
    }
    guard let config = Self.load(),
      let latitude = config["latitude"] as? Double,
      let longitude = config["longitude"] as? Double,
      let radius = config["radius"] as? Double,
      CLLocationManager.isMonitoringAvailable(for: CLCircularRegion.self)
    else {
      stop()
      return
    }
    let region = CLCircularRegion(
      center: CLLocationCoordinate2D(latitude: latitude, longitude: longitude),
      radius: min(radius, manager.maximumRegionMonitoringDistance),
      identifier: Self.region)
    region.notifyOnEntry = true
    region.notifyOnExit = true
    if let same = watched as? CLCircularRegion, same.radius == region.radius,
      same.center.latitude == latitude, same.center.longitude == longitude
    {
      // Set again on each launch, it could miss the crossing that woke us.
      return
    }
    stop()
    manager.startMonitoring(for: region)
  }

  func locationManager(_ manager: CLLocationManager, didEnterRegion region: CLRegion) {
    if region.identifier == Self.region { cross(entering: true) }
  }

  func locationManager(_ manager: CLLocationManager, didExitRegion region: CLRegion) {
    if region.identifier == Self.region { cross(entering: false) }
  }

  /// The phone crossed the circle: tells the bridge.
  private func cross(entering: Bool) {
    guard let config = Self.load(),
      let host = config["host"] as? String,
      let key = config["key"] as? String,
      let sensor = config["sensor"] as? String,
      let fingerprint = config["fingerprint"] as? String
    else { return }
    pinned = (fingerprint.lowercased(), (config["bridgeId"] as? String ?? "").lowercased())
    let offOnLeave = config["offOnLeave"] as? Bool ?? true
    let hall = config["hallGroup"] as? String
    var task = UIBackgroundTaskIdentifier.invalid
    task = UIApplication.shared.beginBackgroundTask {
      UIApplication.shared.endBackgroundTask(task)
    }
    let started = task
    let session = URLSession(configuration: .ephemeral, delegate: self, delegateQueue: nil)
    Task { @MainActor in
      defer {
        session.invalidateAndCancel()
        UIApplication.shared.endBackgroundTask(started)
      }
      func call(_ method: String, _ path: String, _ body: String? = nil) async -> Data? {
        guard let url = URL(string: "https://\(host)/api/\(key)\(path)") else { return nil }
        var request = URLRequest(url: url, timeoutInterval: 4)
        request.httpMethod = method
        if let body = body {
          request.setValue("application/json", forHTTPHeaderField: "Content-Type")
          request.httpBody = body.data(using: .utf8)
        }
        guard let (data, response) = try? await session.data(for: request),
          let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode)
        else { return nil }
        return data
      }
      // The home Wi-Fi may take a moment: iOS gives about half a minute.
      var told = false
      for attempt in 0..<4 where !told {
        if attempt > 0 { try? await Task.sleep(nanoseconds: 3_000_000_000) }
        told =
          await call("PUT", "/sensors/\(sensor)/state", "{\"presence\":\(entering)}") != nil
      }
      guard told else { return }
      guard let data = await call("GET", "/sensors"),
        let sensors = try? JSONSerialization.jsonObject(with: data) as? [String: Any]
      else { return }
      func state(_ value: Any) -> [String: Any]? {
        (value as? [String: Any])?["state"] as? [String: Any]
      }
      if !entering {
        guard offOnLeave else { return }
        let someoneHome = sensors.contains { id, value in
          guard id != sensor, let entry = value as? [String: Any] else { return false }
          let type = entry["type"] as? String
          let counts =
            type == "Geofence"
            || (type == "CLIPPresence" && entry["modelid"] as? String == "LumiFXPresence")
          return counts && state(value)?["presence"] as? Bool == true
        }
        if !someoneHome {
          _ = await call("PUT", "/groups/0/action", "{\"on\":false,\"transitiontime\":20}")
        }
      } else if let hall = hall, !hall.isEmpty {
        let dark = sensors.values.contains { value in
          (value as? [String: Any])?["type"] as? String == "Daylight"
            && state(value)?["daylight"] as? Bool == false
        }
        if dark {
          _ = await call(
            "PUT", "/groups/\(hall)/action", "{\"on\":true,\"bri\":180,\"ct\":366}")
        }
      }
    }
  }

  /// Trusts only the bridge with the pinned certificate, as the app does.
  func urlSession(
    _ session: URLSession, didReceive challenge: URLAuthenticationChallenge,
    completionHandler: @escaping (URLSession.AuthChallengeDisposition, URLCredential?) -> Void
  ) {
    guard challenge.protectionSpace.authenticationMethod == NSURLAuthenticationMethodServerTrust,
      let trust = challenge.protectionSpace.serverTrust,
      let pinned = pinned,
      let chain = SecTrustCopyCertificateChain(trust) as? [SecCertificate],
      let leaf = chain.first
    else {
      completionHandler(.cancelAuthenticationChallenge, nil)
      return
    }
    let digest = SHA256.hash(data: SecCertificateCopyData(leaf) as Data)
      .map { String(format: "%02x", $0) }.joined()
    let subject = (SecCertificateCopySubjectSummary(leaf) as String? ?? "").lowercased()
    if digest == pinned.fingerprint
      && (pinned.bridgeId.isEmpty || subject.contains(pinned.bridgeId))
    {
      completionHandler(.useCredential, URLCredential(trust: trust))
    } else {
      completionHandler(.cancelAuthenticationChallenge, nil)
    }
  }

  // The settings hold the bridge key: kept in the keychain.
  private static func save(_ data: Data?) {
    let query: [String: Any] = [
      kSecClass as String: kSecClassGenericPassword,
      kSecAttrService as String: service,
    ]
    SecItemDelete(query as CFDictionary)
    guard let data = data else { return }
    var item = query
    item[kSecValueData as String] = data
    item[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
    SecItemAdd(item as CFDictionary, nil)
  }

  private static func load() -> [String: Any]? {
    let query: [String: Any] = [
      kSecClass as String: kSecClassGenericPassword,
      kSecAttrService as String: service,
      kSecReturnData as String: true,
      kSecMatchLimit as String: kSecMatchLimitOne,
    ]
    var found: CFTypeRef?
    guard SecItemCopyMatching(query as CFDictionary, &found) == errSecSuccess,
      let data = found as? Data
    else { return nil }
    return try? JSONSerialization.jsonObject(with: data) as? [String: Any]
  }
}
