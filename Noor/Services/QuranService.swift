import Foundation
import Combine

struct SurahSummary: Identifiable, Decodable, Equatable {
    let number: Int
    let name: String
    let englishName: String
    let englishNameTranslation: String
    let numberOfAyahs: Int
    let revelationType: String

    var id: Int { number }

    var revelationText: String {
        revelationType == "Meccan" ? "Mekkaans" : "Medinisch"
    }
}

struct QuranAyah: Identifiable, Equatable {
    let id: Int
    let numberInSurah: Int
    let arabic: String
    let translation: String
}

private struct SurahListResponse: Decodable {
    let data: [SurahSummary]
}

private struct SurahEditionsResponse: Decodable {
    let data: [SurahEdition]
}

private struct SurahEdition: Decodable {
    let ayahs: [RawAyah]
}

private struct RawAyah: Decodable {
    let numberInSurah: Int
    let text: String
}

@MainActor
final class QuranService: ObservableObject {
    @Published var surahs: [SurahSummary] = []
    @Published var cache: [Int: [QuranAyah]] = [:]
    @Published var isLoading = false
    @Published var errorMessage: String?

    private var isLoadingList = false

    static let fallbackAlFatihaHeader = SurahSummary(
        number: 1,
        name: "سُورَةُ ٱلْفَاتِحَةِ",
        englishName: "Al-Faatiha",
        englishNameTranslation: "The Opening",
        numberOfAyahs: 7,
        revelationType: "Meccan"
    )

    static let fallbackAlFatiha: [QuranAyah] = [
        QuranAyah(id: 1, numberInSurah: 1, arabic: "بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ", translation: "In de naam van God, de erbarmer, de barmhartige."),
        QuranAyah(id: 2, numberInSurah: 2, arabic: "ٱلْحَمْدُ لِلَّهِ رَبِّ ٱلْعَٰلَمِينَ", translation: "Lof zij God, de Heer van de wereldbewoners,"),
        QuranAyah(id: 3, numberInSurah: 3, arabic: "ٱلرَّحْمَٰنِ ٱلرَّحِيمِ", translation: "de erbarmer, de barmhartige,"),
        QuranAyah(id: 4, numberInSurah: 4, arabic: "مَٰلِكِ يَوْمِ ٱلدِّينِ", translation: "de heerser op de oordeelsdag."),
        QuranAyah(id: 5, numberInSurah: 5, arabic: "إِيَّاكَ نَعْبُدُ وَإِيَّاكَ نَسْتَعِينُ", translation: "U dienen wij en U vragen wij om hulp."),
        QuranAyah(id: 6, numberInSurah: 6, arabic: "ٱهْدِنَا ٱلصِّرَٰطَ ٱلْمُسْتَقِيمَ", translation: "Leid ons op de juiste weg,"),
        QuranAyah(id: 7, numberInSurah: 7, arabic: "صِرَٰطَ ٱلَّذِينَ أَنْعَمْتَ عَلَيْهِمْ غَيْرِ ٱلْمَغْضُوبِ عَلَيْهِمْ وَلَا ٱلضَّآلِّينَ", translation: "de weg van hen aan wie U genade geschonken hebt, op wie geen toorn rust en die niet dwalen.")
    ]

    func loadSurahList() async {
        if !surahs.isEmpty || isLoadingList { return }
        isLoadingList = true
        defer { isLoadingList = false }
        guard let url = URL(string: "https://api.alquran.cloud/v1/surah") else { return }
        do {
            let (data, _) = try await URLSession.shared.data(from: url)
            let response = try JSONDecoder().decode(SurahListResponse.self, from: data)
            if !response.data.isEmpty {
                surahs = response.data
            }
        } catch {
            if surahs.isEmpty {
                surahs = [Self.fallbackAlFatihaHeader]
            }
        }
    }

    func surahSummary(_ number: Int) -> SurahSummary? {
        surahs.first(where: { $0.number == number })
    }

    func loadSurah(_ number: Int, force: Bool = false) async {
        if cache[number] != nil, !force {
            errorMessage = nil
            return
        }
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        guard let url = URL(string: "https://api.alquran.cloud/v1/surah/\(number)/editions/quran-uthmani,nl.leemhuis") else {
            errorMessage = "De surah kon niet worden geladen."
            return
        }

        do {
            let (data, _) = try await URLSession.shared.data(from: url)
            let response = try JSONDecoder().decode(SurahEditionsResponse.self, from: data)
            guard response.data.count >= 2 else {
                errorMessage = "De surah kon niet worden geladen."
                return
            }
            let arabic = response.data[0].ayahs
            let dutch = response.data[1].ayahs
            let count = min(arabic.count, dutch.count)
            guard count > 0 else {
                errorMessage = "De surah kon niet worden geladen."
                return
            }
            let ayahs = (0..<count).map { index in
                QuranAyah(
                    id: arabic[index].numberInSurah,
                    numberInSurah: arabic[index].numberInSurah,
                    arabic: Self.clean(arabic[index].text),
                    translation: Self.clean(dutch[index].text)
                )
            }
            cache[number] = ayahs
        } catch {
            if number == 1, cache[1] == nil {
                cache[1] = Self.fallbackAlFatiha
                errorMessage = nil
            } else {
                errorMessage = "De surah kon niet worden geladen. Controleer je internetverbinding."
            }
        }
    }

    private static func clean(_ text: String) -> String {
        text
            .replacingOccurrences(of: "\u{FEFF}", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
