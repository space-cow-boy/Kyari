// PlantInfoView.swift
// Plant profile page, Figma "Plant profile / Tulsi (full scroll)" (235:3879). Opens from a plant pin or a care card.
// Photo on top with the day count, then: title + profile ring, Care plan, This week, Soil mix,
// Growth journey, Details and History.
//
// Everything comes from the care dataset (plants.json) or what the user saved; nothing is made up:
// - Care plan shows the dataset's watering, feeding and pruning advice. Only watering has a date.
// - "This week" shows the last watering (the app keeps only the latest one), the space's sun and the
//   plant's ideal humidity. There's no humidity sensor, so we don't show a measured value.
// - The soil bar appears only when the dataset gives percentages (57 of 215 plants); otherwise the text.
// - The profile ring counts the details the user has filled in: stage, space, last watering, a photo.
import SwiftUI

struct PlantInfoView: View {
    let plant: GardenPlant
    @Environment(PlantStore.self) private var store
    @Environment(Garden.self) private var garden
    @Environment(SpaceStore.self) private var spaces
    @Environment(\.dismiss) private var dismiss
    @State private var showMove = false
    @State private var confirmRemove = false
    @State private var showAddPhoto = false
    @State private var showReplay = false
    @State private var showPot = false
    @State private var askWatered = false
    @State private var toast: String?

    /// The saved copy, so changes (photos, watering, space) show up straight away.
    private var current: GardenPlant { garden.plants.first { $0.id == plant.id } ?? plant }
    private var space: Space? { spaces.spaces.first { $0.name == current.space } }

