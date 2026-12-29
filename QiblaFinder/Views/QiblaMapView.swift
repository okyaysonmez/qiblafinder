import SwiftUI
import MapKit

struct QiblaMapView: View {
    @ObservedObject var locationManager: LocationHeadingManager
    @ObservedObject var settings: AppSettings

    @State private var cameraPosition: MapCameraPosition = .automatic
    @State private var mapStyleIndex: Int = 0 // 0 = Satellite, 1 = Hybrid, 2 = Standard
    @State private var hasInitializedCamera = false

    private var guidance: TurnGuidance {
        locationManager.turnGuidance(toleranceDegrees: settings.alignmentTolerance)
    }

    private var userCoord: CLLocationCoordinate2D {
        locationManager.activeCoordinate
    }

    /// Point ~140m along the Qibla direction so the Kaaba marker appears clearly on the local map.
    private var localKaabaMarkerCoord: CLLocationCoordinate2D {
        QiblaCalculator.destinationCoordinate(
            from: userCoord,
            bearingDegrees: locationManager.qiblaBearing,
            distanceMeters: 140
        )
    }

    /// Far point along the Qibla ray (~1.5 km) so the directional line extends across the screen.
    private var qiblaRayEndCoord: CLLocationCoordinate2D {
        QiblaCalculator.destinationCoordinate(
            from: userCoord,
            bearingDegrees: locationManager.qiblaBearing,
            distanceMeters: 1_500
        )
    }

    private var lineColor: Color {
        guidance.isAligned ? Color(red: 0.24, green: 0.78, blue: 0.48) : Color(red: 0.22, green: 0.47, blue: 0.96)
    }

    private var selectedMapStyle: MapStyle {
        switch mapStyleIndex {
        case 0: return .imagery(elevation: .realistic)
        case 1: return .hybrid(elevation: .realistic)
        default: return .standard(elevation: .realistic)
        }
    }

    var body: some View {
        ZStack {
            Map(position: $cameraPosition) {
                // Qibla direction line from user toward Kaaba
                MapPolyline(coordinates: [userCoord, qiblaRayEndCoord])
                    .stroke(.white, lineWidth: 6)
                MapPolyline(coordinates: [userCoord, qiblaRayEndCoord])
                    .stroke(lineColor, lineWidth: 3.5)

                // User's position dot with directional cone indicator
                Annotation("You", coordinate: userCoord) {
                    ZStack {
                        Circle()
                            .fill(Color.white)
                            .frame(width: 22, height: 22)
                            .shadow(color: .black.opacity(0.35), radius: 3)
                        Circle()
                            .fill(guidance.isAligned ? Color(red: 0.20, green: 0.72, blue: 0.42) : Color.blue)
                            .frame(width: 15, height: 15)
                    }
                }

                // Kaaba marker along the Qibla ray
                Annotation("Qibla", coordinate: localKaabaMarkerCoord) {
                    KaabaBadgeView(size: 36, showCircularFrame: true)
                }
            }
            .mapStyle(selectedMapStyle)
            .mapControls { }
            .ignoresSafeArea()
            .onAppear {
                if !hasInitializedCamera {
                    recenterCamera(heading: locationManager.currentHeading)
                    hasInitializedCamera = true
                }
            }
            .onChange(of: locationManager.currentHeading) { _, newHeading in
                updateCameraHeading(newHeading)
            }
            .onChange(of: locationManager.currentLocation) { _, _ in
                if !hasInitializedCamera {
                    recenterCamera(heading: locationManager.currentHeading)
                    hasInitializedCamera = true
                }
            }

            // Top bar: Share button (left) + Map controls (right)
            VStack {
                HStack(alignment: .top) {
                    ShareLink(
                        item: settings.promotionalShareText,
                        subject: Text("QiblaFinder — Free Qibla Compass")
                    ) {
                        Image(systemName: "square.and.arrow.up")
                            .font(.system(size: 18, weight: .medium))
                            .foregroundStyle(.white)
                            .frame(width: 44, height: 44)
                            .background(
                                Circle()
                                    .fill(Color.black.opacity(0.72))
                            )
                    }
                    .padding(.leading, 14)
                    .padding(.top, 56)

                    Spacer()
                    VStack(spacing: 2) {
                        Button {
                            mapStyleIndex = (mapStyleIndex + 1) % 3
                        } label: {
                            Image(systemName: "square.2.layers.3d")
                                .font(.system(size: 18, weight: .medium))
                                .foregroundStyle(.white)
                                .frame(width: 44, height: 44)
                        }

                        Divider()
                            .background(Color.white.opacity(0.2))
                            .frame(width: 30)

                        Button {
                            recenterCamera(heading: locationManager.currentHeading)
                        } label: {
                            Image(systemName: "location.north.circle")
                                .font(.system(size: 19, weight: .medium))
                                .foregroundStyle(.white)
                                .frame(width: 44, height: 44)
                        }
                    }
                    .background(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(Color.black.opacity(0.72))
                    )
                    .padding(.trailing, 14)
                    .padding(.top, 56)
                }
                Spacer()
            }

            // Center floating Turn Left / Turn Right / Qibla Found pill
            VStack {
                Spacer()
                TurnGuidancePill(guidance: guidance, settings: settings)
                    .padding(.bottom, 160)
                Spacer()
            }

            // Bottom-left circular mini-globe showing Mecca/Kaaba (inspired by Screenshots 3 & 4)
            VStack {
                Spacer()
                HStack {
                    MiniMeccaMapView()
                        .padding(.leading, 16)
                        .padding(.bottom, 96)
                    Spacer()
                }
            }
        }
    }

    private func recenterCamera(heading: Double) {
        cameraPosition = .camera(
            MapCamera(
                centerCoordinate: userCoord,
                distance: 550,
                heading: heading,
                pitch: 0
            )
        )
    }

    private func updateCameraHeading(_ heading: Double) {
        cameraPosition = .camera(
            MapCamera(
                centerCoordinate: userCoord,
                distance: 550,
                heading: heading,
                pitch: 0
            )
        )
    }
}

private struct MiniMeccaMapView: View {
    @State private var position: MapCameraPosition = .region(
        MKCoordinateRegion(
            center: QiblaCalculator.kaabaCoordinate,
            span: MKCoordinateSpan(latitudeDelta: 34, longitudeDelta: 34)
        )
    )

    var body: some View {
        Map(position: $position, interactionModes: []) {
            Annotation("Kaaba", coordinate: QiblaCalculator.kaabaCoordinate) {
                KaabaBadgeView(size: 26, showCircularFrame: true)
            }
        }
        .mapStyle(.imagery)
        .mapControls { }
        .frame(width: 112, height: 112)
        .clipShape(Circle())
        .overlay(
            Circle()
                .stroke(Color.white.opacity(0.9), lineWidth: 2.5)
        )
        .shadow(color: .black.opacity(0.45), radius: 8, y: 4)
    }
}
