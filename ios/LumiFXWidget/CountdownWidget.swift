// The next day waited for: its picture and the sleeps left, on the home
// screen and, from iOS 16, on the lock screen. The days and their pictures
// come from the app through the app group (AppDelegate.swift, WidgetData);
// the sleeps are counted here, one entry per midnight, as the app may not
// be opened until the day comes.
import SwiftUI
import UIKit
import WidgetKit

private let appGroup = "group.com.lumifx.lumifx"
private let home = URL(string: "lumifx://app/go/countdowns")!

struct WaitedDay: Decodable {
  let id: String
  let name: String
  let date: String
  let link: String

  /// Sleeps from `today`, in the calendar of the phone; nil for a date
  /// that is not one.
  func sleeps(from today: Date) -> Int? {
    let parts = date.split(separator: "-").compactMap { Int($0) }
    guard parts.count == 3 else { return nil }
    var utc = Calendar(identifier: .gregorian)
    utc.timeZone = TimeZone(identifier: "UTC")!
    // The date the wall shows, whatever the clocks do in between.
    var gregorian = Calendar(identifier: .gregorian)
    gregorian.timeZone = .current
    let now = gregorian.dateComponents([.year, .month, .day], from: today)
    guard
      let from = utc.date(from: now),
      let to = utc.date(
        from: DateComponents(year: parts[0], month: parts[1], day: parts[2]))
    else { return nil }
    return utc.dateComponents([.day], from: from, to: to).day
  }

  /// Written by the app under the same name (WidgetData.picture).
  var picture: UIImage? {
    let safe = String(
      id.map { $0.isASCII && ($0.isLetter || $0.isNumber) || $0 == "-" ? $0 : "_" })
    return FileManager.default
      .containerURL(forSecurityApplicationGroupIdentifier: appGroup)
      .flatMap {
        UIImage(
          contentsOfFile: $0.appendingPathComponent("countdowns/\(safe).png").path)
      }
  }
}

struct WaitedDays: Decodable {
  let empty: String
  let one: String
  let other: String
  let today: String
  let countdowns: [WaitedDay]

  static let placeholder = WaitedDays(
    empty: "Add a special day in LumiFX to count the sleeps here.",
    one: "sleep", other: "sleeps", today: "Today!", countdowns: [])

  static func load() -> WaitedDays {
    guard
      let defaults = UserDefaults(suiteName: appGroup),
      let json = defaults.string(forKey: "countdowns"),
      let data = json.data(using: .utf8),
      let days = try? JSONDecoder().decode(WaitedDays.self, from: data)
    else { return placeholder }
    return days
  }

  /// The first day not past yet at `date`, and the sleeps until it.
  func next(at date: Date) -> (day: WaitedDay, sleeps: Int)? {
    countdowns
      .compactMap { day in day.sleeps(from: date).map { (day: day, sleeps: $0) } }
      .filter { $0.sleeps >= 0 }
      .min { $0.sleeps < $1.sleeps }
  }

  func words(for sleeps: Int) -> String {
    sleeps == 0 ? today : sleeps == 1 ? one : other
  }
}

struct CountdownEntry: TimelineEntry {
  let date: Date
  let days: WaitedDays
}

struct CountdownProvider: TimelineProvider {
  func placeholder(in context: Context) -> CountdownEntry {
    CountdownEntry(date: Date(), days: .placeholder)
  }

  func getSnapshot(in context: Context, completion: @escaping (CountdownEntry) -> Void) {
    completion(CountdownEntry(date: Date(), days: .load()))
  }

  /// Now, and the midnights of the next two weeks; then again.
  func getTimeline(
    in context: Context, completion: @escaping (Timeline<CountdownEntry>) -> Void
  ) {
    let days = WaitedDays.load()
    let now = Date()
    let today = Calendar.current.startOfDay(for: now)
    let midnights = (1...14).compactMap {
      Calendar.current.date(byAdding: .day, value: $0, to: today)
    }
    completion(
      Timeline(
        entries: ([now] + midnights).map { CountdownEntry(date: $0, days: days) },
        policy: .atEnd))
  }
}