    var body: some View {
        let care = plant.dataId.flatMap(store.plant)

        ScrollView {
            VStack(spacing: 0) {
                hero(care: care)

                VStack(alignment: .leading, spacing: 22) {
                    title(care: care)
                    if let care {
                        carePlan(care)
                        thisWeek(care)
                        soilMix(care)
                    } else {
                        Text("Care details for this plant are coming soon.")
                            .font(.system(size: 15)).foregroundStyle(Color.kSubtle)
                    }
                    GrowthJourneySection(plant: current, onAddPhoto: { showAddPhoto = true }, onReplay: { showReplay = true })
                    details(care: care)
                    history
                }
                .padding(.horizontal, 16)
                .padding(.top, 22)
                .padding(.bottom, 40)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color.kBackground, in: UnevenRoundedRectangle(topLeadingRadius: 32, topTrailingRadius: 32))
                .offset(y: -40)
            }
        }
        .scrollIndicators(.hidden)
        .background(Color.kBackground)
        .ignoresSafeArea(edges: .top)
        .toolbar(.hidden, for: .navigationBar)
        .navigationBarBackButtonHidden()
        .sheet(isPresented: $showMove) {
            SpacePickerSheet(plant: care, selected: current.space, title: "Move \(plant.name) to") { space in
                garden.moveToSpace(plant.id, space)
                showMove = false
            }
            .environment(store).environment(spaces)
            .presentationDetents([.large])
            .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $showPot) {
            if let care { PotAndSoilSheet(plant: care) }
        }
        .confirmationDialog("When did you last water \(plant.name)?", isPresented: $askWatered, titleVisibility: .visible) {
            Button("Today") { setWatered(daysAgo: 0) }
            Button("Yesterday") { setWatered(daysAgo: 1) }
            Button("2 days ago") { setWatered(daysAgo: 2) }
            Button("About a week ago") { setWatered(daysAgo: 7) }
        }
        .overlay { if confirmRemove { removeCard } }
        .overlay(alignment: .bottom) {
            if let toast {
                Label(toast, systemImage: "checkmark")
                    .font(.system(size: 14, weight: .semibold)).foregroundStyle(.white)
                    .padding(.horizontal, 18).padding(.vertical, 11)
                    .background(Color.kInk.opacity(0.92), in: Capsule())
                    .padding(.bottom, 24)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .fullScreenCover(isPresented: $showAddPhoto) {
            AddJourneyPhotoFlow(plant: current) { show("Photo added to \(plant.name) journey") }
                .environment(garden)
        }
        .fullScreenCover(isPresented: $showReplay) { JourneyReplay(plant: current) }
    }

    private func show(_ text: String) {
        withAnimation { toast = text }
        Task { try? await Task.sleep(for: .seconds(2.5)); withAnimation { toast = nil } }
    }

    private func setWatered(daysAgo: Int) {
        let date = Calendar.current.date(byAdding: .day, value: -daysAgo, to: .now) ?? .now
        garden.setLastWatered(plant.id, date)
        show("Watering schedule updated")
    }

    // MARK: Photo

    /// The newest photo the user took; without one, our photo or render of the plant at its stage.
    private func hero(care: Plant?) -> some View {
        let stage = current.stage.flatMap(GrowthStage.init(rawValue:)) ?? .established
        let userImage = current.journeyPhotos.last.flatMap { UIImage(data: $0.image) }
        let render = care.flatMap { store.stageImage($0, stage) }

        // A fixed 380 pt box: the photo fills it and is cropped, so it can never push the buttons off-screen.
        return Color(hex: 0xE9E2D4)
            .frame(height: 380)
            .overlay {
                if let userImage {
                    Image(uiImage: userImage).resizable().scaledToFill()
                } else if let render, let care, store.hasPhoto(care, stage) {
                    Image(uiImage: render).resizable().scaledToFill()
                } else if let render {
                    Image(uiImage: render).resizable().scaledToFit().padding(.top, 70).padding(.bottom, 50)
                } else {
                    PlantThumb(plant: plant, size: 200).padding(.top, 40)
                }
            }
            .clipped()
            // Dark fade at the top keeps the status bar readable over a bright photo.
            .overlay(alignment: .top) {
                LinearGradient(colors: [.black.opacity(0.3), .clear], startPoint: .top, endPoint: .bottom)
                    .frame(height: 130)
            }
            .overlay(alignment: .top) {
                HStack {
                    roundButton("chevron.left", label: "Back") { dismiss() }
                    Spacer()
                    menu
                }
                .padding(.horizontal, 16)
                .padding(.top, 60)
            }
            // "Day 164": how long it has been in the garden.
            .overlay(alignment: .bottomLeading) {
                Label("Day \(current.day(of: .now))", systemImage: "leaf")
                    .font(.system(size: 12, weight: .semibold)).foregroundStyle(Color.kInk)
                    .padding(.leading, 9).padding(.trailing, 10).padding(.vertical, 4)
                    .background(.white, in: Capsule())
                    .padding(.leading, 16).padding(.bottom, 58)
            }
    }

    private func roundButton(_ icon: String, label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: 17, weight: .semibold)).foregroundStyle(Color.kInk)
                .frame(width: 44, height: 44)
                .background(.white.opacity(0.9), in: Circle())
        }
        .accessibilityLabel(label)
    }

    /// "..." menu: move to another space, or remove (Figma "Plant profile / Plant menu").
    private var menu: some View {
        Menu {
            Button { showMove = true } label: { Label("Move to another space", systemImage: "sun.max") }
            Button(role: .destructive) { withAnimation { confirmRemove = true } } label: {
                Label("Remove plant", systemImage: "trash")
            }
        } label: {
            Image(systemName: "ellipsis")
                .font(.system(size: 17, weight: .semibold)).foregroundStyle(Color.kInk)
                .frame(width: 44, height: 44)
                .background(.white.opacity(0.9), in: Circle())
        }
        .accessibilityLabel("Plant options")
    }

    /// "Remove Tulsi?" card over a dimmed page (Figma "Plant profile / Remove plant").
    private var removeCard: some View {
        ZStack {
            Color.black.opacity(0.35).ignoresSafeArea()
                .onTapGesture { withAnimation { confirmRemove = false } }
            VStack(spacing: 12) {
                PlantThumb(plant: plant, size: 64)
                Text("Remove \(plant.name)?").font(.heading(24)).foregroundStyle(Color.kInk)
                Text("Its photos, care history and journey will be removed. This can't be undone.")
                    .font(.system(size: 14)).foregroundStyle(Color.kSubtle).multilineTextAlignment(.center)
                HStack(spacing: 10) {
                    Button("Cancel") { withAnimation { confirmRemove = false } }
                        .buttonStyle(.secondary)
                    Button("Remove") {
                        garden.remove(plant.id)
                        dismiss()
                    }
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity).padding(.vertical, 12)
                    .background(Color(hex: 0xD93A2B), in: Capsule())
                }
                .padding(.top, 4)
            }
            .padding(20)
            .background(Color.kBackground, in: RoundedRectangle(cornerRadius: 28, style: .continuous))
            .padding(.horizontal, 28)
            .transition(.scale(scale: 0.9).combined(with: .opacity))
        }
    }

    // MARK: Title

    /// Details the user has given us, for the profile ring and the Details chips.
    private var filled: (stage: Bool, space: Bool, watered: Bool, photo: Bool) {
        (current.stage != nil, current.space != nil, current.lastWatered != nil, !current.journeyPhotos.isEmpty)
    }

    private var profilePercent: Int {
        let f = filled
        return [f.stage, f.space, f.watered, f.photo].filter { $0 }.count * 25
    }

    private func title(care: Plant?) -> some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 4) {
                Text(plant.name).font(.heading(34)).foregroundStyle(Color.kInk)
                if let care {
                    Text(care.scientificName).font(.system(size: 14)).foregroundStyle(Color.kSubtle)
                }
                if let name = current.space {
                    ProfileChip(text: name, icon: "sun.min", tint: Color(hex: 0xE3F7E8), ink: Color.kGreen)
                        .padding(.top, 6)
                }
            }
            Spacer()
            VStack(spacing: 6) {
                ZStack {
                    Circle().stroke(Color(hex: 0xE3F7E8), lineWidth: 5)
                    Circle().trim(from: 0, to: CGFloat(profilePercent) / 100)
                        .stroke(Color(hex: 0x00B653), style: StrokeStyle(lineWidth: 5, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                    Text("\(profilePercent)%").font(.system(size: 14, weight: .bold)).foregroundStyle(Color.kInk)
                }
                .frame(width: 56, height: 56)
                Text("Profile").font(.system(size: 11)).foregroundStyle(Color.kSubtle)
            }
            .accessibilityElement(children: .combine)
        }
    }

    // MARK: Care plan

    private func carePlan(_ care: Plant) -> some View {
        let water = waterChip()
        let rows: [(String, String, String, (String, Bool)?)] = [
            ("drop.fill", "Water", wateringNote(care), water),
            ("leaf.arrow.triangle.circlepath", "Feed", care.fertilizer, nil),
            ("scissors", "Prune and tidy", care.pruning, nil),
        ].filter { !$0.2.isEmpty }

        return ProfileSection(title: "Care plan") {
            ProfileCard {
                ForEach(Array(rows.enumerated()), id: \.offset) { index, row in
                    if index > 0 { Rectangle().fill(Color.kHairline).frame(height: 1) }
                    HStack(spacing: 12) {
                        Image(systemName: row.0).font(.system(size: 16)).foregroundStyle(Color.kGreen)
                            .frame(width: 40, height: 40)
                            .background(Color(hex: 0xE3F7E8), in: RoundedRectangle(cornerRadius: 12))
                        VStack(alignment: .leading, spacing: 3) {
                            Text(row.1).font(.system(size: 15, weight: .bold)).foregroundStyle(Color.kInk)
                            Text(row.2).font(.system(size: 12.5)).foregroundStyle(Color.kSubtle).lineLimit(3)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        if let chip = row.3 {
                            ProfileChip(text: chip.0, tint: chip.1 ? Color.kSoilChip : Color(hex: 0xF1EEE6),
                                        ink: chip.1 ? Color(hex: 0x8A5B00) : Color.kSubtle)
                        }
                    }
                    .padding(.vertical, 12)
                }
            }
        }
    }

    private func wateringNote(_ care: Plant) -> String {
        guard let every = current.waterEveryDays ?? Int(care.wateringEveryDays) else { return "" }
        return "At the base, every \(every) day\(every == 1 ? "" : "s")"
    }

    /// "Today" (amber) when due or late, otherwise "Tomorrow" / "In 3 days" (grey).
    private func waterChip() -> (String, Bool)? {
        guard let next = current.nextWatering() else { return nil }
        let cal = Calendar.current
        let days = cal.dateComponents([.day], from: cal.startOfDay(for: .now), to: cal.startOfDay(for: next)).day ?? 0
        switch days {
        case ...0: return ("Today", true)
        case 1: return ("Tomorrow", false)
        case 2..<14: return ("In \(days) days", false)
        default: return ("In \(days / 7) weeks", false)
        }
    }

    // MARK: This week

    private func thisWeek(_ care: Plant) -> some View {
        let every = current.waterEveryDays ?? Int(care.wateringEveryDays)
        return ProfileSection(title: "This week") {
            HStack(alignment: .top, spacing: 8) {
                StatTile(icon: "drop.fill", label: "Water", value: lastWateredText,
                         note: every.map { "Needs: every \($0) days" } ?? "")
                StatTile(icon: "sun.min", label: "Sun", value: sunValue, note: "Needs: \(care.lightLevel.lowercased())")
                StatTile(icon: "humidity.fill", label: "Humidity",
                         value: care.idealHumidityPct.isEmpty ? "–" : "~\(care.idealHumidityPct)%", note: "Ideal for it")
            }
            .fixedSize(horizontal: false, vertical: true)   // all three boxes as tall as the tallest
        }
    }

    private var lastWateredText: String {
        guard let last = current.lastWatered else { return "Not yet" }
        let days = Calendar.current.dateComponents([.day], from: Calendar.current.startOfDay(for: last),
                                                   to: Calendar.current.startOfDay(for: .now)).day ?? 0
        switch days {
        case ...0: return "Today"
        case 1: return "Yesterday"
        default: return "\(days) days ago"
        }
    }

    /// Hours of direct sun in a week, from the space's sun times.
    private var sunValue: String {
        guard let space else { return "–" }
        return space.sunWindows.isEmpty ? "0 hrs" : "~\(Int((space.sunHours * 7).rounded())) hrs"
    }

    // MARK: Soil mix

    /// "about 50% peat or cocopeat, 35% bark, 15% perlite" -> [(50, "Peat or cocopeat"), (35, "Bark"), (15, "Perlite")].
    private func soilParts(_ text: String) -> [(Int, String)] {
        let regex = /(\d{1,3})%\s+([^,.;]+)/
        return text.matches(of: regex).compactMap { m in
            guard let pct = Int(m.1) else { return nil }
            let name = m.2.trimmingCharacters(in: .whitespaces)
            return (pct, name.prefix(1).uppercased() + name.dropFirst())
        }
    }

    @ViewBuilder
    private func soilMix(_ care: Plant) -> some View {
        if !care.soilMix.isEmpty {
            let parts = soilParts(care.soilMix)
            let colours = [Color(hex: 0x7A5136), Color(hex: 0xB4835A), Color(hex: 0x3B2B22), Color(hex: 0xE4E0D6), Color(hex: 0x9C8F7A)]
            ProfileSection(title: "Soil mix") {
                VStack(alignment: .leading, spacing: 12) {
                    Text("Best mix for \(plant.name)").font(.system(size: 13, weight: .semibold)).foregroundStyle(Color.kSubtle)
                    if parts.count >= 2 {
                        GeometryReader { geo in
                            let total = CGFloat(parts.map(\.0).reduce(0, +))
                            HStack(spacing: 2) {
                                ForEach(Array(parts.enumerated()), id: \.offset) { i, part in
                                    colours[i % colours.count]
                                        .frame(width: max(0, geo.size.width * CGFloat(part.0) / total - 2))
                                }
                            }
                        }
                        .frame(height: 16)
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                        FlowLegend(items: parts.enumerated().map { (colours[$0.offset % colours.count], "\($0.element.1) \($0.element.0)%") })
                        Rectangle().fill(Color.kHairline).frame(height: 1)
                    }
                    Text(care.soilMix).font(.system(size: 13)).foregroundStyle(Color.kInk)
                }
                .padding(16)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(.white, in: RoundedRectangle(cornerRadius: 24))
                .overlay(RoundedRectangle(cornerRadius: 24).stroke(Color.kHairline))
            }
        }
    }

    // MARK: Details

    private func details(care: Plant?) -> some View {
        let f = filled
        return ProfileSection(title: "Details", subtitle: "Add care details for more exact timing") {
            ProfileCard {
                // Missing a photo: tapping it opens Add photo.
                Button { if !f.photo { showAddPhoto = true } } label: {
                    ProfileDetailRow(title: "Plant", subtitle: "Name, stage and photos",
                                     value: nil, done: f.stage && f.photo, chevron: !f.photo)
                }
                .buttonStyle(.plain)
                Rectangle().fill(Color.kHairline).frame(height: 1)
                Button { showMove = true } label: {
                    ProfileDetailRow(title: "Location", subtitle: "Space, indoor or outdoor, light", value: current.space, done: nil)
                }
                .buttonStyle(.plain)
                if care != nil {
                    Rectangle().fill(Color.kHairline).frame(height: 1)
                    Button { showPot = true } label: {
                        ProfileDetailRow(title: "Pot", subtitle: "Size, material, drainage, soil", value: "Tips", done: nil)
                    }
                    .buttonStyle(.plain)
                }
                Rectangle().fill(Color.kHairline).frame(height: 1)
                Button { askWatered = true } label: {
                    ProfileDetailRow(title: "Care", subtitle: "When you last watered it", value: nil, done: f.watered)
                }
                .buttonStyle(.plain)
            }
        }
    }

    // MARK: History

    /// Journey photos, newest first, and the day it joined the garden.
    private var history: some View {
        let photos = current.journeyPhotos.reversed()
        let joinedHasPhoto = current.journeyPhotos.contains { $0.id == "first" }
        return ProfileSection(title: "History") {
            ProfileCard {
                ForEach(Array(photos.enumerated()), id: \.element.id) { index, photo in
                    if index > 0 { Rectangle().fill(Color.kHairline).frame(height: 1) }
                    HistoryRow(title: photo.note?.isEmpty == false ? photo.note! : "New photo",
                               subtitle: "\(photo.date.formatted(.dateTime.day().month(.abbreviated))), day \(current.day(of: photo.date))")
                }
                if !joinedHasPhoto {
                    if !photos.isEmpty { Rectangle().fill(Color.kHairline).frame(height: 1) }
                    HistoryRow(title: "Added to the garden",
                               subtitle: current.addedAt.formatted(.dateTime.day().month(.abbreviated).year()))
                }
            }
        }
    }
}

