import Foundation

/// One spoken line of a conversation, recorded in one of the two voices.
public struct ConversationLine: Hashable, Sendable {
    public enum Voice: String, Sendable {
        case eka
        case giorgi
    }

    /// 1...96 across all conversations; it also names the recording.
    public let number: Int
    public let voice: Voice
    public let glyph: String
    /// English, translated in the app like every other meaning.
    public let meaning: String

    public init(_ number: Int, _ voice: Voice, _ glyph: String, _ meaning: String) {
        self.number = number
        self.voice = voice
        self.glyph = glyph
        self.meaning = meaning
    }

    /// The bundled recording, Kartuli/Conversations/dialogue-NN.mp3.
    public var clip: String { number < 10 ? "dialogue-0\(number)" : "dialogue-\(number)" }

    /// The line in Latin letters, spelled the way the course spells its words.
    public var latin: String { Romanizer.latin(glyph) }
}

/// A short everyday conversation, heard line by line once the whole alphabet is owned.
public struct Conversation: Identifiable, Sendable {
    public let id: Int
    public let title: String
    /// SF Symbol for the row on Home.
    public let symbol: String
    /// Who speaks Eka's lines (the local) and who speaks Giorgi's (the learner's side).
    public let ekaRole: String
    public let giorgiRole: String
    public let unlockAfterLesson: Int
    public let lines: [ConversationLine]

    public func role(of line: ConversationLine) -> String {
        line.voice == .eka ? ekaRole : giorgiRole
    }

    /// Three lines asked back after listening: from the first, middle and last part, with both voices.
    public var quizLines: [ConversationLine] {
        let count = lines.count
        return [count / 4, count / 2 + 1, (3 * count) / 4].map { lines[min($0, count - 1)] }
    }
}

