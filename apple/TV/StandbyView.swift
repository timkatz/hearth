import SwiftUI

/// The clock shown when nobody is using the screen. Any press or swipe brings the home back.
struct StandbyView: View {
    @Environment(AppModel.self) private var model
    let layout: BoardLayout
    @FocusState private var hasFocus: Bool

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { moment in
            ZStack {
                RadialGradient(colors: [Color(hex: 0x1A2033), .black], center: .top, startRadius: 0, endRadius: 1300)
                VStack(spacing: 10) {
                    Text(Format.time(moment.date, hour24: layout.clock24 ?? false))
                        .font(.system(size: 330, weight: .semibold, design: .rounded))
                        .monospacedDigit()
                    Text(Format.longDate(moment.date))
                        .font(.system(size: 44, weight: .medium))
                        .foregroundStyle(.white.opacity(0.75))
                    if let weather = model.home.live(layout.context.weather) {
                        Label {
                            Text("\(Format.degrees(weather.attributes["temperature"])) \(Format.condition(weather.state))")
                        } icon: {
                            Image(systemName: Format.weatherSymbol(weather.state)).symbolRenderingMode(.multicolor)
                        }
                        .font(.system(size: 36, weight: .medium))
                        .foregroundStyle(.white.opacity(0.75))
                        .padding(.top, 26)
                    }
                }
                // Shift a little each minute so nothing burns into the panel.
                .offset(x: CGFloat((Calendar.current.component(.minute, from: moment.date) * 7) % 41 - 20),
                        y: CGFloat((Calendar.current.component(.minute, from: moment.date) * 5) % 31 - 15))
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .ignoresSafeArea()
        .focusable()
        .focused($hasFocus)
        .focusEffectDisabled()
        .onAppear { hasFocus = true }
        .onTapGesture { model.touch() }
        .onMoveCommand { _ in model.touch() }
        .onPlayPauseCommand { model.touch() }
    }
}
