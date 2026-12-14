// SettingsView.swift
// Account screen (Figma "Account (full scroll)", 510:4788), opened from the round profile button.
// Grouped white cards on the cream page: profile, Your garden, Reminders, Help, Sign out, Delete account.
// Rows follow the Figma prototype links where the screen exists; rows whose screen isn't built yet say "Soon".
// Sharing leaf photos stays opt-in and off by default (07_Project_Memory/Kyari_data_sharing_optin.md);
// its switch now lives on the Privacy Policy page.
import SwiftUI

/// The Account sheet. Kept under the old name so the app shell doesn't change.
typealias SettingsView = AccountView

struct AccountView: View {
    var onSignOut: () -> Void
    @Environment(Garden.self) private var garden
    @Environment(SpaceStore.self) private var spaces
    @Environment(ShellModel.self) private var shell
    @Environment(SavedPlants.self) private var saved
    @Environment(\.dismiss) private var dismiss

    @AppStorage("signInMethod") private var signInMethod = "Apple"
    @AppStorage("userCity") private var city = ""
    @AppStorage(CareReminders.enabledKey) private var remindersOn = false
    @AppStorage(CareReminders.minutesKey) private var reminderMinutes = CareReminders.defaultMinutes
    @State private var confirmDelete = false
    @State private var notificationsBlocked = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Account").font(.heading(32)).foregroundStyle(Color.kInk).padding(.leading, 4)
                    profile
                    yourGarden
                    reminders
                    help
                    signOut
                    deleteAccount
                    #if DEBUG
                    testing
                    #endif
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 30)
            }
            .background(Color.kBackground)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }.fontWeight(.semibold).foregroundStyle(Color.kGreen)
                }
            }
            .confirmationDialog("Delete your account?", isPresented: $confirmDelete, titleVisibility: .visible) {
                Button("Delete account", role: .destructive, action: deleteEverything)
            } message: {
                Text("This removes your plants, spaces, saved plants, leaf check reports and settings from this phone. It can't be undone.")
            }
        }
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
        .presentationCornerRadius(32)
    }

    // MARK: Profile

    /// Figma "Me": green initial circle, name, how they signed in. The app doesn't know the user's name yet.
    private var profile: some View {
        HStack(spacing: 14) {
            Text("K")
                .font(.system(size: 24, weight: .heavy, design: .rounded))
                .foregroundStyle(Color.kGreen)
                .frame(width: 52, height: 52)
                .background(Color(hex: 0xDBEDD1), in: Circle())
            VStack(alignment: .leading, spacing: 2) {
                Text("Kyari gardener").font(.system(size: 18, weight: .semibold)).foregroundStyle(Color.kInk)
                Text("Signed in with \(signInMethod)").font(.system(size: 13)).foregroundStyle(AccountStyle.grey)
            }
            Spacer()
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .background(.white, in: RoundedRectangle(cornerRadius: 14))
    }

    // MARK: Your garden

    private var yourGarden: some View {
        AccountGroup(label: "YOUR GARDEN") {
            NavigationLink { SpacesListView() } label: {
                AccountRow(title: "Spaces", value: "\(spaces.spaces.count)")
            }
            AccountDivider()
            // Figma: Plants opens My Garden.
            Button { dismiss(); shell.tab = .garden } label: {
                AccountRow(title: "Plants", value: "\(garden.plants.count)")
            }
            AccountDivider()
            NavigationLink { SavedPlantsView() } label: {
                AccountRow(title: "Saved plants", value: "\(saved.items.count)")
            }
            AccountDivider()
            NavigationLink { LocationView() } label: {
                AccountRow(title: "Location", subtitle: "Used for sun hours and weather",
                           value: city.isEmpty ? "Not set" : city)
            }
        }
    }

    // MARK: Reminders

    private var reminders: some View {
        AccountGroup(label: "REMINDERS",
                     footer: notificationsBlocked ? "Notifications are off for Kyari. Turn them on in the iPhone Settings app." : nil) {
            HStack(spacing: 10) {
                NavigationLink { ReminderTimeView() } label: {
                    VStack(alignment: .leading, spacing: 1) {
                        Text("Care reminders").font(.system(size: 16)).foregroundStyle(Color.kInk)
                        Text("Watering, at \(ReminderTimeView.label(reminderMinutes))")
                            .font(.system(size: 13)).foregroundStyle(AccountStyle.grey)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                Toggle("", isOn: $remindersOn).labelsHidden().tint(Color(hex: 0x34C759))
            }
            .padding(.leading, 16).padding(.trailing, 14).padding(.vertical, 9)
            AccountDivider()
            // No weather data in the app yet (on-device only), so this switch is shown but can't be turned on.
            HStack(spacing: 10) {
                VStack(alignment: .leading, spacing: 1) {
                    Text("Weather alerts").font(.system(size: 16)).foregroundStyle(Color.kInk)
                    Text("Frost, heat and heavy rain · coming soon").font(.system(size: 13)).foregroundStyle(AccountStyle.grey)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                Toggle("", isOn: .constant(false)).labelsHidden().disabled(true)
            }
            .padding(.leading, 16).padding(.trailing, 14).padding(.vertical, 9)
            .opacity(0.6)
        }
        .onChange(of: remindersOn) { _, on in Task { await remindersChanged(on) } }
    }

    private func remindersChanged(_ on: Bool) async {
        if on, !(await CareReminders.requestPermission()) {
            remindersOn = false
            notificationsBlocked = true
            return
        }
        notificationsBlocked = false
        await CareReminders.reschedule(plants: garden.plants, enabled: on, minutes: reminderMinutes)
    }

    // MARK: Help

    private var help: some View {
        AccountGroup(label: "HELP") {
            AccountRow(title: "Report a problem", value: "Soon", chevron: false, dimmed: true)
            AccountDivider()
            AccountRow(title: "Send feedback", value: "Soon", chevron: false, dimmed: true)
            AccountDivider()
            NavigationLink { PrivacyView() } label: { AccountRow(title: "Privacy Policy") }
        }
    }

    // MARK: Sign out / delete

    private var signOut: some View {
        Button(action: onSignOut) {
            Text("Sign out").font(.system(size: 16)).foregroundStyle(Color(hex: 0xD63329))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 13)
                .background(.white, in: RoundedRectangle(cornerRadius: 14))
        }
        .buttonStyle(.plain)
        .padding(.top, 8)
    }

    private var deleteAccount: some View {
        Button("Delete account") { confirmDelete = true }
            .font(.system(size: 14)).foregroundStyle(AccountStyle.grey)
            .frame(maxWidth: .infinity)
            .padding(.top, 4)
    }

    /// Everything Kyari keeps on this phone: garden, spaces, leaf reports, reminders and settings.
    private func deleteEverything() {
        garden.removeAll()
        spaces.removeAll()
        saved.removeAll()
        try? FileManager.default.removeItem(at: DiagnosisHistory.defaultFileURL)
        Task { await CareReminders.reschedule(plants: [], enabled: false, minutes: reminderMinutes) }
        for key in ["signInMethod", "userCity", CareReminders.enabledKey, CareReminders.minutesKey,
                    "shareAnonymousPhotos", "askFirstPlant"] {
            UserDefaults.standard.removeObject(forKey: key)
        }
        onSignOut()
    }

    #if DEBUG
    private var testing: some View {
        AccountGroup(label: "TESTING", footer: "Debug builds only. The demo garden is not saved.") {
            Button { garden.loadDemo() } label: { AccountRow(title: "Load demo garden (Figma story)", chevron: false) }
            AccountDivider()
            Button {
                garden.removeAll()
                spaces.removeAll()
                onSignOut()
            } label: { AccountRow(title: "Start as a new user", chevron: false) }
        }
        .padding(.top, 12)
    }
    #endif
}

// MARK: - Building blocks (Figma rows and groups)

enum AccountStyle {
    static let grey = Color(hex: 0x737069)
    static let divider = Color(hex: 0xE5E3DB)
}

/// Hairline between two rows of a group (iOS 17 has no API to add them automatically).
struct AccountDivider: View {
    var body: some View { Rectangle().fill(AccountStyle.divider).frame(height: 1) }
}

/// Grey uppercase label, then a white rounded card. Put an AccountDivider between rows.
struct AccountGroup<Content: View>: View {
    let label: String
    var footer: String? = nil
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(label)
                .font(.system(size: 12)).tracking(0.48)
                .foregroundStyle(AccountStyle.grey)
                .padding(.leading, 16).padding(.top, 8)
            VStack(spacing: 0) { content }
            .background(.white, in: RoundedRectangle(cornerRadius: 14))
            .clipShape(RoundedRectangle(cornerRadius: 14))
            if let footer {
                Text(footer).font(.system(size: 13)).foregroundStyle(AccountStyle.grey).padding(.horizontal, 16)
            }
        }
    }
}

