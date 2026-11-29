import SwiftUI

/// The home face: the wallpaper and a grid of tiles moved through with the remote.
struct HomeView: View {
    @Environment(AppModel.self) private var model
    let layout: BoardLayout
    let face: Face
    @FocusState private var focused: String?

    var body: some View {
        let tint = Tint.named(face.tint)
        ZStack {
            Wallpaper(tint: tint)
            TileGrid(columns: max(1, face.columns), minimumRows: max(1, face.rows), spacing: 28) {
                ForEach(face.widgets) { widget in
                    TileView(widget: widget, layout: layout, tint: tint)
                        .span(widget.w, widget.h)
                        .focused($focused, equals: widget.id)
                }
            }
            .padding(.horizontal, 70)
            .padding(.vertical, 56)
        }
        .onChange(of: focused) { model.touch() }
    }
}

/// A pane of glass that lifts and brightens under the remote's focus.
struct TileStyle: ButtonStyle {
    let lit: Bool
    let ink: Color

    func makeBody(configuration: Configuration) -> some View {
        Chrome(lit: lit, ink: ink, pressed: configuration.isPressed, label: configuration.label)
    }

    private struct Chrome<Label: View>: View {
        let lit: Bool
        let ink: Color
        let pressed: Bool
        let label: Label
        @Environment(\.isFocused) private var focused

        var body: some View {
            let shape = RoundedRectangle(cornerRadius: 36, style: .continuous)
            label
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .foregroundStyle(lit ? ink : .white)
                .background {
                    if lit {
                        shape.fill(LinearGradient(colors: [.white, Color(hex: 0xECECF2)], startPoint: .top, endPoint: .bottom))
                    } else {
                        shape.fill(.white.opacity(focused ? 0.26 : 0.13))
                    }
                }
                .clipShape(shape)
                .overlay {
                    shape.strokeBorder(
                        LinearGradient(colors: [.white.opacity(focused ? 1 : 0.55), .white.opacity(focused ? 0.7 : 0.12)], startPoint: .topLeading, endPoint: .bottomTrailing),
                        lineWidth: focused ? 4 : 1.5
                    )
                }
                .shadow(color: .black.opacity(focused ? 0.45 : 0.18), radius: focused ? 34 : 14, y: focused ? 22 : 8)
                .scaleEffect(pressed ? 0.97 : focused ? 1.06 : 1)
                .animation(.spring(duration: 0.28), value: focused)
                .animation(.spring(duration: 0.18), value: pressed)
        }
    }
}
