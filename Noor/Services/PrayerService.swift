import Foundation
import Combine

struct PrayerMoment: Identifiable, Equatable {
    let name: String
    let time: Date
    var id: String { name }
}

struct PrayerDay: Codable, Equatable {
    let dayKey: String
    let hijriDate: String
    let timings: [String: String]
}

private struct AladhanResponse: Decodable {
    let data: AladhanPayload?
}

private struct AladhanPayload: Decodable {
    let timings: [String: String]
    let date: AladhanDateInfo
}

private struct AladhanDateInfo: Decodable {
    let hijri: AladhanHijri
}

private struct AladhanHijri: Decodable {
    let day: String
    let month: AladhanHijriMonth
    let year: String
}

private struct AladhanHijriMonth: Decodable {
    let number: Int
    let en: String
}

@MainActor
final class PrayerService: ObservableObject {
    @Published var today: PrayerDay?
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var placeName = "Amsterdam"

    static let prayerNames = ["Fajr", "Dhuhr", "Asr", "Maghrib", "Isha"]

    static let arabicNames: [String: String] = [
        "Fajr": "الفجر",
        "Dhuhr": "الظهر",
        "Asr": "العصر",
        "Maghrib": "المغرب",
        "Isha": "العشاء"
    ]

    private var lastRequestKey = ""

    private static let apiDateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "dd-MM-yyyy"
        return formatter
    }()

    func load(
        date: Date = Date(),
        latitude: Double,
        longitude: Double,
        place: String,
        method: Int,
        force: Bool = false
    ) async {
        let key = "\(NoorFormat.dayKey(date))-\(String(format: "%.4f", latitude))-\(String(format: "%.4f", longitude))-\(method)"
        placeName = place
        if key == lastRequestKey, today != nil, !force { return }

        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        var components = URLComponents(string: "https://api.aladhan.com/v1/timings/\(Self.apiDateFormatter.string(from: date))")
        components?.queryItems = [
            URLQueryItem(name: "latitude", value: String(format: "%.5f", latitude)),
            URLQueryItem(name: "longitude", value: String(format: "%.5f", longitude)),
            URLQueryItem(name: "method", value: String(method))
        ]

        guard let url = components?.url else {
            errorMessage = "Ongeldige locatie voor gebedstijden."
            return
        }

        do {
            let (data, _) = try await URLSession.shared.data(from: url)
            let response = try JSONDecoder().decode(AladhanResponse.self, from: data)
            guard let payload = response.data else {
                errorMessage = "Gebedstijden zijn niet beschikbaar voor deze locatie."
                return
            }
            let hijri = payload.date.hijri
            let hijriText = "\(hijri.day) \(hijri.month.en) \(hijri.year) AH"
            today = PrayerDay(dayKey: NoorFormat.dayKey(date), hijriDate: hijriText, timings: payload.timings)
            lastRequestKey = key
        } catch {
            errorMessage = "Gebedstijden konden niet worden geladen. Controleer je internetverbinding."
        }
    }

    func moments(for date: Date = Date()) -> [PrayerMoment] {
        guard let today else { return [] }
        let calendar = Calendar.current
        let base = calendar.startOfDay(for: date)
        return Self.prayerNames.compactMap { name in
            guard let raw = today.timings[name], let minutes = Self.minutes(from: raw) else { return nil }
            let time = calendar.date(byAdding: .minute, value: minutes, to: base) ?? base
            return PrayerMoment(name: name, time: time)
        }
    }

    func nextPrayer(after now: Date = Date()) -> (moment: PrayerMoment, isTomorrow: Bool)? {
        let list = moments(for: now)
        if let next = list.first(where: { $0.time > now }) {
            return (next, false)
        }
        if let fajr = list.first {
            let tomorrow = PrayerMoment(name: fajr.name, time: fajr.time.addingTimeInterval(24 * 60 * 60))
            return (tomorrow, true)
        }
        return nil
    }

    private static func minutes(from raw: String) -> Int? {
        let cleaned = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        let parts = cleaned.split(separator: ":")
        guard parts.count >= 2, let hour = Int(parts[0]), let minute = Int(parts[1].prefix(2)) else { return nil }
        return hour * 60 + minute
    }
}
