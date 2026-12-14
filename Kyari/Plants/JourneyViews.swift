// JourneyViews.swift
// A plant's growth journey: the photo strip on the plant page (Figma "Section / Growth journey"),
// adding a new photo (Figma "Journey / Add photo"), and the full-screen replay (Figma "Replay / ...").
import SwiftUI

// MARK: - Section on the plant page

/// Photos in date order with their day, then "Watch the replay" and "Add photo".
struct GrowthJourneySection: View {
    let plant: GardenPlant
    var onAddPhoto: () -> Void
    var onReplay: () -> Void

    var body: some View {
        let photos = plant.journeyPhotos
        VStack(alignment: .leading, spacing: 10) {
            SectionTitle(text: "Growth journey")
            VStack(spacing: 14) {
                if photos.isEmpty {
                    Text("Add a photo now and then to see how \(plant.name) grows.")
                        .font(.system(size: 14)).foregroundStyle(Color.kSubtle)
                        .frame(maxWidth: .infinity, alignment: .leading)
                } else {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(alignment: .top, spacing: 10) {
                            ForEach(photos) { photo in
                                JourneyThumb(photo: photo, day: plant.day(of: photo.date),
                                             isLatest: photo.id == photos.last?.id)
                            }
                        }
                        .padding(2)
                    }
                    .defaultScrollAnchor(photos.count > 4 ? .trailing : .leading)   // keep the newest in view
                }
                HStack(spacing: 10) {
                    // Always the full #0B6B35 green (Figma); it only plays once there are two photos.
                    Button { if photos.count >= 2 { onReplay() } } label: { Label("Watch the replay", systemImage: "play.fill") }
                        .buttonStyle(.primary)
                    Button(action: onAddPhoto) { Label("Add photo", systemImage: "camera") }
                        .buttonStyle(.secondary)
                }
                if photos.count < 2 {
                    Text("The replay starts once there are two photos.")
                        .font(.system(size: 12)).foregroundStyle(Color.kSubtle)
                }
            }
            .padding(14)
            .cardStyle()
        }
    }
}

/// One photo in the strip, with "Day 12" and the date under it. The newest has a green ring.
private struct JourneyThumb: View {
    let photo: JourneyPhoto
    let day: Int
    let isLatest: Bool

    var body: some View {
        VStack(spacing: 4) {
            JourneyImage(data: photo.image)
                .frame(width: 58, height: 58)
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(isLatest ? Color.kGreen : .clear, lineWidth: 2.5))
            Text("Day \(day)").font(.system(size: 12, weight: .semibold)).foregroundStyle(Color.kInk)
            Text(photo.date.formatted(.dateTime.day().month(.abbreviated)))
                .font(.system(size: 11)).foregroundStyle(Color.kSubtle)
        }
    }
}

/// A saved JPEG, filled into its frame. Drawn as an overlay on a clear view so a wide photo
/// is cropped instead of making the layout wider than the screen.
struct JourneyImage: View {
    let data: Data
    var body: some View {
        Color.kMint.opacity(0.4)
            .overlay {
                if let image = UIImage(data: data) {
                    Image(uiImage: image).resizable().scaledToFill()
                }
            }
            .clipped()
    }
}

// MARK: - Add a photo

/// Camera first, then the photo with "Add to Tulsi journey", a day chip, an optional note,
/// and Retake / Add to journey.
struct AddJourneyPhotoFlow: View {
    let plant: GardenPlant
    var onAdded: () -> Void
    @Environment(Garden.self) private var garden
    @Environment(\.dismiss) private var dismiss
    @State private var photo: UIImage?
    @State private var note = ""

