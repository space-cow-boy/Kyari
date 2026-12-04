// SettingsView.swift
// Account settings. Sharing photos is off until the user turns it on.
import SwiftUI

/// Settings, opened from the round profile button. A plain Form gives the standard iOS settings look.
struct SettingsView: View {
    var onSignOut: () -> Void
    /// Saved on the phone, and false by default: sharing is opt-in (07_Project_Memory/Kyari_data_sharing_optin.md).
    @AppStorage("shareAnonymousPhotos") private var share = false
    @Environment(Garden.self) private var garden
    @AppStorage("didShowFirstPlantQuestion") private var didShowFirstPlantQuestion = false

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Toggle("Help improve Kyari", isOn: $share)
                } header: {
                    Text("Data sharing")
                } footer: {
                    Text("Off unless you turn it on. If on, leaf photos are shared without location data (EXIF removed). You can delete them at any time.")
                }
                Section("About") {
                    LabeledContent("Version", value: "0.1 prototype")
                    LabeledContent("Models", value: "On-device, open-source")
                }
                #if DEBUG
                Section {
                    Button("Load demo garden (Figma story)") { garden.loadDemo() }
                    Button("Start as a new user", role: .destructive) {
                        garden.removeAll()
                        didShowFirstPlantQuestion = false   // the stage question shows again after sign-in
                    }
                } header: {
                    Text("Testing")
                } footer: {
                    Text("Debug builds only. The demo garden is not saved; a new user starts with no plants.")
                }
                #endif
                Section {
                    Button("Sign out", role: .destructive, action: onSignOut)
                }
            }
            .navigationTitle("Settings")
        }
    }
}

#Preview {
    SettingsView(onSignOut: {}).previewEnvironment()
}