// MARK: - Pieces (Figma plant profile)

/// Section heading (SF Rounded Heavy 21) with an optional grey line under it.
struct ProfileSection<Content: View>: View {
    let title: String
    var subtitle: String? = nil
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title).font(.heading(21)).foregroundStyle(Color.kInk)
            if let subtitle { Text(subtitle).font(.system(size: 13)).foregroundStyle(Color.kSubtle) }
            content
        }
    }
}

/// White rounded card with a hairline border, rows inside padded 16 left/right.
struct ProfileCard<Content: View>: View {
    @ViewBuilder var content: Content
    var body: some View {
        VStack(spacing: 0) { content }
            .padding(.horizontal, 16).padding(.vertical, 6)
            .background(.white, in: RoundedRectangle(cornerRadius: 24))
            .overlay(RoundedRectangle(cornerRadius: 24).stroke(Color.kHairline))
    }
}

/// Small rounded chip: "Today", "Balcony shelf", "Done".
struct ProfileChip: View {
    let text: String
    var icon: String? = nil
    var tint: Color
    var ink: Color

    var body: some View {
        HStack(spacing: 5) {
            if let icon { Image(systemName: icon) }
            Text(text).lineLimit(1)
        }
        .font(.system(size: 12, weight: .semibold)).foregroundStyle(ink)
        .padding(.leading, icon == nil ? 10 : 9).padding(.trailing, 10).padding(.vertical, 4)
        .background(tint, in: Capsule())
        .fixedSize()
    }
}

