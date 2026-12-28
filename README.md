# window-with-button

Нативное macOS-приложение: окно с кнопкой.

- Окно 360×220, заголовок «Привет от GigaChat».
- Надпись «Окно с кнопкой — работает!».
- Кнопка «Нажми меня» — показывает системный алерт «Кнопка нажата».
- При закрытии окна приложение завершается.

## Сборка

```bash
./build.sh          # собирает бандл HelloMac.app
open HelloMac.app   # запуск
```

Сборка одной командой `swiftc` (Xcode не нужен, достаточно тулчейна Swift):
`main.swift` → `HelloMac.app/Contents/MacOS/HelloMacApp` + `Info.plist`.

## Структура

- `main.swift` — AppKit: `NSApplication` + `NSWindow`, кнопка `NSButton`, алерт `NSAlert`.
- `build.sh` — сборка бандла.
- `Info.plist` — метаданные бандла (подставляется при сборке).
- `HelloMac.app/` и бинарник `HelloMacApp` — артефакты сборки, в git не хранятся (`.gitignore`).

## Требования

macOS 10.13+, Swift 5.9+ (проверено: Swift 6.3.1, arm64).
