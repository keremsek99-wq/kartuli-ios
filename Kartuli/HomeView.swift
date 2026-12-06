import StoreKit
import SwiftUI
import KartuliKit

struct HomeView: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.requestReview) private var requestReview
    @State private var showCellar = false
    @State private var showOptions = false
    @State private var showTable = false
    @State private var letterPick: LetterPick?
    @State private var showPaywall = false

    /// Open a paid part of the app, or the paywall when it is not owned yet.
    private func go(_ route: AppModel.Route, free: Bool) {
        if free || model.isPremium { model.route = route } else { showPaywall = true }
    }

    var body: some View {
        TimelineView(.periodic(from: .now, by: 15)) { context in
            let ready = model.readyJars(now: context.date).count
            let owned = model.ownedLetters
            Screen {
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 20) {
                        header
                        harvest(owned: owned.count)
                        path
                        // A jar that is ready comes before a new lesson: recalling on time is what makes it stick.
                        if ready > 0 {
                            cellarRow(ready: ready)
                            playButton
                        } else {
                            playButton
                            cellarRow(ready: ready)
                        }
                        if model.remindersAllowed == nil && !model.saved.jars.isEmpty {
                            reminderCard
                        }
                        signSection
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
        #if DEBUG
        .onAppear {
            switch model.demoSheet {
            case "paywall": showPaywall = true
            case "cellar": showCellar = true
            case "profile": showOptions = true
            case "table": showTable = true
            default: break
            }
            model.demoSheet = nil
        }
        #endif
        .task(id: model.reviewDue) {
            // Ask after Home has settled, right after a lesson the learner just finished.
            guard model.reviewDue else { return }
            try? await Task.sleep(for: .seconds(1))
            model.reviewDue = false
            requestReview()
        }
        .sheet(isPresented: $showOptions) {
            ProfileView()
                .environmentObject(model)
        }
        .sheet(isPresented: $showPaywall) {
            PaywallView()
                .environmentObject(model)
        }
        .sheet(item: $letterPick) { pick in
            LetterSheet(glyph: pick.glyph)
                .environmentObject(model)
                .presentationDetents([.medium, .large])
        }
    }

    private var header: some View {
        HStack {
            Button {
                showOptions = true
            } label: {
                Text(model.nameGlyphs.first ?? "ქ")
                    .font(Typo.georgian(26))
                    .foregroundStyle(Palette.night)
            }
            .buttonStyle(Press3D(fill: Palette.amber, edge: Palette.amberEdge, radius: 15, depth: 4))
            .frame(width: 44, height: 48)
            .accessibilityLabel("Profile")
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
        VStack(spacing: 6) {
            Qvevri(level: Double(owned) / 33, clay: Palette.cellar, liquid: Palette.amber, lid: Palette.edge)
                .frame(width: 150, height: 150)
            // The count sits under the jar: inside it, the number crossed the wine line and half of it vanished.
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text("\(owned)")
                    .font(Typo.display(40))
                    .foregroundStyle(Palette.amber)
                Text("/ 33")
                    .font(Typo.display(22))
                    .foregroundStyle(Palette.muted)
            }
            Text("LETTERS HARVESTED")
                .font(Typo.label(13))
                .tracking(1)
                .foregroundStyle(Palette.muted)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement()
        .accessibilityLabel("\(owned) of 33 letters")
    }

    /// Every lesson as a stop on a line: finished ones can be played again, the next one glows, the rest wait.
    private var path: some View {
        let done = model.saved.completedLessons
        return ScrollViewReader { proxy in
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 0) {
                    ForEach(Curriculum.lessons) { lesson in
                        let finished = lesson.id <= done
                        let next = lesson.id == done + 1
                        HStack(spacing: 0) {
                            if lesson.id > 1 {
                                Rectangle()
                                    .fill(finished || next ? Palette.vineEdge : Palette.line)
                                    .frame(width: 18, height: 4)
                                    .padding(.bottom, 22)
                            }
                            Button {
                                guard finished || next else { return }
                                Haptic.tap()
                                go(.lesson(lesson.id), free: model.canOpen(lessonID: lesson.id))
                            } label: {
                                VStack(spacing: 6) {
                                    Text(lesson.isWordPack ? String((lesson.rounds.first?.word.glyph ?? "").prefix(2)) : lesson.letters.prefix(2).map { $0.glyph }.joined())
                                        .font(Typo.georgian(20))
                                        .foregroundStyle(finished || next ? Palette.night : Palette.locked)
                                        .frame(width: 56, height: 56)
                                        .background(Circle().fill(finished ? Palette.vine : (next ? Palette.amber : Palette.raised)))
                                        .background(Circle().fill(finished ? Palette.vineEdge : (next ? Palette.amberEdge : Palette.deep)).offset(y: 5))
                                        .overlay(alignment: .topTrailing) {
                                            if finished {
                                                Image(systemName: "checkmark")
                                                    .font(.system(size: 10, weight: .black))
                                                    .foregroundStyle(Palette.vine)
                                                    .frame(width: 20, height: 20)
                                                    .background(Circle().fill(Palette.night))
                                            }
                                        }
                                    Text("\(lesson.id)")
                                        .font(Typo.label(12))
                                        .foregroundStyle(next ? Palette.amber : (finished ? Palette.muted : Palette.locked))
                                }
                                .frame(height: 86)
                            }
                            .buttonStyle(.plain)
                            .disabled(!(finished || next))
                            .accessibilityLabel(finished ? "Play lesson \(lesson.id) again" : (next ? "Start lesson \(lesson.id)" : "Lesson \(lesson.id), locked"))
                        }
                        .id(lesson.id)
                    }
                }
                .padding(.horizontal, 2)
            }
            .onAppear {
                proxy.scrollTo(min(done + 1, Curriculum.lessons.count), anchor: .center)
            }
        }
    }

    @ViewBuilder private var playButton: some View {
        if let next = model.nextLesson {
            Button {
                Haptic.tap()
                go(.lesson(next.id), free: model.canOpen(lessonID: next.id))
            } label: {
                HStack(spacing: 12) {
                    if !model.canOpen(lessonID: next.id) {
                        Image(systemName: "lock.fill")
                            .font(.system(size: 15, weight: .bold))
                    }
                    (next.title.map { Text(loc: $0) } ?? Text("Lesson \(next.id)"))
                        .font(Typo.display(19))
                    if !next.isWordPack {
                        Text(next.letters.map { $0.glyph }.joined(separator: " "))
                            .font(Typo.georgian(24))
                    }
                }
                .foregroundStyle(Palette.night)
            }
            .buttonStyle(Press3D())
            .frame(height: 66)
        } else {
            Text("Every lesson is done. Keep opening your qvevri to bring every word to the table.")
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
            .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(ready > 0 ? Palette.amber : Color.clear, lineWidth: 2.5))
        }
        .buttonStyle(.plain)
    }

    /// Open sign rounds and the next one to come.
    @ViewBuilder private var signSection: some View {
        let done = model.saved.completedLessons
        let firstLocked = SignRound.all.first { done < $0.afterLesson }?.id
        let shown = SignRound.all.filter { done >= $0.afterLesson || $0.id == firstLocked }
        VStack(alignment: .leading, spacing: 10) {
            Text("Street signs")
                .font(Typo.display(16))
            ForEach(shown) { round in
                let open = done >= round.afterLesson
                let stars = model.signStars(round.id)
                Button {
                    guard open else { return }
                    Haptic.tap()
                    go(.signs(round.id), free: Access.isFree(signRoundID: round.id))
                } label: {
                    HStack(spacing: 12) {
                        Image(systemName: open ? "signpost.right.fill" : "lock.fill")
                            .font(.system(size: 15, weight: .bold))
                            .foregroundStyle(open ? Palette.night : Palette.locked)
                            .frame(width: 36, height: 36)
                            .background(Circle().fill(open ? Palette.sky : Palette.raised))
                        VStack(alignment: .leading, spacing: 1) {
                            Text(loc: round.title)
                                .font(Typo.display(16))
                                .foregroundStyle(open ? Palette.text : Palette.locked)
                            Text(open ? "Read 10 signs" : "Opens after lesson \(round.afterLesson)")
                                .font(Typo.label(12))
                                .foregroundStyle(open ? Palette.muted : Palette.locked)
                        }
                        Spacer()
                        if open {
                            HStack(spacing: 2) {
                                ForEach(0..<3, id: \.self) { slot in
                                    Image(systemName: slot < stars ? "star.fill" : "star")
                                        .font(.system(size: 13, weight: .bold))
                                        .foregroundStyle(slot < stars ? Palette.amber : Palette.edge)
                                }
                            }
                            .accessibilityElement()
                            .accessibilityLabel("\(stars) of 3 stars")
                        }
                    }
                    .padding(.horizontal, 12)
                    .frame(height: 58)
                    .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(Palette.cellar))
                    .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(open && stars == 0 ? Palette.sky : Color.clear, lineWidth: 2))
                }
                .buttonStyle(.plain)
                .disabled(!open)
            }
        }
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
            // Open units and the next one to come; the rest would only make the screen longer.
            let firstLocked = Phrasebook.units.first { model.saved.completedLessons < $0.unlockAfterLesson }?.id
            ForEach(Phrasebook.units.filter { model.saved.completedLessons >= $0.unlockAfterLesson || $0.id == firstLocked }) { unit in
                let open = model.saved.completedLessons >= unit.unlockAfterLesson
                let finished = done.contains(unit.id)
                Button {
                    guard open else { return }
                    Haptic.tap()
                    go(.phrases(unit.id), free: Access.isFree(phraseUnitID: unit.id))
                } label: {
                    HStack(spacing: 12) {
                        Image(systemName: finished ? "checkmark" : (open ? "text.bubble.fill" : "lock.fill"))
                            .font(.system(size: 15, weight: .bold))
                            .foregroundStyle(open ? Palette.night : Palette.locked)
                            .frame(width: 36, height: 36)
                            .background(Circle().fill(finished ? Palette.vine : (open ? Palette.violet : Palette.raised)))
                        VStack(alignment: .leading, spacing: 1) {
                            Text(verbatim: open ? unit.frame : loc(unit.title))
                                .font(open ? Typo.georgian(18, weight: 600) : Typo.display(16))
                                .foregroundStyle(open ? Palette.text : Palette.locked)
                            (open ? Text(loc: unit.title) : Text("Opens after lesson \(unit.unlockAfterLesson)"))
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
                    .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(open && !finished ? Palette.violet : Color.clear, lineWidth: 2))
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
    }
}
