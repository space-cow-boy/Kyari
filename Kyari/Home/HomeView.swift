// HomeView.swift
// Home tab: greeting, today's Care card and the Garden Moment (demo) or Plant journey (real garden).
// With no plants yet it shows Figma "Home / No plants yet" (14) instead.
import SwiftUI

/// The Home screen. Reads today's tasks from the shared Garden, so rows disappear as jobs get done.
struct HomeView: View {
    @Environment(Garden.self) private var garden
    @Environment(ShellModel.self) private var shell

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                header
                if garden.plants.isEmpty {
                    NoPlantsCard { shell.addPlant() }
                    HowItWorksCard()
                } else {
                    careCard
                    if garden.isDemo {
                        GardenMoment()
                    } else if let newest = garden.plants.last {
                        PlantJourneyCard(plant: newest) { shell.openPlant = newest }
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 24)
        }
        .scrollIndicators(.hidden)
        .background(Color.kBackground)
    }

    /// Greeting, weather line and the profile button.
    private var header: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 8) {
                // TimelineView re-runs its closure every minute, so the greeting changes
                // from "Good morning" to "Good afternoon" without reopening the app.
                TimelineView(.everyMinute) { context in
                    Text(greeting(for: context.date))
                        .font(.heading(34))
                        .foregroundStyle(Color.kInk)
                }
                // Fixed text: real weather needs a source we can use on-device (no third-party APIs).
                Text(garden.plants.isEmpty ? "Let's start your garden." : "Sunny and 22°C. Water early, before it gets warm.")
                    .font(.system(size: 15))
                    .foregroundStyle(Color.kSubtle)
            }
            Spacer(minLength: 16)
            ProfileButton()
        }
        .padding(.top, 12)
        .padding(.horizontal, 4)
    }

    /// Picks the greeting from the hour of the day.
    private func greeting(for date: Date) -> String {
        switch Calendar.current.component(.hour, from: date) {
        case 5..<12: "Good morning!"
        case 12..<17: "Good afternoon!"
        case 17..<21: "Good evening!"
        default: "Good night!"
        }
    }

    /// One row per kind of care that still has tasks today. A finished row disappears.
    private var careCard: some View {
        // Only the kinds (water / soil / health) that still have something to do.
        let kinds = CareKind.allCases.filter { !garden.tasks($0).isEmpty }

        let upcoming = Array(garden.upcoming().prefix(3))

        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Care").font(.heading(30)).foregroundStyle(Color.kInk)
                Spacer()
                if kinds.isEmpty { CaughtUpPill() }
            }
            .padding(.leading, 6)

            if kinds.isEmpty {
                if upcoming.isEmpty {
                    Text("Nothing to do today.")
                        .font(.system(size: 15))
                        .foregroundStyle(Color.kSubtle)
                        .padding(.leading, 6)
                        .padding(.vertical, 8)
                } else {
                    Text("Upcoming").font(.system(size: 14, weight: .semibold)).foregroundStyle(Color.kSubtle)
                        .padding(.leading, 6)
                    ForEach(upcoming) { item in
                        Button { shell.openPlant = item.plant } label: { UpcomingRow(item: item) }
                            .buttonStyle(.plain)
                    }
                }
            }

            ForEach(kinds) { kind in
                // Tapping a row sets careSheet; AppShell sees the change and opens that sheet.
                Button { shell.careSheet = kind } label: {
                    CareRow(kind: kind, tasks: garden.tasks(kind))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 14)
        .padding(.top, 18)
        .padding(.bottom, 14)
        .background(.white, in: RoundedRectangle(cornerRadius: 28, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 28, style: .continuous).stroke(Color.kHairline))
    }
}

/// One Care row: icon and title on the left, the first two plants on the right, "+N more" for the rest.
struct CareRow: View {
    let kind: CareKind
    let tasks: [CareTask]
    private let visible = 2   // how many plant photos fit before we switch to "+N more"

