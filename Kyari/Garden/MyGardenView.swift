// MyGardenView.swift
// My Garden tab, based on Figma "My Garden / Balcony".
// The balcony picture, plant shadows, plants and name pins are the Figma layers. They are placed on the
// 402 x 635 Figma scene and then scaled up to fill the space between the header and the tab bar.
import SwiftUI

/// Where one plant sits in the balcony scene. All numbers are Figma scene points (402 x 635).
struct GardenItem: Identifiable {
    let id: String            // plant name, matches GardenPlant.id
    let plant: String         // plant image in the asset catalog
    let plantFrame: CGRect
    let shadow: String        // its shadow image
    let shadowFrame: CGRect
    let pin: CGPoint          // top-left corner of the name pin
}

/// The balcony layout copied from Figma. An enum with only static values is just a namespace:
/// it can't be created by mistake and keeps the numbers together.
enum BalconyScene {
    static let size = CGSize(width: 402, height: 635)

    static let items: [GardenItem] = [
        GardenItem(id: "Money plant", plant: "gplant_money", plantFrame: CGRect(x: 0, y: 0, width: 124, height: 270.5),
                   shadow: "gshadow_money", shadowFrame: CGRect(x: 183, y: 211, width: 159, height: 192.5),
                   pin: CGPoint(x: 10, y: 141)),
        GardenItem(id: "Tulsi", plant: "gplant_tulsi", plantFrame: CGRect(x: 323, y: 93, width: 62, height: 148.5),
                   shadow: "gshadow_tulsi", shadowFrame: CGRect(x: 330, y: 120, width: 58, height: 124.5),
                   pin: CGPoint(x: 318, y: 182)),
        GardenItem(id: "Chinese Hibiscus", plant: "gplant_hibiscus", plantFrame: CGRect(x: 238.5, y: 320, width: 86.5, height: 119),
                   shadow: "gshadow_hibiscus", shadowFrame: CGRect(x: 271.5, y: 248, width: 85, height: 191.5),
                   pin: CGPoint(x: 215, y: 384)),
        GardenItem(id: "Marigold", plant: "gplant_marigold", plantFrame: CGRect(x: 33, y: 359.5, width: 74.5, height: 123),
                   shadow: "gshadow_marigold", shadowFrame: CGRect(x: 52, y: 423.5, width: 172, height: 60.5),
                   pin: CGPoint(x: 25, y: 418)),
        GardenItem(id: "Spider plant", plant: "gplant_spider", plantFrame: CGRect(x: 157.5, y: 401.5, width: 244.5, height: 219.5),
                   shadow: "gshadow_spider", shadowFrame: CGRect(x: 243.5, y: 248.5, width: 161.5, height: 340),
                   pin: CGPoint(x: 244, y: 468)),
        GardenItem(id: "Aloe vera", plant: "gplant_aloe", plantFrame: CGRect(x: 62, y: 426.5, width: 160.5, height: 121.5),
                   shadow: "gshadow_aloe", shadowFrame: CGRect(x: 113, y: 475, width: 174.5, height: 75.5),
                   pin: CGPoint(x: 89, y: 479)),
    ]
}

/// The My Garden screen: a compact header, then the balcony scene filling the rest.
struct MyGardenView: View {
    @Environment(ShellModel.self) private var shell
    @Environment(Garden.self) private var garden

    var body: some View {
        VStack(spacing: 0) {
            header

            // GeometryReader tells us how much room is left under the header,
            // so the 402 x 635 scene can be scaled to fill it.
            GeometryReader { geo in
                // Use the bigger of the two ratios so the scene always fills the space;
                // the sides get trimmed a little on tall phones.
                let scale = max(geo.size.height / BalconyScene.size.height, geo.size.width / BalconyScene.size.width)
                let leftShift = (geo.size.width - BalconyScene.size.width * scale) / 2   // keep it centred

                scene
                    .frame(width: BalconyScene.size.width, height: BalconyScene.size.height, alignment: .topLeading)
                    // scaleEffect grows the drawing (and its tap areas) without changing the layout,
                    // and `.topLeading` keeps the top-left corner pinned while it grows.
                    .scaleEffect(scale, anchor: .topLeading)
                    .offset(x: leftShift)
                    .frame(width: geo.size.width, height: geo.size.height, alignment: .topLeading)
                    .clipped()
                    .overlay(alignment: .top) { topFade }
                    .overlay(alignment: .bottom) { bottomBar }
            }
        }
        .background(Color.kBackground)
    }

    /// Space name (a menu to switch spaces), weather and profile on one row, so the scene gets the height.
    private var header: some View {
        HStack(spacing: 10) {
            // Menu shows a small pop-up list when tapped. Only the balcony has art for now.
            Menu {
                Button("Balcony") {}
                Button("Back balcony") {}.disabled(true)
                Button("Bedroom") {}.disabled(true)
            } label: {
                HStack(spacing: 6) {
                    Text("Balcony").font(.heading(34)).lineLimit(1).minimumScaleFactor(0.7)
                    Image(systemName: "chevron.down").font(.system(size: 15, weight: .bold))
                }
                .foregroundStyle(Color.kInk)
            }
            Spacer(minLength: 4)
            WeatherCard()
            ProfileButton()
        }
        .padding(.horizontal, 16)
        .padding(.top, 8)
        .padding(.bottom, 10)
    }