/// One of the three "This week" boxes.
struct StatTile: View {
    let icon: String
    let label: String
    let value: String
    let note: String

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Label(label, systemImage: icon).font(.system(size: 12, weight: .semibold)).foregroundStyle(Color.kSubtle)
            Text(value).font(.system(size: 18, weight: .bold)).foregroundStyle(Color.kInk)
                .lineLimit(1).minimumScaleFactor(0.6)
            Text(note).font(.system(size: 11)).foregroundStyle(Color.kSubtle).lineLimit(2)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .padding(.leading, 12).padding(.trailing, 10).padding(.vertical, 12)
        .background(.white, in: RoundedRectangle(cornerRadius: 20))
        .overlay(RoundedRectangle(cornerRadius: 20).stroke(Color.kHairline))
    }
}

/// Coloured dots with names under the soil bar, wrapping onto a second line.
struct FlowLegend: View {
    let items: [(Color, String)]
    var body: some View {
        let columns = [GridItem(.flexible(), alignment: .leading), GridItem(.flexible(), alignment: .leading)]
        LazyVGrid(columns: columns, alignment: .leading, spacing: 8) {
            ForEach(Array(items.enumerated()), id: \.offset) { _, item in
                HStack(spacing: 6) {
                    Circle().fill(item.0).frame(width: 10, height: 10)
                        .overlay(Circle().stroke(Color.kHairline))
                    Text(item.1).font(.system(size: 12.5, weight: .semibold)).foregroundStyle(Color.kInk).lineLimit(1)
                }
            }
        }
    }
}

