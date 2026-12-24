import FamilyControls
import HushKit
import SwiftUI

/// The M1 screen: one group, a way to choose what is in it, and one button
/// that puts its shield up and takes it down.
struct BlockView: View {
    let model: AppModel

    @State private var isChoosing = false
    /// What the picker edits. Every change is handed to the model, which saves it.
    @State private var draft = FamilyActivitySelection()

    var body: some View {
        // Centred when it fits, scrolling when the text is set very large.
        ViewThatFits(in: .vertical) {
            summary
            ScrollView {
                summary
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .safeAreaInset(edge: .bottom) {
            actions
        }
        .animation(Theme.motion, value: model.isBlocking)
        .sensoryFeedback(.impact, trigger: model.isBlocking)
        .familyActivityPicker(isPresented: $isChoosing, selection: $draft)
        .onChange(of: draft) { _, selection in
            model.updateSelection(selection)
        }
    }

    private var summary: some View {
        VStack(spacing: 32) {
            status
            groupCard
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 20)
    }

    private var status: some View {
        VStack(spacing: 12) {
            Image(systemName: model.isBlocking ? "moon.zzz.fill" : "moon")
                .font(.system(size: 64))
                .foregroundStyle(model.isBlocking ? Theme.accent : Theme.textSecondary)
                .contentTransition(.symbolEffect(.replace))
                .frame(height: 76)
                .accessibilityHidden(true)

            Text(model.isBlocking ? "Hush is on" : "Hush is off")
                .font(.system(.largeTitle, design: .rounded, weight: .semibold))
                .foregroundStyle(Theme.textPrimary)

            Text(model.isBlocking ? "Your distractions are asleep." : "Nothing is blocked right now.")
                .font(.body)
                .foregroundStyle(Theme.textSecondary)
        }
        .multilineTextAlignment(.center)
        .accessibilityElement(children: .combine)
    }

    private var groupCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 4) {
                Text(model.group.name.uppercased())
                    .font(.caption.weight(.semibold))
                    .kerning(0.8)
                    .foregroundStyle(Theme.textSecondary)

                Text(model.group.selection.summary ?? "Nothing chosen yet")
                    .font(.system(.title3, design: .rounded, weight: .medium))
                    .foregroundStyle(Theme.textPrimary)
            }

            if !model.group.selection.isEmpty {
                SelectionIcons(selection: model.group.selection)
            }

            Button {
                draft = model.group.selection
                isChoosing = true
            } label: {
                HStack {
                    Text(model.group.selection.isEmpty ? "Choose what to block" : "Change")
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.footnote.weight(.semibold))
                        .accessibilityHidden(true)
                }
                .font(.body.weight(.medium))
                .foregroundStyle(Theme.accent)
                .padding(.top, 14)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .overlay(alignment: .top) {
                Rectangle()
                    .fill(Theme.hairline)
                    .frame(height: 1)
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: Theme.cornerRadius, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: Theme.cornerRadius, style: .continuous)
                .strokeBorder(Theme.hairline)
        }
    }

    private var actions: some View {
        VStack(spacing: 12) {
            if let note {
                Text(note)
                    .font(.footnote)
                    .foregroundStyle(Theme.textSecondary)
                    .multilineTextAlignment(.center)
            }

            if model.isBlocking {
                Button("Unblock") {
                    model.unblock()
                }
                .buttonStyle(SecondaryButtonStyle())
            } else {
                Button("Block now") {
                    model.block()
                }
                .buttonStyle(PrimaryButtonStyle())
                .disabled(!model.canBlock)
            }
        }
        .padding(.horizontal, 24)
        .padding(.top, 12)
        .padding(.bottom, 12)
        .background(Theme.background)
    }

    /// One line above the button when something needs saying.
    private var note: String? {
        switch model.storageProblem {
        case .couldNotSave:
            return "Hush couldn't save your choice. Try choosing again."
        case .couldNotLoad:
            return "Hush couldn't read what you chose before. Choose again."
        case nil:
            break
        }

        switch model.obstacle {
        case .nothingChosen:
            return model.isBlocking ? nil : "Choose something to block first."
        case .tooManyApps(let limit):
            return "iOS can block up to \(limit) apps picked one by one. Pick whole categories to block more."
        case .tooManyCategories(let limit):
            return "iOS can block up to \(limit) categories at once."
        case .noPermission:
            return "Screen Time access is off, so Hush can't block again after this."
        case nil:
            return nil
        }
    }
}
