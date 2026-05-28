# ProtectionLib — переиспользуемая C++ библиотека защиты для Windows-приложений

Извлечено из AutoConnect (CS2 autoconnector). Содержит **только модули защиты** — без бизнес-логики.

## Что внутри

| Модуль | Что делает |
|--------|-----------|
| **crypto_strings.hpp** | Compile-time XOR обфускация строк (`_C/_S/_U/_W` макросы с per-TU seed) |
| **secure_string** | std::string wrapper с автоматическим wipe на destroy |
| **crypto_util** | BCrypt-обёртки: SHA-256, HMAC, AES-256-GCM, ECDSA P-256 |
| **api_resolver** | Runtime-resolved WinAPI imports — скрывает kernel32/bcrypt из IAT |
| **antidump** | PE-header wipe + unhook ntdll, защита от memory dumps |
| **anti_patch** | Integrity check guarded функций (SHA-256 контрольные суммы) |
| **syscalls** | Direct ntdll syscall numbers (bypass ScyllaHide/user-mode hooks) |
| **mod_scan** | Cross-process scan чужих модулей в твоём процессе |
| **protect** | Detection RE-tools (IDA, x64dbg, Cheat Engine, OllyDbg, Ghidra...) |
| **tamper** | Периодический hot-patch detection через SHA-256 watchdog |
| **integrity** | SHA-256 hash собственного `.text` сегмента (self-verification) |
| **refloader** | Reflective PE loader (загрузка .dll из памяти без temp файла) |
| **cert_pin** | HTTPS certificate pinning (защита от MITM, fake-CA атак) |
| **hwid** | Machine fingerprint (MachineGuid + CPU + Disk + MAC) через DPAPI |
| **security** | High-level coordinator: harden_process + watchdogs + VM detect |

Плюс **util** — string helpers (lower/trim/base64), time (now_ms/sleep_ms), generic helpers.

## Архитектура зависимостей

```
crypto_strings (header-only)
    │
    ├── api_resolver
    │       │
    │       └── crypto_util
    │               │
    │               ├── integrity
    │               ├── hwid (+ util)
    │               ├── cert_pin
    │               └── tamper (+ util)
    │
    ├── secure_string (standalone)
    ├── syscalls (standalone)
    │       │
    │       └── antidump
    │
    ├── anti_patch (standalone)
    ├── refloader (standalone)
    │
    └── mod_scan
            │
            └── protect (+ util)
                    │
                    └── security  ← high-level entry point
```

**Tier 1 — Drop-in standalone:**
- crypto_strings, secure_string, syscalls, anti_patch, refloader, mod_scan, antidump, api_resolver

**Tier 2 — Нужен util:**
- crypto_util, integrity, hwid, cert_pin, tamper, protect

**Tier 3 — Полная интеграция через security.cpp:**
- security (координатор всего)

## Структура папок

```
ProtectionLib/
├── README.md            ← этот файл
├── INTEGRATION.md       ← как впилить в свой проект
├── EXAMPLE.cpp          ← минимальный пример использования
├── build_example.cmd    ← билд пример
│
├── include/             ← заголовки protection (НЕ модифицируй)
│   ├── crypto_strings.hpp
│   ├── secure_string.hpp
│   ├── crypto_util.hpp
│   ├── api_resolver.hpp
│   ├── antidump.hpp
│   ├── anti_patch.hpp
│   ├── syscalls.hpp
│   ├── mod_scan.hpp
│   ├── protect.hpp
│   ├── tamper.hpp
│   ├── integrity.hpp
│   ├── refloader.hpp
│   ├── cert_pin.hpp
│   ├── hwid.hpp
│   ├── security.hpp
│   └── util.hpp
│
├── src/                 ← .cpp файлы для компиляции
│   └── *.cpp (15 файлов)
│
└── stubs/               ← stub-заголовки для бизнес-зависимостей
    ├── license.hpp      ← переопредели если нужен logger/reporter
    ├── stream.hpp       ← можно оставить
    └── console.hpp      ← переопредели если есть свой UI
```

## Quick start

См. `INTEGRATION.md` — пошаговая инструкция.
См. `EXAMPLE.cpp` — минимальный пример.

```cmd
build_example.cmd
example.exe
```

Должно напечатать:
```
[i] ProtectionLib init...
[+] api::init OK
[+] syscalls::init OK
[+] harden_process OK
[+] tamper watchdog running
[+] mod_scan thread running
[+] protect (RE-tool) scan running
... your app code here ...
```

## Требования

- Windows 10/11 x64
- MSVC cl.exe (C++20, /std:c++20)
- Windows SDK 10.0.19041+
- Линковка: `bcrypt.lib winhttp.lib ws2_32.lib iphlpapi.lib advapi32.lib user32.lib shell32.lib`

## Что НЕ включено и почему

| Не включено | Почему |
|-------------|--------|
| `license.cpp` | Завязано на конкретный backend hvhq.ru (POST /api/activate). Stub в stubs/license.hpp. |
| `stream.cpp` | Тоже завязано на hvhq.ru (AES-encrypted runtime download). Stub в stubs/. |
| `discord.cpp` `sofa.cpp` `cs2.cpp` | Это БИЗНЕС-логика AutoConnect'а (Discord WS клиент, sofa REST, CS2 netconport). |
| `http.cpp` | Общий WinHTTP wrapper — useful, но не protection. Включи отдельно если нужен. |
| `json.cpp` `config.cpp` | Тоже общие utility, не protection. |
| `main_streaming.cpp` `runtime_main.cpp` | Entry-points AutoConnect, специфичны. |

Если что-то из этого нужно — кидай в свой проект как обычный код, не как часть ProtectionLib.

## License

Используй как хочешь в своих проектах. Не для распространения как "своей" библиотеки без модификации/атрибуции к источнику.

Не используй для зловреда — все техники здесь применяются в защитном смысле (защита от reverse engineering), но в наступательном (malware obfuscation) они работают так же. Авторы не несут ответственности.
