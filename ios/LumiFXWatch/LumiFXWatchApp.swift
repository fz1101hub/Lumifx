// LumiFX on the Apple Watch: the favourites, Stop and bedtime. The iPhone
// moves the lights. Added to the project by tool/add_ios_targets.rb (see
// docs/WATCH.md).
import SwiftUI

@main
struct LumiFXWatchApp: App {
  @StateObject private var phone = Phone()

  var body: some Scene {
    WindowGroup { WatchView(phone: phone) }
  }
}

struct WatchView: View {
  @ObservedObject var phone: Phone

  var body: some View {
    List {
      if let answer = phone.answer {
        Text(message(answer)).font(.footnote)
      }
      Button(role: .destructive) {
        phone.open("lumifx://app/stop")
      } label: {
        Label("Stop", systemImage: "stop.fill")
      }
      Button {
        phone.open("lumifx://app/bedtime")
      } label: {
        Label("Bedtime", systemImage: "moon.zzz.fill")
      }
      Section("Favourites") {
        if phone.favourites.isEmpty {
          Text("Star effects in LumiFX on your iPhone to see them here.")
            .font(.footnote)
        }
        ForEach(phone.favourites) { effect in
          Button(effect.name) { phone.open(effect.link) }
            .shadow(radius: 2)
            .listRowBackground(
              LinearGradient(
                colors: effect.colors.map { Color(argb: $0).opacity(0.7) },
                startPoint: .leading, endPoint: .trailing
              )
              .clipShape(RoundedRectangle(cornerRadius: 9)))
        }
      }
    }
    .disabled(phone.busy)
    .navigationTitle("LumiFX")
  }

  private func message(_ answer: Phone.Answer) -> LocalizedStringKey {
    switch answer {
    case .done: return "Done"
    case .onPhone: return "Open LumiFX on your iPhone: it goes on there."
    case .outOfReach: return "Your iPhone is out of reach, or LumiFX is not on it."
    }
  }
}

extension Color {
  fileprivate init(argb: Int64) {
    self.init(
      .sRGB,
      red: Double((argb >> 16) & 0xFF) / 255,
      green: Double((argb >> 8) & 0xFF) / 255,
      blue: Double(argb & 0xFF) / 255
    )
  }
}
