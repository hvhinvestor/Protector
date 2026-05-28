# ProtectionLib

ProtectionLib is a reusable C++ protection library for Windows applications, extracted from AutoConnect and stripped of product-specific business logic.

It is meant for projects that need a practical protection layer against:
- reverse engineering;
- strings / static analysis;
- user-mode hooks and debuggers;
- hot-patch / nop-patch attacks;
- memory dumping and reflective payload extraction;
- fake server / MITM scenarios.

## What it includes

- compile-time string obfuscation (`_C`, `_S`, `_U`, `_W`);
- secure in-memory string wiping;
- SHA-256 / HMAC / AES-256-GCM / ECDSA P-256 wrappers;
- runtime API resolution instead of plain IAT exposure;
- direct syscalls to bypass user-mode hooks;
- anti-debug / anti-VM / anti-patch checks;
- self-integrity verification for the `.text` section;
- reflective PE loader;
- HTTPS certificate pinning;
- a high-level watchdog / protection coordinator.

## What it does NOT include

This library does not ship AutoConnect-specific logic:
- no Discord / Sofa / CS2 code;
- no hvhq.ru backend API;
- no product licensing flow;
- no UI / launcher logic.

So this is specifically the **protection layer**, designed to be portable across other native Windows projects.

## Typical use cases

- desktop loaders;
- native Windows tools;
- protected clients;
- internal utilities where harder reversing and patching matter.

## In short

ProtectionLib is not “magic unbreakable security”. It is a practical engineering layer that raises the cost of reversing, makes patching and live debugging harder, hides sensitive strings, and provides a solid base for anti-tamper and secure payload delivery.