    var body: some View {
        VStack(spacing: 10) {
            HStack(spacing: 0) {
                HStack(spacing: 12) {
                    Image(kind.icon).resizable().frame(width: 50, height: 50)
                    Text(kind.title).font(.system(size: 18, weight: .bold)).foregroundStyle(Color.kInk)
                }
                .frame(width: 150, alignment: .leading)

                Rectangle().fill(Color.kHairline).frame(width: 1, height: 64)

                HStack(alignment: .top, spacing: 8) {
                    // `prefix` takes just the first few tasks.
                    ForEach(tasks.prefix(visible)) { task in
                        PlantAvatar(plant: task.plant, ringed: kind.showsDueRing)
                    }
                    if tasks.count > visible { MorePill(count: tasks.count - visible) }
                }
                .padding(.leading, 10)

                Spacer(minLength: 0)
            }

            if kind == .soil { SoilSummary(tasks: tasks) }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 14)
        .background(Color.kBackground, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        // Makes the empty space in the row tappable too, not just the icon and photos.
        .contentShape(Rectangle())
    }
}

/// Round plant photo with its name. The amber ring means the plant needs you today.
struct PlantAvatar: View {
    let plant: GardenPlant
    var ringed = true
    var size: CGFloat = 52

    var body: some View {
        VStack(spacing: 5) {
            PlantThumb(plant: plant, size: size)
                .padding(3)
                .overlay(Circle().stroke(ringed ? Color.kAmber : .clear, lineWidth: 2.5))
            Text(plant.name)
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(Color.kSubtle)
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .frame(width: size + 8)
        }
    }
}

/// Green "+2 more" bubble for plants that don't fit in the row.
struct MorePill: View {
    let count: Int

    var body: some View {
        VStack(spacing: 0) {
            Text("+\(count)").font(.system(size: 15, weight: .bold))
            Text("more").font(.system(size: 10))
        }
        .foregroundStyle(Color.kGreen)
        .frame(width: 50, height: 66)
        .background(Color.kMint, in: RoundedRectangle(cornerRadius: 25))
    }
}

/// "Feeding (1) | Repotting (1)" under the soil row, counted from the task tags.
struct SoilSummary: View {
    let tasks: [CareTask]

    var body: some View {
        let feeding = tasks.filter { $0.tag == "Feed" }.count
        let repotting = tasks.filter { $0.tag == "Repot" }.count

        HStack(spacing: 10) {
            if feeding > 0 { Text("Feeding (\(feeding))") }
            if feeding > 0 && repotting > 0 { Text("|").foregroundStyle(Color(hex: 0xD8B25A)) }
            if repotting > 0 { Text("Repotting (\(repotting))") }
        }
        .font(.system(size: 12, weight: .semibold))
        .foregroundStyle(Color.kSoilText)
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background(Color.kSoilChip, in: Capsule())
    }
}

/// Before and after photos with a handle you can drag to compare.
struct GardenMoment: View {
    /// Where the divider sits, from 0 (left edge) to 1 (right edge).
    @State private var split: CGFloat = 0.5

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            VStack(alignment: .leading, spacing: 10) {
                Text("Garden Moment").font(.system(size: 13, weight: .bold)).foregroundStyle(Color.kInk)
                Text("Your Tulsi has grown so much!").font(.system(size: 18, weight: .heavy)).foregroundStyle(Color.kInk)
                Text("From a small leafy start to a lush, mature plant.")
                    .font(.system(size: 12.5))
                    .foregroundStyle(Color.kSubtle)
                Spacer(minLength: 0)
                Label("See the growth", systemImage: "arrow.right")
                    .labelStyle(TrailingIcon())
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 14).padding(.vertical, 9)
                    .background(Color.kGreen, in: Capsule())
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            // GeometryReader gives us the photo box's size, so the divider can be placed in points.
            GeometryReader { geo in
                let w = geo.size.width, h = geo.size.height, x = w * split
                ZStack(alignment: .topLeading) {
                    Image("moment_after").resizable().scaledToFill().frame(width: w, height: h).clipped()
                    // The "before" photo sits on top, and the mask only lets its left part show.
                    Image("moment_before").resizable().scaledToFill().frame(width: w, height: h).clipped()
                        .mask(alignment: .leading) { Rectangle().frame(width: x) }
                    Rectangle().fill(.white).frame(width: 2, height: h).offset(x: x - 1)
                    Image("moment_handle").resizable().frame(width: 28, height: 28).offset(x: x - 14, y: h / 2 - 14)
                    DateChip(text: "Sep 1").offset(x: 8, y: h - 30)
                    DateChip(text: "Dec 1").offset(x: w - 58, y: h - 30)
                }
                .contentShape(Rectangle())
                // Dragging anywhere on the photos moves the divider. min/max keep it off the very edges.
                .gesture(DragGesture(minimumDistance: 0).onChanged { drag in
                    split = min(max(drag.location.x / w, 0.05), 0.95)
                })
            }
            .frame(width: 180, height: 170)
            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        }
        .padding(14)
        .background(.white, in: RoundedRectangle(cornerRadius: 28, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 28, style: .continuous).stroke(Color.kHairline))
    }
}

