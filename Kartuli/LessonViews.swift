import SwiftUI
import KartuliKit

struct LessonView: View {
    enum Step: Hashable {
        case meet(Int)
        case read(Int)
        case find(Int)
        case spell(Int)
        case match(Int)
        case warmup
        case extra(Int)
        case retry
        case ear
        case trace
        case traceGlyph(String)
        case win
    }

    @EnvironmentObject private var model: AppModel
    @Environment(\.scenePhase) private var scenePhase
    let lesson: Lesson
    private let steps: [Step]
    @State private var position = 0
    @State private var sealing = false
    /// The plan comes once, after the first pass of lesson 1, before the reminder question.
    @State private var planning = false
    @State private var missed: [Round] = []
    @State private var resumed = false

    init(lesson: Lesson) {
        self.lesson = lesson
        var built: [Step] = []
        // Older letters first, so they keep coming back after the lesson that taught them.
        if !Practice.warmupLetters(lessonID: lesson.id).isEmpty { built.append(.warmup) }
        for (index, round) in lesson.rounds.enumerated() {
            if !round.letters.isEmpty { built.append(.meet(index)) }
            // After lesson 1, every new letter is traced right after it is met, not just the first.
            if lesson.id > 1 { built += round.letters.map { Step.traceGlyph($0.glyph) } }
            built.append(.read(index))
            // One practice step per round where the lesson has one; which kind takes turns.
            if round.findTarget != nil {
                switch Practice.kind(lessonID: lesson.id, roundIndex: index) {
                case .find: built.append(.find(index))
                case .spell: built.append(.spell(index))
                case .match: built.append(.match(index))
                }
            } else if lesson.isWordPack, index % 2 == 0 {
                // Word packs have no look-alike drill; every other word is spelled instead.
                built.append(.spell(index))
            }
        }
        // The lesson's other words are read here too. They used to turn up for the first time in the
        // cellar, where the learner was asked to say words nobody had shown them.
        built += lesson.bonusWords.indices.map { Step.extra($0) }
        // Words read wrong come round once more here. The step is skipped when nothing was missed.
        built.append(.retry)
        // Only worth asking when there is a recording to play.
        if Speaker.shared.canSpeak { built.append(.ear) }
        if lesson.id <= 1, lesson.traceLetter != nil { built.append(.trace) }
        built.append(.win)
        steps = built
    }

    /// The step's name in the funnel: its kind, with its round where a lesson has several.
    private func funnelKey(_ step: Step) -> String {
        switch step {
        case .meet(let index): return "meet\(index + 1)"
        case .read(let index): return "read\(index + 1)"
        case .find(let index): return "find\(index + 1)"
        case .spell(let index): return "spell\(index + 1)"
        case .match(let index): return "match\(index + 1)"
        case .extra(let index): return "extra\(index + 1)"
        case .warmup: return "warmup"
        case .retry: return "retry"
        case .ear: return "ear"
        case .trace, .traceGlyph: return "trace"
        case .win: return "win"
        }
    }

    /// Where the learner got to inside a free lesson on its first pass; each step is counted once per install.
    private func countStep() {
        guard FunnelStep.lessons.contains(lesson.id), lesson.id == model.saved.completedLessons + 1 else { return }
        Telemetry.record(.lessonStep(lesson.id, funnelKey(steps[position])))
    }

    private func advance() {
        var next = position + 1
        if next < steps.count, steps[next] == .retry, missed.isEmpty { next += 1 }
        if next < steps.count { position = next }
    }

    private func note(_ round: Round, right: Bool) {
        if !right && !missed.contains(where: { $0.word.glyph == round.word.glyph }) { missed.append(round) }
    }

    private func quit() {
        keepPlace()
        // A rating question still waiting from the lesson before must not greet someone who has just left one midway.
        model.reviewDue = false
        model.route = model.saved.completedLessons > 0 ? .home : .name
    }

    /// Remember the step the learner is on, so leaving loses nothing.
    private func keepPlace() {
        guard position > 0, steps[position] != .win else { return }
        model.keep(AppModel.LessonPlace(lessonID: lesson.id, position: position, steps: steps.count, missed: missed.map { $0.word.glyph }))
    }

