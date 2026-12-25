import SwiftUI
import KartuliKit

// MARK: - The plan, once, after the first lesson

/// Asked right after the first word has been read, not before: the learner has already got something, so the
/// question costs nothing. The answer shapes what the plan promises, and the dates follow from the pace.
/// Learners without Kartuli Full see the price here once, with the free way on as visible as the paid one.
struct PlanStep: View {
    @EnvironmentObject private var model: AppModel
    let onDone: () -> Void
    @State private var reason: LearningPlan.Reason = .travel
    @State private var pace = LearningPlan.defaultPace
    @State private var counted = false
    /// Whether the learner tapped a reason; the preselected one alone is reported as "unchosen".
    @State private var chose = false
    private let start = Date()

    private struct Choice: Identifiable {
        let reason: LearningPlan.Reason
        let glyph: String
        let ink: Color
        var id: String { reason.rawValue }
    }

    private let choices: [Choice] = [
        Choice(reason: .family, glyph: "დ", ink: Palette.amber),
        Choice(reason: .travel, glyph: "გ", ink: Palette.sky),
        Choice(reason: .roots, glyph: "ვ", ink: Palette.vine),
        Choice(reason: .script, glyph: "ჯ", ink: Palette.pomegranate)
    ]

    private var done: Int { max(1, model.saved.completedLessons) }

