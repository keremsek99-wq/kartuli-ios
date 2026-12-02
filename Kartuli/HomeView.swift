import SwiftUI
import KartuliKit

struct HomeView: View {
    @EnvironmentObject private var model: AppModel
    @State private var showCellar = false
    @State private var showOptions = false
    @State private var showTable = false

    var body: some View {
        TimelineView(.periodic(from: .now, by: 15)) { context in
            let ready = model.readyJars(now: context.date).count
            let owned = model.ownedLetters
            Screen {
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 20) {
                        header
                        harvest(owned: owned.count)
                        playButton
                        cellarRow(ready: ready)
                        if model.remindersAllowed == nil && !model.saved.jars.isEmpty {
                            reminderCard
                        }
                        phraseSection
                        letters(owned: owned)
                    }
                    .padding(.bottom, 12)
                }
            }
        }
        .sheet(isPresented: $showCellar) {
            CellarView()
                .environmentObject(model)
        }
        .sheet(isPresented: $showTable) {
            TableView()
                .environmentObject(model)
        }
        .task { await model.refreshReminderState() }
        .sheet(isPresented: $showOptions) {
            OptionsView()
                .environmentObject(model)
                .presentationDetents([.medium])
        }
    }

    private var header: some View {
        HStack {
            Button {
                showOptions = true
            } label: {
                Text("ქ")
                    .font(Typo.georgian(26))
                    .foregroundStyle(Palette.night)
            }
            .buttonStyle(Press3D(fill: Palette.amber, edge: Palette.amberEdge, radius: 15, depth: 4))
            .frame(width: 44, height: 48)
            .accessibilityLabel("Options")
            Spacer()
            Button {
                showTable = true
            } label: {
                Chip(text: "\(Cellar.servedWords(model.saved.jars)) on the table", ink: Palette.vine)
            }
            .buttonStyle(.plain)
        }
    }

    private var reminderCard: some View {
        HStack(spacing: 12) {
            Image(systemName: "bell.fill")
                .font(.system(size: 20, weight: .bold))
                .foregroundStyle(Palette.amber)
            Text("Tell me when a qvevri is ready")
                .font(Typo.display(16))
                .fixedSize(horizontal: false, vertical: true)
            Spacer()
            Button {
                Task { await model.turnOnReminders() }
            } label: {
                Text("Turn on")
                    .font(Typo.display(14))
                    .foregroundStyle(Palette.night)
                    .padding(.horizontal, 14)
                    .frame(height: 44)
                    .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Palette.amber))
            }
            .buttonStyle(.plain)
        }
        .padding(.leading, 14)
        .padding(.trailing, 10)
        .padding(.vertical, 10)
        .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(Palette.cellar))
    }

    private func harvest(owned: Int) -> some View {
        VStack(spacing: 8) {
            ZStack {
                Qvevri(level: Double(owned) / 33, clay: Palette.cellar, liquid: Palette.amber, lid: Palette.edge)
                    .frame(width: 190, height: 190)
                Text("\(owned)/33")
                    .font(Typo.display(30))
                    .foregroundStyle(owned > 12 ? Palette.night : Palette.text)
                    .offset(y: 34)
            }
            .accessibilityElement()
            .accessibilityLabel("\(owned) of 33 letters")
            Text("LETTERS HARVESTED")
                .font(Typo.label(13))
                .tracking(1)
                .foregroundStyle(Palette.muted)
        }
        .frame(maxWidth: .infinity)
    }

    @ViewBuilder private var playButton: some View {
        if let next = model.nextLesson {
            Button {
                Haptic.tap()
                model.route = .lesson(next.id)
            } label: {
                HStack(spacing: 12) {
                    Text("Lesson \(next.id)")
                        .font(Typo.display(19))
                    Text(next.letters.map { $0.glyph }.joined(separator: " "))
                        .font(Typo.georgian(24))
                }
                .foregroundStyle(Palette.night)
            }
            .buttonStyle(Press3D())
            .frame(height: 66)
        } else {
            Text("All 33 letters are yours. Keep opening your qvevri to bring every word to the table.")
                .font(Typo.display(17))
                .foregroundStyle(Palette.muted)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(18)
                .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(Palette.cellar))
        }
    }

    private func cellarRow(ready: Int) -> some View {
        Button {
            showCellar = true
        } label: {
            HStack(spacing: 10) {
                Qvevri(level: 0.8)
                    .frame(width: 38, height: 38)
                Text(ready > 0 ? "\(ready) qvevri ready to open" : (model.saved.jars.isEmpty ? "Your cellar is empty" : "Your qvevri are resting"))
                    .font(Typo.display(16))
                    .foregroundStyle(Palette.text)
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(Palette.amber)
            }
            .padding(.horizontal, 12)
            .frame(height: 56)
            .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(ready > 0 ? Palette.raised : Palette.cellar))
            .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(ready > 0 ? Palette.amber : Color.clear, lineWidth: 2.5))
        }
        .buttonStyle(.plain)
    }

    private var phraseSection: some View {
        let done = model.saved.donePhrases ?? []
        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Sentences")
                    .font(Typo.display(16))
                Spacer()
                Text("\(done.count) / \(Phrasebook.units.count)")
                    .font(Typo.display(15))
                    .foregroundStyle(Palette.violet)
            }
            ForEach(Phrasebook.units) { unit in
                let open = model.saved.completedLessons >= unit.unlockAfterLesson
                let finished = done.contains(unit.id)
                Button {
                    guard open else { return }
                    Haptic.tap()
                    model.route = .phrases(unit.id)
                } label: {
                    HStack(spacing: 12) {
                        Image(systemName: finished ? "checkmark" : (open ? "text.bubble.fill" : "lock.fill"))
                            .font(.system(size: 15, weight: .bold))
                            .foregroundStyle(open ? Palette.night : Palette.locked)
                            .frame(width: 36, height: 36)
                            .background(Circle().fill(finished ? Palette.vine : (open ? Palette.violet : Palette.raised)))
                        VStack(alignment: .leading, spacing: 1) {
                            Text(open ? unit.frame : unit.title)
                                .font(open ? Typo.georgian(18, weight: 600) : Typo.display(16))
                                .foregroundStyle(open ? Palette.text : Palette.locked)
                            Text(open ? unit.title : "Opens after lesson \(unit.unlockAfterLesson)")
                                .font(Typo.label(12))
                                .foregroundStyle(open ? Palette.muted : Palette.locked)
                        }
                        Spacer()
                        if open {
                            Image(systemName: "chevron.right")
                                .font(.system(size: 14, weight: .bold))
                                .foregroundStyle(Palette.violet)
                        }
                    }
                    .padding(.horizontal, 12)
                    .frame(height: 58)
                    .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(Palette.cellar))
                    .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(open && !finished ? Palette.violet : Color.clear, lineWidth: 2))
                }
                .buttonStyle(.plain)
                .disabled(!open)
            }
        }
    }

    private func letters(owned: [String]) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Letters")
                    .font(Typo.display(16))
                Spacer()
                Text("\(owned.count) / 33")
                    .font(Typo.display(15))
                    .foregroundStyle(Palette.amber)
            }
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 5), count: 11), spacing: 5) {
                ForEach(Curriculum.teachingOrder, id: \.self) { glyph in
                    let mine = owned.contains(glyph)
                    Text(glyph)
                        .font(Typo.georgian(15, weight: 600))
                        .foregroundStyle(mine ? Palette.night : Palette.locked)
                        .frame(maxWidth: .infinity)
                        .aspectRatio(1, contentMode: .fit)
                        .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(mine ? Palette.amber : Palette.cellar))
                }
            }
        }
    }
}

/// Tester controls. Not part of the product design.
struct OptionsView: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ZStack {
            Palette.night.ignoresSafeArea()
            VStack(alignment: .leading, spacing: 18) {
                Text("Tester options")
                    .font(Typo.display(24))
                Toggle(isOn: $model.saved.fastRest) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Fast rest")
                            .font(Typo.display(17))
                        Text("A qvevri rests one minute per day instead of a real day.")
                            .font(Typo.label(13))
                            .foregroundStyle(Palette.muted)
                    }
                }
                .tint(Palette.vine)
                Text(Speaker.shared.sourceDescription)
                    .font(Typo.label(13))
                    .foregroundStyle(Palette.muted)
                Spacer()
                PrimaryButton(title: "Erase progress and start over", fill: Palette.pomegranate, edge: Palette.pomegranateEdge) {
                    model.reset()
                    dismiss()
                }
            }
            .padding(24)
            .foregroundStyle(Palette.text)
        }
    }
}
