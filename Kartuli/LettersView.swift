import SwiftUI
import KartuliKit

/// All 33 letters, the harvested ones lit. Moved off Home, where seven rows of tiles made the screen long.
struct LettersView: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.dismiss) private var dismiss
    @State private var letterPick: LetterPick?

    var body: some View {
        let owned = model.ownedLetters
        ZStack {
            Palette.night.ignoresSafeArea()
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 16) {
                    HStack(alignment: .firstTextBaseline) {
                        Text("Letters")
                            .font(Typo.display(28))
                        Text("\(owned.count) / 33")
                            .font(Typo.display(17))
                            .foregroundStyle(Palette.amber)
                        Spacer()
                        Button {
                            dismiss()
                        } label: {
                            Image(systemName: "xmark")
                                .font(.system(size: 16, weight: .bold))
                                .foregroundStyle(Palette.muted)
                                .frame(width: 44, height: 44)
                        }
                        .accessibilityLabel("Close")
                    }
                    // Seven across, so each letter is big enough to tap.
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 7), count: 7), spacing: 7) {
                        ForEach(Curriculum.teachingOrder, id: \.self) { glyph in
                            let mine = owned.contains(glyph)
                            Button {
                                Haptic.tap()
                                letterPick = LetterPick(glyph: glyph)
                            } label: {
                                Text(glyph)
                                    .font(Typo.georgian(22, weight: 600))
                                    .foregroundStyle(mine ? Palette.night : Palette.locked)
                                    .frame(maxWidth: .infinity)
                                    .aspectRatio(1, contentMode: .fit)
                                    .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(mine ? Palette.amber : Palette.cellar))
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel(mine ? "Letter \(glyph)" : "Letter \(glyph), not harvested yet")
                        }
                    }
                }
                .padding(24)
            }
            .foregroundStyle(Palette.text)
        }
        .sheet(item: $letterPick) { pick in
            LetterSheet(glyph: pick.glyph)
                .environmentObject(model)
                .presentationDetents([.medium, .large])
        }
    }
}
