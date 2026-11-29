import Foundation

enum DeviceBridgeError: LocalizedError, Sendable {
    /// IdeviceError::Timeout in the pinned idevice FFI returns code 109.
    static let nativeTimeoutCode = 109

    case invalidCoordinate
    case ffi(code: Int, message: String)
    case locationWriteTimedOut(seconds: Int)
    case message(String)

    var errorDescription: String? {
        switch self {
        case .invalidCoordinate:
            return "Wähle einen gültigen Ort."
        case .ffi(let code, let message):
            return "\(message) (Fehler \(code))"
        case .locationWriteTimedOut(let seconds):
            return "Das iPhone hat nach \(seconds) Sekunden nicht geantwortet. Verbinde LocalDevVPN im WLAN neu und starte nochmal."
        case .message(let message):
            return message
        }
    }

    var diagnosticCode: Int? {
        switch self {
        case .ffi(let code, _):
            return code
        case .locationWriteTimedOut:
            return Self.nativeTimeoutCode
        case .invalidCoordinate, .message:
            return nil
        }
    }

    var diagnosticName: String {
        switch self {
        case .invalidCoordinate:
            return "invalid_coordinate"
        case .ffi:
            return "ffi_error"
        case .locationWriteTimedOut:
            return "location_write_timeout"
        case .message:
            return "bridge_message"
        }
    }
}
