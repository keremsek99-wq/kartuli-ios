import XCTest
@testable import KartuliKit

final class KartuliKitTests: XCTestCase {
    func testTeachingOrderIsTheFullAlphabetOnce() {
        XCTAssertEqual(Curriculum.teachingOrder.count, 33)
        XCTAssertEqual(Set(Curriculum.teachingOrder).count, 33)
    }

    func testLessonsFollowTheTeachingOrder() {
        let taught = Curriculum.lessons.flatMap { $0.letters.map { $0.glyph } }
        XCTAssertEqual(taught, Array(Curriculum.teachingOrder.prefix(taught.count)))
    }

    func testEveryWordIsReadableWhenItAppears() {
        for lesson in Curriculum.lessons {
            let owned = Set(Curriculum.lettersOwned(afterLessons: lesson.id))
            for word in lesson.words {
                for character in word.glyph {
                    XCTAssertTrue(owned.contains(String(character)), "\(word.glyph) in lesson \(lesson.id) uses \(character) too early")
                }
            }
        }
    }

    func testTheLessonsCoverTheWholeAlphabet() {
        XCTAssertEqual(Curriculum.lessons.map { $0.id }, Array(1...22))
        XCTAssertEqual(Curriculum.lessons.filter { $0.isWordPack }.map { $0.id }, Array(12...22))
        XCTAssertTrue(Curriculum.lessons.filter { $0.isWordPack }.allSatisfy { $0.letters.isEmpty && $0.rounds.count == 5 })
        XCTAssertEqual(Curriculum.lettersOwned(afterLessons: 16), Curriculum.teachingOrder)
        XCTAssertEqual(Curriculum.lettersOwned(afterLessons: 11), Curriculum.teachingOrder)
        XCTAssertEqual(Curriculum.lettersOwned(afterLessons: 4).count, 12)
    }

    func testSeats() {
        XCTAssertEqual(Seat.current(served: 0).english, "guest")
        XCTAssertEqual(Seat.current(served: 20).english, "cupbearer")
        XCTAssertEqual(Seat.current(served: 60).english, "toastmaster")
        XCTAssertEqual(Seat.next(served: 4)?.remaining, 16)
        XCTAssertNil(Seat.next(served: 45))
    }

    func testFindRowsHoldTheTargetAndDecoys() {
        for lesson in Curriculum.lessons {
            for round in lesson.rounds {
                guard let target = round.findTarget else { continue }
                let hits = round.findRow.filter { $0 == target }.count
                XCTAssertGreaterThanOrEqual(hits, 3)
                XCTAssertGreaterThan(round.findRow.count, hits)
                XCTAssertEqual(round.findRow.count, 12)
            }
        }
    }