    /// Start where the learner left this lesson, if they did.
    private func resume() {
        guard !resumed else { return }
        resumed = true
        #if DEBUG
        // Any step of the lesson (scripts/small_screens.sh walks them all on the smallest screen).
        if UserDefaults.standard.object(forKey: "demoStep") != nil {
            position = min(max(0, UserDefaults.standard.integer(forKey: "demoStep")), steps.count - 1)
            return
        }
        if AppModel.demoScreen == "lessonwin" || AppModel.demoScreen == "firstwin" { position = steps.count - 1; return }
        if AppModel.demoScreen == "plan" { position = steps.count - 1; planning = true; return }
        #endif
        guard let place = model.place(inLesson: lesson.id), place.steps == steps.count,
              place.position > 0, place.position < steps.count - 1 else { return }
        let candidates = lesson.rounds + lesson.bonusWords.indices.compactMap { Practice.extraRound(lesson: lesson, index: $0) }
        missed = place.missed.compactMap { glyph in candidates.first { $0.word.glyph == glyph } }
        position = place.position
    }

    var body: some View {
        let step = steps[position]
        Screen {
            VStack(alignment: .leading, spacing: 20) {
                if step != .win {
                    // Leaving keeps the learner's place, so it needs no question.
                    CloseBar(total: steps.count - 1, done: position + 1, onClose: quit)
                }
                Group {
                    switch step {
                    case .meet(let index):
                        MeetStep(round: lesson.rounds[index], onNext: advance)
                    case .read(let index):
                        ReadStep(round: lesson.rounds[index], lessonID: lesson.id, onResult: { note(lesson.rounds[index], right: $0) }, onNext: advance)
                    case .find(let index):
                        FindStep(round: lesson.rounds[index], onNext: advance)
                    case .spell(let index):
                        SpellStep(word: lesson.rounds[index].word, owned: Curriculum.lettersOwned(afterLessons: lesson.id), onNext: advance)
                    case .match(let index):
                        MatchStep(letters: {
                            Practice.matchLetters(lesson: lesson, roundIndex: index, seed: UInt64.random(in: 1...UInt64.max))
                        }, onNext: advance)
                    case .warmup:
                        MatchStep(title: "Warm up: letters you know", letters: {
                            Practice.warmupLetters(lessonID: lesson.id)
                        }, onNext: advance)
                    case .extra(let index):
                        if let round = Practice.extraRound(lesson: lesson, index: index) {
                            ReadStep(round: round, lessonID: lesson.id, onResult: { note(round, right: $0) }, onNext: advance)
                        }
                    case .retry:
                        RetryStep(rounds: missed, lessonID: lesson.id, onNext: advance)
                    case .ear:
                        EarStep(lesson: lesson, onNext: advance)
                    case .traceGlyph(let glyph):
                        if let letter = lesson.letters.first(where: { $0.glyph == glyph }) {
                            TraceStep(letter: letter, onNext: advance)
                        }
                    case .trace:
                        if let letter = lesson.traceLetter {
                            TraceStep(letter: letter, onNext: advance)
                        }
                    case .win:
                        if sealing {
                            SealStep(lesson: lesson) { model.route = .home }
                        } else if planning {
                            PlanStep {
                                if model.remindersAllowed == nil {
                                    withAnimation(.easeInOut(duration: 0.25)) {
                                        planning = false
                                        sealing = true
                                    }
                                } else {
                                    model.route = .home
                                }
                            }
                        } else {
                            WinStep(lesson: lesson) { goOn in
                                // Only a first pass seals a jar; playing a lesson again goes straight home.
                                let fresh = lesson.id == model.saved.completedLessons + 1
                                let reachedFreeLimit = fresh && lesson.id == Access.freeLessons && !model.isPremium
                                model.finish(lesson)
                                if fresh {
                                    Telemetry.record(.lessonCompleted(lesson.id))
                                    if reachedFreeLimit { Telemetry.record(.freeLimitReached) }
                                }
                                // Straight into the next lesson, without the detour over Home.
                                if goOn, let next = model.nextLesson {
                                    model.route = .lesson(next.id)
                                    return
                                }
                                // The first word is read: now the plan, once. Then the reminder question.
                                if fresh && lesson.id == 1 && model.saved.pace == nil {
                                    withAnimation(.easeInOut(duration: 0.25)) { planning = true }
                                // The sealed screen exists to ask about reminders once, right after a win.
                                // When that is settled, the win screen already says the words are sealed.
                                } else if fresh && model.remindersAllowed == nil {
                                    withAnimation(.easeInOut(duration: 0.25)) { sealing = true }
                                } else {
                                    model.route = .home
                                }
                            }
                        }
                    }
                }
                .id(position)
                .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.2), value: position)
        .onAppear {
            resume()
            countStep()
        }
        .onChange(of: position) { _, now in
            // Finished: the next visit starts at the beginning again.
            if steps[now] == .win { model.forgetPlace(inLesson: lesson.id) }
            countStep()
        }
        .onChange(of: scenePhase) { _, phase in
            // The app may be closed from the background; keep the place before that can happen.
            if phase != .active { keepPlace() }
        }
    }
}