/// One row: title (and optional grey second line), grey value on the right, chevron.
struct AccountRow: View {
    let title: String
    var subtitle: String? = nil
    var value: String? = nil
    var chevron = true
    var dimmed = false

    var body: some View {
        HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 1) {
                Text(title).font(.system(size: 16)).foregroundStyle(Color.kInk)
                if let subtitle {
                    Text(subtitle).font(.system(size: 13)).foregroundStyle(AccountStyle.grey)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            if let value { Text(value).font(.system(size: 16)).foregroundStyle(AccountStyle.grey) }
            if chevron {
                Image(systemName: "chevron.right").font(.system(size: 14, weight: .semibold)).foregroundStyle(Color(hex: 0xC4C2BB))
            }
        }
        .padding(.leading, 16).padding(.trailing, 14)
        .padding(.vertical, subtitle == nil ? 13 : 9)
        .contentShape(Rectangle())
        .opacity(dimmed ? 0.55 : 1)
    }
}

// MARK: - Sub-screens

/// Your spaces with how many plants each has and its sun (Figma "Your spaces" content).
struct SpacesListView: View {
    @Environment(SpaceStore.self) private var spaces
    @Environment(Garden.self) private var garden

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 8) {
                if spaces.spaces.isEmpty {
                    Text("No spaces yet. Add one when you add a plant.")
                        .font(.system(size: 15)).foregroundStyle(AccountStyle.grey).padding(.top, 12)
                } else {
                    AccountGroup(label: "YOUR SPACES") {
                        ForEach(spaces.spaces) { space in
                            if space.id != spaces.spaces.first?.id { AccountDivider() }
                            let count = garden.plants.filter { $0.space == space.name }.count
                            AccountRow(title: space.name,
                                       subtitle: "\(count) plant\(count == 1 ? "" : "s"), \(space.lightSummary.lowercased())",
                                       chevron: false)
                        }
                    }
                }
            }
            .padding(.horizontal, 16)
        }
        .background(Color.kBackground)
        .navigationTitle("Spaces")
    }
}

