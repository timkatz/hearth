import SwiftUI

/// First run: where is the Hearth server?
struct SetupView: View {
    @Environment(AppModel.self) private var model
    @State private var address = ""
    @State private var busy = false

    var body: some View {
        ZStack {
            Wallpaper(tint: .named("midnight"), pattern: "aurora").ignoresSafeArea()
            VStack(spacing: 36) {
                Text("Hearth")
                    .font(.system(size: 96, weight: .bold, design: .rounded))
                Text("Enter the address of your Hearth server.")
                    .font(.title3)
                    .foregroundStyle(.secondary)
                TextField("hearth.example.ts.net", text: $address)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .keyboardType(.URL)
                    .frame(width: 900)
                Button(busy ? "Connecting…" : "Connect") {
                    busy = true
                    Task {
                        _ = await model.connect(to: address)
                        busy = false
                    }
                }
                .disabled(busy || address.trimmingCharacters(in: .whitespaces).isEmpty)
                Button("Try the demo") {
                    Task { await model.startDemo() }
                }
                if let problem = model.problem {
                    Text(problem)
                        .font(.callout)
                        .foregroundStyle(.orange)
                }
            }
        }
        .onAppear { address = model.savedAddress }
    }
}
