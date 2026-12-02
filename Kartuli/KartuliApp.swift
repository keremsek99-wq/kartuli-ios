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
        }
    }
}

struct RootView: View {
    @EnvironmentObject private var model: AppModel

    var body: some View {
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
            case .home:
                HomeView()
            }
        }
        .animation(.easeInOut(duration: 0.2), value: model.route)
    }
}