    var body: some View {
        if let photo {
            ZStack(alignment: .bottom) {
                // The photo sits in an overlay so its size can't stretch the screen: a wide photo is
                // cropped to the screen instead of pushing the text and buttons off the edges.
                Color.black
                    .overlay { Image(uiImage: photo).resizable().scaledToFill() }
                    .clipped()
                    .ignoresSafeArea()
                VStack(alignment: .leading, spacing: 12) {
                    Text("Add to \(plant.name) journey").font(.heading(24)).foregroundStyle(Color.kInk)
                    Text("Today, Day \(plant.day(of: .now))")
                        .font(.system(size: 12, weight: .semibold)).foregroundStyle(Color.kGreen)
                        .padding(.horizontal, 10).padding(.vertical, 5)
                        .background(Color.kMint, in: Capsule())
                    TextField("Add a note (optional)", text: $note)
                        .font(.system(size: 15))
                        .padding(12)
                        .background(.white, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    HStack(spacing: 10) {
                        Button("Retake") { self.photo = nil }
                            .buttonStyle(.secondary)
                        Button("Add to journey") {
                            let data = photo.resized(maxSide: 900).jpegData(compressionQuality: 0.75) ?? Data()
                            let trimmed = note.trimmingCharacters(in: .whitespaces)
                            garden.addJourneyPhoto(plant.id, image: data, note: trimmed.isEmpty ? nil : trimmed)
                            onAdded()
                            dismiss()
                        }
                        .buttonStyle(.primary)
                    }
                }
                .padding(18)
                .padding(.bottom, 10)
                .background(Color.kBackground, in: UnevenRoundedRectangle(topLeadingRadius: 28, topTrailingRadius: 28))
            }
            // Only the screen edge, not the keyboard: the panel rises with the keyboard so the note stays visible.
            .ignoresSafeArea(.container, edges: .bottom)
        } else {
            CameraView(onPhoto: { photo = $0 }, onClose: { dismiss() })
        }
    }
}

// MARK: - Replay

/// Full-screen replay: a title card, each photo for a few seconds with its day, then a summary.
/// Tap the right side to go on, the left side to go back.
struct JourneyReplay: View {
    let plant: GardenPlant
    @Environment(\.dismiss) private var dismiss
    /// 0 = title, 1...photos.count = photos, photos.count + 1 = end card.
    @State private var page = 0
    @State private var paused = false

    private var photos: [JourneyPhoto] { plant.journeyPhotos }
    private var lastPage: Int { photos.count + 1 }

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            Group {
                if page == 0 { titleCard }
                else if page <= photos.count { photoCard(photos[page - 1]) }
                else { endCard }
            }
            .id(page)
            .transition(.opacity)

