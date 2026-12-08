// KyariApp.swift
// Where the app starts. Shows the login first, then the three tabs.
import SwiftUI

/// `@main` tells iOS this is the app's entry point.
/// It owns the two shared data objects and hands them to every screen through the environment,
/// so no screen has to pass them along by hand.
@main
struct KyariApp: App {
    /// `@State` keeps these objects alive for the whole run of the app.
    @State private var store = PlantStore()   // care facts + plant pictures
    @State private var garden = Garden()      // the user's plants and today's tasks (empty for a new user)

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(store)
                .environment(garden)
        }
    }
}

/// Picks between the login screen, the first-time onboarding and the app.
struct RootView: View {
    /// `@AppStorage` saves these in UserDefaults, so they survive closing the app.
    @AppStorage("isUserSignedIn") private var isUserSignedIn = false
    @AppStorage("hasOnboarded") private var hasOnboarded = false

    var body: some View {
        if !isUserSignedIn {
            LoginView(onSignIn: { withAnimation { isUserSignedIn = true } })
        } else {
            // The closures below run when the user taps sign out or finishes onboarding.
            // `withAnimation` makes the swap between screens fade instead of jump.
            AppShell(showOnboarding: !hasOnboarded,
                     onOnboarded: { hasOnboarded = true },
                     onSignOut: { withAnimation { isUserSignedIn = false; hasOnboarded = false } })
        }
    }
}

/// The three tabs at the bottom. An enum keeps the list in one place, and `CaseIterable`
/// lets the tab bar loop over `AppTab.allCases` instead of writing each tab by hand.
enum AppTab: CaseIterable {
    case home, garden, diagnosis

    var title: String {
        switch self {
        case .home: "Home"
        case .garden: "My Garden"
        case .diagnosis: "Diagnosis"
        }
    }

    /// Image name in the asset catalog (exported from Figma).
    var icon: String {
        switch self {
        case .home: "tab_home"
        case .garden: "tab_garden"
        case .diagnosis: "tab_diagnosis"
        }
    }
}

/// What the app is showing right now: the selected tab, any open sheet, and an opened plant page.
/// `@Observable` makes SwiftUI redraw every view that reads one of these values when it changes.
@Observable
final class ShellModel {
    var tab: AppTab = .home
    var showProfile = false
    var careSheet: CareKind?      // non-nil = the Water / Soil / Health sheet is open
    var openPlant: GardenPlant?   // non-nil = the plant profile page is pushed on top
    var showAddSheet = false      // the small "Add a plant" sheet
    var addPlant: AddPlantRequest? // non-nil = the full-screen camera + identify flow is open

    /// Opens the add-a-plant flow straight away (camera first).
    func startAddingPlant(stage: StartStage? = nil) {
        addPlant = AddPlantRequest(stage: stage)
    }
}

/// Starts the add-a-plant flow. Its own type (not just a Bool) so it can carry the stage chosen
/// in onboarding, and `Identifiable` so `.fullScreenCover(item:)` can present it.
struct AddPlantRequest: Identifiable {
    let id = UUID()
    var stage: StartStage?
}

/// The app frame: the current tab's screen with the tab bar under it.
/// Everything sits in one NavigationStack so a plant page can slide in over the whole screen,
/// tab bar included, the way the Figma plant page looks.
struct AppShell: View {
    var showOnboarding = false
    var onOnboarded: () -> Void = {}
    var onSignOut: () -> Void
    @State private var shell = ShellModel()
    @Environment(Garden.self) private var garden

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // `Group` lets the switch return different views; they all get the same frame below.
                Group {
                    switch shell.tab {
                    case .home: HomeView()
                    case .garden: MyGardenView()
                    case .diagnosis: DiagnosisPlaceholder()
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)

                TabBar(selected: $shell.tab)
            }
            .background(Color.kBackground)
            // We draw our own headers, so the system navigation bar stays hidden.
            .toolbar(.hidden, for: .navigationBar)
            // When `openPlant` is set, push the plant page. Clearing it (the back button) pops it.
            .navigationDestination(item: $shell.openPlant) { plant in
                PlantInfoView(plant: plant)
            }
        }
        .environment(shell)
        .sheet(isPresented: $shell.showProfile) {
            SettingsView(onSignOut: onSignOut)
        }
        // "Add a plant" choices; picking "A plant I own" closes it and opens the camera flow.
        .sheet(isPresented: $shell.showAddSheet) {
            AddPlantSheet(onOwnPlant: {
                shell.showAddSheet = false
                shell.startAddingPlant()
            })
            .presentationDetents([.height(280)])
            .presentationDragIndicator(.visible)
        }
        // `fullScreenCover` is like a sheet but covers the whole screen (camera feels native this way).
        .fullScreenCover(item: $shell.addPlant) { request in
            AddPlantFlow(startStage: request.stage)
                .environment(shell)
        }
        // First sign-in on a new garden: ask the stage question, then go to the camera.
        .fullScreenCover(isPresented: .constant(showOnboarding && garden.isEmpty && shell.addPlant == nil)) {
            OnboardingView(onPick: { stage in
                onOnboarded()
                shell.startAddingPlant(stage: stage)
            }, onSkip: onOnboarded)
        }
        // `sheet(item:)` opens when careSheet gets a value and closes when it goes back to nil.
        .sheet(item: $shell.careSheet) { kind in
            CareSheet(kind: kind)
                .presentationDetents([.medium, .large])   // half height first, can be pulled up to full
                .presentationDragIndicator(.visible)      // the small grey handle at the top
                .presentationBackground(Color.kBackground)
        }
    }
}