/// Details row: title and grey line, then a value or a Done / Add chip, then a chevron.
struct ProfileDetailRow: View {
    let title: String
    let subtitle: String
    var value: String?
    var done: Bool?           // nil = no chip
    var chevron = true

    var body: some View {
        HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 3) {
                Text(title).font(.system(size: 15, weight: .bold)).foregroundStyle(Color.kInk)
                Text(subtitle).font(.system(size: 12.5)).foregroundStyle(Color.kSubtle)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            if let value, done == nil {
                Text(value).font(.system(size: 13, weight: .semibold)).foregroundStyle(Color.kSubtle).lineLimit(1)
            }
            if let done {
                ProfileChip(text: done ? "Done" : "Add", icon: done ? "checkmark.circle.fill" : "exclamationmark.circle.fill",
                            tint: done ? Color(hex: 0xE3F7E8) : Color.kSoilChip, ink: done ? Color.kGreen : Color(hex: 0x8A5B00))
            }
            if chevron {
                Image(systemName: "chevron.right").font(.system(size: 13, weight: .semibold)).foregroundStyle(Color(hex: 0xB9B4AA))
            }
        }
        .padding(.vertical, 12)
        .contentShape(Rectangle())
    }
}

struct HistoryRow: View {
    let title: String
    let subtitle: String
    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title).font(.system(size: 15, weight: .bold)).foregroundStyle(Color.kInk)
            Text(subtitle).font(.system(size: 12.5)).foregroundStyle(Color.kSubtle)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, 12)
    }
}