// MARK: - Meet

struct MeetStep: View {
    let round: Round
    let onNext: () -> Void
    @State private var heard: Set<String> = []

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            Text(round.letters.count > 1 ? "Tap each letter to hear it" : "Tap the letter to hear it")
                .font(Typo.display(30))
                .fixedSize(horizontal: false, vertical: true)
            HStack(spacing: 14) {
                ForEach(round.letters, id: \.glyph) { letter in
                    let on = heard.contains(letter.glyph)
                    Button {
                        Haptic.tap()
                        Speaker.shared.say(letter.glyph)
                        heard.insert(letter.glyph)
                    } label: {
                        VStack(spacing: 14) {
                            Text(letter.glyph)
                                .font(Typo.georgian(round.letters.count > 1 ? 130 : 170))
                                .minimumScaleFactor(0.5)
                            Image(systemName: "speaker.wave.2.fill")
                                .font(.system(size: 22, weight: .bold))
                                .foregroundStyle(on ? Palette.amber : Palette.night)
                                .frame(width: 60, height: 60)
                                .background(Circle().fill(on ? Palette.night : Palette.sky))
                            VStack(spacing: 2) {
                                Text(on ? letter.latin : " ")
                                    .font(Typo.display(26))
                                Text(verbatim: on ? loc(letter.hint) : " ")
                                    .font(Typo.label(13))
                                    .multilineTextAlignment(.center)
                                // A lone consonant is recorded with ა, so say what is actually heard.
                                Text(on && !"აეიოუ".contains(letter.glyph) ? "you hear it as \(letter.glyph)ა" : " ")
                                    .font(Typo.label(12))
                                    .opacity(0.7)
                            }
                            .frame(minHeight: 72)
                        }
                        .foregroundStyle(on ? Palette.night : Palette.text)
                        .padding(.horizontal, 8)
                    }
                    .buttonStyle(
                        Press3D(
                            fill: on ? Palette.amber : Palette.raised,
                            edge: on ? Palette.amberEdge : Palette.deep,
                            radius: 32,
                            depth: 9
                        )
                    )
                    .accessibilityLabel("Hear the letter \(letter.latin)")
                }
            }
            .frame(maxHeight: .infinity)
            PrimaryButton(title: "Now read a word", enabled: heard.count == round.letters.count, action: onNext)
        }
        .task {
            // The first letter says itself and lights up: that shows what a card does, and leaves one tap, not two,
            // before the button opens. Not over VoiceOver, which is reading the screen at this moment.
            guard heard.isEmpty, !UIAccessibility.isVoiceOverRunning, let first = round.letters.first else { return }
            try? await Task.sleep(for: .milliseconds(500))
            guard !Task.isCancelled, heard.isEmpty else { return }
            Speaker.shared.say(first.glyph)
            withAnimation(.easeInOut(duration: 0.2)) { _ = heard.insert(first.glyph) }
        }
    }
}

// MARK: - Read and pick the meaning

struct ReadStep: View {
    let round: Round
    let lessonID: Int
    var title: LocalizedStringKey = "Read it out loud"
    var onResult: (Bool) -> Void = { _ in }
    let onNext: () -> Void
    @State private var picked: String?
    @State private var options: [String] = []

