// SavedPlants.swift
// "Saved Plants" wishlist (Figma "My Garden / Saved", 235:2992): plants the user wants to buy later.
// Saved from Find plants (bookmark on a result card), opened from Account > Saved plants.
// "I bought it" moves the plant into the garden; "Share list" shares the names as text.
//
// Difference from Figma: the "Good to plant now" / "Plant from March" pills need planting months,
// and the dataset doesn't have them (india_seasons only gives seasonal watering), so we show
// how often the plant needs water instead of guessing a season.
import SwiftUI

/// One saved plant: which dataset plant, and the space it was picked for (to judge its light).
struct SavedPlant: Identifiable, Codable, Hashable {
    let plantId: String          // plant_id in plants.json
    var space: String?           // Space name it was found for, e.g. "Balcony"
    var savedAt: Date = .now
    var id: String { plantId }
}

/// The wishlist, saved as saved_plants.json on the phone only.
@Observable
final class SavedPlants {
    private(set) var items: [SavedPlant]
    private let fileURL: URL?

    init(items: [SavedPlant] = [], fileURL: URL? = nil) {
        self.items = items
        self.fileURL = fileURL
    }

    static var defaultFileURL: URL {
        let dir = URL.applicationSupportDirectory
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir.appending(path: "saved_plants.json")
    }

    static func loadSaved(from url: URL = defaultFileURL) -> SavedPlants {
        let items = (try? Data(contentsOf: url)).flatMap { try? JSONDecoder().decode([SavedPlant].self, from: $0) } ?? []
        return SavedPlants(items: items, fileURL: url)
    }

    func contains(_ plantId: String) -> Bool { items.contains { $0.plantId == plantId } }

    /// Save, or un-save if it is already on the list (the bookmark button).
    func toggle(_ plantId: String, space: String?) {
        if contains(plantId) { remove(plantId) } else {
            items.append(SavedPlant(plantId: plantId, space: space))
            save()
        }
    }

    func remove(_ plantId: String) {
        withAnimation { items.removeAll { $0.plantId == plantId } }
        save()
    }

    /// Account > Delete account.
    func removeAll() {
        items = []
        save()
    }

    private func save() {
        guard let fileURL, let data = try? JSONEncoder().encode(items) else { return }
        try? data.write(to: fileURL, options: .atomic)
    }
}

// MARK: - Screen

struct SavedPlantsView: View {
    @Environment(SavedPlants.self) private var saved
    @Environment(PlantStore.self) private var store
    @Environment(Garden.self) private var garden
    @Environment(SpaceStore.self) private var spaces
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        // Saved plants we still have care facts for, newest first.
        let rows = saved.items.sorted { $0.savedAt > $1.savedAt }
            .compactMap { item in store.plants.first { $0.plantId == item.plantId }.map { (item, $0) } }