/// Pot and soil advice from the dataset (Figma "Plant profile / Pot and soil (sheet)").
struct PotAndSoilSheet: View {
    let plant: Plant
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("Pot and soil").font(.heading(26)).foregroundStyle(Color.kInk)
                ForEach([("Pot", plant.pot), ("Soil mix", plant.soilMix), ("Repotting", plant.repotting)].filter { !$0.1.isEmpty },
                        id: \.0) { title, text in
                    VStack(alignment: .leading, spacing: 6) {
                        Text(title).font(.system(size: 15, weight: .bold)).foregroundStyle(Color.kInk)
                        Text(text).font(.system(size: 14)).foregroundStyle(Color.kSubtle)
                    }
                    .padding(16)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(.white, in: RoundedRectangle(cornerRadius: 20))
                }
            }
            .padding(20)
        }
        .background(Color.kBackground)
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
    }
}

/// Section heading, also used by the Growth journey section (JourneyViews.swift).
struct SectionTitle: View {
    let text: String
    var body: some View {
        Text(text).font(.heading(21)).foregroundStyle(Color.kInk)
    }
}

#Preview("Chinese Hibiscus") {
    NavigationStack {
        PlantInfoView(plant: Garden.demo.plant(named: "Chinese Hibiscus")!)
    }
    .previewEnvironment()
}

#Preview("Tulsi") {
    NavigationStack {
        PlantInfoView(plant: Garden.demo.plant(named: "Tulsi")!)
    }
    .previewEnvironment()
}