/// Small white date label on the photos.
struct DateChip: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.system(size: 10.5, weight: .semibold))
            .foregroundStyle(Color.kInk)
            .padding(.horizontal, 7).padding(.vertical, 3)
            .background(.white, in: Capsule())
    }
}

/// A LabelStyle decides how a Label lays out its icon and text.
/// This one puts the icon after the text, like the Figma "See the growth →" button.
struct TrailingIcon: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 6) { configuration.title; configuration.icon }
    }
}


// MARK: - New user and first plant (Figma 14, 2, 75)

/// "No plants yet" card with the big green button (Figma "Home / No plants yet").
struct NoPlantsCard: View {
    var onAdd: () -> Void

    var body: some View {
        VStack(spacing: 14) {
            Image(systemName: "leaf.fill")
                .font(.system(size: 34))
                .foregroundStyle(Color.kGreen)
                .frame(width: 80, height: 80)
                .background(Color(hex: 0xFBE6D4), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
            Text("No plants yet").font(.heading(28)).foregroundStyle(Color.kInk)
            Text("Add a plant you own and we will remind you when it needs water, soil care or a check.")
                .font(.system(size: 15))
                .foregroundStyle(Color.kSubtle)
                .multilineTextAlignment(.center)
            Button(action: onAdd) {
                Label("Add your first plant", systemImage: "plus")
                    .font(.system(size: 16, weight: .semibold))
                    .frame(maxWidth: .infinity)
                    .padding(14)
                    .foregroundStyle(.white)
                    .background(Color.kGreen, in: Capsule())
            }
            .buttonStyle(.plain)
        }
        .padding(20)
        .frame(maxWidth: .infinity)
        .background(.white, in: RoundedRectangle(cornerRadius: 28, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 28, style: .continuous).stroke(Color.kHairline))
    }
}

/// The three steps under "No plants yet" (Figma "How it works").
struct HowItWorksCard: View {
    private let steps: [(icon: String, tint: Color, title: String, text: String)] = [
        ("camera", Color.kMint, "Take a photo", "We identify the plant for you"),
        ("sun.max", Color(hex: 0xFCEFD0), "Place it in a space", "We work out its sunlight"),
        ("drop.fill", Color(hex: 0xDDEBFA), "Get gentle reminders", "Care times shift with weather and growth"),
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("How it works").font(.heading(22)).foregroundStyle(Color.kInk)
            ForEach(steps, id: \.title) { step in
                HStack(spacing: 14) {
                    Image(systemName: step.icon)
                        .font(.system(size: 18))
                        .foregroundStyle(Color.kGreen)
                        .frame(width: 44, height: 44)
                        .background(step.tint, in: RoundedRectangle(cornerRadius: 12))
                    VStack(alignment: .leading, spacing: 2) {
                        Text(step.title).font(.system(size: 16, weight: .bold)).foregroundStyle(Color.kInk)
                        Text(step.text).font(.system(size: 13)).foregroundStyle(Color.kSubtle)
                    }
                }
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.white, in: RoundedRectangle(cornerRadius: 28, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 28, style: .continuous).stroke(Color.kHairline))
    }
}

/// Green "All caught up ✓" pill next to the Care title.
struct CaughtUpPill: View {
    var body: some View {
        Label("All caught up", systemImage: "checkmark")
            .labelStyle(TrailingIcon())
            .font(.system(size: 15, weight: .bold))
            .foregroundStyle(Color.kGreen)
            .padding(.horizontal, 12).padding(.vertical, 7)
            .background(Color.kMint, in: Capsule())
    }
}

/// One "Upcoming" row: picture, name, "Water, Front balcony" and when it is due.
struct UpcomingRow: View {
    let item: UpcomingCare