    private var glyphs: [String] { round.word.glyph.map { String($0) } }

    /// Long words shrink their tiles so the whole word stays on one line.
    private var tileSize: CGFloat {
        let count = CGFloat(max(glyphs.count, 1))
        return min(64, ((300 - 6 * (count - 1)) / count).rounded(.down))
    }

    var body: some View {
        let done = picked != nil
        let right = picked == round.word.meaning
        // Spacings shrink on short screens (667-point iPhones and the iPhone window on iPad) so Next stays clear.
        VStack(alignment: .leading, spacing: Fit.height(18)) {
            Text(title)
                .font(Typo.display(30))
            VStack(spacing: 16) {
                HStack(spacing: 6) {
                    ForEach(Array(glyphs.enumerated()), id: \.offset) { _, glyph in
                        LetterTile(glyph: glyph, size: tileSize)
                    }
                }
                HStack(spacing: 12) {
                    Button {
                        Speaker.shared.say(round.word.glyph)
                    } label: {
                        Image(systemName: "speaker.wave.2.fill")
                            .font(.system(size: 20, weight: .bold))
                            .foregroundStyle(Palette.night)
                    }
                    .buttonStyle(Press3D(fill: Palette.sky, edge: Palette.skyEdge, radius: 26, depth: 5))
                    .frame(width: 52, height: 57)
                    .accessibilityLabel("Hear the word")
                    Text(round.word.latin)
                        .font(Typo.display(30))
                        .tracking(1.5)
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, Fit.height(22))
            .background(RoundedRectangle(cornerRadius: 32, style: .continuous).fill(Palette.cellar))

            Text("It means…")
                .font(Typo.display(22))
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 14), count: 2), spacing: Fit.height(21)) {
                ForEach(options, id: \.self) { option in
                    let isRight = option == round.word.meaning
                    let show = done && (isRight || option == picked)
                    Button {
                        guard picked == nil else { return }
                        picked = option
                        if isRight { Haptic.good() } else { Haptic.bad() }
                        onResult(isRight)
                    } label: {
                        Text(loc: option)
                            .font(Typo.display(options.count > 2 ? 17 : 19))
                            .multilineTextAlignment(.center)
                            .minimumScaleFactor(0.7)
                            .foregroundStyle(show ? Palette.night : Palette.text)
                            .padding(.horizontal, 8)
                    }
                    .buttonStyle(
                        Press3D(
                            fill: !show ? Palette.raised : (isRight ? Palette.vine : Palette.pomegranate),
                            edge: !show ? Palette.deep : (isRight ? Palette.vineEdge : Palette.pomegranateEdge),
                            radius: 26,
                            depth: 8
                        )
                    )
                    .frame(height: options.count > 2 ? Fit.height(80) : 120)
                }
            }
            Spacer(minLength: 0)
            VStack(alignment: .leading, spacing: 12) {
                Text(done ? (right ? "Yes. \(round.word.glyph) is \(loc(round.word.meaning))" : "Plot twist: \(round.word.glyph) is \(loc(round.word.meaning))") : "Take a guess")
                    .font(Typo.display(19))
                    .foregroundStyle(done ? (right ? Palette.vine : Palette.amber) : Palette.muted)
                    .fixedSize(horizontal: false, vertical: true)
                PrimaryButton(title: "Next", enabled: done, action: onNext)
            }
        }
        .onAppear {
            if options.isEmpty {
                options = Practice.meaningOptions(for: round, lessonID: lessonID, seed: UInt64.random(in: 1...UInt64.max))
            }
        }
    }
}

// MARK: - Once more

/// The words read wrong earlier in the lesson, each asked one more time with the options reshuffled.
struct RetryStep: View {
    let rounds: [Round]
    let lessonID: Int
    let onNext: () -> Void
    @State private var index = 0

    var body: some View {
        if rounds.indices.contains(index) {
            ReadStep(round: rounds[index], lessonID: lessonID, title: "Once more") {
                if index + 1 < rounds.count { index += 1 } else { onNext() }
            }
            .id(index)
        }
    }
}

// MARK: - Spot the letter

struct FindStep: View {
    let round: Round
    let onNext: () -> Void
    @State private var picked: Set<Int> = []