private let lamp = Color(.sRGB, red: 1, green: 0.79, blue: 0.42)
private let paper = Color(.sRGB, red: 0.965, green: 0.945, blue: 0.906)
private let night = Color(.sRGB, red: 0.03, green: 0.05, blue: 0.1)

/// The picture behind the words of the home-screen widget.
struct CountdownPicture: View {
  let entry: CountdownEntry

  var body: some View {
    ZStack {
      night
      if let picture = entry.days.next(at: entry.date)?.day.picture {
        // Sized by the widget, not by the picture.
        Color.clear.overlay(
          Image(uiImage: picture).resizable().aspectRatio(contentMode: .fill)
        ).clipped()
        LinearGradient(
          stops: [
            .init(color: night.opacity(0), location: 0.25),
            .init(color: night.opacity(0.65), location: 0.6),
            .init(color: night.opacity(0.95), location: 1),
          ],
          startPoint: .top, endPoint: .bottom)
      }
    }
  }
}

struct CountdownHomeView: View {
  let entry: CountdownEntry

  var body: some View {
    if let (day, sleeps) = entry.days.next(at: entry.date) {
      VStack(alignment: .leading, spacing: 0) {
        Spacer(minLength: 0)
        HStack(alignment: .firstTextBaseline, spacing: 6) {
          Text(sleeps == 0 ? "★" : "\(sleeps)")
            .font(.system(size: 46, weight: .bold, design: .rounded))
          Text(entry.days.words(for: sleeps)).font(.headline)
        }
        .foregroundColor(lamp)
        .lineLimit(1)
        .minimumScaleFactor(0.6)
        Text(day.name)
          .font(.subheadline.bold())
          .foregroundColor(paper)
          .lineLimit(2)
          .minimumScaleFactor(0.8)
      }
      .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading)
      .accessibilityElement(children: .combine)
      .widgetURL(URL(string: day.link) ?? home)
    } else {
      Text(entry.days.empty)
        .font(.caption)
        .foregroundColor(paper)
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .widgetURL(home)
    }
  }
}

/// On the lock screen, in the one colour it allows.
@available(iOS 16.0, *)
struct CountdownLockView: View {
  let entry: CountdownEntry

  var body: some View {
    if let (day, sleeps) = entry.days.next(at: entry.date) {
      HStack(spacing: 8) {
        Text(sleeps == 0 ? "★" : "\(sleeps)")
          .font(.system(size: 40, weight: .bold, design: .rounded))
          .minimumScaleFactor(0.5)
          .lineLimit(1)
        VStack(alignment: .leading, spacing: 0) {
          Text(entry.days.words(for: sleeps)).font(.headline).lineLimit(1)
          Text(day.name).font(.caption).lineLimit(2)
        }
      }
      .frame(maxWidth: .infinity, alignment: .leading)
      .accessibilityElement(children: .combine)
      .widgetURL(URL(string: day.link) ?? home)
    } else {
      Text(entry.days.empty).font(.caption2).widgetURL(home)
    }
  }
}

struct CountdownView: View {
  @Environment(\.widgetFamily) private var family
  let entry: CountdownEntry

  var body: some View {
    if #available(iOS 16.0, *), family == .accessoryRectangular {
      if #available(iOS 17.0, *) {
        CountdownLockView(entry: entry).containerBackground(.clear, for: .widget)
      } else {
        CountdownLockView(entry: entry)
      }
    } else if #available(iOS 17.0, *) {
      CountdownHomeView(entry: entry)
        .containerBackground(for: .widget) { CountdownPicture(entry: entry) }
    } else {
      CountdownHomeView(entry: entry)
        .padding(14)
        .background(CountdownPicture(entry: entry))
    }
  }
}

struct CountdownWidget: Widget {
  private var families: [WidgetFamily] {
    if #available(iOS 16.0, *) {
      return [.systemSmall, .systemMedium, .accessoryRectangular]
    }
    return [.systemSmall, .systemMedium]
  }

  var body: some WidgetConfiguration {
    StaticConfiguration(kind: "LumiFXCountdown", provider: CountdownProvider()) { entry in
      CountdownView(entry: entry)
    }
    .configurationDisplayName("LumiFX: sleeps")
    .description("The sleeps left to the next big day, with its picture.")
    .supportedFamilies(families)
  }
}
