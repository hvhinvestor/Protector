# ProtectionLib

ProtectionLib — это переиспользуемая C++ библиотека защиты для Windows-приложений, извлечённая из AutoConnect и очищенная от бизнес-логики.

Подходит для проектов, где нужна базовая или расширенная защита от:
- reverse engineering;
- strings / static analysis;
- user-mode hooks и debugger'ов;
- hot-patch / nop-patch атак;
- memory dump и reflective payload extraction;
- fake server / MITM сценариев.

## Что внутри

- compile-time string obfuscation (`_C`, `_S`, `_U`, `_W`);
- secure string wiping в памяти;
- SHA-256 / HMAC / AES-256-GCM / ECDSA P-256 wrappers;
- runtime API resolving без обычного IAT-паттерна;
- direct syscalls для обхода user-mode hook'ов;
- anti-debug / anti-VM / anti-patch проверки;
- self-integrity контроль `.text` секции;
- reflective PE loader;
- HTTPS certificate pinning;
- high-level watchdog / protection coordinator.

## Что НЕ входит

В библиотеке нет бизнес-логики AutoConnect:
- нет Discord / Sofa / CS2 кода;
- нет конкретного backend API;
- нет лицензирования hvhq.ru;
- нет UI / launcher flow.

То есть это именно **protect-слой**, который можно переносить в другие проекты.

## Для чего подходит

- desktop loaders;
- native Windows tools;
- protected clients;
- internal utilities, где нужно усложнить реверс и патчинг.

## Коротко

ProtectionLib — это не “магическая неуязвимость”, а нормальный инженерный защитный слой, который повышает цену реверса, усложняет отладку, скрывает чувствительные строки и даёт готовую основу под anti-tamper и secure delivery.
