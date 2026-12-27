import Foundation
import WatchConnectivity
import WatchKit

/// An effect on the watch: a tap opens its link on the iPhone.
struct WatchEffect: Decodable, Identifiable {
  let id: String
  let name: String
  /// 0xAARRGGBB, more than an Int holds on most watches (32 bits).
  let colors: [Int64]
  let link: String
}

private struct WatchContent: Decodable {
  let effects: [WatchEffect]
}

/// The iPhone with LumiFX; the other end is WatchBridge in AppDelegate.swift.
final class Phone: NSObject, ObservableObject, WCSessionDelegate {
  enum Answer {
    /// The iPhone did it.
    case done
    /// LumiFX is asleep on the iPhone: it does it once opened.
    case onPhone
    case outOfReach
  }

  @Published private(set) var favourites: [WatchEffect] = []
  @Published private(set) var busy = false
  @Published private(set) var answer: Answer?

  override init() {
    super.init()
    WCSession.default.delegate = self
    WCSession.default.activate()
  }

  func open(_ link: String) {
    guard !busy else { return }
    busy = true
    answer = nil
    WKInterfaceDevice.current().play(.click)
    WCSession.default.sendMessage(
      ["open": link],
      replyHandler: { [weak self] reply in
        self?.finish(reply["done"] as? Bool == true ? .done : .onPhone)
      },
      errorHandler: { [weak self] _ in self?.finish(.outOfReach) })
  }

  private func finish(_ answer: Answer) {
    DispatchQueue.main.async {
      self.busy = false
      self.answer = answer
      DispatchQueue.main.asyncAfter(deadline: .now() + 5) { [weak self] in
        if self?.busy == false {
          self?.answer = nil
        }
      }
    }
  }

  /// The favourites as the iPhone last sent them, in its language.
  private func read(_ context: [String: Any]) {
    guard let json = context["content"] as? String,
      let content = try? JSONDecoder().decode(WatchContent.self, from: Data(json.utf8))
    else { return }
    DispatchQueue.main.async { self.favourites = content.effects }
  }

  func session(
    _ session: WCSession, activationDidCompleteWith state: WCSessionActivationState,
    error: Error?
  ) {
    read(session.receivedApplicationContext)
  }

  func session(_ session: WCSession, didReceiveApplicationContext context: [String: Any]) {
    read(context)
  }
}
