import StoreKit
import SwiftUI
import KartuliKit

struct HomeView: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.requestReview) private var requestReview
    @State private var showCellar = false
    @State private var showOptions = false
    @State private var showTable = false
    @State private var showLetters = false
    @State private var showPaywall = false
    @State private var showSayIt = false
    @State private var paywallSource = FunnelSource.lesson
    @State private var lockedTap: Int?
    @State private var showFinishedSigns = false
    @State private var showFinishedPhrases = false

    /// Open a paid part of the app, or the paywall when it is not owned yet.
    private func go(_ route: AppModel.Route, free: Bool, source: String) {
        if free || model.isPremium {
            model.route = route
        } else {
            paywallSource = source
            showPaywall = true
        }
    }

    var body: some View {
        TimelineView(.periodic(from: .now, by: 15)) { context in
            let ready = model.readyJars(now: context.date).count
            let owned = model.ownedLetters
            Screen {
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 20) {
                        header
                        // In January the letter count becomes the month's challenge: same number, same sheet.
                        if let phase = januaryPhase(context.date) {
                            january(owned: owned.count, coming: phase == .coming)
                        } else {
                            harvest(owned: owned.count)
                        }
                        path
                        // A jar that is ready comes before a new lesson: recalling on time is what makes it stick.
                        if ready > 0 {
                            cellarRow(ready: ready)
                            playButton
                        } else {
                            playButton
                            cellarRow(ready: ready)
                        }
                        if SayItToday.words.contains(where: { (SayItToday.readable(after: $0) ?? 0) > model.saved.completedLessons }) {
                            sayItRow
                        }
                        if model.remindersAllowed == nil && !model.saved.jars.isEmpty {
                            reminderCard
                        }
                        signSection
                        phraseSection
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
            case "letters": showLetters = true
            case "sayit": showSayIt = true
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
            PaywallView(source: paywallSource)
                .environmentObject(model)
        }
        .sheet(isPresented: $showLetters) {
            LettersView()
                .environmentObject(model)
        }
        .sheet(isPresented: $showSayIt) {
            SayItView()
                .environmentObject(model)
        }
    }

    /// The badge says it is the profile; the chip says what it counts (words recalled cleanly three times).
    private var header: some View {
        HStack(spacing: 10) {
            Button {
                showOptions = true
            } label: {
                HStack(spacing: 10) {
                    Text(model.nameGlyphs.first ?? "ქ")
                        .font(Typo.georgian(24))
                        .foregroundStyle(Palette.night)
                        .frame(width: 44, height: 44)
                        .background(RoundedRectangle(cornerRadius: 15, style: .continuous).fill(Palette.amber))
                        .background(RoundedRectangle(cornerRadius: 15, style: .continuous).fill(Palette.amberEdge).offset(y: 4))
                    Text("Profile")
                        .font(Typo.display(16))
                        .foregroundStyle(Palette.text)
                }
                .padding(.bottom, 4)
            }
            .buttonStyle(.plain)
            Spacer()
            Button {
                showTable = true
            } label: {
                Chip(text: "Words learned: \(Cellar.servedWords(model.saved.jars))", ink: Palette.vine)
            }
            .buttonStyle(.plain)
        }
    }

    private var reminderCard: some View {
        HStack(spacing: 12) {
            Image(systemName: "bell.fill")
                .font(.system(size: 20, weight: .bold))
                .foregroundStyle(Palette.amber)
            Text("Remind me when a review is due")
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

    /// The jar beside its count, not above it: the letters grid it used to sit over now opens from here.
    private func harvest(owned: Int) -> some View {
        Button {
            Haptic.tap()
            showLetters = true
        } label: {
            HStack(spacing: 16) {
                Qvevri(level: Double(owned) / 33, clay: Palette.raised, liquid: Palette.amber, lid: Palette.edge)
                    .frame(width: 84, height: 84)
                VStack(alignment: .leading, spacing: 2) {
                    // The count sits beside the jar: inside it, the number crossed the wine line and half of it vanished.
                    HStack(alignment: .firstTextBaseline, spacing: 4) {
                        Text("\(owned)")
                            .font(Typo.display(36))
                            .foregroundStyle(Palette.amber)
                        Text("/ 33")
                            .font(Typo.display(20))
                            .foregroundStyle(Palette.muted)
                    }
                    Text("LETTERS HARVESTED")
                        .font(Typo.label(12))
                        .tracking(1)
                        .foregroundStyle(Palette.muted)
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.right")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(Palette.amber)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background(RoundedRectangle(cornerRadius: 22, style: .continuous).fill(Palette.cellar))
        }
        .buttonStyle(.plain)
        .accessibilityElement()
        .accessibilityLabel("\(owned) of 33 letters")
        .accessibilityAddTraits(.isButton)
    }

    private enum JanuaryPhase { case coming, on }

    /// December: the card is there and says it starts on 1 January. January: the challenge runs. Otherwise: nil.
    private func januaryPhase(_ date: Date) -> JanuaryPhase? {
        #if DEBUG
        switch AppModel.demoScreen {
        case "january", "januarydone": return .on
        case "januarysoon": return .coming
        default: break
        }
        #endif
        if JanuaryChallenge.isOn(date) { return .on }
        if JanuaryChallenge.isComing(date) { return .coming }
        return nil
    }

    /// "33 letters in January" (the App Store event of the same name). Letters read before January count, so
    /// nobody starts behind; past the free lessons it says plainly that the rest comes with Kartuli Full.
    private func january(owned: Int, coming: Bool) -> some View {
        let done = owned >= JanuaryChallenge.goal && !coming
        let paidAhead = !done && !model.isPremium
        return Button {
            Haptic.tap()
            showLetters = true
        } label: {
            HStack(spacing: 14) {
                Kvi(
                    mood: done ? .happy : (coming ? .calm : .wake),
                    level: max(0.12, Double(owned) / Double(JanuaryChallenge.goal)),
                    clay: done ? Palette.vineEdge : Palette.amberEdge,
                    liquid: done ? Palette.vine : Palette.amber,
                    lid: done ? nil : Palette.text,
                    animated: true
                )
                .frame(width: 84, height: 84)
                VStack(alignment: .leading, spacing: 4) {
                    Text("JANUARY CHALLENGE")
                        .font(Typo.label(12))
                        .tracking(1)
                        .foregroundStyle(done ? Palette.vine : Palette.amber)
                    Text("33 letters in January")
                        .font(Typo.display(18))
                        .foregroundStyle(Palette.text)
                    if coming {
                        Text("Starts 1 January")
                            .font(Typo.label(13))
                            .foregroundStyle(Palette.amber)
                    }
                    HStack(alignment: .firstTextBaseline, spacing: 4) {
                        Text(verbatim: "\(owned)")
                            .font(Typo.display(28))
                            .foregroundStyle(done ? Palette.vine : Palette.amber)
                        Text(verbatim: "/ \(JanuaryChallenge.goal)")
                            .font(Typo.display(17))
                            .foregroundStyle(Palette.muted)
                    }
                    progressBar(owned: owned, done: done)
                    Group {
                        if done {
                            Text("All 33 letters read before February.")
                        } else if paidAhead && owned >= JanuaryChallenge.freeLetters {
                            Text("Letters 11 to 33 come with Kartuli Full.")
                        } else {
                            Text("Read every letter before February. The ones you already know count too.")
                        }
                    }
                    .font(Typo.label(12))
                    .foregroundStyle(Palette.muted)
                    .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .background(RoundedRectangle(cornerRadius: 22, style: .continuous).fill(Palette.cellar))
            .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).strokeBorder(done ? Palette.vine : Palette.amber, lineWidth: 2))
        }
        .buttonStyle(.plain)
        .accessibilityElement()
        .accessibilityLabel("January challenge: \(owned) of 33 letters")
        .accessibilityAddTraits(.isButton)
    }

    /// Thirty-three short marks, one per letter: the free ten are no different from the rest.
    private func progressBar(owned: Int, done: Bool) -> some View {
        HStack(spacing: 2) {
            ForEach(0..<JanuaryChallenge.goal, id: \.self) { index in
                Capsule()
                    .fill(index < owned ? (done ? Palette.vine : Palette.amber) : Palette.line)
                    .frame(height: 6)
            }
        }
        .frame(maxWidth: 220)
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
                                Haptic.tap()
                                if finished || next {
                                    go(.lesson(lesson.id), free: model.canOpen(lessonID: lesson.id), source: FunnelSource.lesson)
                                } else {
                                    withAnimation(.easeInOut(duration: 0.2)) { lockedTap = lesson.id }
                                }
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
                            .accessibilityLabel(finished ? "Play lesson \(lesson.id) again" : (next ? "Start lesson \(lesson.id)" : "Lesson \(lesson.id), locked"))
                        }
                        .id(lesson.id)
                    }
                }
                .padding(.horizontal, 2)
            }
            .onAppear {
                proxy.scrollTo(min(done + 1, Curriculum.lessons.count), anchor: .center)
                #if DEBUG
                if AppModel.demoScreen == "locked" { lockedTap = min(done + 2, Curriculum.lessons.count) }
                #endif
            }
            .overlay(alignment: .bottom) {
                if let id = lockedTap {
                    lockedNote(id)
                        .transition(.opacity)
                        .offset(y: 30)
                }
            }
            .task(id: lockedTap) {
                guard lockedTap != nil else { return }
                #if DEBUG
                if AppModel.demoScreen == "locked" { return }
                #endif
                try? await Task.sleep(for: .seconds(3))
                withAnimation(.easeInOut(duration: 0.2)) { lockedTap = nil }
            }
        }
        .padding(.bottom, lockedTap == nil ? 0 : 30)
    }

    /// Answer to a tap on a lesson that is not open yet.
    private func lockedNote(_ id: Int) -> some View {
        let paid = !model.isPremium && !Access.isFree(lessonID: id)
        return HStack(spacing: 8) {
            Image(systemName: "lock.fill")
                .font(.system(size: 12, weight: .bold))
            Text(paid ? "Lesson \(id) opens after lesson \(id - 1). It is part of Kartuli Full." : "Lesson \(id) opens after lesson \(id - 1).")
                .font(Typo.label(13))
                .fixedSize(horizontal: false, vertical: true)
        }
        .foregroundStyle(Palette.muted)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    @ViewBuilder private var playButton: some View {
        if let next = model.nextLesson {
            Button {
                Haptic.tap()
                go(.lesson(next.id), free: model.canOpen(lessonID: next.id), source: FunnelSource.lesson)
            } label: {
                HStack(spacing: 12) {
                    if !model.canOpen(lessonID: next.id) {
                        Image(systemName: "lock.fill")
                            .font(.system(size: 15, weight: .bold))
                    } else if model.place(inLesson: next.id) != nil {
                        Text("Continue")
                            .font(Typo.display(19))
                        Text(verbatim: "·")
                            .font(Typo.display(19))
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
            Text("Every lesson is done. Keep reviewing until every word is learned.")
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
                Kvi(
                    mood: ready > 0 ? .wake : .sleep,
                    level: 0.8,
                    clay: ready > 0 ? Palette.amberEdge : Palette.edge,
                    liquid: ready > 0 ? Palette.amber : Palette.violetEdge,
                    lid: ready > 0 ? Palette.text : Palette.violet,
                    animated: ready > 0
                )
                .frame(width: 38, height: 38)
                Text(ready > 0 ? "Reviews ready: \(ready)" : (model.saved.jars.isEmpty ? "Nothing to review yet" : "No review due yet"))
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

    /// Words to say on the first day, heard before they can be read. Free, and gone once every one is readable.
    private var sayItRow: some View {
        Button {
            Haptic.tap()
            showSayIt = true
        } label: {
            HStack(spacing: 12) {
                Image(systemName: "speaker.wave.2.fill")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(Palette.night)
                    .frame(width: 38, height: 38)
                    .background(Circle().fill(Palette.sky))
                VStack(alignment: .leading, spacing: 1) {
                    Text("Say it today")
                        .font(Typo.display(16))
                        .foregroundStyle(Palette.text)
                    Text(verbatim: "გამარჯობა · მადლობა · გაუმარჯოს")
                        .font(Typo.georgian(13, weight: 600))
                        .foregroundStyle(Palette.muted)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(Palette.sky)
            }
            .padding(.horizontal, 12)
            .frame(height: 58)
            .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(Palette.cellar))
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Say it today: ten words to use before you can read them")
    }

    /// Open sign rounds and the next one to come.
    @ViewBuilder private var signSection: some View {
        let done = model.saved.completedLessons
        let firstLocked = SignRound.all.first { done < $0.afterLesson }?.id
        let reachable = SignRound.all.filter { done >= $0.afterLesson || $0.id == firstLocked }
        let finished = reachable.filter { model.signStars($0.id) == 3 }
        let shown = showFinishedSigns ? reachable : reachable.filter { model.signStars($0.id) < 3 }
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Street signs")
                    .font(Typo.display(16))
                Spacer()
                foldButton(count: finished.count, open: $showFinishedSigns, ink: Palette.sky)
            }
            ForEach(shown) { round in
                let open = done >= round.afterLesson
                let paid = !model.isPremium && !Access.isFree(signRoundID: round.id)
                let stars = model.signStars(round.id)
                Button {
                    guard open else { return }
                    Haptic.tap()
                    go(.signs(round.id), free: Access.isFree(signRoundID: round.id), source: FunnelSource.sign)
                } label: {
                    HStack(spacing: 12) {
                        Image(systemName: open && !paid ? "signpost.right.fill" : "lock.fill")
                            .font(.system(size: 15, weight: .bold))
                            .foregroundStyle(open ? Palette.night : Palette.locked)
                            .frame(width: 36, height: 36)
                            .background(Circle().fill(open ? Palette.sky : Palette.raised))
                        VStack(alignment: .leading, spacing: 1) {
                            Text(loc: round.title)
                                .font(Typo.display(16))
                                .foregroundStyle(open ? Palette.text : Palette.locked)
                            lockNote(open: open, paid: paid, afterLesson: round.afterLesson, openText: "Read 10 signs")
                        }
                        Spacer()
                        if open && !paid {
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
            // Open units and the next one to come; the rest would only make the screen longer. Finished ones fold away.
            let firstLocked = Phrasebook.units.first { model.saved.completedLessons < $0.unlockAfterLesson }?.id
            let reachable = Phrasebook.units.filter { model.saved.completedLessons >= $0.unlockAfterLesson || $0.id == firstLocked }
            let finishedCount = reachable.filter { done.contains($0.id) }.count
            HStack {
                Text("Sentences")
                    .font(Typo.display(16))
                Spacer()
                foldButton(count: finishedCount, open: $showFinishedPhrases, ink: Palette.violet)
                Text("\(done.count) / \(Phrasebook.units.count)")
                    .font(Typo.display(15))
                    .foregroundStyle(Palette.violet)
            }
            ForEach(reachable.filter { showFinishedPhrases || !done.contains($0.id) }) { unit in
                let open = model.saved.completedLessons >= unit.unlockAfterLesson
                let paid = !model.isPremium && !Access.isFree(phraseUnitID: unit.id)
                let finished = done.contains(unit.id)
                Button {
                    guard open else { return }
                    Haptic.tap()
                    go(.phrases(unit.id), free: Access.isFree(phraseUnitID: unit.id), source: FunnelSource.phrase)
                } label: {
                    HStack(spacing: 12) {
                        Image(systemName: finished ? "checkmark" : (open && !paid ? "text.bubble.fill" : "lock.fill"))
                            .font(.system(size: 15, weight: .bold))
                            .foregroundStyle(open ? Palette.night : Palette.locked)
                            .frame(width: 36, height: 36)
                            .background(Circle().fill(finished ? Palette.vine : (open ? Palette.violet : Palette.raised)))
                        VStack(alignment: .leading, spacing: 1) {
                            Text(verbatim: open ? unit.frame : loc(unit.title))
                                .font(open ? Typo.georgian(18, weight: 600) : Typo.display(16))
                                .foregroundStyle(open ? Palette.text : Palette.locked)
                            if open && !paid {
                                Text(loc: unit.title)
                                    .font(Typo.label(12))
                                    .foregroundStyle(Palette.muted)
                            } else {
                                lockNote(open: open, paid: paid, afterLesson: unit.unlockAfterLesson, openText: "Read 10 signs")
                            }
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

    /// Under a locked or paid row: when it opens, and whether it is part of Kartuli Full.
    @ViewBuilder private func lockNote(open: Bool, paid: Bool, afterLesson: Int, openText: LocalizedStringKey) -> some View {
        Group {
            if open && paid {
                Text("Part of Kartuli Full")
            } else if open {
                Text(openText)
            } else if paid {
                Text("Kartuli Full · opens after lesson \(afterLesson)")
            } else {
                Text("Opens after lesson \(afterLesson)")
            }
        }
        .font(Typo.label(12))
        .foregroundStyle(open && !paid ? Palette.muted : Palette.locked)
    }

    /// "Finished (3)": shows or folds away the rows already done, so Home stays short as the course goes on.
    @ViewBuilder private func foldButton(count: Int, open: Binding<Bool>, ink: Color) -> some View {
        if count > 0 {
            Button {
                withAnimation(.easeInOut(duration: 0.2)) { open.wrappedValue.toggle() }
            } label: {
                Text(open.wrappedValue ? "Hide finished" : "Show finished (\(count))")
                    .font(Typo.label(13))
                    .foregroundStyle(ink)
                    .frame(height: 32)
            }
            .buttonStyle(.plain)
        }
    }
}
