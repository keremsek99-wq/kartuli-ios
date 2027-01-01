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
    @State private var showNameCard = false
    @State private var paywallSource = FunnelSource.lesson
    @State private var lockedTap: Int?
    @State private var showFinishedSigns = false
    @State private var showFinishedPhrases = false
    @State private var showFinishedConversations = false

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
                ScrollViewReader { proxy in
                    ScrollView(showsIndicators: false) {
                        VStack(alignment: .leading, spacing: 20) {
                            header
                            // The course hangs on the left as one churchkhela; what to do today sits beside it.
                            HStack(alignment: .top, spacing: 12) {
                                string
                                VStack(alignment: .leading, spacing: 14) {
                                    // A tap on a walnut that is not open yet answers here, beside the string.
                                    if let id = lockedTap {
                                        lockedNote(id)
                                            .transition(.opacity)
                                    }
                                    // A jar that is ready comes before a new lesson: recalling on time is what makes it stick.
                                    if ready > 0 { cellarRow(ready: ready) }
                                    nextCard
                                    stats(owned: owned.count)
                                    if ready == 0 { cellarRow(ready: ready) }
                                    if SayItToday.words.contains(where: { (SayItToday.readable(after: $0) ?? 0) > model.saved.completedLessons }) {
                                        sayItRow
                                    }
                                    ChurchkhelaNote()
                                }
                            }
                            // In January the letter count becomes the month's challenge: same number, same sheet.
                            if let phase = januaryPhase(context.date) {
                                january(owned: owned.count, coming: phase == .coming)
                            } else {
                                harvest(owned: owned.count)
                            }
                            nameCardRow
                                .id("namerow")
                            if model.remindersAllowed == nil && !model.saved.jars.isEmpty {
                                reminderCard
                            }
                            signSection
                            phraseSection
                            conversationSection
                                .id("conversations")
                        }
                        .padding(.bottom, 12)
                    }
                    #if DEBUG
                    .onAppear {
                        guard let screen = AppModel.demoScreen, ["conversations", "namerow"].contains(screen) else { return }
                        Task {
                            try? await Task.sleep(for: .milliseconds(300))
                            proxy.scrollTo(screen, anchor: .bottom)
                        }
                    }
                    #endif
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
            case "namecard", "namecardedit", "namecardexport": showNameCard = true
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
        .sheet(isPresented: $showNameCard) {
            NameCardView()
                .environmentObject(model)
        }
    }

    /// Hello in Georgian, then the learner's name; the profile sits in a round badge with the first letter of it.
    private var header: some View {
        let hello = SayItToday.words.first { $0.glyph == "გამარჯობა" }
        let name = model.saved.name.trimmingCharacters(in: .whitespacesAndNewlines)
        return HStack(alignment: .top, spacing: 10) {
            VStack(alignment: .leading, spacing: 2) {
                (Text(verbatim: "გამარჯობა").font(Typo.georgian(26)).foregroundStyle(Palette.amber)
                    + Text(verbatim: name.isEmpty ? "" : ", \(name)").font(Typo.display(26)).foregroundStyle(Palette.text))
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                Text(verbatim: "gamarjoba · \(loc(hello?.meaning ?? "hello"))")
                    .font(Typo.label(13, weight: .medium))
                    .foregroundStyle(Palette.muted)
            }
            .accessibilityElement(children: .combine)
            Spacer(minLength: 8)
            Button {
                showOptions = true
            } label: {
                Text(model.nameGlyphs.first ?? "ქ")
                    .font(Typo.georgian(20))
                    .foregroundStyle(Palette.text)
                    .frame(width: 44, height: 44)
                    .background(Circle().fill(Palette.raised))
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Profile")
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
        // The store set's Home frame stays undated, whatever day the screenshots are taken.
        case "home": return nil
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

    /// Every lesson as a walnut on one string, hanging from a hook: finished ones are dipped and can be played again,
    /// the next one has a ring, the rest wait.
    private var string: some View {
        let done = model.saved.completedLessons
        return VStack(spacing: 4) {
            // The hook the string hangs from.
            Path { path in
                path.move(to: CGPoint(x: 12, y: 24))
                path.addLine(to: CGPoint(x: 12, y: 10))
                path.addQuadCurve(to: CGPoint(x: 22, y: 9), control: CGPoint(x: 15, y: 0))
            }
            .stroke(Palette.thread, style: StrokeStyle(lineWidth: 2.5, lineCap: .round))
            .frame(width: 24, height: 24)
            .offset(x: 1)
            .accessibilityHidden(true)
            ChurchkhelaString(
                axis: .vertical,
                done: done,
                bead: CGSize(width: 28, height: Fit.height(21)),
                spacing: 2
            ) { id in
                Haptic.tap()
                let finished = id <= done
                let next = id == done + 1
                if finished || next {
                    go(.lesson(id), free: model.canOpen(lessonID: id), source: FunnelSource.lesson)
                } else {
                    withAnimation(.easeInOut(duration: 0.2)) { lockedTap = id }
                }
            }
            Text(verbatim: "\(Curriculum.lessons.count)")
                .font(Typo.label(11, weight: .bold))
                .foregroundStyle(Palette.muted)
                .accessibilityHidden(true)
        }
        .frame(width: 44)
        .onAppear {
            #if DEBUG
            if AppModel.demoScreen == "locked" { lockedTap = min(done + 2, Curriculum.lessons.count) }
            #endif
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

    /// How far along the string is, and the words that made it to the table (that opens the table).
    private func stats(owned: Int) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text("\(model.saved.completedLessons) of \(Curriculum.lessons.count) dipped")
                .font(Typo.display(22))
            Text("\(owned) of 33 letters")
                .font(Typo.label(13, weight: .medium))
                .foregroundStyle(Palette.muted)
            Button {
                showTable = true
            } label: {
                HStack(spacing: 4) {
                    Text("Words learned: \(Cellar.servedWords(model.saved.jars))")
                    Image(systemName: "chevron.right")
                        .font(.system(size: 11, weight: .bold))
                }
                .font(Typo.label(13))
                .foregroundStyle(Palette.vine)
                .frame(minHeight: 32)
            }
            .buttonStyle(.plain)
        }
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
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Palette.cellar))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(Palette.walnut, lineWidth: 1.5))
    }

    /// The next lesson as a card: its new letters large, a few words it opens, one button.
    @ViewBuilder private var nextCard: some View {
        if let next = model.nextLesson {
            let open = model.canOpen(lessonID: next.id)
            VStack(alignment: .leading, spacing: 6) {
                Text("NEXT · LESSON \(next.id)")
                    .font(Typo.label(12))
                    .tracking(1.2)
                    .foregroundStyle(Palette.amber)
                if next.isWordPack, let title = next.title {
                    Text(loc: title)
                        .font(Typo.display(24))
                        .fixedSize(horizontal: false, vertical: true)
                } else {
                    Text(next.letters.map { $0.glyph }.joined(separator: " "))
                        .font(Typo.georgian(44))
                        .lineLimit(1)
                        .minimumScaleFactor(0.5)
                }
                Text("You’ll read: \(next.words.prefix(3).map { $0.glyph }.joined(separator: ", "))")
                    .font(Typo.label(13, weight: .medium))
                    .foregroundStyle(Palette.muted)
                    .fixedSize(horizontal: false, vertical: true)
                Button {
                    Haptic.tap()
                    go(.lesson(next.id), free: open, source: FunnelSource.lesson)
                } label: {
                    HStack(spacing: 8) {
                        if !open {
                            Image(systemName: "lock.fill")
                                .font(.system(size: 14, weight: .bold))
                        }
                        if model.place(inLesson: next.id) != nil {
                            Text("Continue")
                        } else {
                            Text("Start lesson \(next.id)")
                        }
                    }
                    .font(Typo.display(17))
                    .foregroundStyle(Palette.night)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                }
                .buttonStyle(Press3D(radius: 18, depth: 5))
                .frame(height: 58)
                .padding(.top, 6)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(16)
            .background(RoundedRectangle(cornerRadius: 24, style: .continuous).fill(Palette.cellar))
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

    /// A card or video of any name in Georgian letters, to share. Free for everyone.
    private var nameCardRow: some View {
        Button {
            Haptic.tap()
            showNameCard = true
        } label: {
            HStack(spacing: 12) {
                Text(verbatim: model.nameGlyphs.first ?? "ქ")
                    .font(Typo.georgian(24))
                    .foregroundStyle(Palette.night)
                    .frame(width: 44, height: 44)
                    .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Palette.amber))
                VStack(alignment: .leading, spacing: 1) {
                    Text("Your name in Georgian")
                        .font(Typo.display(16))
                        .foregroundStyle(Palette.text)
                    Text("Make a video to share")
                        .font(Typo.label(13))
                        .foregroundStyle(Palette.muted)
                }
                .multilineTextAlignment(.leading)
                Spacer(minLength: 0)
                Image(systemName: "chevron.right")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(Palette.amber)
            }
            .padding(.horizontal, 14)
            .frame(minHeight: 68)
            .background(RoundedRectangle(cornerRadius: 22, style: .continuous).fill(Palette.cellar))
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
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

    /// Conversations open one after another once the whole alphabet is owned; the next locked one shows what is coming.
    private var conversationSection: some View {
        let done = model.saved.doneConversations ?? []
        let lessons = model.saved.completedLessons
        let firstLocked = Conversations.all.first { !Conversations.isOpen($0, completedLessons: lessons, done: done) }?.id
        let reachable = Conversations.all.filter { Conversations.isOpen($0, completedLessons: lessons, done: done) || $0.id == firstLocked }
        let finishedCount = reachable.filter { done.contains($0.id) }.count
        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Conversations")
                    .font(Typo.display(16))
                Spacer()
                foldButton(count: finishedCount, open: $showFinishedConversations, ink: Palette.amber)
                Text("\(done.count) / \(Conversations.all.count)")
                    .font(Typo.display(15))
                    .foregroundStyle(Palette.amber)
            }
            ForEach(reachable.filter { showFinishedConversations || !done.contains($0.id) }) { conversation in
                let open = Conversations.isOpen(conversation, completedLessons: lessons, done: done)
                let paid = !model.isPremium && !Access.isFree(conversationID: conversation.id)
                let finished = done.contains(conversation.id)
                Button {
                    guard open else { return }
                    Haptic.tap()
                    // Conversations open after lesson 11, which only a buyer reaches, so a paywall from here counts as a lesson's.
                    go(.conversation(conversation.id), free: Access.isFree(conversationID: conversation.id), source: FunnelSource.lesson)
                } label: {
                    HStack(spacing: 12) {
                        Image(systemName: finished ? "checkmark" : (open && !paid ? conversation.symbol : "lock.fill"))
                            .font(.system(size: 15, weight: .bold))
                            .foregroundStyle(open ? Palette.night : Palette.locked)
                            .frame(width: 36, height: 36)
                            .background(Circle().fill(finished ? Palette.vine : (open ? Palette.amber : Palette.raised)))
                        VStack(alignment: .leading, spacing: 1) {
                            Text(loc: conversation.title)
                                .font(Typo.display(16))
                                .foregroundStyle(open ? Palette.text : Palette.locked)
                            if open && !paid {
                                Text("Lines: \(conversation.lines.count)")
                                    .font(Typo.label(12))
                                    .foregroundStyle(Palette.muted)
                            } else if !open && lessons >= conversation.unlockAfterLesson {
                                Text("Opens when the one before is done")
                                    .font(Typo.label(12))
                                    .foregroundStyle(Palette.locked)
                            } else {
                                lockNote(open: open, paid: paid, afterLesson: conversation.unlockAfterLesson, openText: "Conversations")
                            }
                        }
                        Spacer()
                        if open {
                            Image(systemName: "chevron.right")
                                .font(.system(size: 14, weight: .bold))
                                .foregroundStyle(Palette.amber)
                        }
                    }
                    .padding(.horizontal, 12)
                    .frame(height: 58)
                    .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(Palette.cellar))
                    .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(open && !finished ? Palette.amber : Color.clear, lineWidth: 2))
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
