// AddPlantFlow.swift
// Adding a plant: stage -> name search -> save. Based on Figma "New user: plant stage (after sign in)" (79)
// and "Add plant / Save". The camera and the space set-up screens come later; for now the user picks
// the plant by name from the dataset (all plants in plants.json) and types where it grows.
import SwiftUI

/// The four answers on the Figma stage screen, mapped to our growth stages.
/// Two answers share stage 1 because the renders only have four stages.
enum StartStage: CaseIterable, Identifiable {
    case seed, seedling, young, established
    var id: Self { self }

    var title: String {
        switch self {
        case .seed: "Seed or just sprouting"
        case .seedling: "Small seedling"
        case .young: "Young plant"
        case .established: "Established plant"
        }
    }

    var subtitle: String {
        switch self {
        case .seed: "Sown seeds or the first tiny shoots"
        case .seedling: "Tiny leaves, too young to tell"
        case .young: "Real leaves you can recognise"
        case .established: "Fully grown, may flower or fruit"
        }
    }

    var icon: String {
        switch self {
        case .seed: "circle.dotted"
        case .seedling: "leaf"
        case .young: "leaf.fill"
        case .established: "tree"
        }
    }

    var growthStage: GrowthStage {
        switch self {
        case .seed, .seedling: .seedling
        case .young: .young
        case .established: .established
        }
    }
}

struct AddPlantFlow: View {
    /// true right after sign-in: shows "Skip for now" instead of a close button on the first step.
    var isOnboarding = false
    @Environment(PlantStore.self) private var store
    @Environment(Garden.self) private var garden
    @Environment(\.dismiss) private var dismiss