    /// Backdrop, then all shadows, then all plants, then all pins, so pins always sit on top.
    private var scene: some View {
        ZStack(alignment: .topLeading) {
            Image("garden_backdrop_balcony").resizable().scaledToFill()
                .frame(width: BalconyScene.size.width, height: BalconyScene.size.height)
                .clipped()

            ForEach(sceneItems) { item in
                Image(item.shadow).resizable().scaledToFill()
                    .frame(width: item.shadowFrame.width, height: item.shadowFrame.height)
                    .offset(x: item.shadowFrame.minX, y: item.shadowFrame.minY)
                    .allowsHitTesting(false)   // shadows should never steal a tap
            }

            ForEach(sceneItems) { item in
                Image(item.plant).resizable().scaledToFill()
                    .frame(width: item.plantFrame.width, height: item.plantFrame.height)
                    .offset(x: item.plantFrame.minX, y: item.plantFrame.minY)
                    .onTapGesture { open(item.id) }
            }

            ForEach(sceneItems) { item in
                Button { open(item.id) } label: {
                    GardenPin(label: item.id, needsCare: needsCare(item.id))
                }
                .buttonStyle(.plain)
                .offset(x: item.pin.x, y: item.pin.y)
            }
        }
    }

    /// Soft cream fade at the top of the scene, so the picture blends into the header.
    private var topFade: some View {
        LinearGradient(colors: [Color(hex: 0xF6F1E9), Color(hex: 0xF6F1E9, opacity: 0)], startPoint: .top, endPoint: .bottom)
            .frame(height: 40)
            .allowsHitTesting(false)
    }

    /// "Add plant" button and the space page dots, floating over the bottom of the scene.
    private var bottomBar: some View {
        HStack {
            Button { shell.addPlant() } label: {
                HStack(spacing: 8) {
                    Text("+").font(.system(size: 18, weight: .bold))
                    Text("Add plant").font(.system(size: 12.5, weight: .semibold))
                }
                .foregroundStyle(.white)
                .padding(.leading, 10).padding(.trailing, 12).padding(.vertical, 8)
                .background(Color.kGreen, in: Capsule())
            }
            .buttonStyle(.plain)
            Spacer()
        }
        .overlay { Image("page_dots").resizable().frame(width: 56, height: 24) }
        .padding(.horizontal, 14)
        .padding(.bottom, 14)
    }

    /// The balcony art only has the six Figma plants: draw the ones the user has in their garden.
    /// Other plants (and an empty garden) show an empty balcony for now.
    private var sceneItems: [GardenItem] {
        BalconyScene.items.filter { item in garden.plants.contains { $0.name == item.id } }
    }

    /// A plant needs care if any of today's tasks is for it.
    private func needsCare(_ name: String) -> Bool {
        garden.tasks.contains { $0.plant.name == name }
    }

    /// Push the plant's profile page.
    private func open(_ name: String) {
        shell.openPlant = garden.plant(named: name)
    }
}

/// Name label over a plant. Amber dot = needs care today, green dot = all good (Figma "Pin").
struct GardenPin: View {
    let label: String
    let needsCare: Bool

    var body: some View {
        HStack(spacing: 6) {
            Image(needsCare ? "pin_dot_due" : "pin_dot_healthy").resizable().frame(width: 7, height: 7)
            Text(label).font(.system(size: 12, weight: .semibold)).foregroundStyle(Color(hex: 0x1D2A1F))
        }
        .padding(.leading, 10).padding(.trailing, 11).padding(.vertical, 5)
        .background(.white.opacity(0.96), in: RoundedRectangle(cornerRadius: 12))
        .shadow(color: Color(hex: 0x291F0F, opacity: 0.16), radius: 2, y: 2)
    }
}

/// Small white weather card in the header (Figma "Weather"). Fixed text until we have real weather.
struct WeatherCard: View {
    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "sun.min")
                .font(.system(size: 20, weight: .medium))
                .foregroundStyle(Color(hex: 0xF2A900))
            VStack(alignment: .leading, spacing: 0) {
                Text("Sunny 22°C").font(.system(size: 14, weight: .bold)).foregroundStyle(Color.kInk)
                Text("5–6 hrs of sun").font(.system(size: 10.5)).foregroundStyle(Color.kSubtle)
            }
            .lineLimit(1)
            .fixedSize()   // never wrap; the card grows to fit instead
        }
        .padding(.leading, 12).padding(.trailing, 14).padding(.vertical, 7)
        .background(.white, in: RoundedRectangle(cornerRadius: 24))
        .shadow(color: Color(hex: 0x4D4066, opacity: 0.12), radius: 7, y: 4)
    }
}

#Preview("My Garden") {
    MyGardenView().previewEnvironment()
}

#Preview("Pins") {
    VStack(spacing: 12) {
        GardenPin(label: "Marigold", needsCare: true)
        GardenPin(label: "Spider plant", needsCare: false)
        WeatherCard()
    }
    .padding()
    .background(Color.kBackground)
}
