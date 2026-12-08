// Garden.swift
// The user's plants and today's care tasks. Home, the care sheets and My Garden all read from here,
// so adding a plant or marking something done updates every screen at once.
// A new user starts with an empty garden. Garden.demo is the Figma story, used by previews and by
// Settings → "Load demo garden". Nothing is saved to disk yet: closing the app starts fresh.
import SwiftUI

/// A plant the user owns. `Hashable` is needed so a plant can drive navigation (push its page).
struct GardenPlant: Identifiable, Hashable {
    let id = UUID()            // unique, so two plants with the same name (two Tulsis) stay apart
    var name: String           // what the user sees: the plant name or their nickname
    var photo: String? = nil   // avatar in the asset catalog (demo plants)
    var userPhoto: Data? = nil // the photo the user took when adding it (JPEG)
    var dataId: Int? = nil     // plant_id in the care dataset; nil if we don't know the plant
    var stage: GrowthStage = .established
    var space: String = "Balcony"
}

/// The three kinds of care on the Home screen. `CaseIterable` lets Home list them in order,
/// and `Identifiable` lets a kind open its own sheet with `.sheet(item:)`.
enum CareKind: String, CaseIterable, Identifiable {
    case water, soil, health
    var id: String { rawValue }

    var title: String { rawValue.capitalized }   // "water" -> "Water"
    var icon: String { "care_\(rawValue)" }       // matches the Figma icon names in the asset catalog
    /// Water and health avatars get the amber "needs you" ring; soil jobs are not urgent.
    var showsDueRing: Bool { self != .soil }
}

/// One job for one plant, e.g. "water the marigold". Optional fields are only used by some kinds.
struct CareTask: Identifiable {
    let id = UUID()               // a fresh id so two tasks for the same plant stay apart
    let kind: CareKind
    let plant: GardenPlant
    var headline: String? = nil   // health only, e.g. "Spider mites likely"
    var tag: String? = nil        // small chip, e.g. "Feed", "Repot", "This week"
    let steps: [String]
    var prevent: String? = nil    // health only
}

/// The shared garden. A class (not a struct) so every screen looks at the same copy,
/// and `@Observable` so screens redraw when `plants` or `tasks` change.
@Observable
final class Garden {
    var plants: [GardenPlant]
    var tasks: [CareTask]

    init(plants: [GardenPlant] = [], tasks: [CareTask] = []) {
        self.plants = plants
        self.tasks = tasks
    }

    var isEmpty: Bool { plants.isEmpty }

    /// Today's tasks of one kind, in the order they were added.
    func tasks(_ kind: CareKind) -> [CareTask] {
        tasks.filter { $0.kind == kind }
    }

    func plant(named name: String) -> GardenPlant? {
        plants.first { $0.name == name }
    }

    func add(_ plant: GardenPlant) {
        withAnimation { plants.append(plant) }
    }

    /// Done, all clear and remind-me all take the task off today's list.
    /// `withAnimation` makes the card or row slide away instead of vanishing.
    func complete(_ task: CareTask) {
        withAnimation { tasks.removeAll { $0.id == task.id } }
    }

    func completeAll(_ kind: CareKind) {
        withAnimation { tasks.removeAll { $0.kind == kind } }
    }

    /// Swap in another garden's contents (Settings → load demo / clear).
    func replace(with other: Garden) {
        withAnimation {
            plants = other.plants
            tasks = other.tasks
        }
    }
}

// MARK: - Demo garden (the Figma story)

extension Garden {
    /// The plants and tasks shown in the Figma prototype. A computed property, so every call
    /// returns a fresh garden (previews don't share state with each other).
    static var demo: Garden {
        let marigold = GardenPlant(name: "Marigold", photo: "avatar_marigold", dataId: 903)
        let hibiscus = GardenPlant(name: "Chinese Hibiscus", photo: "avatar_hibiscus", dataId: 67)
        let aloe = GardenPlant(name: "Aloe vera", photo: "avatar_aloe", dataId: 62)
        let spider = GardenPlant(name: "Spider plant", photo: "dx_spider", dataId: 12)
        let money = GardenPlant(name: "Money plant", photo: "dx_money", dataId: 2)
        let tulsi = GardenPlant(name: "Tulsi", photo: "dx_tulsi", dataId: nil)

        return Garden(
            plants: [money, tulsi, hibiscus, marigold, spider, aloe],
            tasks: [
                CareTask(kind: .water, plant: marigold,
                         steps: ["Water the soil, not the flowers", "Stop when water drains from the bottom"]),
                CareTask(kind: .water, plant: hibiscus,
                         steps: ["Push a finger 2 cm in. Water only if dry", "Water until it drains, then let the top dry"]),
                CareTask(kind: .soil, plant: hibiscus, tag: "Feed",
                         steps: ["A handful of vermicompost around the edge", "Water lightly after so it soaks in"]),
                CareTask(kind: .soil, plant: aloe, tag: "Repot",
                         steps: ["Use a shallow clay pot 2 sizes bigger, with holes",
                                 "Gritty mix: coarse sand 35%, garden soil 30%, perlite 25%, vermicompost 10%"]),
                CareTask(kind: .health, plant: marigold, headline: "Spider mites likely", tag: "This week",
                         steps: ["Warm, dry air (45%) is when mites spread fast",
                                 "Look under the leaves for fine webbing and tiny pale dots"],
                         prevent: "Mist the undersides of the leaves on warm mornings"),
                CareTask(kind: .health, plant: hibiscus, headline: "Aphids on new shoots", tag: "This week",
                         steps: ["Warming days bring aphids to soft new growth",
                                 "Check the newest leaves and flower buds for small green clusters"],
                         prevent: "A strong spray of plain water knocks them off"),
            ]
        )
    }
}

// MARK: - Plant photo

/// Shows a garden plant's picture: the photo the user took, else its demo avatar, else a leaf icon.
/// One place for this logic, so every screen shows the same picture for the same plant.
struct PlantPhoto: View {
    let plant: GardenPlant

    var body: some View {
        if let data = plant.userPhoto, let image = UIImage(data: data) {
            Image(uiImage: image).resizable().scaledToFill()
        } else if let name = plant.photo {
            Image(name).resizable().scaledToFill()
        } else {
            ZStack {
                Color.kMint
                Image(systemName: "leaf.fill").foregroundStyle(Color.kGreen)
            }
        }
    }
}

