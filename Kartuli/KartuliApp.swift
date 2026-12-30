import SwiftUI
import KartuliKit

@main
struct KartuliApp: App {
    @StateObject private var model = AppModel()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(model)
                .preferredColorScheme(.dark)
                .onOpenURL { model.open($0) }
        }
    }
}

struct RootView: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        content
            .task { Telemetry.noteActive(known: model.startedWithProgress) }
            .onChange(of: scenePhase) { _, phase in
                if phase == .active { Telemetry.noteActive(known: model.startedWithProgress) }
            }
    }

    @ViewBuilder private var content: some View {
        #if DEBUG
        if UserDefaults.standard.string(forKey: "demoScreen") == "widget" {
            WidgetGalleryView()
        } else {
            routes
        }
        #else
        routes
        #endif
    }

    private var routes: some View {
        Group {
            switch model.route {
            case .welcome:
                WelcomeView()
            case .why:
                WhyView()
            case .name:
                NameView()
            case .lesson(let id):
                if let lesson = Curriculum.lesson(id) {
                    LessonView(lesson: lesson)
                        .id(id)
                } else {
                    HomeView()
                }
            case .phrases(let id):
                if let unit = Phrasebook.unit(id) {
                    PhraseUnitView(unit: unit)
                        .id(id)
                } else {
                    HomeView()
                }
            case .signs(let id):
                if let round = SignRound.round(id) {
                    SignRoundView(round: round)
                        .id(id)
                } else {
                    HomeView()
                }
            case .conversation(let id):
                if let conversation = Conversations.conversation(id) {
                    ConversationView(conversation: conversation)
                        .id(id)
                } else {
                    HomeView()
                }
            case .home:
                HomeView()
            }
        }
        .animation(.easeInOut(duration: 0.2), value: model.route)
    }
}
