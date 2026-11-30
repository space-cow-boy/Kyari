// CareSheet.swift
// The sheet that opens from a Care row (Figma "Sheet / Water", "Sheet / Soil", "Sheet / Health").
// One card per task with numbered steps. Finishing a task removes it; when the list is empty the sheet closes.
import SwiftUI

/// The care sheet for one kind of care. Lists today's tasks of that kind from the shared Garden.
struct CareSheet: View {
    let kind: CareKind
    @Environment(Garden.self) private var garden
    @Environment(ShellModel.self) private var shell
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        let tasks = garden.tasks(kind)

        ScrollView {
            VStack(spacing: 12) {
                header(count: tasks.count)
                markAllButton(count: tasks.count)

                ForEach(tasks) { task in
                    // Two closures: what "done" does, and what tapping the plant does.
                    TaskCard(task: task,
                             onDone: { garden.complete(task) },
                             onOpenPlant: { openPlantPage(task.plant) })
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 20)
            .padding(.bottom, 30)
        }
        // Close the sheet by itself once the last task is gone.
        .onChange(of: tasks.isEmpty) { _, isEmpty in
            if isEmpty { dismiss() }
        }
    }

    /// Icon, title (and for health a short count), and the round close button.
    private func header(count: Int) -> some View {
        HStack(spacing: 12) {
            Image(kind.icon).resizable().frame(width: 48, height: 48)
            VStack(alignment: .leading, spacing: 2) {
                Text(kind.title).font(.heading(26)).foregroundStyle(Color.kInk)
                if kind == .health {
                    Text("\(count) things to watch this week")
                        .font(.system(size: 13))
                        .foregroundStyle(Color.kSubtle)
                }
            }
            Spacer()
            Button { dismiss() } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(Color.kInk)
                    .frame(width: 44, height: 44)
                    .background(.white, in: Circle())
                    .overlay(Circle().stroke(Color.kHairline))
            }
            .buttonStyle(.plain)
        }
    }

    /// The big green button that finishes every task in this sheet at once.
    private func markAllButton(count: Int) -> some View {
        Button {
            garden.completeAll(kind)
            dismiss()
        } label: {
            Label(kind == .health ? "Mark All as Checked (\(count))" : "Mark All Done", systemImage: "checkmark")
                .font(.system(size: 16, weight: .semibold))
                .frame(maxWidth: .infinity)
                .padding(14)
                .foregroundStyle(.white)
                .background(Color.kGreen, in: Capsule())
                .shadow(color: Color(hex: 0x0A401F, opacity: 0.25), radius: 2, y: 3)
        }
        .buttonStyle(.plain)
    }

    /// Close the sheet, then open the plant's profile page behind it.
    private func openPlantPage(_ plant: GardenPlant) {
        shell.careSheet = nil
        shell.openPlant = plant
    }
}

/// One plant's task: photo, name (or the health headline), an optional tag, then the steps.
struct TaskCard: View {
    let task: CareTask
    var onDone: () -> Void
    var onOpenPlant: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            // The photo and name open the plant page.
            Button(action: onOpenPlant) { titleRow }
                .buttonStyle(.plain)

            StepList(steps: task.steps)

            if let prevent = task.prevent {
                Text("Prevent: \(prevent.lowercasedFirst)")
                    .font(.system(size: 11.5))
                    .foregroundStyle(Color.kGreen)
            }

            // Health tasks are checks, so they get their own two answers instead of the big button.
            if task.kind == .health {
                HStack(spacing: 10) {
                    Button("All clear", action: onDone).buttonStyle(PillButton(filled: true))
                    Button("Remind me in 3 days", action: onDone).buttonStyle(PillButton(filled: false))
                }
            }
        }
        .padding(12)
        .background(.white, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(Color.kHairline))
    }

    private var titleRow: some View {
        HStack(spacing: 12) {
            Image(task.plant.photo).resizable().scaledToFill()
                .frame(width: 44, height: 44)
                .clipShape(Circle())
                .padding(2)
                .overlay(Circle().stroke(Color.kAmber, lineWidth: 2.5))

            VStack(alignment: .leading, spacing: 2) {
                // Health cards lead with the problem; the others lead with the plant name.
                Text(task.headline ?? task.plant.id)
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(Color.kInk)
                if task.headline != nil {
                    Text(task.plant.id).font(.system(size: 13)).foregroundStyle(Color.kSubtle)
                }
            }

            Spacer()

            if let tag = task.tag {
                Text(tag)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(Color.kSoilText)
                    .padding(.horizontal, 10).padding(.vertical, 4)
                    .background(Color.kSoilChip, in: Capsule())
            }
        }
        .contentShape(Rectangle())
    }
}

/// Numbered steps in a soft beige box.
struct StepList: View {
    let steps: [String]

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            // `enumerated()` pairs each step with its position, so we can print 1, 2, 3...
            // The offset is unique, so it doubles as the ForEach id.
            ForEach(Array(steps.enumerated()), id: \.offset) { index, step in
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text("\(index + 1)").fontWeight(.bold).foregroundStyle(Color.kGreen)
                    Text(step).foregroundStyle(Color.kInk)
                }
            }
        }
        .font(.system(size: 13))
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(Color(hex: 0xF6F3EC), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}

/// A ButtonStyle controls how a button looks, including while it's pressed.
/// Green filled pill or white outlined pill (the two health buttons).
struct PillButton: ButtonStyle {
    let filled: Bool

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 15, weight: .semibold))
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .foregroundStyle(filled ? .white : Color.kGreen)
            .background(filled ? Color.kGreen : .white, in: Capsule())
            .overlay(Capsule().stroke(filled ? .clear : Color.kHairline))
            .opacity(configuration.isPressed ? 0.7 : 1)   // a little fade while the finger is down
    }
}

private extension String {
    /// "Mist the leaves" -> "mist the leaves", so it reads well after "Prevent:".
    var lowercasedFirst: String { prefix(1).lowercased() + dropFirst() }
}

#Preview("Water") {
    CareSheet(kind: .water).previewEnvironment()
}

#Preview("Soil") {
    CareSheet(kind: .soil).previewEnvironment()
}

#Preview("Health") {
    CareSheet(kind: .health).previewEnvironment()
}