    var body: some View {
        HStack(spacing: 12) {
            PlantThumb(plant: item.plant, size: 44)
            VStack(alignment: .leading, spacing: 2) {
                Text(item.plant.name).font(.system(size: 16, weight: .bold)).foregroundStyle(Color.kInk)
                Text([item.kind.title, item.plant.space].compactMap { $0 }.joined(separator: ", "))
                    .font(.system(size: 13)).foregroundStyle(Color.kSubtle)
            }
            Spacer()
            Text(Self.dayLabel(item.date))
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(Color(hex: 0x2F6FB5))
                .padding(.horizontal, 10).padding(.vertical, 5)
                .background(Color(hex: 0xDDEBFA), in: Capsule())
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(Color.kBackground, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .contentShape(Rectangle())
    }

    /// "Tomorrow", a weekday this week, "Next week", or the date (Figma "Upcoming" chips).
    static func dayLabel(_ date: Date, today: Date = .now, calendar: Calendar = .current) -> String {
        let days = calendar.dateComponents([.day], from: calendar.startOfDay(for: today),
                                           to: calendar.startOfDay(for: date)).day ?? 0
        switch days {
        case ...0: return "Today"
        case 1: return "Tomorrow"
        case 2...6: return date.formatted(.dateTime.weekday(.wide))
        case 7...13: return "Next week"
        default: return date.formatted(.dateTime.day().month(.abbreviated))
        }
    }
}

/// "Your Jade's journey starts today" card for the newest plant (Figma "Plant journey").
/// Shows our render of its stage until the user can add their own weekly photos.
struct PlantJourneyCard: View {
    let plant: GardenPlant
    var onOpen: () -> Void

    var body: some View {
        let day = (Calendar.current.dateComponents([.day], from: Calendar.current.startOfDay(for: plant.addedAt),
                                                    to: Calendar.current.startOfDay(for: .now)).day ?? 0) + 1
        HStack(alignment: .top, spacing: 14) {
            VStack(alignment: .leading, spacing: 10) {
                Text("Plant journey").font(.system(size: 13, weight: .bold)).foregroundStyle(Color.kInk)
                Text(day == 1 ? "Your \(plant.name)'s journey starts today" : "Day \(day) with your \(plant.name)")
                    .font(.system(size: 18, weight: .heavy)).foregroundStyle(Color.kInk)
                Text("Add a photo each week to see it grow.")
                    .font(.system(size: 12.5)).foregroundStyle(Color.kSubtle)
                Spacer(minLength: 0)
                Button(action: onOpen) {
                    Label("See the journey", systemImage: "arrow.right")
                        .labelStyle(TrailingIcon())
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 14).padding(.vertical, 9)
                        .background(Color.kGreen, in: Capsule())
                }
                .buttonStyle(.plain)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            ZStack(alignment: .bottomLeading) {
                PlantThumb(plant: plant, size: 170, cornerRadius: 20)
                DateChip(text: "Day \(day)").padding(8)
            }
            .frame(width: 170, height: 170)
            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        }
        .padding(14)
        .background(.white, in: RoundedRectangle(cornerRadius: 28, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 28, style: .continuous).stroke(Color.kHairline))
    }
}

#Preview("Home") {
    HomeView().previewEnvironment()
}

#Preview("Home / No plants yet") {
    HomeView()
        .environment(PlantStore())
        .environment(Garden(plants: [], tasks: [], isDemo: false))
        .environment(ShellModel())
}

#Preview("Home / First plant") {
    HomeView()
        .environment(PlantStore())
        .environment(Garden.firstPlant)
        .environment(ShellModel())
}

#Preview("Garden Moment") {
    GardenMoment().padding()
}
