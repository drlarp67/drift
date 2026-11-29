import Combine
import Foundation

/// A hand-picked destination shown as a one-tap chip above the map.
struct QuickCity: Identifiable, Hashable {
    let id: String
    let flag: String
    let name: String
    let latitude: Double
    let longitude: Double

    var coordinate: SelectedCoordinate {
        SelectedCoordinate(latitude: latitude, longitude: longitude)
    }

    static let all: [QuickCity] = [
        QuickCity(id: "dubai", flag: "🇦🇪", name: "Dubai", latitude: 25.1972, longitude: 55.2744),
        QuickCity(id: "paris", flag: "🇫🇷", name: "Paris", latitude: 48.8584, longitude: 2.2945),
        QuickCity(id: "newyork", flag: "🇺🇸", name: "New York", latitude: 40.7580, longitude: -73.9855),
        QuickCity(id: "tokyo", flag: "🇯🇵", name: "Tokio", latitude: 35.6595, longitude: 139.7005),
        QuickCity(id: "bali", flag: "🇮🇩", name: "Bali", latitude: -8.6500, longitude: 115.1380),
        QuickCity(id: "london", flag: "🇬🇧", name: "London", latitude: 51.5007, longitude: -0.1246),
        QuickCity(id: "miami", flag: "🇺🇸", name: "Miami", latitude: 25.7907, longitude: -80.1300),
        QuickCity(id: "monaco", flag: "🇲🇨", name: "Monaco", latitude: 43.7397, longitude: 7.4275),
        QuickCity(id: "ibiza", flag: "🇪🇸", name: "Ibiza", latitude: 38.9067, longitude: 1.4206),
        QuickCity(id: "losangeles", flag: "🇺🇸", name: "Los Angeles", latitude: 34.1016, longitude: -118.3267),
        QuickCity(id: "seoul", flag: "🇰🇷", name: "Seoul", latitude: 37.5270, longitude: 127.0280),
        QuickCity(id: "berlin", flag: "🇩🇪", name: "Berlin", latitude: 52.5163, longitude: 13.3777)
    ]
}

/// A user-saved place, persisted in UserDefaults.
struct FavoritePlace: Identifiable, Codable, Equatable {
    var id = UUID()
    var name: String
    var latitude: Double
    var longitude: Double

    var coordinate: SelectedCoordinate {
        SelectedCoordinate(latitude: latitude, longitude: longitude)
    }
}

@MainActor
final class FavoritesStore: ObservableObject {
    static let shared = FavoritesStore()

    @Published private(set) var places: [FavoritePlace] = []

    private let key = "drift.favorites"

    private init() {
        if let data = UserDefaults.standard.data(forKey: key),
           let decoded = try? JSONDecoder().decode([FavoritePlace].self, from: data) {
            places = decoded
        }
    }

    func contains(_ coordinate: SelectedCoordinate) -> Bool {
        places.contains { isSame($0.coordinate, coordinate) }
    }

    func toggle(_ coordinate: SelectedCoordinate, name: String) {
        if let index = places.firstIndex(where: { isSame($0.coordinate, coordinate) }) {
            places.remove(at: index)
        } else {
            places.insert(
                FavoritePlace(name: name, latitude: coordinate.latitude, longitude: coordinate.longitude),
                at: 0
            )
        }
        save()
    }

    func remove(at offsets: IndexSet) {
        places.remove(atOffsets: offsets)
        save()
    }

    private func isSame(_ a: SelectedCoordinate, _ b: SelectedCoordinate) -> Bool {
        abs(a.latitude - b.latitude) < 0.00005 && abs(a.longitude - b.longitude) < 0.00005
    }

    private func save() {
        if let data = try? JSONEncoder().encode(places) {
            UserDefaults.standard.set(data, forKey: key)
        }
    }
}
