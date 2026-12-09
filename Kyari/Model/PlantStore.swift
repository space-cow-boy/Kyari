// PlantStore.swift
// Reads the care facts (plants.json) and the growth-stage pictures that ship inside the app.
// Nothing is downloaded at runtime.
import SwiftUI
import UIKit

/// Loads the plant data once at launch and hands out plants and their pictures.
/// `@Observable` so it can go into the environment like the Garden does.
@Observable
final class PlantStore {
    let plants: [Plant]

    init() {
        // `guard ... else` handles the "file missing or broken" case first and leaves an empty list,
        // so the app still opens and just shows no care facts.
        guard let url = Bundle.main.url(forResource: "plants", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let list = try? JSONDecoder().decode([Plant].self, from: data) else {
            plants = []
            return
        }
        plants = list
    }

    /// Plants whose common, botanical or Hindi (Hinglish) name contains the text, A to Z.
    /// Empty text gives every plant. Searching "Genda" finds Marigold.
    func search(_ text: String) -> [Plant] {
        let query = text.trimmingCharacters(in: .whitespaces)
        let matches = query.isEmpty ? plants : plants.filter {
            $0.commonName.localizedCaseInsensitiveContains(query) || $0.scientificName.localizedCaseInsensitiveContains(query)
                || ($0.hinglishName?.localizedCaseInsensitiveContains(query) ?? false)
        }
        return matches.sorted { $0.commonName.localizedCaseInsensitiveCompare($1.commonName) == .orderedAscending }
    }

    /// Care facts for a dataset plant_id, or nil if this plant isn't in plants.json.
    func plant(_ id: Int) -> Plant? {
        plants.first { $0.plantId == String(id) }
    }

    /// A picture of the plant at a growth stage. Uses the photo (Resources/Photos, e.g. photo_67_s3.jpg,
    /// made with Figma AI for the demo plants) when there is one, otherwise our Blender render (stage_67_s3.png).
    /// These are plain bundle files (not in the asset catalog), so we load them by path.
    func stageImage(_ plant: Plant, _ stage: GrowthStage) -> UIImage? {
        let name = "\(plant.plantId)_s\(stage.rawValue)"
        guard let path = Bundle.main.path(forResource: "photo_\(name)", ofType: "jpg")
                ?? Bundle.main.path(forResource: "stage_\(name)", ofType: "png") else {
            return nil
        }
        return UIImage(contentsOfFile: path)
    }

    /// True if the picture for this stage is a photo (opaque, with its own background) rather than a cut-out render.
    func hasPhoto(_ plant: Plant, _ stage: GrowthStage) -> Bool {
        Bundle.main.path(forResource: "photo_\(plant.plantId)_s\(stage.rawValue)", ofType: "jpg") != nil
    }

    /// True if we have any picture for this plant at this stage, without loading it.
    func hasStageImage(_ plant: Plant, _ stage: GrowthStage) -> Bool {
        let name = "\(plant.plantId)_s\(stage.rawValue)"
        return Bundle.main.path(forResource: "photo_\(name)", ofType: "jpg") != nil
            || Bundle.main.path(forResource: "stage_\(name)", ofType: "png") != nil
    }
}

extension UIImage {
    /// The colour of the top-left pixel: the plain background of our plant photos.
    var cornerColor: UIColor? {
        guard let cg = cgImage else { return nil }
        var pixel = [UInt8](repeating: 0, count: 4)
        guard let ctx = CGContext(data: &pixel, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4,
                                  space: CGColorSpaceCreateDeviceRGB(),
                                  bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
        // Draw the image so its top-left pixel lands on our 1x1 canvas.
        ctx.draw(cg, in: CGRect(x: 0, y: -CGFloat(cg.height) + 1, width: CGFloat(cg.width), height: CGFloat(cg.height)))
        return UIColor(red: CGFloat(pixel[0]) / 255, green: CGFloat(pixel[1]) / 255, blue: CGFloat(pixel[2]) / 255, alpha: 1)
    }
}
