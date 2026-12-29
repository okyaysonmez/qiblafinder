import SwiftUI

struct CompassView: View {
    @ObservedObject var locationManager: LocationHeadingManager
    @ObservedObject var settings: AppSettings

    @State private var showInfoSheet = false

    private var guidance: TurnGuidance {
        locationManager.turnGuidance(toleranceDegrees: settings.alignmentTolerance)
    }

    private var displayAngleDegrees: Int {
        Int(abs(locationManager.signedAngleToQibla).rounded())
    }

    private var shareText: String {
        let bearing = Int(locationManager.qiblaBearing.rounded())
        let distance = Int(locationManager.distanceToKaabaKm.rounded())
        return "Qibla direction from \(locationManager.locationName): \(bearing)° (\(distance) km to Kaaba)"
    }

    var body: some View {
        ZStack {
            // Warm bronze/wood-inspired gradient from Screenshots 1 & 2
            LinearGradient(
                colors: [
                    Color(red: 0.22, green: 0.17, blue: 0.04),
                    Color(red: 0.14, green: 0.11, blue: 0.02),
                    Color(red: 0.09, green: 0.07, blue: 0.01)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            VStack(spacing: 14) {
                // Top navigation bar
                HStack {
                    ShareLink(item: shareText) {
                        Image(systemName: "square.and.arrow.up")
                            .font(.system(size: 17, weight: .medium))
                            .foregroundStyle(.white.opacity(0.9))
                            .frame(width: 40, height: 40)
                            .background(Circle().fill(Color.white.opacity(0.12)))
                    }

                    Spacer()

                    Text(settings.compassTitle)
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(.white)

                    Spacer()

                    Button {
                        showInfoSheet = true
                    } label: {
                        Image(systemName: "info")
                            .font(.system(size: 17, weight: .medium))
                            .foregroundStyle(.white.opacity(0.9))
                            .frame(width: 40, height: 40)
                            .background(Circle().fill(Color.white.opacity(0.12)))
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 8)

                // Large angle readout (0°, 1°, 20°, etc.)
                Text("\(displayAngleDegrees)°")
                    .font(.system(size: 56, weight: .thin, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(guidance.isAligned ? Color(red: 0.35, green: 0.88, blue: 0.55) : .white)
                    .animation(.easeInOut(duration: 0.18), value: guidance.isAligned)

                // Small Turn Left / Turn Right / Found pill
                TurnGuidancePill(guidance: guidance, settings: settings)

                Spacer(minLength: 4)

                // Main circular compass dial
                CompassDialView(
                    heading: locationManager.currentHeading,
                    qiblaBearing: locationManager.qiblaBearing,
                    isAligned: guidance.isAligned
                )
                .frame(width: 310, height: 310)

                Spacer(minLength: 4)

                // Location & distance readout
                VStack(spacing: 4) {
                    Text(locationManager.locationName)
                        .font(.system(size: 17, weight: .regular))
                        .italic()
                        .foregroundStyle(.white.opacity(0.9))

                    Text("\(Int(locationManager.distanceToKaabaKm.rounded())) km • Qibla \(Int(locationManager.qiblaBearing.rounded()))°")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(.white.opacity(0.55))
                        .monospacedDigit()
                }

                // Calibration warning or Simulator demo slider
                if locationManager.isDemoMode || !locationManager.isHeadingAvailable {
                    VStack(spacing: 4) {
                        Text("Demo Heading: \(Int(locationManager.currentHeading.rounded()))°")
                            .font(.caption)
                            .foregroundStyle(.white.opacity(0.75))
                        Slider(value: $locationManager.demoHeading, in: 0...359, step: 1)
                            .tint(Color(red: 0.85, green: 0.72, blue: 0.35))
                            .padding(.horizontal, 36)
                            .onAppear {
                                if !locationManager.isHeadingAvailable && !locationManager.isDemoMode {
                                    locationManager.isDemoMode = true
                                }
                            }
                    }
                    .padding(.bottom, 4)
                } else if locationManager.needsCalibration {
                    Button {
                        locationManager.dismissCalibrationWarning()
                    } label: {
                        Label("Move phone in figure-8 to calibrate", systemImage: "exclamationmark.triangle.fill")
                            .font(.caption)
                            .foregroundStyle(.yellow)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(Capsule().fill(Color.black.opacity(0.45)))
                    }
                }

                Spacer(minLength: 74) // Space for floating tab bar
            }
        }
        .sheet(isPresented: $showInfoSheet) {
            QiblaInfoSheet(locationManager: locationManager)
        }
    }
}

private struct CompassDialView: View {
    let heading: Double
    let qiblaBearing: Double
    let isAligned: Bool

    var body: some View {
        ZStack {
            // Outer metallic bronze bezel
            Circle()
                .fill(
                    LinearGradient(
                        colors: [
                            Color(red: 0.78, green: 0.72, blue: 0.56),
                            Color(red: 0.45, green: 0.40, blue: 0.28),
                            Color(red: 0.72, green: 0.66, blue: 0.50)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .shadow(color: .black.opacity(0.5), radius: 16, y: 8)

            // Cream dial face
            Circle()
                .fill(
                    RadialGradient(
                        colors: [
                            Color(red: 0.96, green: 0.94, blue: 0.87),
                            Color(red: 0.90, green: 0.87, blue: 0.77)
                        ],
                        center: .center,
                        startRadius: 20,
                        endRadius: 150
                    )
                )
                .padding(14)

            // Alignment glow ring when 0°
            if isAligned {
                Circle()
                    .stroke(Color(red: 0.18, green: 0.72, blue: 0.42), lineWidth: 4)
                    .padding(14)
                    .shadow(color: Color.green.opacity(0.5), radius: 10)
            }

            // Rotating compass rose (ticks + numbers + North needle)
            ZStack {
                // Subtle globe watermark
                Image(systemName: "globe.europe.africa.fill")
                    .font(.system(size: 135))
                    .foregroundStyle(Color.brown.opacity(0.10))

                // Degree tick marks
                ForEach(0..<180, id: \.self) { index in
                    let angle = Double(index) * 2.0
                    let isMajor = index % 15 == 0 // Every 30°
                    let isMedium = index % 5 == 0 // Every 10°
                    Rectangle()
                        .fill(Color.brown.opacity(isMajor ? 0.75 : (isMedium ? 0.50 : 0.25)))
                        .frame(width: isMajor ? 1.8 : 1, height: isMajor ? 13 : (isMedium ? 8 : 4))
                        .offset(y: -120)
                        .rotationEffect(.degrees(angle))
                }

                // Degree labels every 30°
                ForEach(Array(stride(from: 30, through: 330, by: 30)), id: \.self) { deg in
                    Text("\(deg)")
                        .font(.system(size: 13, weight: .medium, design: .rounded))
                        .foregroundStyle(Color(red: 0.25, green: 0.20, blue: 0.12))
                        .offset(y: -96)
                        .rotationEffect(.degrees(Double(deg)))
                }

                // North "N" marker at 0°
                Text("N")
                    .font(.system(size: 15, weight: .bold, design: .rounded))
                    .foregroundStyle(Color(red: 0.75, green: 0.12, blue: 0.12))
                    .offset(y: -96)

                // Classic red/white magnetic needle pointing North
                CompassNeedle()
                    .frame(width: 14, height: 195)
            }
            .rotationEffect(.degrees(-heading))
            .animation(.interactiveSpring(response: 0.25, dampingFraction: 0.85), value: heading)

            // Qibla pointer + Kaaba icon rotating to (qiblaBearing - heading)
            ZStack {
                Rectangle()
                    .fill(isAligned ? Color(red: 0.18, green: 0.65, blue: 0.40) : Color(red: 0.35, green: 0.28, blue: 0.12))
                    .frame(width: 2.5, height: 112)
                    .offset(y: -56)

                Image(systemName: "arrowtriangle.up.fill")
                    .font(.system(size: 14))
                    .foregroundStyle(isAligned ? Color(red: 0.18, green: 0.65, blue: 0.40) : Color(red: 0.35, green: 0.28, blue: 0.12))
                    .offset(y: -112)

                KaabaBadgeView(size: 32, showCircularFrame: false)
                    .offset(y: -135)
            }
            .rotationEffect(.degrees(qiblaBearing - heading))
            .animation(.interactiveSpring(response: 0.25, dampingFraction: 0.85), value: heading)

            // Center pivot cap
            Circle()
                .fill(Color(red: 0.45, green: 0.38, blue: 0.24))
                .frame(width: 12, height: 12)
                .overlay(Circle().stroke(Color.white.opacity(0.6), lineWidth: 1))

            // Fixed top phone-heading notch at 12 o'clock
            RoundedRectangle(cornerRadius: 2)
                .fill(isAligned ? Color(red: 0.18, green: 0.72, blue: 0.42) : Color.white.opacity(0.85))
                .frame(width: 4, height: 14)
                .offset(y: -152)
        }
    }
}

private struct CompassNeedle: View {
    var body: some View {
        ZStack {
            // Red North half
            Path { path in
                path.move(to: CGPoint(x: 7, y: 0))
                path.addLine(to: CGPoint(x: 13, y: 97.5))
                path.addLine(to: CGPoint(x: 1, y: 97.5))
                path.closeSubpath()
            }
            .fill(Color(red: 0.76, green: 0.12, blue: 0.12))

            // White South half
            Path { path in
                path.move(to: CGPoint(x: 7, y: 195))
                path.addLine(to: CGPoint(x: 13, y: 97.5))
                path.addLine(to: CGPoint(x: 1, y: 97.5))
                path.closeSubpath()
            }
            .fill(Color.white)
            .shadow(color: .black.opacity(0.25), radius: 2, y: 1)
        }
    }
}

private struct QiblaInfoSheet: View {
    @ObservedObject var locationManager: LocationHeadingManager
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                Section("Your Location") {
                    LabeledContent("Place", value: locationManager.locationName)
                    LabeledContent(
                        "Coordinates",
                        value: String(
                            format: "%.4f°, %.4f°",
                            locationManager.activeCoordinate.latitude,
                            locationManager.activeCoordinate.longitude
                        )
                    )
                    LabeledContent("Qibla Bearing", value: "\(Int(locationManager.qiblaBearing.rounded()))° from True North")
                    LabeledContent("Distance to Kaaba", value: "\(Int(locationManager.distanceToKaabaKm.rounded())) km")
                }

                Section("Holy Kaaba (Fixed Reference)") {
                    LabeledContent("Coordinates", value: "21.4225° N, 39.8262° E")
                    Text("The Qibla direction is calculated using the shortest great-circle path (spherical forward azimuth) from your current GPS location to the Holy Kaaba in Mecca.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }

                Section("Accuracy Tip") {
                    Text("Hold your iPhone flat and away from metal objects or magnetic cases. If the compass needle drifts, move your phone in a gentle figure-8 motion.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("Qibla Details")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}