    func testNames() {
        XCTAssertEqual(NameTransliterator.glyphs(for: "Daniel").joined(), "დანიელ")
        XCTAssertEqual(NameTransliterator.glyphs(for: "Anna").joined(), "ანა")
        XCTAssertEqual(NameTransliterator.glyphs(for: "Emma").joined(), "ემა")
        XCTAssertEqual(NameTransliterator.glyphs(for: "Sasha").joined(), "საშა")
        XCTAssertEqual(NameTransliterator.glyphs(for: "  ").joined(), "")
        // Turkish letters keep their sound instead of losing the diacritic.
        XCTAssertEqual(NameTransliterator.glyphs(for: "Şükrü").joined(), "შუკრუ")
        XCTAssertEqual(NameTransliterator.glyphs(for: "Çağrı").joined(), "ჩაღრი")
        XCTAssertEqual(NameTransliterator.glyphs(for: "Kerem", turkish: true).joined(), "ქერემ")
        XCTAssertEqual(NameTransliterator.glyphs(for: "Cem", turkish: true).joined(), "ჯემ")
        // Italian spelling: c and g soften before e and i, ch and gh stay hard, gn and gli are one sound.
        let italian = ["Giulia": "ჯულია", "Giorgio": "ჯორჯო", "Luca": "ლუკა", "Michele": "მიკელე", "Lorenzo": "ლორენცო",
                       "Francesca": "ფრანჩესკა", "Chiara": "კიარა", "Pasquale": "პასკვალე", "Luisa": "ლუიზა",
                       "Alessandro": "ალესანდრო", "Agnese": "ანიეზე"]
        for (name, georgian) in italian {
            XCTAssertEqual(NameTransliterator.glyphs(for: name, language: "it").joined(), georgian, name)
        }
        // Spanish spelling: j and ge/gi are ხ, gu and qu drop the u before e and i, h is silent.
        let spanish = ["José": "ხოსე", "Juan": "ხუან", "Miguel": "მიგელ", "Lucía": "ლუსია", "Guillermo": "გილიერმო",
                       "Raquel": "რაკელ", "Hugo": "უგო", "Ángel": "ანხელ", "Carlos": "კარლოს", "Begoña": "ბეგონია",
                       "Jorge": "ხორხე", "Chema": "ჩემა", "González": "გონსალეს"]
        for (name, georgian) in spanish {
            XCTAssertEqual(NameTransliterator.glyphs(for: name, language: "es").joined(), georgian, name)
        }
        // German spelling: sch, st-, ei, ie, z, w and j as German reads them.
        let german = ["Stefan": "შტეფან", "Lukas": "ლუკას", "Jürgen": "იურგენ", "Sabine": "ზაბინე", "Heinz": "ჰაინც",
                      "Matthias": "მატიას", "Sophie": "ზოფი", "Katharina": "კატარინა", "Johannes": "იოჰანეს",
                      "Christian": "კრისტიან", "Michael": "მიხაელ", "Moritz": "მორიც", "Anja": "ანია", "Uwe": "უვე"]
        for (name, georgian) in german {
            XCTAssertEqual(NameTransliterator.glyphs(for: name, language: "de").joined(), georgian, name)
        }
        // Any other language reads letter by letter, as before.
        XCTAssertEqual(NameTransliterator.glyphs(for: "Giulia", language: "en").joined(), "გიულია")
        XCTAssertEqual(NameTransliterator.glyphs(for: "IŞIL", turkish: true).joined(), "იშილ")
        // Cyrillic names.
        XCTAssertEqual(NameTransliterator.glyphs(for: "Ирина").joined(), "ირინა")
        XCTAssertEqual(NameTransliterator.glyphs(for: "Юлия").joined(), "იულია")
        XCTAssertEqual(NameTransliterator.glyphs(for: "Наталья").joined(), "ნატალია")
        // A final -ий / -ій is one ი, and Ukrainian і, є, ґ are read on any device.
        XCTAssertEqual(NameTransliterator.glyphs(for: "Дмитрий").joined(), "დმიტრი")
        XCTAssertEqual(NameTransliterator.glyphs(for: "Олексій").joined(), "ოლეკსი")
        XCTAssertEqual(NameTransliterator.glyphs(for: "Мар'яна").joined(), "მარიანა")
        XCTAssertEqual(NameTransliterator.glyphs(for: "Ґанна").joined(), "განა")
        // On a Ukrainian device г is a soft h; elsewhere it stays გ.
        for (name, georgian) in [("Ганна", "ჰანა"), ("Ольга", "ოლჰა"), ("Сергій", "სერჰი"), ("Євген", "იევჰენ")] {
            XCTAssertEqual(NameTransliterator.glyphs(for: name, language: "uk").joined(), georgian, name)
        }
        XCTAssertEqual(NameTransliterator.glyphs(for: "Ольга", language: "ru").joined(), "ოლგა")
    }