    private var target: String { round.findTarget ?? "" }
    private var total: Int { round.findRow.filter { $0 == target }.count }
    private var hits: Int { picked.filter { round.findRow[$0] == target }.count }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack(spacing: 14) {
                Text("Tap every")
                    .font(Typo.display(30))
                LetterTile(glyph: target, size: Fit.height(64))
                Spacer()
                Chip(text: "\(hits) / \(total)", ink: Palette.vine)
            }
            // Four rows of tiles sized by the screen's height: on a 667-point screen (iPhone SE, and the
            // window iPad gives an iPhone app) fixed 104-point tiles pushed the button off the screen.
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 12), count: 3), spacing: Fit.height(19)) {
                ForEach(Array(round.findRow.enumerated()), id: \.offset) { index, glyph in
                    let on = picked.contains(index)
                    let isRight = glyph == target
                    Button {
                        guard !on else { return }
                        picked.insert(index)
                        if isRight { Haptic.good() } else { Haptic.bad() }
                    } label: {
                        Text(glyph)
                            .font(Typo.georgian(Fit.height(46)))
                            .foregroundStyle(on ? Palette.night : Palette.text)
                    }
                    .buttonStyle(
                        Press3D(
                            fill: !on ? Palette.raised : (isRight ? Palette.vine : Palette.pomegranate),
                            edge: !on ? Palette.deep : (isRight ? Palette.vineEdge : Palette.pomegranateEdge),
                            radius: 24,
                            depth: 7
                        )
                    )
                    .frame(height: Fit.height(104))
                    .accessibilityLabel("Letter tile \(index + 1)")
                }
            }
            Spacer(minLength: 0)
            PrimaryButton(title: "Next", enabled: hits == total, action: onNext)
        }
    }
}

// MARK: - Sealed

/// What happens to the words now, and the one moment the app asks for notifications: right after a win.
struct SealStep: View {
    @EnvironmentObject private var model: AppModel
    let lesson: Lesson
    let onDone: () -> Void
    @State private var settled = false

    var body: some View {
        let asking = model.remindersAllowed == nil
        VStack(spacing: 18) {
            Spacer()
            // Sealed: the jar goes to sleep in the cellar floor until its words are ready.
            Kvi(mood: .sleep, level: 0.9, clay: Palette.edge, liquid: Palette.violetEdge, lid: Palette.violet)
                .frame(width: Fit.height(190), height: Fit.height(190))
                .scaleEffect(settled ? 1 : 0.82)
                .opacity(settled ? 1 : 0)
            Text("Sealed")
                .font(Typo.display(34))
            Text(model.fastRest ? "These \(lesson.words.count) words come back in a minute for a review with no hints. That is how they stick." : "These \(lesson.words.count) words come back tomorrow for a review with no hints. That is how they stick.")
                .font(Typo.label(16, weight: .medium))
                .foregroundStyle(Palette.muted)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
            Spacer()
            if asking {
                PrimaryButton(title: "Tell me when it is ready") {
                    Task {
                        await model.turnOnReminders()
                        onDone()
                    }
                }
                Button(action: onDone) {
                    Text("Not now")
                        .font(Typo.display(16))
                        .foregroundStyle(Palette.muted)
                        .frame(maxWidth: .infinity)
                        .frame(height: 44)
                }
                .buttonStyle(.plain)
            } else {
                PrimaryButton(title: "Done", action: onDone)
            }
        }
        .task { await model.refreshReminderState() }
        .onAppear {
            Haptic.good()
            withAnimation(.spring(response: 0.5, dampingFraction: 0.6)) { settled = true }
        }
    }
}

// MARK: - Win

struct WinStep: View {
    @EnvironmentObject private var model: AppModel
    let lesson: Lesson
    /// true: straight on to the next lesson; false: seal and go Home.
    let onDone: (Bool) -> Void
    @State private var freeNoteClosed = false
    @State private var showPaywall = false

    private var ownedAfter: [String] { Curriculum.lettersOwned(afterLessons: lesson.id) }

