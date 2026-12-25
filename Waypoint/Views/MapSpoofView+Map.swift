import MapKit
import SwiftUI

extension MapSpoofView {
    var map: some View {
        MapReader { proxy in
            Map(position: $cameraPosition, interactionModes: .all) {
                if let active = model.simulatedCoordinate, active != selection {
                    Annotation("Active location", coordinate: active.coreLocationCoordinate, anchor: .center) {
                        ActiveDot()
                    }
                }

                Annotation("Destination", coordinate: selection.coreLocationCoordinate, anchor: .bottom) {
                    draggablePin(proxy: proxy)
                }
            }
            .mapStyle(.standard(elevation: .realistic, emphasis: .muted, pointsOfInterest: .excludingAll))
            .mapControls {
                MapCompass()
                MapPitchToggle()
            }
            .coordinateSpace(name: "DriftMap")
            .onTapGesture { point in
                if isSearchFocused {
                    isSearchFocused = false
                    return
                }
                guard let coordinate = proxy.convert(point, from: .local) else { return }
                select(coordinate)
            }
            .onMapCameraChange(frequency: .onEnd) { context in
                visibleRegion = context.region
                placeSearch.update(region: context.region)
            }
        }
    }

    private func draggablePin(proxy: MapProxy) -> some View {
        DriftPin(isLive: model.simulatedCoordinate == selection)
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0, coordinateSpace: .named("DriftMap"))
                    .onChanged { value in
                        guard let coordinate = proxy.convert(value.location, from: .named("DriftMap")) else { return }
                        select(coordinate)
                    }
            )
            .accessibilityLabel("Destination pin")
            .accessibilityHint("Drag to choose a place")
    }
}

/// Gradient map pin with a glowing halo; pulses while the spot is live.
struct DriftPin: View {
    var isLive: Bool
    @State private var pulse = false

    var body: some View {
        VStack(spacing: 0) {
            ZStack {
                Circle()
                    .fill(Theme.pink.opacity(0.35))
                    .frame(width: 64, height: 64)
                    .scaleEffect(pulse ? 1.15 : 0.6)
                    .opacity(isLive ? (pulse ? 0 : 0.9) : 0)
                    .blur(radius: 2)

                Circle()
                    .fill(Theme.glow)
                    .frame(width: 40, height: 40)
                    .overlay(Circle().strokeBorder(.white, lineWidth: 3))
                    .shadow(color: Theme.pink.opacity(0.7), radius: 12)

                Image(systemName: isLive ? "location.fill" : "mappin")
                    .font(.system(size: 17, weight: .bold))
                    .foregroundStyle(.white)
            }

            Triangle()
                .fill(.white)
                .frame(width: 12, height: 8)
                .offset(y: -1)
        }
        .onAppear {
            withAnimation(.easeOut(duration: 1.6).repeatForever(autoreverses: false)) {
                pulse = true
            }
        }
    }
}

/// Small marker that shows where the iPhone currently "is" while you pick a new spot.
struct ActiveDot: View {
    var body: some View {
        ZStack {
            Circle()
                .fill(Theme.live.opacity(0.25))
                .frame(width: 34, height: 34)
            Circle()
                .fill(Theme.live)
                .frame(width: 16, height: 16)
                .overlay(Circle().strokeBorder(.white, lineWidth: 2.5))
        }
        .shadow(color: Theme.live.opacity(0.6), radius: 8)
    }
}

private struct Triangle: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.midX, y: rect.maxY))
        path.closeSubpath()
        return path
    }
}
