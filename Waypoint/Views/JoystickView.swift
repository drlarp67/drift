import MapKit
import SwiftUI

enum JoystickSpeed: String, CaseIterable, Identifiable {
    case walk, run, bike, car

    var id: String { rawValue }

    var kmh: Double {
        switch self {
        case .walk: return 5
        case .run: return 10
        case .bike: return 18
        case .car: return 50
        }
    }

    var symbol: String {
        switch self {
        case .walk: return "figure.walk"
        case .run: return "figure.run"
        case .bike: return "bicycle"
        case .car: return "car.fill"
        }
    }
}

/// Analog stick: drag the knob, `vector` is in -1...1 (y up = north).
struct JoystickPad: View {
    @Binding var vector: CGVector
    var size: CGFloat = 132

    @State private var knobOffset: CGSize = .zero

    var body: some View {
        let radius = size / 2
        let knob: CGFloat = 54

        ZStack {
            Circle()
                .fill(.ultraThinMaterial)
                .overlay(Circle().strokeBorder(Theme.stroke, lineWidth: 1))

            ForEach(0..<4) { index in
                Image(systemName: "chevron.up")
                    .font(.system(size: 12, weight: .heavy))
                    .foregroundStyle(Theme.secondaryText)
                    .offset(y: -radius + 14)
                    .rotationEffect(.degrees(Double(index) * 90))
            }

            Circle()
                .fill(Theme.glow)
                .frame(width: knob, height: knob)
                .overlay(Circle().strokeBorder(.white.opacity(0.8), lineWidth: 2))
                .shadow(color: Theme.pink.opacity(0.6), radius: 12)
                .offset(knobOffset)
        }
        .frame(width: size, height: size)
        .contentShape(Circle())
        .gesture(
            DragGesture(minimumDistance: 0)
                .onChanged { value in
                    let limit = radius - knob / 2
                    var dx = value.location.x - radius
                    var dy = value.location.y - radius
                    let distance = sqrt(dx * dx + dy * dy)
                    if distance > limit {
                        dx = dx / distance * limit
                        dy = dy / distance * limit
                    }
                    knobOffset = CGSize(width: dx, height: dy)
                    vector = CGVector(dx: dx / limit, dy: -dy / limit)
                }
                .onEnded { _ in
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) {
                        knobOffset = .zero
                    }
                    vector = .zero
                }
        )
        .accessibilityLabel("Joystick")
    }
}

extension MapSpoofView {
    var joystickPanel: some View {
        HStack(alignment: .bottom) {
            JoystickPad(vector: $joystickVector)

            Spacer(minLength: 12)

            VStack(spacing: 8) {
                ForEach(JoystickSpeed.allCases) { speed in
                    Button {
                        joystickSpeed = speed
                    } label: {
                        Image(systemName: speed.symbol)
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(.white)
                            .frame(width: 44, height: 30)
                            .background(
                                Capsule().fill(
                                    joystickSpeed == speed
                                        ? AnyShapeStyle(Theme.accent)
                                        : AnyShapeStyle(Color.white.opacity(0.08))
                                )
                            )
                    }
                    .buttonStyle(.plain)
                }
                Text("\(Int(joystickSpeed.kmh)) km/h")
                    .font(.system(.caption2, design: .rounded, weight: .bold))
                    .foregroundStyle(Theme.secondaryText)
            }
            .padding(10)
            .glass(cornerRadius: 20)
        }
    }

    func toggleJoystick() {
        if isJoystickVisible {
            stopJoystick()
            isJoystickVisible = false
        } else {
            isJoystickVisible = true
            startJoystickLoop()
        }
    }

    func stopJoystick() {
        joystickTask?.cancel()
        joystickTask = nil
        joystickVector = .zero
    }

    /// Where one second of walking in the stick direction ends up, or nil if the stick is centered.
    static func joystickStep(from start: SelectedCoordinate, vector: CGVector, kmh: Double) -> SelectedCoordinate? {
        let dx = Double(vector.dx)
        let dy = Double(vector.dy)
        let magnitude: Double = min(1.0, (dx * dx + dy * dy).squareRoot())
        guard magnitude > 0.08 else { return nil }

        let meters: Double = kmh / 3.6 * magnitude
        let heading: Double = atan2(dx, dy)
        let latRad: Double = start.latitude * Double.pi / 180.0
        let metersPerDegree: Double = 111_320.0
        let lonScale: Double = max(cos(latRad), 0.01)
        let dLat: Double = cos(heading) * meters / metersPerDegree
        let dLon: Double = sin(heading) * meters / (metersPerDegree * lonScale)
        return SelectedCoordinate(latitude: start.latitude + dLat, longitude: start.longitude + dLon)
    }

    /// Once per second, walk the pin in the stick direction and push it to the iPhone.
    private func startJoystickLoop() {
        joystickTask?.cancel()
        joystickTask = Task { @MainActor in
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(1))
                guard !Task.isCancelled else { return }
                guard let next = Self.joystickStep(
                    from: selection,
                    vector: joystickVector,
                    kmh: joystickSpeed.kmh
                ) else { continue }

                select(next.coreLocationCoordinate)
                let camera = MapCamera(centerCoordinate: next.coreLocationCoordinate, distance: 900)
                withAnimation(.linear(duration: 0.9)) {
                    cameraPosition = .camera(camera)
                }

                if model.simulatedCoordinate != nil,
                   !model.isChangingSimulation,
                   !model.areLocationWritesPausedForCellularHandoff {
                    await model.startSimulation(at: next)
                }
            }
        }
    }
}