    var body: some View {
        // On a 667-point screen (and the iPhone window on iPad) the page can be taller than the screen,
        // most of all after lesson 3 with the free-lesson note: then it scrolls instead of cutting off the button.
        ViewThatFits(in: .vertical) {
            page(button: true)
            // Too tall: the page scrolls and the button stays in view below it.
            VStack(spacing: Fit.height(16)) {
                ScrollView(showsIndicators: false) { page(button: false) }
                if showsOffer { offerLink }
                buttons
            }
        }
        .sheet(isPresented: $showPaywall) {
            PaywallView(source: FunnelSource.limit)
                .environmentObject(model)
        }
    }

    /// The last free lesson, finished for the first time, while its note is open.
    private var showsOffer: Bool {
        lesson.id == Access.freeLessons && lesson.id == model.saved.completedLessons + 1 && !model.isPremium && !freeNoteClosed
    }

    /// The way to the offer where the free lessons end: kept beside the main button, so it is in view on every
    /// screen size even when the page scrolls. It opens the paywall only when tapped.
    private var offerLink: some View {
        Button {
            Haptic.tap()
            showPaywall = true
        } label: {
            Text("See Kartuli Full")
                .font(Typo.display(17))
                .foregroundStyle(Palette.amber)
                .frame(maxWidth: .infinity)
                .frame(height: 40)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    /// The lesson after this one, when a first pass can go straight on to it. After lesson 1 the plan comes first,
    /// and after the last free lesson the offer does.
    private var following: Lesson? {
        guard lesson.id > 1, lesson.id == model.saved.completedLessons + 1,
              model.canOpen(lessonID: lesson.id + 1) else { return nil }
        return Curriculum.lesson(lesson.id + 1)
    }

    @ViewBuilder private var buttons: some View {
        if let next = following {
            VStack(spacing: 4) {
                PrimaryButton(title: "Start lesson \(next.id)") { onDone(true) }
                Button { onDone(false) } label: {
                    Text("Done")
                        .font(Typo.display(16))
                        .foregroundStyle(Palette.muted)
                        .frame(maxWidth: .infinity)
                        .frame(height: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        } else {
            doneButton
        }
    }

    private var doneButton: some View {
        let first = lesson.id == model.saved.completedLessons + 1 && lesson.id == 1
        return PrimaryButton(title: first && model.saved.pace == nil ? "See your plan" : "Seal them in a qvevri") { onDone(false) }
    }

    private func page(button: Bool) -> some View {
        let nameGlyphs = model.nameGlyphs
        let lit = nameGlyphs.filter { ownedAfter.contains($0) }.count
        let fresh = lesson.id == model.saved.completedLessons + 1
        let first = fresh && lesson.id == 1
        let left = Curriculum.lessons.count - lesson.id
        return VStack(alignment: .leading, spacing: Fit.height(16)) {
            Text("LESSON \(lesson.id) · DONE")
                .font(Typo.label(12))
                .tracking(1.5)
                .foregroundStyle(Palette.vine)
                .padding(.top, 12)
            DipRow(lessonID: lesson.id, done: model.saved.completedLessons, fresh: fresh)
                .frame(maxWidth: .infinity)
            VStack(alignment: .leading, spacing: 6) {
                Group {
                    if first {
                        Text("Your first walnut is on the string")
                    } else if let title = lesson.title {
                        Text("\(loc(title)): done")
                    } else {
                        Text("Lesson \(lesson.id) done")
                    }
                }
                .font(Typo.display(Fit.height(28)))
                .fixedSize(horizontal: false, vertical: true)
                Group {
                    if first {
                        Text("You just read Georgian") + Text(verbatim: ". ") + Text("\(left) more lessons dip the rest.")
                    } else if fresh {
                        Text(model.fastRest ? "\(lesson.words.count) words to review in a minute" : "\(lesson.words.count) words to review tomorrow")
                    }
                }
                .font(Typo.label(15, weight: .medium))
                .foregroundStyle(Palette.muted)
                .fixedSize(horizontal: false, vertical: true)
            }
            Text("Words you read")
                .font(Typo.label(13))
                .foregroundStyle(Palette.muted)
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: lesson.words.count > 4 ? 3 : 2), spacing: 8) {
                ForEach(lesson.words, id: \.glyph) { word in
                    VStack(alignment: .leading, spacing: 2) {
                        Text(word.glyph)
                            .font(Typo.georgian(22, weight: 600))
                            .foregroundStyle(Palette.amber)
                            .lineLimit(1)
                            .minimumScaleFactor(0.5)
                        Text(loc: word.meaning)
                            .font(Typo.label(12))
                            .foregroundStyle(Palette.muted)
                            .lineLimit(2)
                            .minimumScaleFactor(0.7)
                    }
                    .padding(.horizontal, 12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.vertical, 10)
                    .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Palette.cellar))
                }
            }
            if !nameGlyphs.isEmpty {
                VStack(spacing: 12) {
                    Text("YOUR NAME, \(model.saved.name.uppercased())")
                        .font(Typo.label(12))
                        .tracking(1)
                        .foregroundStyle(Palette.muted)
                    NameTiles(glyphs: nameGlyphs, owned: ownedAfter, litFill: Palette.amber, litInk: Palette.night, dimFill: Palette.raised, dimInk: Palette.locked)
                    Text(lit == nameGlyphs.count ? "You can read your whole name." : "\(lit) of \(nameGlyphs.count) letters are yours.")
                        .font(Typo.display(19))
                        .multilineTextAlignment(.center)
                        // One line; a longer translation shrinks a little instead of being cut off.
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .padding(16)
                .background(RoundedRectangle(cornerRadius: 26, style: .continuous).fill(Palette.cellar))
            } else {
                Spacer(minLength: 0)
            }
            // The last free lesson, finished for the first time: say plainly what comes next, once, and let it be closed.
            if lesson.id == Access.freeLessons, fresh, !model.isPremium, !freeNoteClosed {
                freeNote
            }
            if button {
                if showsOffer { offerLink }
                buttons
            }
        }
    }

    private var freeNote: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "lock.open.fill")
                .font(.system(size: 17, weight: .bold))
                .foregroundStyle(Palette.amber)
                .padding(.top, 2)
            VStack(alignment: .leading, spacing: 3) {
                Text("That was the last free lesson")
                    .font(Typo.display(16))
                Text("Lesson \(Access.freeLessons + 1) and everything after it open with one payment. What you have learned stays yours.")
                    .font(Typo.label(13))
                    .foregroundStyle(Palette.muted)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
            Button {
                withAnimation(.easeInOut(duration: 0.2)) { freeNoteClosed = true }
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(Palette.muted)
                    .frame(width: 36, height: 36)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Close")
        }
        .padding(.leading, 14)
        .padding(.vertical, 12)
        .padding(.trailing, 4)
        .foregroundStyle(Palette.text)
        .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(Palette.cellar))
    }
}

