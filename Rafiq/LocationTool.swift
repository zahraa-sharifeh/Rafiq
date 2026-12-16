import CoreLocation
import Foundation

@MainActor
final class LocationTool {
    static let shared = LocationTool()
    private let fetcher = LocationFetcher()

    func current(language: AppLanguage) async -> ToolOutcome {
        if !CLLocationManager.locationServicesEnabled() {
            return .failure(
                "location_off",
                Copy.pick(
                    language,
                    en: "Location Services are off for the whole iPhone. Open iPhone Settings, tap Privacy & Security, tap Location Services, and turn them on.",
                    ar: "خدمات الموقع مغلقة على الآيفون. افتح إعدادات الآيفون، ثم الخصوصية والأمان، ثم خدمات الموقع، وفعّلها."
                ),
                link: .system
            )
        }
        do {
            let location = try await fetcher.fetch()
            let place = await fetcher.placeName(for: location)
            var fields: [String: Any] = [
                "latitude": (location.coordinate.latitude * 10000).rounded() / 10000,
                "longitude": (location.coordinate.longitude * 10000).rounded() / 10000,
                "accuracy_meters": Int(max(location.horizontalAccuracy, 0).rounded())
            ]
            if let place, !place.isEmpty { fields["place"] = place }
            return .success(fields)
        } catch LocationFailure.denied {
            return .failure(
                "permission_denied",
                Copy.pick(
                    language,
                    en: "Location access is off. Open iPhone Settings, tap Privacy & Security, tap Location Services, tap Rafiq, and choose While Using the App.",
                    ar: "الوصول إلى الموقع مغلق. افتح إعدادات الآيفون، ثم الخصوصية والأمان، ثم خدمات الموقع، ثم رفيق، واختر أثناء استخدام التطبيق."
                ),
                link: .system
            )
        } catch LocationFailure.timeout {
            return .failure(
                "timeout",
                Copy.pick(
                    language,
                    en: "I couldn't find your location. Try again near a window or outdoors.",
                    ar: "تعذّر تحديد موقعك. حاول مرة أخرى قرب نافذة أو في الخارج."
                )
            )
        } catch {
            return .failure(
                "location_failed",
                Copy.pick(language, en: "I couldn't read your location.", ar: "تعذّر قراءة موقعك.")
            )
        }
    }
}

private enum LocationFailure: Error {
    case denied
    case timeout
}

private final class LocationFetcher: NSObject, CLLocationManagerDelegate {
    private let manager = CLLocationManager()
    private let geocoder = CLGeocoder()
    private let lock = NSLock()
    private var continuation: CheckedContinuation<CLLocation, Error>?
    private var generation = 0

    func fetch() async throws -> CLLocation {
        try await withCheckedThrowingContinuation { continuation in
            DispatchQueue.main.async {
                self.begin(continuation)
            }
        }
    }

    func placeName(for location: CLLocation) async -> String? {
        await withCheckedContinuation { continuation in
            let gate = ResumeGate<String?>()
            geocoder.cancelGeocode()
            geocoder.reverseGeocodeLocation(location) { marks, _ in
                guard let mark = marks?.first else {
                    gate.resume(continuation, with: nil)
                    return
                }
                var seen = Set<String>()
                let parts = [mark.name, mark.locality, mark.administrativeArea, mark.country]
                    .compactMap { $0 }
                    .filter { part in
                        guard !part.isEmpty, !seen.contains(part) else { return false }
                        seen.insert(part)
                        return true
                    }
                gate.resume(continuation, with: parts.joined(separator: ", "))
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 8) {
                self.geocoder.cancelGeocode()
                gate.resume(continuation, with: nil)
            }
        }
    }

    private func begin(_ continuation: CheckedContinuation<CLLocation, Error>) {
        generation += 1
        let current = generation
        resume(with: .failure(LocationFailure.timeout))
        lock.lock()
        self.continuation = continuation
        lock.unlock()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyHundredMeters
        switch manager.authorizationStatus {
        case .authorizedAlways, .authorizedWhenInUse:
            manager.requestLocation()
        case .notDetermined:
            manager.requestWhenInUseAuthorization()
        default:
            resume(with: .failure(LocationFailure.denied))
            return
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 40) { [weak self] in
            guard let fetcher = self else { return }
            guard fetcher.generation == current else { return }
            fetcher.resume(with: .failure(LocationFailure.timeout))
        }
    }

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        switch manager.authorizationStatus {
        case .authorizedAlways, .authorizedWhenInUse:
            manager.requestLocation()
        case .denied, .restricted:
            resume(with: .failure(LocationFailure.denied))
        case .notDetermined:
            break
        @unknown default:
            resume(with: .failure(LocationFailure.denied))
        }
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let location = locations.last else { return }
        resume(with: .success(location))
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        let code = (error as NSError).code
        if code == CLError.locationUnknown.rawValue { return }
        if code == CLError.denied.rawValue {
            resume(with: .failure(LocationFailure.denied))
        } else {
            resume(with: .failure(error))
        }
    }

    private func resume(with result: Result<CLLocation, Error>) {
        lock.lock()
        let continuation = self.continuation
        self.continuation = nil
        lock.unlock()
        continuation?.resume(with: result)
    }
}

/// Lets the geocoder callback and the timeout finish the same continuation once.
private final class ResumeGate<T> {
    private let lock = NSLock()
    private var done = false

    func resume(_ continuation: CheckedContinuation<T, Never>, with value: T) {
        lock.lock()
        if done {
            lock.unlock()
            return
        }
        done = true
        lock.unlock()
        continuation.resume(returning: value)
    }
}
