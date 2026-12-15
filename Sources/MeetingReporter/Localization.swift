import Foundation

/// Tiny ru/en localization without resource bundles (keeps the package a single executable).
enum L10n {
    private static let ru = Locale.preferredLanguages.first?.hasPrefix("ru") == true
    private static func t(_ en: String, _ ru: String) -> String { Self.ru ? ru : en }

    static var startRecording: String { t("Start recording", "Начать запись") }
    static var stopRecording: String { t("Stop recording", "Остановить запись") }
    static var recording: String { t("Recording", "Идёт запись") }
    static var idle: String { t("Not recording", "Запись не идёт") }
    static var folder: String { t("Recordings folder", "Папка записей") }
    static var chooseFolder: String { t("Choose folder…", "Выбрать папку…") }
    static var choose: String { t("Choose", "Выбрать") }
    static var showInFinder: String { t("Show in Finder", "Показать в Finder") }
    static var suggestOnCall: String { t("Offer to record when a call starts", "Предлагать запись при звонке") }
    static var launchAtLogin: String { t("Launch at login", "Запускать при входе") }
    static var quit: String { t("Quit", "Выйти") }
    static var callDetected: String { t("Call detected", "Идёт звонок") }
    static var callDetectedBody: String { t("Start recording?", "Начать запись?") }
    static var callDetectedStart: String { t("Call in progress, start recording", "Идёт звонок, начать запись") }
    static var record: String { t("Record", "Записать") }
    static var notNow: String { t("Not now", "Не сейчас") }
    static var keepRecording: String { t("Keep recording", "Продолжить") }
    static var callEnded: String { t("Call ended", "Звонок закончился") }
    static var callEndedBody: String { t("Stop recording?", "Остановить запись?") }
    static var error: String { t("Recording failed", "Не удалось начать запись") }
    static var permissionHint: String {
        t("Allow Microphone and Screen Recording in System Settings → Privacy & Security.",
          "Разрешите Микрофон и Запись экрана в Системных настройках → Конфиденциальность и безопасность.")
    }
}