    private enum Step { case stage, search, save }
    @State private var step: Step = .stage
    @State private var stage: StartStage?
    @State private var query = ""
    @State private var picked: Plant?
    @State private var space = "Balcony"

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            topBar
            switch step {
            case .stage: stageStep
            case .search: searchStep
            case .save: saveStep
            }
        }
        .background(Color.kBackground)
        .animation(.easeInOut(duration: 0.2), value: step)
    }

    // MARK: Top bar

    private var topBar: some View {
        HStack {
            if step != .stage {
                roundButton("chevron.left") { step = step == .save ? .search : .stage }
            }
            Spacer()
            if !(isOnboarding && step == .stage) {
                roundButton("xmark") { dismiss() }
            }
        }
        .frame(height: 44)
        .padding(.horizontal, 16)
        .padding(.top, 8)
    }

    private func roundButton(_ symbol: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(Color.kInk)
                .frame(width: 44, height: 44)
                .background(.white, in: Circle())
                .overlay(Circle().stroke(Color.kHairline))
        }
        .buttonStyle(.plain)
    }

    // MARK: 1. Stage

    private var stageStep: some View {
        VStack(alignment: .leading, spacing: 20) {
            VStack(alignment: .leading, spacing: 8) {
                Text(isOnboarding ? "Let's start your garden" : "Add a plant")
                    .font(.system(size: 14, weight: .semibold)).foregroundStyle(Color.kGreen)
                Text("What stage is your plant at right now?")
                    .font(.heading(30)).foregroundStyle(Color.kInk)
            }

            VStack(spacing: 0) {
                ForEach(StartStage.allCases) { option in
                    Button { stage = option; step = .search } label: { stageRow(option) }
                        .buttonStyle(.plain)
                    if option != StartStage.allCases.last { Divider().padding(.leading, 74) }
                }
            }
            .background(.white, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(Color.kHairline))

            if isOnboarding {
                Button("Skip for now") { dismiss() }
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(Color.kGreen)
                    .frame(maxWidth: .infinity)
            }
            Spacer()
        }
        .padding(.horizontal, 20)
        .padding(.top, 12)
    }

    private func stageRow(_ option: StartStage) -> some View {
        HStack(spacing: 14) {
            Image(systemName: option.icon)
                .font(.system(size: 20))
                .foregroundStyle(Color.kGreen)
                .frame(width: 44, height: 44)
                .background(Color.kMint, in: RoundedRectangle(cornerRadius: 12))
            VStack(alignment: .leading, spacing: 2) {
                Text(option.title).font(.system(size: 16, weight: .bold)).foregroundStyle(Color.kInk)
                Text(option.subtitle).font(.system(size: 13)).foregroundStyle(Color.kSubtle)
            }
            Spacer()
            Image(systemName: "chevron.right").foregroundStyle(Color.kSubtle)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .contentShape(Rectangle())
    }

    // MARK: 2. Name search

    /// All dataset plants whose common or scientific name contains the query, A to Z.
    private var matches: [Plant] {
        let q = query.trimmingCharacters(in: .whitespaces)
        let list = q.isEmpty ? store.plants : store.plants.filter {
            $0.commonName.localizedCaseInsensitiveContains(q) || $0.scientificName.localizedCaseInsensitiveContains(q)
        }
        return list.sorted { $0.commonName < $1.commonName }
    }

    private var searchStep: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Which plant is it?").font(.heading(30)).foregroundStyle(Color.kInk)

            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass").foregroundStyle(Color.kSubtle)
                TextField("Search \(store.plants.count) plants", text: $query)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
            }
            .padding(12)
            .background(.white, in: RoundedRectangle(cornerRadius: 14))
            .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.kHairline))

            List(matches) { plant in
                Button { picked = plant; step = .save } label: {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(plant.commonName).font(.system(size: 16, weight: .semibold)).foregroundStyle(Color.kInk)
                        Text(plant.scientificName).font(.system(size: 13)).italic().foregroundStyle(Color.kSubtle)
                    }
                }
                .listRowBackground(Color.white)
            }
            .listStyle(.plain)
            .clipShape(RoundedRectangle(cornerRadius: 16))
            .overlay {
                if matches.isEmpty {
                    Text("No plant called “\(query)” yet").foregroundStyle(Color.kSubtle)
                }
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 12)
    }

    // MARK: 3. Save

    private var saveStep: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text("Save your plant").font(.heading(30)).foregroundStyle(Color.kInk)

            if let picked {
                VStack(alignment: .leading, spacing: 14) {
                    HStack(spacing: 14) {
                        PlantThumb(plant: preview(picked), size: 64)
                        VStack(alignment: .leading, spacing: 3) {
                            Text(picked.commonName).font(.system(size: 19, weight: .bold)).foregroundStyle(Color.kInk)
                            Text(stage?.title ?? "Stage not set").font(.system(size: 13)).foregroundStyle(Color.kSubtle)
                        }
                    }
                    if let days = Int(picked.wateringEveryDays) {
                        Label("Water about every \(days) days", systemImage: "drop.fill")
                            .font(.system(size: 14)).foregroundStyle(Color.kInk)
                    }
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Where does it grow?").font(.system(size: 14, weight: .semibold)).foregroundStyle(Color.kInk)
                        TextField("e.g. Balcony", text: $space)
                            .padding(12)
                            .background(Color.kBackground, in: RoundedRectangle(cornerRadius: 12))
                    }
                }
                .padding(16)
                .background(.white, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(Color.kHairline))

                Button { save(picked) } label: {
                    Label("Save to my garden", systemImage: "checkmark")
                        .font(.system(size: 16, weight: .semibold))
                        .frame(maxWidth: .infinity)
                        .padding(14)
                        .foregroundStyle(.white)
                        .background(Color.kGreen, in: Capsule())
                }
                .buttonStyle(.plain)
            }
            Spacer()
        }
        .padding(.horizontal, 20)
        .padding(.top, 12)
    }

    /// The plant as it will be saved (also used to show its picture before saving).
    private func preview(_ plant: Plant) -> GardenPlant {
        let place = space.trimmingCharacters(in: .whitespaces)
        return GardenPlant(name: plant.commonName, dataId: Int(plant.plantId),
                           stage: stage?.growthStage.rawValue, space: place.isEmpty ? nil : place,
                           waterEveryDays: Int(plant.wateringEveryDays))
    }

    private func save(_ plant: Plant) {
        garden.add(preview(plant))
        dismiss()
    }
}

#Preview("Add plant (onboarding)") {
    AddPlantFlow(isOnboarding: true).previewEnvironment()
}