/// City used for sun hours and weather (Figma 519:4879). Saved on the phone only.
struct LocationView: View {
    @AppStorage("userCity") private var city = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            AccountGroup(label: "YOUR CITY", footer: "Used for sun hours and weather. It stays on this phone.") {
                TextField("e.g. Dehradun", text: $city)
                    .textInputAutocapitalization(.words)
                    .padding(.horizontal, 16).padding(.vertical, 13)
            }
            Spacer()
        }
        .padding(.horizontal, 16)
        .background(Color.kBackground)
        .navigationTitle("Location")
    }
}

/// What time the watering reminder comes (Figma "Reminder time", 518:4857).
struct ReminderTimeView: View {
    @Environment(Garden.self) private var garden
    @AppStorage(CareReminders.enabledKey) private var remindersOn = false
    @AppStorage(CareReminders.minutesKey) private var minutes = CareReminders.defaultMinutes

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            AccountGroup(label: "REMIND ME AT",
                         footer: "You get one reminder on the day a plant needs water, based on how often it needs it.") {
                DatePicker("Time", selection: timeBinding, displayedComponents: .hourAndMinute)
                    .datePickerStyle(.wheel)
                    .labelsHidden()
                    .frame(maxWidth: .infinity)
            }
            Spacer()
        }
        .padding(.horizontal, 16)
        .background(Color.kBackground)
        .navigationTitle("Reminder time")
        .onChange(of: minutes) { _, m in
            Task { await CareReminders.reschedule(plants: garden.plants, enabled: remindersOn, minutes: m) }
        }
    }

    private var timeBinding: Binding<Date> {
        Binding {
            Calendar.current.date(bySettingHour: minutes / 60, minute: minutes % 60, second: 0, of: .now) ?? .now
        } set: { date in
            let c = Calendar.current.dateComponents([.hour, .minute], from: date)
            minutes = (c.hour ?? 8) * 60 + (c.minute ?? 0)
        }
    }

    /// "8:00 AM" style label for the Account row.
    static func label(_ minutes: Int) -> String {
        let date = Calendar.current.date(bySettingHour: minutes / 60, minute: minutes % 60, second: 0, of: .now) ?? .now
        return date.formatted(date: .omitted, time: .shortened)
    }
}

/// Privacy Policy (Figma 525:4927): what stays on the phone, plus the opt-in photo sharing switch.
struct PrivacyView: View {
    /// Off by default: sharing is opt-in (07_Project_Memory/Kyari_data_sharing_optin.md).
    @AppStorage("shareAnonymousPhotos") private var share = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 8) {
                AccountGroup(label: "WHAT STAYS ON YOUR PHONE") {
                    Text("Your plants, spaces, care reminders and leaf check reports are saved only on this phone. The leaf check runs on the phone. Nothing is shared unless you turn on sharing below.")
                        .font(.system(size: 15)).foregroundStyle(Color.kInk)
                        .padding(16)
                }
                AccountGroup(label: "DATA SHARING",
                             footer: "Off unless you turn it on. If on, leaf photos are shared without location data (EXIF removed). You can delete them at any time.") {
                    Toggle("Help improve Kyari", isOn: $share)
                        .tint(Color(hex: 0x34C759))
                        .padding(.horizontal, 16).padding(.vertical, 9)
                }
            }
            .padding(.horizontal, 16)
        }
        .background(Color.kBackground)
        .navigationTitle("Privacy Policy")
    }
}

#Preview {
    AccountView(onSignOut: {}).previewEnvironment()
}
