import SwiftUI

/// The little the TV needs settings for: which server it talks to, and standby. Everything
/// about the layout is arranged in a browser.
struct SettingsView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(alignment: .leading, spacing: 34) {
            Text("Hearth")
                .font(.system(size: 64, weight: .bold, design: .rounded))
            VStack(alignment: .leading, spacing: 8) {
                Label(model.home.connected ? "Connected" : "Not connected", systemImage: "circle.fill")
                    .foregroundStyle(model.home.connected ? .green : .red)
                    .font(.system(size: 28, weight: .semibold))
                Text(model.api?.base.absoluteString ?? "")
                    .font(.system(size: 26))
                    .foregroundStyle(.secondary)
            }
            VStack(spacing: 16) {
                Button {
                    dismiss()
                    model.startStandby()
                } label: {
                    Label("Show the standby clock", systemImage: "moon.stars.fill").frame(maxWidth: .infinity)
                }
                Button {
                    Task { await model.refreshLayout() }
                    dismiss()
                } label: {
                    Label("Reload the layout", systemImage: "arrow.clockwise").frame(maxWidth: .infinity)
                }
                Button(role: .destructive) {
                    dismiss()
                    model.forgetServer()
                } label: {
                    Label("Use a different server", systemImage: "server.rack").frame(maxWidth: .infinity)
                }
            }
            .frame(width: 720)
            Text("Arrange tiles, wallpaper and standby in Hearth on a phone or computer. Changes appear here within half a minute.")
                .font(.system(size: 24))
                .foregroundStyle(.secondary)
                .frame(width: 720, alignment: .leading)
        }
        .padding(80)
    }
}
