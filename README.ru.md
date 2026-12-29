# Meeting Reporter

[![CI](https://github.com/4yvi/MeetingReporter/actions/workflows/ci.yml/badge.svg)](https://github.com/4yvi/MeetingReporter/actions/workflows/ci.yml)
[![License: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)

Приложение для macOS в menu bar: записывает видеозвонки **отдельными аудиодорожками** (ваш микрофон и все остальные), затем на вашем Mac делает **лог разговора** и **выжимку** (темы, решения, задачи). [English](README.md) | Русский

- Живёт в menu bar, замечает звонок и предлагает начать запись.
- Начать и остановить запись можно из меню в любой момент.
- Две дорожки на встречу: `me.m4a` и `others.m4a`, по папкам дата-время.
- Папку для записей выбираете вы.
- Запускается при входе в систему (отключается в меню).
- После звонка: `transcript.md` (whisper.cpp) и `summary.md` (небольшая локальная языковая модель), прогресс в процентах в меню.
- Старые аудио удаляются сами (по умолчанию через 30 дней, срок настраивается в меню). Тексты остаются.
- Всё локально: без аккаунтов и аналитики, записи и тексты не покидают Mac. Сеть нужна только для разовой загрузки моделей (около 3 ГБ).
- Работает с любым приложением для звонков: звук берётся из системы, виртуальный аудиодрайвер не нужен.

> **Согласие на запись.** Во многих странах и компаниях запись требует согласия всех участников. Предупредите собеседников. Соблюдение закона на вас.

## Установка

Скачайте `MeetingReporter-<версия>.dmg` из [Releases](https://github.com/4yvi/MeetingReporter/releases) и перетащите приложение в «Программы».

Подпись ad-hoc (без платного Apple Developer ID), поэтому первый запуск macOS блокирует. Нажмите правой кнопкой → Открыть, либо выполните:

```sh
xattr -dr com.apple.quarantine /Applications/MeetingReporter.app
```

При первой записи разрешите **Микрофон** и **Запись экрана** в Системных настройках → Конфиденциальность и безопасность. Запись экрана нужна macOS для захвата системного звука, видео не сохраняется.

## Записи

```
<папка записей>/
  2026-12-15_14-30-05/
    me.m4a          ваш микрофон
    others.m4a      системный звук (остальные участники)
    manifest.json   начало, конец, как запущена, дорожки
```

Папка по умолчанию: `~/Movies/MeetingReporter`, меняется в меню.

После остановки записи приложение добавляет в ту же папку:

```
    transcription.json   статус обработки
    transcript.md        кто что и когда сказал ([00:12] Я: ... / [00:15] Собеседники: ...)
    summary.md           выжимка, тезисы, решения, задачи, открытые вопросы, риски, следующие шаги
```

При первом запуске скачиваются две модели в `~/Library/Application Support/MeetingReporter/models`: Whisper large-v3-turbo (q5, около 570 МБ) и небольшая языковая модель Qwen3-4B-Instruct (Apache-2.0, q4, около 2,5 ГБ). Процент загрузки виден в меню. Незавершённое доделывается после перезапуска.

Выжимку пишет небольшая модель: имена, числа и даты сверяйте с `transcript.md`. Все остальные участники для распознавания один говорящий («Собеседники»), людей приложение не различает.

**Хранение.** Аудио полностью обработанных записей удаляется через 30 дней (меню *Хранить аудио*: 7, 14, 30, 60, 90 дней или бессрочно). Необработанное аудио не удаляется никогда. `transcript.md`, `summary.md` и `manifest.json` остаются.

Совет: используйте наушники, иначе микрофон ловит собеседников из колонок.

## Сборка

Нужны Mac на Apple Silicon, macOS 13+, Xcode 14+ и CMake (`brew install cmake`).

```sh
scripts/build-native.sh # собирает whisper.cpp и llama.cpp в Vendor/ (один раз)
swift build
swift test
scripts/package.sh      # dist/MeetingReporter.app, .dmg, .zip
```

Без `Vendor/` пакет собирается и тесты идут, но приложение не сможет расшифровывать.

Откройте `Package.swift` в Xcode для запуска и отладки. Архитектура: [docs/architecture.md](docs/architecture.md).

## Планы

- Разделение остальных участников по людям (диаризация).
- Выбор моделей в меню.
- Автоостановка по окончании звонка.

## Участие

См. [CONTRIBUTING.md](CONTRIBUTING.md) и [Кодекс поведения](CODE_OF_CONDUCT.md). Уязвимости: [SECURITY.md](SECURITY.md).

## Благодарности

[whisper.cpp](https://github.com/ggml-org/whisper.cpp) и [llama.cpp](https://github.com/ggml-org/llama.cpp) (MIT), модели OpenAI Whisper (MIT), Qwen3 (Apache-2.0).

## Автор

<img src="docs/author.gif" width="113" align="left" alt="">

Meeting Reporter делает **Alexey Trofimov**.

[4yvi.ru](https://4yvi.ru) · [Другие проекты](https://github.com/4yvi?tab=repositories) · [Сообщить об ошибке](https://github.com/4yvi/MeetingReporter/issues)

<br clear="left">

## Лицензия

[MIT](LICENSE)