    func testJarRestsThenClimbsThenIsServed() {
        let start = Date(timeIntervalSince1970: 1_000_000)
        let day: TimeInterval = 86_400
        var jar = Jar(id: "l1", label: "ამდე", words: [Word("მამა", "mama", "father")], sealedAt: start)
        XCTAssertEqual(Cellar.status(of: jar, now: start), .resting(unitsLeft: 1))
        XCTAssertEqual(Cellar.status(of: jar, now: start.addingTimeInterval(day)), .ready)

        jar = Cellar.opened(jar, success: true, now: start.addingTimeInterval(day))
        XCTAssertEqual(jar.restDays, 2)
        jar = Cellar.opened(jar, success: true, now: start.addingTimeInterval(3 * day))
        XCTAssertEqual(jar.restDays, 4)
        XCTAssertFalse(jar.served)
        jar = Cellar.opened(jar, success: true, now: start.addingTimeInterval(7 * day))
        XCTAssertTrue(jar.served)
        XCTAssertEqual(Cellar.status(of: jar, now: start), .served)
        XCTAssertEqual(Cellar.servedWords([jar]), 1)
    }

    func testAMissResealsForOneDay() {
        let start = Date(timeIntervalSince1970: 1_000_000)
        var jar = Jar(id: "l1", label: "ამდე", words: [], sealedAt: start, restDays: 4)
        jar = Cellar.opened(jar, success: false, now: start)
        XCTAssertEqual(jar.restDays, 1)
        XCTAssertFalse(jar.served)
    }

    func testShortUnitMakesJarsReadyInMinutes() {
        let start = Date(timeIntervalSince1970: 1_000_000)
        let jar = Jar(id: "l1", label: "ამდე", words: [], sealedAt: start)
        XCTAssertEqual(Cellar.status(of: jar, now: start.addingTimeInterval(61), unit: 60), .ready)
        XCTAssertEqual(Cellar.readyCount([jar], now: start.addingTimeInterval(61), unit: 60), 1)
    }

    func testTraceJudgement() {
        var target: [TracePoint] = []
        for step in 0...20 { target.append(TracePoint(x: Double(step) * 5, y: 0)) }
        let good = target.map { TracePoint(x: $0.x, y: 2) }
        let short = Array(good.prefix(5))
        let wild = (0...20).map { TracePoint(x: Double($0) * 5, y: 80) }
        XCTAssertTrue(TraceMath.passes(target: target, stroke: good, radius: 8))
        XCTAssertFalse(TraceMath.passes(target: target, stroke: short, radius: 8))
        XCTAssertFalse(TraceMath.passes(target: target, stroke: wild, radius: 8))
        XCTAssertFalse(TraceMath.passes(target: target, stroke: [], radius: 8))
    }

    func testEarQuestionsUseOnlyOwnedLettersAndContainTheTarget() {
        for lesson in Curriculum.lessons {
            let owned = Set(Curriculum.lettersOwned(afterLessons: lesson.id))
            for seed in UInt64(1)...5 {
                let questions = EarQuiz.questions(for: lesson, seed: seed)
                XCTAssertEqual(questions.count, min(3, owned.count))
                for question in questions {
                    XCTAssertTrue(question.options.contains(question.target))
                    XCTAssertEqual(Set(question.options).count, question.options.count)
                    XCTAssertEqual(question.options.count, min(4, owned.count))
                    XCTAssertTrue(question.options.allSatisfy { owned.contains($0) })
                }
                XCTAssertEqual(Set(questions.map { $0.target }).count, questions.count)
            }
        }
    }

    func testEarQuestionsAskThisLessonsLettersFirst() {
        let lesson = Curriculum.lessons[4]
        let fresh = Set(lesson.letters.map { $0.glyph })
        let questions = EarQuiz.questions(for: lesson, seed: 7)
        XCTAssertTrue(fresh.isSubset(of: Set(questions.map { $0.target })))
    }

    func testEarQuestionsOfferTheSoundAlike() {
        let lesson = Curriculum.lessons[4]
        let questions = EarQuiz.questions(for: lesson, seed: 3)
        let hard = questions.first { $0.target == "ქ" }
        XCTAssertNotNil(hard)
        XCTAssertTrue(hard?.options.contains("კ") ?? false)
    }