            if page < lastPage {
                // Tap zones: left half back, right half forward.
                HStack(spacing: 0) {
                    Color.clear.contentShape(Rectangle()).onTapGesture { go(-1) }
                    Color.clear.contentShape(Rectangle()).onTapGesture { go(1) }
                }
            }
            topBar
        }
        .statusBarHidden(false)
        .preferredColorScheme(.dark)
        // Move on every 2.5 seconds unless paused or on the end card.
        .task(id: "\(page)-\(paused)") {
            guard !paused, page < lastPage else { return }
            try? await Task.sleep(for: .seconds(2.5))
            if !Task.isCancelled { go(1) }
        }
    }

    private func go(_ step: Int) {
        withAnimation(.easeInOut(duration: 0.4)) { page = min(max(page + step, 0), lastPage) }
    }

    /// Progress dashes, the plant's name, and close.
    private var topBar: some View {
        VStack {
            HStack(alignment: .top) {
                if page < lastPage {
                    VStack(alignment: .leading, spacing: 6) {
                        HStack(spacing: 4) {
                            ForEach(0..<lastPage, id: \.self) { i in
                                Capsule().fill(.white.opacity(i <= page ? 0.95 : 0.35)).frame(width: 16, height: 3)
                            }
                        }
                        if page > 0 { Text(plant.name).font(.system(size: 13, weight: .semibold)).foregroundStyle(.white) }
                    }
                }
                Spacer()
                Button { dismiss() } label: {
                    Image(systemName: "xmark").font(.system(size: 14, weight: .bold)).foregroundStyle(.white)
                        .frame(width: 36, height: 36).background(.black.opacity(0.35), in: Circle())
                }
                .accessibilityLabel("Close replay")
            }
            .padding(.horizontal, 18).padding(.top, 8)
            Spacer()
        }
    }

    private var titleCard: some View {
        ZStack {
            if let last = photos.last {
                JourneyImage(data: last.image).blur(radius: 6).overlay(Color.black.opacity(0.35)).ignoresSafeArea()
            }
            VStack(spacing: 8) {
                Text(plant.name).font(.heading(48)).foregroundStyle(.white)
                    .multilineTextAlignment(.center).minimumScaleFactor(0.6).padding(.horizontal, 24)
                Text("How it has grown").font(.system(size: 17, weight: .semibold)).foregroundStyle(.white)
                if let first = photos.first, let last = photos.last {
                    Text("\(first.date.formatted(.dateTime.day().month(.abbreviated))) to \(last.date.formatted(.dateTime.day().month(.abbreviated)))")
                        .font(.system(size: 14)).foregroundStyle(.white.opacity(0.85))
                }
            }
        }
    }

    private func photoCard(_ photo: JourneyPhoto) -> some View {
        ZStack(alignment: .bottomLeading) {
            JourneyImage(data: photo.image).ignoresSafeArea()
            // Dark at the top and bottom so the progress, close button and text stay readable on bright photos.
            LinearGradient(stops: [.init(color: .black.opacity(0.45), location: 0), .init(color: .clear, location: 0.2),
                                   .init(color: .clear, location: 0.55), .init(color: .black.opacity(0.6), location: 1)],
                           startPoint: .top, endPoint: .bottom).ignoresSafeArea()
            HStack(alignment: .bottom) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(photo.note ?? "Day \(plant.day(of: photo.date))")
                        .font(.heading(28)).foregroundStyle(.white)
                    Text("\(photo.date.formatted(.dateTime.day().month(.abbreviated))), day \(plant.day(of: photo.date))")
                        .font(.system(size: 14)).foregroundStyle(.white.opacity(0.85))
                }
                Spacer()
                Button { paused.toggle() } label: {
                    Image(systemName: paused ? "play.fill" : "pause.fill").font(.system(size: 14, weight: .bold))
                        .foregroundStyle(.white).frame(width: 40, height: 40).background(.white.opacity(0.2), in: Circle())
                }
                .accessibilityLabel(paused ? "Play" : "Pause")
            }
            .padding(20).padding(.bottom, 20)
        }
    }

    /// "Your Tulsi has grown so much!": first and latest side by side, every step, and a few numbers.
    private var endCard: some View {
        let first = photos.first, last = photos.last
        let days = last.map { plant.day(of: $0.date) } ?? 1
        return ZStack {
            LinearGradient(colors: [Color(hex: 0x1E3A22), Color(hex: 0x0E1A10)], startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()
            VStack(alignment: .leading, spacing: 16) {
                Spacer().frame(height: 50)
                Text("Your \(plant.name) has grown so much!").font(.heading(32)).foregroundStyle(.white)
                Text("\(photos.count) photos over \(days) days.").font(.system(size: 15)).foregroundStyle(.white.opacity(0.8))
                HStack(spacing: 10) {
                    if let first { compare(first, highlight: false) }
                    Image(systemName: "arrow.right").font(.system(size: 14, weight: .bold)).foregroundStyle(Color.kInk)
                        .frame(width: 32, height: 32).background(.white, in: Circle())
                    if let last { compare(last, highlight: true) }
                }
                Text("Every step on the way").font(.system(size: 13, weight: .semibold)).foregroundStyle(.white.opacity(0.8))
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(photos) { photo in
                            JourneyImage(data: photo.image).frame(width: 58, height: 58)
                                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                        }
                    }
                }
                HStack(spacing: 10) {
                    stat("\(days)", "days together")
                    stat("\(photos.count)", "photos so far")
                }
                Spacer()
                Button("Watch again") { withAnimation { page = 0; paused = false } }
                    .font(.system(size: 16, weight: .semibold)).foregroundStyle(Color.kInk)
                    .frame(maxWidth: .infinity).padding(.vertical, 14)
                    .background(.white, in: Capsule())
            }
            .padding(20)
        }
    }

    private func compare(_ photo: JourneyPhoto, highlight: Bool) -> some View {
        JourneyImage(data: photo.image)
            .frame(maxWidth: .infinity).frame(height: 170)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(highlight ? Color.kLime : .clear, lineWidth: 3))
            .overlay(alignment: .bottomLeading) {
                Text("Day \(plant.day(of: photo.date))")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(highlight ? Color.kGreen : .white)
                    .padding(.horizontal, 10).padding(.vertical, 5)
                    .background(highlight ? Color.kLime : .black.opacity(0.5), in: Capsule())
                    .padding(8)
            }
    }

    private func stat(_ value: String, _ label: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(value).font(.system(size: 22, weight: .bold)).foregroundStyle(Color.kLime)
            Text(label).font(.system(size: 12)).foregroundStyle(.white.opacity(0.8))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}

// MARK: - Previews

/// A plant with three coloured "photos", so the previews have something to show.
private extension GardenPlant {
    static var journeyPreview: GardenPlant {
        func swatch(_ color: UIColor) -> Data {
            UIGraphicsImageRenderer(size: CGSize(width: 40, height: 40)).jpegData(withCompressionQuality: 0.8) { ctx in
                color.setFill(); ctx.fill(CGRect(x: 0, y: 0, width: 40, height: 40))
            }
        }
        let start = Calendar.current.date(byAdding: .day, value: -40, to: .now)!
        var plant = GardenPlant(name: "Tulsi", dataId: nil, stage: 1, space: "Balcony", waterEveryDays: 2,
                                userPhoto: swatch(.brown), addedAt: start)
        plant.journey = [
            JourneyPhoto(date: Calendar.current.date(byAdding: .day, value: 11, to: start)!, note: "True leaves", image: swatch(.systemGreen)),
            JourneyPhoto(date: .now, note: "Bushy", image: swatch(.systemTeal)),
        ]
        return plant
    }
}

#Preview("Journey section") {
    GrowthJourneySection(plant: .journeyPreview, onAddPhoto: {}, onReplay: {})
        .padding()
        .background(Color.kBackground)
}

#Preview("Replay") {
    JourneyReplay(plant: .journeyPreview)
}