/// Text: ChatGPT's round of 2026-12-21, four lines reworded on 2026-12-22. Recordings: Azure ka-GE Eka at -18%
/// and Giorgi at -25% (kartuli-ios branch audio/kvi-dialogues-final). Native review taken as OK by Kerem on 2026-12-22.
public enum Conversations {
    public static let all: [Conversation] = [
        Conversation(
            id: 1, title: "At the restaurant", symbol: "fork.knife", ekaRole: "Waitress", giorgiRole: "You", unlockAfterLesson: 11,
            lines: [
                ConversationLine(1, .eka, "მაგიდა გაქვთ დაჯავშნილი?", "Do you have a table booked?"),
                ConversationLine(2, .giorgi, "არა, თავისუფალი მაგიდა გაქვთ?", "No, do you have a free table?"),
                ConversationLine(3, .eka, "რამდენი ხართ?", "How many of you are there?"),
                ConversationLine(4, .giorgi, "ორნი ვართ.", "There are two of us."),
                ConversationLine(5, .eka, "სად გირჩევნიათ დაჯდომა?", "Where would you prefer to sit?"),
                ConversationLine(6, .giorgi, "ფანჯარასთან, თუ შეიძლება.", "By the window, if possible."),
                ConversationLine(7, .eka, "ეს მაგიდა მოგწონთ?", "Is this table all right?"),
                ConversationLine(8, .giorgi, "დიახ, მენიუ მოგვიტანეთ, თუ შეიძლება.", "Yes, please bring us the menu."),
                ConversationLine(9, .eka, "რას ინებებთ?", "What would you like?"),
                ConversationLine(10, .giorgi, "ხუთი ხინკალი გვინდა.", "We'd like five khinkali."),
                ConversationLine(11, .eka, "ხორცით თუ სოკოთი?", "With meat or with mushrooms?"),
                ConversationLine(12, .giorgi, "სოკოთი, თუ შეიძლება.", "With mushrooms, please."),
                ConversationLine(13, .eka, "კიდევ რამეს ინებებთ?", "Would you like anything else?"),
                ConversationLine(14, .giorgi, "ერთი ხაჭაპურიც გვინდა.", "We'd also like a khachapuri."),
                ConversationLine(15, .eka, "რას დალევთ?", "What will you drink?"),
                ConversationLine(16, .giorgi, "ორი ჭიქა წყალი, თუ შეიძლება.", "Two glasses of water, please."),
                ConversationLine(17, .eka, "დესერტს ინებებთ?", "Would you like dessert?"),
                ConversationLine(18, .giorgi, "არა, გმადლობთ. ანგარიში, თუ შეიძლება.", "No, thank you. The bill, please."),
                ConversationLine(19, .eka, "ერთად გადაიხდით თუ ცალ-ცალკე?", "Will you pay together or separately?"),
                ConversationLine(20, .giorgi, "ერთად გადავიხდით.", "We'll pay together."),
                ConversationLine(21, .eka, "ნაღდი ფულით გადაიხდით თუ ბარათით?", "Will you pay cash or by card?"),
                ConversationLine(22, .giorgi, "ნაღდი ფულით გადავიხდით.", "We'll pay cash."),
                ConversationLine(23, .eka, "ქვითარი გნებავთ?", "Would you like a receipt?"),
                ConversationLine(24, .giorgi, "დიახ, ქვითარი დამიტოვეთ, თუ შეიძლება.", "Yes, please leave me the receipt.")
            ]
        ),
        Conversation(
            id: 2, title: "In a taxi", symbol: "car.fill", ekaRole: "Driver", giorgiRole: "You", unlockAfterLesson: 11,
            lines: [
                ConversationLine(25, .eka, "სად ხართ ახლა?", "Where are you now?"),
                ConversationLine(26, .giorgi, "სასტუმროს წინ ვარ.", "I'm in front of the hotel."),
                ConversationLine(27, .eka, "რომელ შესასვლელთან ხართ?", "Which entrance are you at?"),
                ConversationLine(28, .giorgi, "მთავარ შესასვლელთან გელოდებით.", "I'm waiting at the main entrance."),
                ConversationLine(29, .eka, "ბარგი გაქვთ?", "Do you have luggage?"),
                ConversationLine(30, .giorgi, "დიახ, ერთი ჩემოდანი მაქვს.", "Yes, I have one suitcase."),
                ConversationLine(31, .eka, "სად მიდიხართ?", "Where are you going?"),
                ConversationLine(32, .giorgi, "აეროპორტში მივდივარ.", "I'm going to the airport."),
                ConversationLine(33, .eka, "გეჩქარებათ?", "Are you in a hurry?"),
                ConversationLine(34, .giorgi, "დიახ, ფრენა ორ საათშია.", "Yes, my flight is in two hours."),
                ConversationLine(35, .eka, "ცენტრში საცობია.", "There's traffic in the centre."),
                ConversationLine(36, .giorgi, "მაშინ სხვა გზით წავიდეთ.", "Then let's take another road."),
                ConversationLine(37, .eka, "რადიო ხომ არ გაწუხებთ?", "Does the radio bother you?"),
                ConversationLine(38, .giorgi, "ცოტა დაუწიეთ, გთხოვთ.", "Turn it down a little, please."),
                ConversationLine(39, .eka, "ფანჯარა გავაღო?", "Shall I open the window?"),
                ConversationLine(40, .giorgi, "არა, კონდიციონერი ჩართეთ, გთხოვთ.", "No, turn on the air conditioning, please."),
                ConversationLine(41, .eka, "სად გავჩერდე?", "Where shall I stop?"),
                ConversationLine(42, .giorgi, "შესასვლელთან გააჩერეთ, გთხოვთ.", "Stop at the entrance, please."),
                ConversationLine(43, .eka, "ოცდაათი ლარია.", "That's thirty lari."),
                ConversationLine(44, .giorgi, "ბარათით გადახდა შეიძლება?", "Can I pay by card?"),
                ConversationLine(45, .eka, "დიახ, აი, ტერმინალი.", "Yes, here's the terminal."),
                ConversationLine(46, .giorgi, "ქვითარიც მჭირდება.", "I need a receipt too."),
                ConversationLine(47, .eka, "აი, თქვენი ქვითარი.", "Here's your receipt."),
                ConversationLine(48, .giorgi, "გმადლობთ. საბარგული გამიღეთ, გთხოვთ.", "Thank you, please open the boot.")
            ]
        ),
        Conversation(
            id: 3, title: "At the fruit stall", symbol: "basket.fill", ekaRole: "Seller", giorgiRole: "You", unlockAfterLesson: 11,
            lines: [
                ConversationLine(49, .eka, "რომელი ხილი გნებავთ?", "Which fruit would you like?"),
                ConversationLine(50, .giorgi, "ეს ვაშლი რა ღირს?", "How much are these apples?"),
                ConversationLine(51, .eka, "კილო ოთხი ლარი ღირს.", "Four lari a kilo."),
                ConversationLine(52, .giorgi, "ტკბილია თუ მჟავე?", "Are they sweet or sour?"),
                ConversationLine(53, .eka, "ტკბილია. რამდენი აგიწონოთ?", "Sweet. How much shall I weigh for you?"),
                ConversationLine(54, .giorgi, "ორი კილო, გთხოვთ.", "Two kilos, please."),
                ConversationLine(55, .eka, "პარკში ჩაგიწყოთ?", "Shall I put it in a bag for you?"),
                ConversationLine(56, .giorgi, "არა, ჩემი ჩანთა მაქვს.", "No, I have my own bag.")
            ]
        ),
        Conversation(
            id: 4, title: "In a clothes shop", symbol: "tshirt.fill", ekaRole: "Shop assistant", giorgiRole: "You", unlockAfterLesson: 11,
            lines: [
                ConversationLine(57, .eka, "რას ეძებთ?", "What are you looking for?"),
                ConversationLine(58, .giorgi, "ლურჯი პერანგი მინდა.", "I'd like a blue shirt."),
                ConversationLine(59, .eka, "რა ზომას ატარებთ?", "What size do you wear?"),
                ConversationLine(60, .giorgi, "საშუალო ზომას ვატარებ.", "I wear a medium."),
                ConversationLine(61, .eka, "ეს მოგწონთ?", "Do you like this one?"),
                ConversationLine(62, .giorgi, "შეიძლება მოვიზომო?", "Can I try it on?"),
                ConversationLine(63, .eka, "ზომა კარგია?", "Is the size right?"),
                ConversationLine(64, .giorgi, "დიდია. უფრო პატარა გაქვთ?", "It's big. Do you have a smaller one?"),
                ConversationLine(65, .eka, "რით დაგეხმაროთ?", "How can I help you?"),
                ConversationLine(66, .giorgi, "ამ პერანგის გადაცვლა მინდა.", "I'd like to exchange this shirt."),
                ConversationLine(67, .eka, "რა პრობლემა აქვს?", "What's wrong with it?"),
                ConversationLine(68, .giorgi, "სახელოები ძალიან მოკლეა.", "The sleeves are too short."),
                ConversationLine(69, .eka, "ქვითარი გაქვთ?", "Do you have the receipt?"),
                ConversationLine(70, .giorgi, "კი, აი, ქვითარი.", "Yes, here's the receipt."),
                ConversationLine(71, .eka, "რა ზომა გნებავთ?", "Which size would you like?"),
                ConversationLine(72, .giorgi, "ერთი ზომით დიდი მინდა.", "I'd like one size bigger.")
            ]
        ),
        Conversation(
            id: 5, title: "Meeting someone", symbol: "person.2.fill", ekaRole: "Nino", giorgiRole: "Aleksi", unlockAfterLesson: 11,
            lines: [
                ConversationLine(73, .eka, "გამარჯობა, მე ნინო ვარ.", "Hello, I'm Nino."),
                ConversationLine(74, .giorgi, "სასიამოვნოა, მე ალექსი ვარ.", "Nice to meet you, I'm Aleksi."),
                ConversationLine(75, .eka, "საიდან ხარ?", "Where are you from?"),
                ConversationLine(76, .giorgi, "სტამბოლიდან ვარ.", "I'm from Istanbul."),
                ConversationLine(77, .eka, "აქ ცხოვრობ?", "Do you live here?"),
                ConversationLine(78, .giorgi, "კი, აქ ვცხოვრობ.", "Yes, I live here."),
                ConversationLine(79, .eka, "ქართულად ლაპარაკობ?", "Do you speak Georgian?"),
                ConversationLine(80, .giorgi, "ცოტა. ნელა ილაპარაკე, გთხოვ.", "A little. Speak slowly, please."),
                ConversationLine(81, .eka, "ხვალ გცალია?", "Are you free tomorrow?"),
                ConversationLine(82, .giorgi, "კი, საღამოს მცალია.", "Yes, I'm free in the evening."),
                ConversationLine(83, .eka, "სად შევხვდეთ?", "Where shall we meet?"),
                ConversationLine(84, .giorgi, "პარკის შესასვლელთან შევხვდეთ.", "Let's meet at the park entrance."),
                ConversationLine(85, .eka, "რომელ საათზე?", "At what time?"),
                ConversationLine(86, .giorgi, "ექვსზე გაწყობს?", "Does six suit you?"),
                ConversationLine(87, .eka, "კი, კიდევ ვინ მოდის?", "Yes. Who else is coming?"),
                ConversationLine(88, .giorgi, "ჩემი დაც მოდის.", "My sister is coming too."),
                ConversationLine(89, .eka, "უკვე გზაში ხარ?", "Are you on your way already?"),
                ConversationLine(90, .giorgi, "კი, ავტობუსში ვარ.", "Yes, I'm on the bus."),
                ConversationLine(91, .eka, "მალე მოხვალ?", "Will you be here soon?"),
                ConversationLine(92, .giorgi, "საცობია. ათი წუთით დავაგვიანებ.", "There's traffic. I'll be ten minutes late."),
                ConversationLine(93, .eka, "პარკთან დაგელოდო?", "Shall I wait by the park?"),
                ConversationLine(94, .giorgi, "არა, კაფეში დამელოდე.", "No, wait for me at the café."),
                ConversationLine(95, .eka, "რომელ კაფეში?", "Which café?"),
                ConversationLine(96, .giorgi, "ბანკის გვერდით რომ არის.", "The one next to the bank.")
            ]
        )
    ]

    public static func conversation(_ id: Int) -> Conversation? {
        all.first { $0.id == id }
    }

    /// Open once its letters are owned and the conversation before it has been finished.
    public static func isOpen(_ conversation: Conversation, completedLessons: Int, done: [Int]) -> Bool {
        completedLessons >= conversation.unlockAfterLesson && (conversation.id == 1 || done.contains(conversation.id - 1))
    }
}

/// Georgian to Latin letters, one letter at a time, with the course's own spelling of each letter (კ → k’, ღ → gh).
public enum Romanizer {
    private static let table: [Character: String] = {
        var table: [Character: String] = [:]
        for letter in Curriculum.lessons.flatMap({ $0.letters }) {
            if let character = letter.glyph.first { table[character] = letter.latin }
        }
        return table
    }()

    public static func latin(_ glyph: String) -> String {
        glyph.map { table[$0] ?? String($0) }.joined()
    }
}