    func testEarQuestionsAreReproducible() {
        let lesson = Curriculum.lessons[2]
        XCTAssertEqual(EarQuiz.questions(for: lesson, seed: 11), EarQuiz.questions(for: lesson, seed: 11))
    }

    func testPhrasesAreReadableWhenTheirUnitOpens() {
        XCTAssertEqual(Phrasebook.units.map { $0.id }, Array(1...Phrasebook.units.count))
        for unit in Phrasebook.units {
            let owned = Set(Curriculum.lettersOwned(afterLessons: unit.unlockAfterLesson))
            XCTAssertFalse(unit.phrases.isEmpty)
            for phrase in unit.phrases {
                let shown = ([phrase.glyph] + phrase.wrong).joined()
                for character in shown where !" ?,.!".contains(character) {
                    XCTAssertTrue(owned.contains(String(character)), "\(phrase.glyph) in unit \(unit.id) uses \(character) too early")
                }
            }
        }
    }

    func testEveryPhraseHasExactlyOneGapAndDistinctOptions() {
        for phrase in Phrasebook.units.flatMap({ $0.phrases }) {
            XCTAssertEqual(phrase.parts.filter { $0.isGap }.count, 1, phrase.glyph)
            XCTAssertFalse(phrase.wrong.contains(phrase.gap), phrase.glyph)
            XCTAssertEqual(Set(phrase.wrong).count, phrase.wrong.count, phrase.glyph)
            XCTAssertEqual(phrase.wrong.count, 2, phrase.glyph)
        }
    }

    func testPhrasePartsKeepPunctuationApart() {
        let parts = Phrase("ეს რა არის?", "", "", gap: "რა", wrong: []).parts
        XCTAssertEqual(parts.map { $0.text }, ["ეს", "რა", "არის"])
        XCTAssertEqual(parts.last?.trailing, "?")
        XCTAssertEqual(parts.map { $0.isGap }, [false, true, false])
    }

    func testPhrasesWithinAUnitHaveDistinctMeanings() {
        for unit in Phrasebook.units {
            XCTAssertEqual(Set(unit.phrases.map { $0.meaning }).count, unit.phrases.count)
        }
    }

    func testAPhraseUnitSealsIntoAJarThatPlaysItsClips() {
        let unit = Phrasebook.units[2]
        let jar = Phrasebook.jar(for: unit, sealedAt: Date(timeIntervalSince1970: 0))
        XCTAssertEqual(jar.id, "phrases-3")
        XCTAssertEqual(jar.words.map { $0.glyph }, unit.phrases.map { $0.glyph })
        XCTAssertEqual(jar.restDays, Cellar.ladder[0])
        XCTAssertEqual(jar.words[0].meaning, "My name is…")
        XCTAssertEqual(Set(Phrasebook.units.map { Phrasebook.jarID(for: $0) }).count, Phrasebook.units.count)
    }

    func testSignRoundsAskOnlyWordsAlreadyLearned() {
        for round in SignRound.all {
            let owned = Set(Curriculum.lettersOwned(afterLessons: round.afterLesson))
            for seed in UInt64(1)...4 {
                let questions = round.questions(seed: seed)
                XCTAssertEqual(questions.count, 10, "round \(round.id)")
                XCTAssertEqual(Set(questions.map { $0.word.glyph }).count, questions.count)
                for question in questions {
                    XCTAssertTrue(question.word.glyph.allSatisfy { owned.contains(String($0)) })
                    XCTAssertTrue(question.options.contains(question.word.meaning))
                    XCTAssertEqual(question.options.count, 4)
                    XCTAssertEqual(Set(question.options).count, 4)
                }
            }
        }
    }

    func testSignRoundStars() {
        XCTAssertEqual(SignRound.stars(correct: 10, of: 10), 3)
        XCTAssertEqual(SignRound.stars(correct: 9, of: 10), 2)
        XCTAssertEqual(SignRound.stars(correct: 8, of: 10), 2)
        XCTAssertEqual(SignRound.stars(correct: 7, of: 10), 1)
        XCTAssertEqual(SignRound.stars(correct: 6, of: 10), 1)
        XCTAssertEqual(SignRound.stars(correct: 5, of: 10), 0)
        XCTAssertEqual(SignRound.stars(correct: 0, of: 0), 0)
    }

