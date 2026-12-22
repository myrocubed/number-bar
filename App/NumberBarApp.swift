import SwiftUI

@main
struct NumberBarApp: App {
    var body: some Scene {
        WindowGroup { SetupView() }
    }
}

struct SetupView: View {
    @Environment(\.openURL) private var openURL
    @State private var text = ""

    var body: some View {
        NavigationStack {
            Form {
                Section("Turn it on") {
                    Text("Open Settings, tap Keyboards, then switch on Number Bar.")
                    Button("Open Settings") {
                        if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
                    }
                }
                Section {
                    TextField("Type here", text: $text, axis: .vertical)
                        .lineLimit(3...8)
                } header: {
                    Text("Try it")
                } footer: {
                    Text("Hold the globe key and pick Number Bar.")
                }
                Section("Good to know") {
                    Text("Hold space and slide to move the cursor.")
                    Text("Double-tap shift for caps lock.")
                    Text("Nothing you type is saved or sent anywhere. The keyboard doesn't ask for Full Access.")
                    Text("iOS always uses its own keyboard for passwords.")
                }
            }
            .navigationTitle("Number Bar")
        }
    }
}