        VStack(alignment: .leading, spacing: 12) {
            BackButton { dismiss() }.padding(.top, 12)
            Text("Saved Plants").font(.system(size: 26, weight: .heavy)).foregroundStyle(Color.kInk)

            if rows.isEmpty {
                VStack(spacing: 10) {
                    Image(systemName: "bookmark").font(.system(size: 30)).foregroundStyle(Color.kGreen)
                    Text("No saved plants yet").font(.system(size: 17, weight: .semibold)).foregroundStyle(Color.kInk)
                    Text("In Find plants, tap the bookmark on a plant to save it for later.")
                        .font(.system(size: 14)).foregroundStyle(AccountStyle.grey).multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 40)
                .background(.white, in: RoundedRectangle(cornerRadius: 22))
                Spacer()
            } else {
                ScrollView {
                    VStack(spacing: 10) {
                        ForEach(rows, id: \.0.id) { item, plant in card(item, plant) }
                    }
                    .padding(10)
                    .background(.white, in: RoundedRectangle(cornerRadius: 22))
                }
                ShareLink(item: shareText(rows.map(\.1))) {
                    Label("Share list", systemImage: "square.and.arrow.up")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(Color.kGreen)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(.white, in: Capsule())
                        .overlay(Capsule().stroke(Color(hex: 0xECE7DD)))
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.bottom, 12)
        .background(Color.kBackground)
        .toolbar(.hidden, for: .navigationBar)
    }

    private func card(_ item: SavedPlant, _ plant: Plant) -> some View {
        HStack(alignment: .top, spacing: 12) {
            picture(plant)
            VStack(alignment: .leading, spacing: 5) {
                HStack {
                    Text(plant.commonName).font(.system(size: 16, weight: .bold)).foregroundStyle(Color.kInk)
                    Spacer()
                    Button { saved.remove(plant.plantId) } label: {
                        Image(systemName: "xmark.circle").font(.system(size: 17)).foregroundStyle(AccountStyle.grey)
                    }
                    .accessibilityLabel("Remove \(plant.commonName)")
                }
                if let fit = fit(plant, item) {
                    HStack(spacing: 5) {
                        Image(systemName: fit.verdict == .good ? "checkmark.circle.fill" : "exclamationmark.circle.fill")
                            .foregroundStyle(fit.color)
                        Text(fit.verdict == .good ? "Good for your \(item.space?.lowercased() ?? "space")" : fit.text)
                            .foregroundStyle(fit.verdict == .good ? Color.kInk : fit.color)
                            .lineLimit(2)
                    }
                    .font(.system(size: 13, weight: .semibold))
                }
                HStack(spacing: 6) {
                    if let every = Int(plant.wateringEveryDays) {
                        HStack(spacing: 4) {
                            Image(systemName: "drop.fill")
                            Text("\(every) day\(every == 1 ? "" : "s")")
                        }
                        .fixedSize()
                        .accessibilityLabel("Water every \(every) days")
                            .font(.system(size: 13, weight: .semibold)).foregroundStyle(Color.kGreen)
                            .padding(.horizontal, 10).padding(.vertical, 7)
                            .background(Color(hex: 0xE3F7E8), in: Capsule())
                    }
                    Button { bought(plant, item) } label: {
                        Text("I bought it").font(.system(size: 13, weight: .semibold)).foregroundStyle(.white).lineLimit(1)
                            .padding(.horizontal, 12).padding(.vertical, 7)
                            .background(Color.kGreen, in: Capsule())
                    }
                }
            }
        }
        .padding(.leading, 10).padding(.trailing, 12).padding(.vertical, 10)
        .background(.white, in: RoundedRectangle(cornerRadius: 22))
        .overlay(RoundedRectangle(cornerRadius: 22).stroke(Color(hex: 0xECE7DD)))
    }

    private func picture(_ plant: Plant) -> some View {
        Color(hex: 0xF3EFE7)
            .overlay {
                if let image = store.stageImage(plant, .established) {
                    Image(uiImage: image).resizable().scaledToFill()
                } else {
                    Image(systemName: "leaf").font(.system(size: 26)).foregroundStyle(Color.kGreen)
                }
            }
            .frame(width: 92, height: 77)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    /// How well it suits the space it was saved for, if that space still exists.
    private func fit(_ plant: Plant, _ item: SavedPlant) -> PlantFit? {
        guard let space = spaces.spaces.first(where: { $0.name == item.space }) else { return nil }
        return PlantFit.of(plant, in: space)
    }

    /// A shop-bought plant is usually young: add it to the garden in its space and take it off the list.
    private func bought(_ plant: Plant, _ item: SavedPlant) {
        garden.add(GardenPlant(name: plant.commonName, dataId: Int(plant.plantId), stage: StartStage.young.growthStage.rawValue,
                               space: item.space, waterEveryDays: Int(plant.wateringEveryDays)))
        saved.remove(plant.plantId)
    }

    private func shareText(_ plants: [Plant]) -> String {
        "My Kyari plant list:\n" + plants.map { "• \($0.commonName) (\($0.scientificName))" }.joined(separator: "\n")
    }
}

#Preview {
    NavigationStack { SavedPlantsView() }
        .previewEnvironment()
}