    func testNameLettersCycleThroughTheirFamily() {
        XCTAssertEqual(NameTransliterator.alternative(to: "კ"), "ქ")
        XCTAssertEqual(NameTransliterator.alternative(to: "ქ"), "ყ")
        XCTAssertEqual(NameTransliterator.alternative(to: "ყ"), "კ")
        XCTAssertEqual(NameTransliterator.alternative(to: "თ"), "ტ")
        XCTAssertEqual(NameTransliterator.alternative(to: "მ"), "მ")
        XCTAssertTrue(NameTransliterator.hasAlternative("პ"))
        XCTAssertFalse(NameTransliterator.hasAlternative("ა"))
        let all = NameTransliterator.families.flatMap { $0 }
        XCTAssertEqual(Set(all).count, all.count)
        XCTAssertTrue(all.allSatisfy { Curriculum.teachingOrder.contains($0) })
    }

    func testPracticeTakesTurnsAfterTheFirstLesson() {
        XCTAssertEqual(Practice.kind(lessonID: 1, roundIndex: 0), .find)
        XCTAssertEqual(Practice.kind(lessonID: 1, roundIndex: 2), .find)
        for lesson in Curriculum.lessons where lesson.id > 1 {
            let next = lesson.id + 1
            XCTAssertNotEqual(Practice.kind(lessonID: lesson.id, roundIndex: 0), Practice.kind(lessonID: next, roundIndex: 0))
            XCTAssertNotEqual(Practice.kind(lessonID: lesson.id, roundIndex: 0), Practice.kind(lessonID: lesson.id, roundIndex: 1))
        }
    }

    func testSpellTilesHoldTheWordAndOnlyOwnedLetters() {
        for lesson in Curriculum.lessons {
            let owned = Curriculum.lettersOwned(afterLessons: lesson.id)
            for round in lesson.rounds {
                let tiles = Practice.spellTiles(for: round.word, owned: owned, seed: 5)
                var left = tiles
                for character in round.word.glyph {
                    guard let index = left.firstIndex(of: String(character)) else {
                        XCTFail("\(round.word.glyph) cannot be built from its tiles")
                        break
                    }
                    left.remove(at: index)
                }
                XCTAssertLessThanOrEqual(left.count, 2)
                XCTAssertTrue(tiles.allSatisfy { owned.contains($0) })
            }
        }
    }

    func testMatchLettersAreDistinctAndStartWithTheRound() {
        for lesson in Curriculum.lessons {
            for index in lesson.rounds.indices {
                let letters = Practice.matchLetters(lesson: lesson, roundIndex: index, seed: 9)
                XCTAssertEqual(Set(letters.map { $0.glyph }).count, letters.count)
                XCTAssertEqual(Set(letters.map { $0.latin }).count, letters.count)
                XCTAssertGreaterThanOrEqual(letters.count, min(2, Curriculum.lettersOwned(afterLessons: lesson.id).count))
                for letter in lesson.rounds[index].letters.prefix(4) {
                    XCTAssertTrue(letters.contains { $0.glyph == letter.glyph })
                }
            }
        }
    }

    func testEveryExtraWordGetsAReadingRound() {
        for lesson in Curriculum.lessons {
            for index in lesson.bonusWords.indices {
                let round = Practice.extraRound(lesson: lesson, index: index)
                XCTAssertNotNil(round)
                XCTAssertEqual(round?.word.glyph, lesson.bonusWords[index].glyph)
                XCTAssertNotEqual(round?.wrongMeaning, round?.word.meaning)
            }
            XCTAssertNil(Practice.extraRound(lesson: lesson, index: lesson.bonusWords.count))
        }
    }

