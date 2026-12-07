#if DEBUG
import SwiftUI
import KartuliKit

/// Debug only: the widget faces at their real point sizes, for screenshots (-demoScreen widget).
struct WidgetGalleryView: View {
    private func find(_ glyph: String) -> Word {
        DailyWord.order.first { $0.glyph == glyph } ?? DailyWord.order[0]
    }

    var body: some View {
        let today = DailyWord.word(for: Date())
        let long = find("მატარებელი")
        let short = find("ცა")
        ScrollView {
            VStack(spacing: 18) {
                HStack(spacing: 18) {
                    tile(WordSmallFace(word: today), width: 170)
                    tile(WordSmallFace(word: long), width: 170)
                }
                tile(WordMediumFace(word: long), width: 358)
                tile(WordMediumFace(word: short), width: 358)
                HStack(spacing: 12) {
                    WordRectangularFace(word: long)
                        .padding(10)
                        .frame(width: 172, height: 76)
                        .background(.white.opacity(0.18), in: RoundedRectangle(cornerRadius: 14))
                    WordRectangularFace(word: today)
                        .padding(10)
                        .frame(width: 172, height: 76)
                        .background(.white.opacity(0.18), in: RoundedRectangle(cornerRadius: 14))
                }
                .foregroundStyle(.white)
                WordInlineFace(word: today)
                    .foregroundStyle(.white)
            }
            .padding(.top, 70)
            .frame(maxWidth: .infinity)
        }
        .background(LinearGradient(colors: [Color(red: 0.25, green: 0.35, blue: 0.55), Color(red: 0.55, green: 0.3, blue: 0.4)], startPoint: .top, endPoint: .bottom).ignoresSafeArea())
    }

    private func tile<Face: View>(_ face: Face, width: CGFloat) -> some View {
        face
            .padding(16)
            .frame(width: width, height: 170)
            .background(WordCard.background)
            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
    }
}
#endif
