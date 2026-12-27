/// Tanıtım ve ekran görüntüleri için örnek arşiv. Kullanıcının verisine karışmaz.
public enum SampleJournal {
    public static func records(today: DayKey, names: (Emotion) -> String, notes: [String]) -> [DayRecord] {
        let moods: [[Emotion]] = [
            [.joy, .peace, .love, .hope], [.focus, .anxiety, .tired, .pride], [.excitement, .joy, .pride, .love],
            [.longing, .sad, .tired, .hope], [.anger, .anxiety, .focus, .tired], [.peace, .focus, .hope, .joy],
        ]
        var random = SeededRandom(seed: 2024)
        var records: [DayRecord] = []
        var mood = moods[0], run = 0
        let start = DayKey(year: today.year - 1, month: 1, day: 1)

        for number in start.number..<today.number {
            let day = DayKey(number: number), age = today.number - number
            if random.unit() < 0.16 { mood = moods[Int(random.unit() * Double(moods.count))] }
            // Son iki hafta kesintisiz bir seri ve tek boş gün içerir.
            if age == 4 || (14...17).contains(age) { continue }
            if age > 17 {
                if run > 22 { run = 0; continue }
                if random.unit() < 0.05 { continue }
            }
            run += 1
            var pool = mood.map { (random.unit(), $0) }.sorted { $0.0 < $1.0 }.map(\.1)
            if random.unit() < 0.3 { pool[0] = Emotion.allCases[Int(random.unit() * 12)] }
            var chosen: [Emotion] = []
            for emotion in pool.prefix(1 + Int(random.unit() * 1.4 + random.unit() * 2.2)) where !chosen.contains(emotion) { chosen.append(emotion) }
            let weights = chosen.map { _ in 0.25 + random.unit() }, total = weights.reduce(0, +)
            let mix = zip(chosen, weights).map { ColorShare(potionID: $0.rawValue, name: names($0), color: $0.color, ratio: $1 / total) }
            var record = DayRecord(day: day, look: OrbLook(seed: day.orbSeed, mix: mix, texture: random.unit() < 0.10 ? .frost : .glass))
            if !notes.isEmpty, random.unit() < 0.35 { record.note = notes[Int(random.unit() * Double(notes.count))] }
            if random.unit() < 0.25 { record.music = .ambience(Ambience.allCases[Int(random.unit() * 4)]) }
            records.append(record)
        }
        return records
    }
}
