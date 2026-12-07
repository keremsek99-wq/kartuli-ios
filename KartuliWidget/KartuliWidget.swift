import SwiftUI
import WidgetKit
import KartuliKit

struct DailyWordEntry: TimelineEntry {
    let date: Date
    let word: Word
}

/// A week of entries, one per day starting at local midnight; WidgetKit asks again when they run out.
struct DailyWordProvider: TimelineProvider {
    func placeholder(in context: Context) -> DailyWordEntry {
        DailyWordEntry(date: Date(), word: DailyWord.word(for: Date()))
    }

    func getSnapshot(in context: Context, completion: @escaping (DailyWordEntry) -> Void) {
        completion(placeholder(in: context))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<DailyWordEntry>) -> Void) {
        let calendar = Calendar.current
        let now = Date()
        let today = calendar.startOfDay(for: now)
        let entries = (0..<7).compactMap { offset -> DailyWordEntry? in
            guard let day = calendar.date(byAdding: .day, value: offset, to: today) else { return nil }
            return DailyWordEntry(date: offset == 0 ? now : day, word: DailyWord.word(for: day, calendar: calendar))
        }
        completion(Timeline(entries: entries, policy: .atEnd))
    }
}

struct DailyWordView: View {
    @Environment(\.widgetFamily) private var family
    let entry: DailyWordEntry

    var body: some View {
        switch family {
        case .systemMedium:
            WordMediumFace(word: entry.word)
        case .accessoryRectangular:
            WordRectangularFace(word: entry.word)
        case .accessoryInline:
            WordInlineFace(word: entry.word)
        default:
            WordSmallFace(word: entry.word)
        }
    }
}

struct DailyWordWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "DailyWord", provider: DailyWordProvider()) { entry in
            DailyWordView(entry: entry)
                .containerBackground(for: .widget) { WordCard.background }
        }
        .configurationDisplayName("Word of the day")
        .description("A new Georgian word every day, letter by letter.")
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryRectangular, .accessoryInline])
    }
}

@main
struct KartuliWidgets: WidgetBundle {
    var body: some Widget {
        DailyWordWidget()
    }
}