/// White bar with a hairline on top; the selected tab sits in a lime pill (Figma "Tab bar").
struct TabBar: View {
    /// `@Binding` means the tab bar changes the parent's `tab` value directly.
    @Binding var selected: AppTab

    var body: some View {
        HStack(alignment: .top) {
            // `id: \.self` tells ForEach to tell the tabs apart by their own value.
            ForEach(AppTab.allCases, id: \.self) { tab in
                let isSelected = tab == selected
                Button { selected = tab } label: {
                    VStack(spacing: 2) {
                        // `.template` drops the icon's own colour so `foregroundStyle` can tint it.
                        Image(tab.icon).renderingMode(.template).resizable().frame(width: 26, height: 26)
                        Text(tab.title).font(.system(size: 12, weight: isSelected ? .bold : .semibold))
                    }
                    .foregroundStyle(isSelected ? Color.kGreen : Color.kInk)
                    .padding(.horizontal, 20)
                    .padding(.vertical, 7)
                    .background(isSelected ? Color.kLime : .clear, in: RoundedRectangle(cornerRadius: 22))
                }
                .buttonStyle(.plain)   // no default blue tint / highlight

                if tab != AppTab.allCases.last { Spacer(minLength: 0) }
            }
        }
        .padding(.horizontal, 26)
        .padding(.top, 8)
        .frame(maxWidth: .infinity)
        .background(.white)
        .overlay(alignment: .top) { Rectangle().fill(Color.kHairline).frame(height: 1) }
    }
}

/// Round profile button in the top-right corner of each tab. Opens settings.
struct ProfileButton: View {
    /// Reads the shared ShellModel that AppShell put into the environment.
    @Environment(ShellModel.self) private var shell

    var body: some View {
        Button { shell.showProfile = true } label: {
            Image("icon_profile").resizable().frame(width: 22, height: 22)
                .frame(width: 42, height: 42)
                .background(.white, in: Circle())
                .overlay(Circle().stroke(Color.kHairline))
        }
        .buttonStyle(.plain)
    }
}

/// Diagnosis is on hold until its redesign (Ishant, 30 Nov).
struct DiagnosisPlaceholder: View {
    var body: some View {
        VStack(spacing: 8) {
            Text("Diagnosis").font(.heading(34)).foregroundStyle(Color.kInk)
            Text("Coming soon").foregroundStyle(Color.kSubtle)
        }
    }
}

// MARK: - Previews

/// Screens read their data from the environment, so a preview has to provide it too.
/// `#if DEBUG` keeps this helper out of the App Store build.
#if DEBUG
extension View {
    func previewEnvironment() -> some View {
        self
            .environment(PlantStore())
            .environment(Garden.demo)
            .environment(ShellModel())
    }
}
#endif

#Preview("App, demo garden") {
    AppShell(onSignOut: {}).previewEnvironment()
}

#Preview("App, new user") {
    AppShell(showOnboarding: true, onSignOut: {})
        .environment(PlantStore())
        .environment(Garden())
        .environment(ShellModel())
}

#Preview("Tab bar") {
    TabBar(selected: .constant(.garden))   // `.constant` = a fixed value, fine for a preview
}