    var body: some View {
        let premium = model.isPremium
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 18) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Your plan")
                        .font(Typo.display(30))
                    Text("What brings you to Georgian?")
                        .font(Typo.label(15, weight: .medium))
                        .foregroundStyle(Palette.muted)
                }
                .padding(.top, 8)
                reasons
                paces
                stringCard(premium: premium)
                milestones
                if premium {
                    PrimaryButton(title: "Start my plan") { finish() }
                } else {
                    offer
                }
            }
            .padding(.bottom, 8)
        }
        .foregroundStyle(Palette.text)
        .onAppear {
            if let saved = LearningPlan.Reason(rawValue: model.saved.reason) { reason = saved }
            pace = model.saved.pace ?? LearningPlan.defaultPace
            guard !counted, !model.isPremium else { return }
            counted = true
            Telemetry.record(.paywallShown(FunnelSource.plan))
        }
        .task {
            if model.store.product == nil { await model.store.loadProduct() }
        }
    }

    private func finish() {
        var next = model.saved
        next.reason = reason.rawValue
        next.pace = pace
        model.saved = next
        Telemetry.record(.reasonPicked(chose ? FunnelReason.key(reason) : FunnelReason.unchosen))
        onDone()
    }

    private var reasons: some View {
        LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible())], spacing: 10) {
            ForEach(choices) { choice in
                let selected = reason == choice.reason
                Button {
                    Haptic.tap()
                    chose = true
                    withAnimation(.easeInOut(duration: 0.15)) { reason = choice.reason }
                } label: {
                    HStack(spacing: 10) {
                        Text(choice.glyph)
                            .font(Typo.georgian(30))
                            .foregroundStyle(choice.ink)
                            .accessibilityHidden(true)
                        Text(loc: choice.reason.rawValue)
                            .font(Typo.display(16))
                            .foregroundStyle(Palette.text)
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                        Spacer(minLength: 0)
                    }
                    .padding(.horizontal, 14)
                }
                .buttonStyle(Press3D(fill: selected ? Palette.raised : Palette.cellar, edge: selected ? Palette.amberEdge : Palette.deep, radius: 18, depth: 5))
                .frame(height: 62)
                .overlay {
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .strokeBorder(selected ? Palette.amber : Color.clear, lineWidth: 2.5)
                        .padding(.bottom, 5)
                        .allowsHitTesting(false)
                }
                .accessibilityAddTraits(selected ? .isSelected : [])
            }
        }
    }

    private var paces: some View {
        HStack(spacing: 10) {
            ForEach(LearningPlan.paces, id: \.self) { value in
                let selected = pace == value
                Button {
                    Haptic.tap()
                    withAnimation(.easeInOut(duration: 0.15)) { pace = value }
                } label: {
                    VStack(spacing: 2) {
                        Text(value == 1 ? "1 lesson a day" : "\(value) lessons a day")
                            .font(Typo.display(15))
                            .foregroundStyle(selected ? Palette.night : Palette.text)
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                        Text("about \(value * 4) minutes")
                            .font(Typo.label(12))
                            .foregroundStyle(selected ? Palette.night.opacity(0.7) : Palette.muted)
                    }
                    .padding(.horizontal, 8)
                }
                .buttonStyle(Press3D(fill: selected ? Palette.amber : Palette.cellar, edge: selected ? Palette.amberEdge : Palette.deep, radius: 16, depth: 4))
                .frame(height: 58)
                .accessibilityAddTraits(selected ? .isSelected : [])
            }
        }
    }

    /// The whole course as one string, the pace beside it: dipped, free, and what Kartuli Full adds.
    private func stringCard(premium: Bool) -> some View {
        let total = Curriculum.lessons.count
        return VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                Text("Your string: \(total) lessons")
                    .font(Typo.display(15))
                Spacer(minLength: 8)
                Text(pace == 1 ? "1 lesson a day" : "\(pace) lessons a day")
                    .font(Typo.label(12))
                    .foregroundStyle(Palette.muted)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            GeometryReader { proxy in
                let gap: CGFloat = 2
                let width = max(6, (proxy.size.width - CGFloat(total - 1) * gap) / CGFloat(total))
                ChurchkhelaString(done: done, showFree: !premium, bead: CGSize(width: width, height: min(13, width * 0.78)), spacing: gap)
            }
            .frame(height: 13)
            if !premium {
                WalnutLegend(showFree: done < Access.freeLessons)
            }
        }
        .padding(16)
        .background(RoundedRectangle(cornerRadius: 24, style: .continuous).fill(Palette.cellar))
    }

    private var milestones: some View {
        let letters = LearningPlan.date(until: LearningPlan.alphabetLesson, after: done, pace: pace, from: start)
        let words = LearningPlan.date(until: LearningPlan.lastLesson, after: done, pace: pace, from: start)
        return VStack(alignment: .leading, spacing: 14) {
            milestone(when: Text("Today"), title: Text("Your first Georgian word"), detail: nil, ink: Palette.vine, done: true)
            milestone(
                when: Text(letters.formatted(.dateTime.day().month(.abbreviated))),
                title: Text("All \(LearningPlan.letterCount) letters"),
                detail: lettersLine,
                ink: Palette.amber,
                done: false
            )
            milestone(
                when: Text(words.formatted(.dateTime.day().month(.abbreviated))),
                title: Text("All \(LearningPlan.wordCount) words"),
                detail: wordsLine,
                ink: Palette.sky,
                done: false
            )
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(RoundedRectangle(cornerRadius: 24, style: .continuous).fill(Palette.cellar))
    }

    private var lettersLine: Text {
        switch reason {
        case .family: return Text("Read the names of everyone in your family")
        case .travel: return Text("Read street signs and menus")
        case .roots: return Text("Read your surname and Georgian names")
        case .script: return Text("Read and trace every letter")
        }
    }

    private var wordsLine: Text {
        switch reason {
        case .family: return Text("Hello, thank you and cheers at the family table")
        case .travel: return Text("Order, ask the way, ask the price")
        case .roots: return Text("Family, food, town and numbers, in Georgian")
        case .script: return Text("Read \(LearningPlan.wordCount) words with no help")
        }
    }

    private func milestone(when: Text, title: Text, detail: Text?, ink: Color, done: Bool) -> some View {
        HStack(alignment: .top, spacing: 12) {
            // A dipped walnut for what is done, a plain one for what is ahead.
            Walnut(kind: done ? .dipped : .raw)
                .frame(width: 22, height: 17)
                .padding(.top, 2)
            VStack(alignment: .leading, spacing: 2) {
                when
                    .font(Typo.label(12))
                    .foregroundStyle(ink)
                title
                    .font(Typo.display(17))
                if let detail {
                    detail
                        .font(Typo.label(13))
                        .foregroundStyle(Palette.muted)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            Spacer(minLength: 0)
        }
        .accessibilityElement(children: .combine)
    }

    /// The price once, plainly: what is free, what the payment adds, and a way on that costs nothing.
    @ViewBuilder private var offer: some View {
        let store = model.store
        VStack(spacing: 10) {
            Text("Lessons 1 to \(Access.freeLessons) are free. The rest of the plan comes with Kartuli Full: one payment, no subscription.")
                .font(Typo.label(13))
                .foregroundStyle(Palette.muted)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
            switch store.phase {
            case .pending:
                Text("Waiting for approval. Everything opens by itself once the purchase is approved.")
                    .font(Typo.label(14))
                    .foregroundStyle(Palette.amber)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            case .failed(let message):
                Text(verbatim: message)
                    .font(Typo.label(14))
                    .foregroundStyle(Palette.pomegranate)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                buyButton(store)
            case .ready, .purchasing:
                buyButton(store)
            case .loading, .unavailable:
                EmptyView()
            }
            Button { finish() } label: {
                Text("Start with the free lessons")
                    .font(Typo.display(16))
                    .foregroundStyle(store.product == nil ? Palette.night : Palette.text)
                    .frame(maxWidth: .infinity)
                    .frame(height: 52)
                    .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(store.product == nil ? Palette.amber : Palette.cellar))
            }
            .buttonStyle(.plain)
        }
        .onChange(of: model.isPremium) { _, unlocked in
            if unlocked { finish() }
        }
    }

    private func buyButton(_ store: Store) -> some View {
        PrimaryButton(
            title: store.phase == .purchasing ? "One moment…" : "Unlock my plan · \(store.product?.displayPrice ?? "")",
            enabled: store.phase != .purchasing && store.product != nil
        ) {
            Task { await store.buy() }
        }
    }
}

// MARK: - Say it today

/// Ten words to say on the first day, heard before they can be read. Each one says which lesson makes it readable,
/// so the words a learner can say keep pulling them towards the letters.
struct SayItView: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.dismiss) private var dismiss
    @State private var playing: String?
    @State private var showPaywall = false

    var body: some View {
        let done = model.saved.completedLessons
        let words = SayItToday.words
        let needsFull = !model.isPremium && words.contains { (SayItToday.readable(after: $0) ?? 0) > Access.freeLessons }
        ZStack {
            Palette.night.ignoresSafeArea()
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Say it today")
                            .font(Typo.display(26))
                        Text("Ten words for your first day in Georgia. Tap one to hear it.")
                            .font(Typo.label(14))
                            .foregroundStyle(Palette.muted)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    Spacer()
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
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 8) {
                        ForEach(words, id: \.glyph) { word in
                            row(word, done: done)
                        }
                        if needsFull {
                            VStack(spacing: 10) {
                                Text("You can say them today. To read most of them you need letters 11 to 33, which come with Kartuli Full.")
                                    .font(Typo.label(13))
                                    .foregroundStyle(Palette.muted)
                                    .multilineTextAlignment(.center)
                                    .fixedSize(horizontal: false, vertical: true)
                                PrimaryButton(title: "See Kartuli Full") { showPaywall = true }
                            }
                            .padding(.top, 10)
                        }
                    }
                    .padding(.bottom, 12)
                }
            }
            .padding(24)
            .foregroundStyle(Palette.text)
        }
        .sheet(isPresented: $showPaywall) {
            PaywallView(source: FunnelSource.say)
                .environmentObject(model)
        }
    }

    private func row(_ word: Word, done: Int) -> some View {
        let lesson = SayItToday.readable(after: word) ?? 0
        let readable = lesson <= done
        let on = playing == word.glyph
        return Button {
            Haptic.tap()
            playing = word.glyph
            Speaker.shared.say(word.glyph)
        } label: {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(word.glyph)
                        .font(Typo.georgian(22, weight: 600))
                        .foregroundStyle(readable ? Palette.amber : Palette.text)
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                    Text(verbatim: "\(word.latin) · \(loc(word.meaning))")
                        .font(Typo.label(13))
                        .foregroundStyle(Palette.muted)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                    Group {
                        if readable {
                            Text("You can read it")
                        } else {
                            Text("Readable after lesson \(lesson)")
                        }
                    }
                    .font(Typo.label(11))
                    .foregroundStyle(readable ? Palette.vine : Palette.locked)
                }
                Spacer(minLength: 0)
                Image(systemName: "speaker.wave.2.fill")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(Palette.night)
                    .frame(width: 40, height: 40)
                    .background(Circle().fill(on ? Palette.amber : Palette.sky))
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(Palette.cellar))
            .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(on ? Palette.amber : Color.clear, lineWidth: 2))
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(loc(word.meaning)), \(word.latin)")
        .accessibilityHint("Plays the Georgian word")
    }
}