    func testWarmupBringsBackOlderLetters() {
        XCTAssertTrue(Practice.warmupLetters(lessonID: 1).isEmpty)
        var seen: Set<String> = []
        for lesson in Curriculum.lessons where lesson.id > 1 {
            let letters = Practice.warmupLetters(lessonID: lesson.id)
            let owned = Set(Curriculum.lettersOwned(afterLessons: lesson.id - 1))
            XCTAssertEqual(letters.count, min(4, owned.count), "lesson \(lesson.id)")
            XCTAssertEqual(Set(letters.map { $0.glyph }).count, letters.count)
            XCTAssertTrue(letters.allSatisfy { owned.contains($0.glyph) })
            seen.formUnion(letters.map { $0.glyph })
        }
        // Every letter taught before the last lesson comes back in at least one warm-up.
        let before = Set(Curriculum.lettersOwned(afterLessons: Curriculum.lessons.count - 1))
        XCTAssertEqual(before.subtracting(seen), [])
    }

    func testReadingOffersFourMeaningsAfterTheFirstLesson() {
        for lesson in Curriculum.lessons {
            let extras = lesson.bonusWords.indices.compactMap { Practice.extraRound(lesson: lesson, index: $0) }
            for round in lesson.rounds + extras {
                let options = Practice.meaningOptions(for: round, lessonID: lesson.id, seed: 4)
                XCTAssertEqual(options.count, lesson.id == 1 ? 2 : 4, round.word.glyph)
                XCTAssertEqual(Set(options).count, options.count)
                XCTAssertTrue(options.contains(round.word.meaning))
                XCTAssertTrue(options.contains(round.wrongMeaning))
            }
        }
    }

    func testFreeTierAndWhatThePurchaseAdds() {
        XCTAssertTrue(Access.isFree(lessonID: 3))
        XCTAssertFalse(Access.isFree(lessonID: 4))
        XCTAssertTrue(Access.isFree(phraseUnitID: 1))
        XCTAssertFalse(Access.isFree(phraseUnitID: 2))
        // The free sentence unit must be reachable with free lessons only.
        XCTAssertLessThanOrEqual(Phrasebook.units[0].unlockAfterLesson, Access.freeLessons)
        let offer = Access.offer
        XCTAssertEqual(offer.letters, 33 - Curriculum.lettersOwned(afterLessons: Access.freeLessons).count)
        XCTAssertEqual(offer.lessons, Curriculum.lessons.count - Access.freeLessons)
        XCTAssertEqual(offer.words + Curriculum.lessons.prefix(Access.freeLessons).reduce(0) { $0 + $1.words.count },
                       Curriculum.lessons.reduce(0) { $0 + $1.words.count })
        XCTAssertEqual(offer.signRounds, SignRound.all.count)
        XCTAssertGreaterThan(offer.sentences, 0)
    }

    func testDailyWordCoversEveryWordOnceAndChangesAtMidnight() {
        let all = Set(Curriculum.lessons.flatMap { $0.words }.map { $0.glyph })
        XCTAssertEqual(Set(DailyWord.order.map { $0.glyph }), all)
        XCTAssertEqual(DailyWord.order.count, all.count)

        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Asia/Tbilisi")!
        let morning = calendar.date(from: DateComponents(year: 2026, month: 12, day: 7, hour: 0, minute: 1))!
        let evening = calendar.date(from: DateComponents(year: 2026, month: 12, day: 7, hour: 23, minute: 59))!
        let next = calendar.date(from: DateComponents(year: 2026, month: 12, day: 8, hour: 0, minute: 1))!
        XCTAssertEqual(DailyWord.word(for: morning, calendar: calendar), DailyWord.word(for: evening, calendar: calendar))
        XCTAssertNotEqual(DailyWord.word(for: evening, calendar: calendar), DailyWord.word(for: next, calendar: calendar))

        var seen = Set<String>()
        for offset in 0..<DailyWord.order.count {
            let day = calendar.date(byAdding: .day, value: offset, to: morning)!
            seen.insert(DailyWord.word(for: day, calendar: calendar).glyph)
        }
        XCTAssertEqual(seen.count, DailyWord.order.count)
    }

