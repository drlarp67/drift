import SwiftUI

struct FavoritesView: View {
    @ObservedObject private var favorites = FavoritesStore.shared
    let onSelect: (FavoritePlace) -> Void

    var body: some View {
        NavigationStack {
            Group {
                if favorites.places.isEmpty {
                    VStack(spacing: 12) {
                        Image(systemName: "star.circle.fill")
                            .font(.system(size: 54))
                            .foregroundStyle(Theme.accent)
                        Text("Noch keine Favoriten")
                            .font(.system(.title3, design: .rounded, weight: .bold))
                        Text("Tippe auf den Stern unten auf der Karte, um einen Ort zu speichern.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .padding(32)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    List {
                        ForEach(favorites.places) { place in
                            Button {
                                onSelect(place)
                            } label: {
                                HStack(spacing: 14) {
                                    Image(systemName: "mappin.circle.fill")
                                        .font(.system(size: 28))
                                        .foregroundStyle(Theme.accent)
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(place.name)
                                            .font(.system(.body, design: .rounded, weight: .semibold))
                                            .foregroundStyle(.primary)
                                            .lineLimit(1)
                                        Text(place.coordinate.shortText)
                                            .font(.system(.caption, design: .monospaced))
                                            .foregroundStyle(.secondary)
                                    }
                                }
                                .padding(.vertical, 4)
                            }
                            .listRowBackground(Color.white.opacity(0.06))
                        }
                        .onDelete { offsets in
                            favorites.remove(at: offsets)
                        }
                    }
                    .scrollContentBackground(.hidden)
                }
            }
            .navigationTitle("Favoriten")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}
