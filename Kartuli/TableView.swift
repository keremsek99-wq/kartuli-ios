import SwiftUI
import KartuliKit

/// The supra table: every word the learner has recalled with no help through the whole rest ladder.
struct TableView: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.dismiss) private var dismiss

    private var servedJars: [Jar] { model.saved.jars.filter { $0.served } }

    var body: some View {
        let served = Cellar.servedWords(model.saved.jars)
        let seat = Seat.current(served: served)
        let next = Seat.next(served: served)
        ZStack {
            Palette.night.ignoresSafeArea()
            VStack(alignment: .leading, spacing: 18) {
                HStack {
                    Kvi(mood: .happy, level: 0.25, clay: Palette.vineEdge, liquid: Palette.vine, lid: nil, animated: false)
                        .frame(width: 52, height: 52)
                    VStack(alignment: .leading, spacing: 0) {
                        Text("Your table")
                            .font(Typo.display(26))
                        Text("სუფრა")
                            .font(Typo.georgian(18, weight: 600))
                            .foregroundStyle(Palette.muted)
                    }
                    Spacer()
                    Chip(text: "\(served) served", ink: Palette.vine)
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 18, weight: .bold))
                            .foregroundStyle(Palette.muted)
                            .frame(width: 44, height: 44)
                    }
                    .accessibilityLabel("Close")
                }

                // The table in plain words: what these are and how a word gets here.
                Text("Words you have learned: each one recalled with no hints in three reviews in a row. The more you learn, the better your seat.")
                    .font(Typo.label(14))
                    .foregroundStyle(Palette.muted)
                    .fixedSize(horizontal: false, vertical: true)

                VStack(alignment: .leading, spacing: 10) {
                    HStack(spacing: 8) {
                        ForEach(Seat.ladder, id: \.english) { step in
                            let mine = step == seat
                            VStack(spacing: 1) {
                                Text(step.georgian)
                                    .font(Typo.georgian(15))
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.7)
                                (mine ? Text("\(loc(step.english)) · you") : Text(loc: step.english))
                                    .font(Typo.label(11))
                            }
                            .foregroundStyle(mine ? Palette.night : Palette.muted)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 8)
                            .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(mine ? Palette.amber : Palette.raised))
                        }
                    }
                    if let next {
                        let span = max(next.seat.threshold - seat.threshold, 1)
                        ProgressView(value: Double(served - seat.threshold), total: Double(span))
                            .tint(Palette.amber)
                        Text("\(next.remaining) more words to sit as \(loc(next.seat.english))")
                            .font(Typo.label(12))
                            .foregroundStyle(Palette.muted)
                    } else {
                        Text("You sit at the head of the table.")
                            .font(Typo.label(12))
                            .foregroundStyle(Palette.muted)
                    }
                }
                .padding(14)
                .background(RoundedRectangle(cornerRadius: 22, style: .continuous).fill(Palette.cellar))

                if servedJars.isEmpty {
                    Spacer()
                    Text("Nothing here yet. A word arrives after three reviews in a row with no hints.")
                        .font(Typo.display(18))
                        .foregroundStyle(Palette.muted)
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: .infinity)
                    Spacer()
                } else {
                    ScrollView(showsIndicators: false) {
                        VStack(spacing: 10) {
                            ForEach(servedJars) { jar in
                                ForEach(jar.words, id: \.glyph) { word in
                                    HStack(spacing: 12) {
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text(word.glyph)
                                                .font(Typo.georgian(22, weight: 600))
                                                .foregroundStyle(Palette.night)
                                            Text("\(word.latin) · \(loc(word.meaning))")
                                                .font(Typo.label(13))
                                                .foregroundStyle(Palette.night.opacity(0.75))
                                        }
                                        Spacer()
                                        Button {
                                            Speaker.shared.say(word.glyph)
                                        } label: {
                                            Image(systemName: "speaker.wave.2.fill")
                                                .font(.system(size: 16, weight: .bold))
                                                .foregroundStyle(Palette.text)
                                                .frame(width: 44, height: 44)
                                                .background(Circle().fill(Palette.night))
                                        }
                                        .accessibilityLabel("Hear \(word.latin)")
                                    }
                                    .padding(.leading, 16)
                                    .padding(.trailing, 10)
                                    .padding(.vertical, 8)
                                    .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(Palette.text))
                                }
                            }
                        }
                        .padding(14)
                        .background(RoundedRectangle(cornerRadius: 28, style: .continuous).fill(Palette.skyEdge))
                    }
                }
            }
            .padding(24)
            .foregroundStyle(Palette.text)
        }
    }
}