    func testEveryWordCanBeSpelledLetterByLetter() {
        for word in DailyWord.order {
            XCTAssertEqual(DailyWord.letters(of: word).count, word.glyph.count, word.glyph)
        }
    }

    func testJanuaryChallengeCountsEveryLetterAlreadyRead() {
        XCTAssertEqual(JanuaryChallenge.letters(afterLessons: 0), 0)
        XCTAssertEqual(JanuaryChallenge.letters(afterLessons: 3), 10)
        XCTAssertEqual(JanuaryChallenge.freeLetters, 10)
        XCTAssertFalse(JanuaryChallenge.isDone(afterLessons: 10))
        XCTAssertTrue(JanuaryChallenge.isDone(afterLessons: 11))
        XCTAssertEqual(JanuaryChallenge.letters(afterLessons: Curriculum.lessons.count), 33)
    }

    func testJanuaryChallengeRunsOnlyInJanuary() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Europe/Istanbul")!
        func day(_ y: Int, _ m: Int, _ d: Int, _ h: Int = 12) -> Date {
            calendar.date(from: DateComponents(year: y, month: m, day: d, hour: h))!
        }
        XCTAssertFalse(JanuaryChallenge.isOn(day(2026, 12, 31, 23), calendar: calendar))
        XCTAssertTrue(JanuaryChallenge.isOn(day(2027, 1, 1, 0), calendar: calendar))
        XCTAssertTrue(JanuaryChallenge.isOn(day(2027, 1, 31, 23), calendar: calendar))
        XCTAssertFalse(JanuaryChallenge.isOn(day(2027, 2, 1, 0), calendar: calendar))
        XCTAssertTrue(JanuaryChallenge.isComing(day(2026, 12, 15), calendar: calendar))
        XCTAssertFalse(JanuaryChallenge.isComing(day(2027, 1, 1, 0), calendar: calendar))
        XCTAssertFalse(JanuaryChallenge.isComing(day(2026, 11, 30, 23), calendar: calendar))
    }

    func testServedJarsAreTastedAfterTenDaysAndAMonthAndStayOnTheTable() {
        let start = Date(timeIntervalSince1970: 1_000_000)
        let day: TimeInterval = 86_400
        var jar = Jar(id: "l1", label: "ამდე", words: [Word("მამა", "mama", "father")], sealedAt: start, restDays: 4)
        jar = Cellar.opened(jar, success: true, now: start)
        XCTAssertTrue(jar.served)
        XCTAssertEqual(jar.tasted, 0)
        XCTAssertEqual(jar.restDays, Cellar.tastings[0])
        XCTAssertEqual(Cellar.status(of: jar, now: start.addingTimeInterval(9 * day)), .served)
        XCTAssertEqual(Cellar.status(of: jar, now: start.addingTimeInterval(10 * day)), .ready)
        XCTAssertEqual(Cellar.readyCount([jar], now: start.addingTimeInterval(10 * day)), 1)

        // A slip at a tasting: still on the table, back tomorrow, the tasting still owed.
        let tasting = start.addingTimeInterval(10 * day)
        jar = Cellar.opened(jar, success: false, now: tasting)
        XCTAssertTrue(jar.served)
        XCTAssertEqual(jar.tasted, 0)
        XCTAssertEqual(jar.restDays, 1)
        XCTAssertEqual(Cellar.servedWords([jar]), 1)
        XCTAssertEqual(Cellar.status(of: jar, now: tasting.addingTimeInterval(day)), .ready)

        jar = Cellar.opened(jar, success: true, now: tasting.addingTimeInterval(day))
        XCTAssertEqual(jar.tasted, 1)
        XCTAssertEqual(jar.restDays, Cellar.tastings[1])
        let second = tasting.addingTimeInterval(31 * day)
        XCTAssertEqual(Cellar.status(of: jar, now: second.addingTimeInterval(-day)), .served)
        XCTAssertEqual(Cellar.status(of: jar, now: second), .ready)

        jar = Cellar.opened(jar, success: true, now: second)
        XCTAssertEqual(jar.tasted, Cellar.tastings.count)
        XCTAssertNil(Cellar.due(of: jar))
        XCTAssertEqual(Cellar.status(of: jar, now: second.addingTimeInterval(400 * day)), .served)
        XCTAssertEqual(Cellar.servedWords([jar]), 1)
    }

    func testJarsServedBeforeTastingsOweTheFirstOne() {
        let start = Date(timeIntervalSince1970: 1_000_000)
        let day: TimeInterval = 86_400
        let old = Jar(id: "l1", label: "ამდე", words: [], sealedAt: start, restDays: 4, served: true)
        XCTAssertNil(old.tasted)
        XCTAssertEqual(Cellar.status(of: old, now: start.addingTimeInterval(9 * day)), .served)
        XCTAssertEqual(Cellar.status(of: old, now: start.addingTimeInterval(10 * day)), .ready)
        let tasted = Cellar.opened(old, success: true, now: start.addingTimeInterval(10 * day))
        XCTAssertEqual(tasted.tasted, 1)
        XCTAssertEqual(tasted.restDays, Cellar.tastings[1])

        let json = #"{"id":"l1","label":"x","words":[],"sealedAt":0,"restDays":4,"served":true}"#.data(using: .utf8)!
        let decoded = try? JSONDecoder().decode(Jar.self, from: json)
        XCTAssertNotNil(decoded)
        XCTAssertNil(decoded?.tasted)
    }

    func testPlanDatesFollowThePace() {
        XCTAssertEqual(LearningPlan.alphabetLesson, 11)
        XCTAssertEqual(LearningPlan.lastLesson, Curriculum.lessons.count)
        XCTAssertEqual(LearningPlan.letterCount, 33)
        XCTAssertEqual(LearningPlan.wordCount, Curriculum.lessons.reduce(0) { $0 + $1.words.count })
        XCTAssertEqual(LearningPlan.days(until: 11, after: 1, pace: 1), 10)
        XCTAssertEqual(LearningPlan.days(until: 11, after: 1, pace: 2), 5)
        XCTAssertEqual(LearningPlan.days(until: 22, after: 1, pace: 2), 11)
        XCTAssertEqual(LearningPlan.days(until: 3, after: 5, pace: 1), 0)
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Europe/Istanbul")!
        let start = calendar.date(from: DateComponents(year: 2026, month: 12, day: 16, hour: 9))!
        let end = LearningPlan.date(until: 11, after: 1, pace: 1, from: start, calendar: calendar)
        XCTAssertEqual(calendar.component(.month, from: end), 12)
        XCTAssertEqual(calendar.component(.day, from: end), 26)
        XCTAssertEqual(Set(LearningPlan.Reason.allCases.map { $0.rawValue }), ["Family", "Travel", "Roots", "The script"])
    }

    func testSayItTodayWordsAreCourseWordsWithALessonThatTeachesThem() {
        let words = SayItToday.words
        XCTAssertEqual(words.count, SayItToday.glyphs.count)
        XCTAssertEqual(Set(words.map { $0.glyph }).count, words.count)
        for word in words {
            XCTAssertNotNil(SayItToday.readable(after: word), word.glyph)
        }
        let hello = words.first { $0.meaning == "hello" }
        XCTAssertEqual(hello.flatMap { SayItToday.readable(after: $0) }, 11)
        let no = words.first { $0.meaning == "no" }
        XCTAssertEqual(no.flatMap { SayItToday.readable(after: $0) }, 3)
    }

    func testPlanAndSayItAreKnownPaywallSources() {
        XCTAssertTrue(FunnelSource.allowed.contains(FunnelSource.plan))
        XCTAssertTrue(FunnelSource.allowed.contains(FunnelSource.say))
    }
}
