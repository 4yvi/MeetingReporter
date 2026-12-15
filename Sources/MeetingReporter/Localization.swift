import Foundation
import RecorderCore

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

    // MARK: transcription and summaries
    static var engineUnavailable: String {
        t("Speech engine is not built into this copy. Build with scripts/build-native.sh",
          "В этой сборке нет движка распознавания. Соберите через scripts/build-native.sh")
    }
    static var noAudio: String { t("No audio in the recording", "В записи нет звука") }
    static var noSpeech: String { t("_No speech was detected._", "_Речь не обнаружена._") }
    static var transcriptTitle: String { t("Meeting transcript", "Лог встречи") }
    static var summaryTitle: String { t("Meeting summary", "Выжимка встречи") }
    static var summaryFooter: String {
        t("Generated locally by the language model. Check against transcript.md:",
          "Сгенерировано локальной моделью. Проверяйте по transcript.md:")
    }
    static var me: String { t("Me", "Я") }
    static var others: String { t("Others", "Собеседники") }
    static var meetings: String { t("Meetings", "Встречи") }
    static var noMeetings: String { t("No recordings yet", "Записей пока нет") }
    static var queued: String { t("queued", "в очереди") }
    static func downloadingModel(_ p: Int) -> String { t("downloading model \(p)%", "скачивание модели \(p)%") }
    static func transcribing(_ p: Int) -> String { t("transcribing \(p)%", "транскрибация \(p)%") }
    static func summarizing(_ p: Int) -> String { t("summary \(p)%", "выжимка \(p)%") }
    static var done: String { t("done", "готово") }
    static var failed: String { t("failed", "ошибка") }
    static var openSummary: String { t("Open summary", "Открыть выжимку") }
    static var openTranscript: String { t("Open transcript", "Открыть лог") }
    static var retry: String { t("Retry", "Повторить") }
    static var processNow: String { t("Transcribe", "Расшифровать") }
    static var audioDeleted: String { t("audio deleted", "аудио удалено") }
    static var keepAudio: String { t("Keep audio", "Хранить аудио") }
    static func days(_ n: Int) -> String {
        n == 0 ? t("forever", "бессрочно") : t("\(n) days", "\(n) дн.")
    }
    static func freed(_ text: String) -> String { t("Freed: \(text)", "Освобождено: \(text)") }
    static var summarizeToggle: String { t("Write summary after transcript", "Делать выжимку после расшифровки") }
    static var summaryReady: String { t("Summary is ready", "Выжимка готова") }
    static var transcriptReady: String { t("Transcript is ready", "Лог готов") }
    static var open: String { t("Open", "Открыть") }
    static var dismiss: String { t("Close", "Закрыть") }
    static var processingFailed: String { t("Processing failed", "Не удалось обработать запись") }
    static func status(_ s: TranscriptionStatus) -> String {
        switch s.state {
        case .queued: return queued
        case .downloadingModel: return downloadingModel(s.progress)
        case .transcribing: return transcribing(s.progress)
        case .summarizing: return summarizing(s.progress)
        case .done: return done
        case .failed: return failed
        }
    }
}