/// Five walnuts around the lesson just finished; its walnut takes the grape colour as the screen opens, and drips.
private struct DipRow: View {
    let lessonID: Int
    /// Lessons finished before this screen; on a replay the walnuts after this one can be dipped already.
    let done: Int
    let fresh: Bool
    @State private var dipped = false

    var body: some View {
        let total = Curriculum.lessons.count
        let start = max(1, min(lessonID - 1, total - 4))
        HStack(spacing: 6) {
            ForEach(start...min(start + 4, total), id: \.self) { id in
                let isThis = id == lessonID
                Walnut(kind: isThis ? (dipped ? .dipped : .raw) : (id < lessonID || id <= done ? .dipped : .raw))
                    .frame(width: 50, height: 37)
                    .overlay(alignment: .bottom) {
                        if isThis {
                            Capsule()
                                .fill(Palette.dipped)
                                .frame(width: 6, height: 11)
                                .offset(y: dipped ? 12 : 0)
                                .opacity(dipped ? 1 : 0)
                        }
                    }
            }
        }
        .padding(.bottom, 12)
        .background(alignment: .center) {
            Rectangle().fill(Palette.thread).frame(height: 2).padding(.bottom, 12)
        }
        .accessibilityElement()
        .accessibilityLabel(Text("Your churchkhela: \(max(lessonID, 1)) of \(total) lessons dipped"))
        .onAppear {
            guard fresh else { dipped = true; return }
            withAnimation(.easeOut(duration: 0.7).delay(0.25)) { dipped = true }
        }
    }
}
