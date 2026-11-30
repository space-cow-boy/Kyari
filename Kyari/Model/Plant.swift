// Plant.swift
// Care facts for one plant. tools/import_assets.py copies them from the dataset into plants.json,
// word for word; empty fields stay empty.
import Foundation

/// One row of the care dataset. `Codable` lets JSONDecoder fill it straight from plants.json.
/// Every field is text, exactly as in the dataset, so nothing is rounded or guessed on the way in.
struct Plant: Codable, Identifiable, Hashable {
    let plantId: String
    let commonName: String
    let scientificName: String
    let subCategory: String
    let lightLevel: String
    let wateringEveryDays: String
    let waterBufferDays: String
    let minTempC: String
    let maxTempC: String
    let idealHumidityPct: String
    let toxicToCats: String
    let toxicToDogs: String
    let directSunHours: String
    let soilMix: String
    let pot: String
    let fertilizer: String
    let repotting: String
    let pruning: String
    let propagation: String
    let commonPests: String
    let pestWarning: String
    let indiaSeasons: String
    let colourVariants: String
    let slug: String

    var id: String { plantId }

    /// The JSON uses the dataset's snake_case column names; this maps each one to the Swift name above.
    enum CodingKeys: String, CodingKey {
        case plantId = "plant_id", commonName = "common_name", scientificName = "scientific_name"
        case subCategory = "sub_category", lightLevel = "light_level", wateringEveryDays = "watering_every_days"
        case waterBufferDays = "water_buffer_days", minTempC = "min_temp_c", maxTempC = "max_temp_c"
        case idealHumidityPct = "ideal_humidity_pct", toxicToCats = "toxic_to_cats", toxicToDogs = "toxic_to_dogs"
        case directSunHours = "direct_sun_hours", soilMix = "soil_mix", pot, fertilizer, repotting, pruning
        case propagation, commonPests = "common_pests", pestWarning = "pest_warning"
        case indiaSeasons = "india_seasons", colourVariants = "colour_variants", slug
    }

    /// Short pet-safety line for the plant page. In the dataset 1 = toxic, 0 = not toxic, empty = no source says.
    /// Matching on the (cats, dogs) pair keeps the three cases readable.
    var petNote: String {
        switch (toxicToCats, toxicToDogs) {
        case ("1", _), (_, "1"): return "Toxic to pets"
        case ("0", "0"): return "Pet safe"
        default: return "Unknown — keep away from pets"
        }
    }
}

/// The four growth stages we render in Blender (BLENDER_PLAN stage table).
/// The raw value is the stage number used in the picture names, e.g. stage_67_s3.png.
enum GrowthStage: Int, CaseIterable, Identifiable {
    case seedling = 1, young, established, mature
    var id: Int { rawValue }
    var title: String {
        switch self {
        case .seedling: "Seedling"
        case .young: "Young"
        case .established: "Established"
        case .mature: "Mature"
        }
    }
}
