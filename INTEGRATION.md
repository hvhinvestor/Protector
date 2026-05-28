# Интеграция ProtectionLib в свой проект

## Шаг 1 — Скопировать файлы

Скопируй `include/`, `src/`, `stubs/` в свой проект. Например:

```
MyProject/
├── third_party/
│   └── ProtectionLib/
│       ├── include/   ← protection headers
│       ├── src/       ← protection .cpp
│       └── stubs/     ← business stubs (опционально override)
├── src/
│   └── main.cpp       ← твой код
└── build.cmd
```

## Шаг 2 — Прописать include paths в build script

```cmd
set CFLAGS=/nologo /std:c++20 /EHsc /MT /O2 /DNDEBUG /W3 /utf-8 ^
           /GS /guard:cf ^
           /I third_party\ProtectionLib\include ^
           /I third_party\ProtectionLib\stubs

set LIBS=bcrypt.lib winhttp.lib ws2_32.lib iphlpapi.lib advapi32.lib user32.lib shell32.lib

cl %CFLAGS% ^
   /Fe:myapp.exe ^
   src\main.cpp ^
   third_party\ProtectionLib\src\*.cpp ^
   /link /SUBSYSTEM:CONSOLE /MACHINE:X64 %LIBS%
```

**ВАЖНО**: `/I stubs` идёт ПОСЛЕ `/I include` — чтобы protection headers
включались первыми. Если хочешь свои реализации license/stream/console —
создай их где-нибудь и добавь `/I` к ним ПЕРЕД `/I stubs`.

## Шаг 3 — Минимальная инициализация в main()

```cpp
#include <windows.h>
#include "api_resolver.hpp"   // runtime-resolved WinAPI
#include "syscalls.hpp"       // direct ntdll syscalls
#include "security.hpp"       // harden_process

int main() {
  // Порядок важен:
  api::init();              // 1) resolve WinAPI imports → bypass IAT scan
  syscalls::init();         // 2) find ntdll syscall numbers → bypass user hooks
  sec::harden_process();    // 3) ProcessHideFromDebugger + mitigation policies
  sec::detect_vm();         // 4) optional — выйти если в VM
  sec::start_watchdog();    // 5) periodic tamper / anti-patch / mod-scan loop

  // ... твой код ...

  return 0;
}
```

## Шаг 4 — Использовать compile-time string crypto

```cpp
#include "crypto_strings.hpp"

void connect_to_server() {
  // Раньше:
  // const char* url = "https://api.example.com/auth";  ← виден в strings.exe!

  // Теперь:
  const std::string& url = _S("https://api.example.com/auth");  // XOR'нутая

  // В binary это будет случайный мусор, дешифруется при первом вызове.
  // strings.exe myapp.exe → не покажет URL.
}
```

Макросы:
- `_C("text")` — `const char*`, decoded once, кэш в static
- `_S("text")` — `const std::string&`, то же что _C но std::string
- `_U("text")` — `std::string` (fresh decode каждый call) — anti-dump style
- `_W(L"wide")` — `const wchar_t*`

## Шаг 5 — Защита secrets через SecureString

```cpp
#include "secure_string.hpp"

void process_token(const std::string& raw_token) {
  SecureString token = SecureString::from(raw_token);
  // Работа с token...
  send_to_server(token.view());
  // При выходе из scope — token.data() забивается 0 через RtlSecureZeroMemory
  // Атакер сделав memory dump после этой функции не найдёт секрет в RAM
}
```

## Шаг 6 — HMAC body signing (защита от replay/tampering)

```cpp
#include "crypto_util.hpp"

// Server-side подписал response своим HMAC секретом:
//   HMAC-SHA256(secret, body) → 32 bytes

// Client-side проверяет:
bool verify_response(const std::string& body, const uint8_t* expected_hmac) {
  std::vector<uint8_t> secret = derive_session_secret();  // твоя логика
  auto our_hmac = cryptu::hmac_sha256(
      secret.data(), secret.size(),
      (const uint8_t*)body.data(), body.size());
  // Constant-time compare
  return cryptu::ct_equal(our_hmac.data(), expected_hmac, 32);
}
```

## Шаг 7 — ECDSA подпись запросов (защита от fake-server)

```cpp
#include "crypto_util.hpp"

// 1) Server подписал response приватным ключом ECDSA P-256
// 2) Client держит публичный ключ embedded в .text (можно XOR'нуть)
// 3) Client проверяет подпись

const uint8_t kPubKey[64] = { /* твой public key X||Y */ };

bool verify_signed_body(const uint8_t* body, size_t body_len,
                        const uint8_t* sig, size_t sig_len) {
  return cryptu::ecdsa_p256_verify(
      kPubKey, 64,                  // X||Y format
      body, body_len,
      sig, sig_len);
}
```

## Шаг 8 — Reflective DLL load (anti-dump deployment)

Не сохранять .dll на диск, а грузить из памяти:

```cpp
#include "refloader.hpp"

void load_payload(const std::vector<uint8_t>& pe_bytes) {
  void* base = refloader::load(pe_bytes.data(), pe_bytes.size());
  if (!base) {
    // load failed — bad PE / OOM / etc
    return;
  }
  // PE загружена в RAM, headers wiped, entry point called.
  // Если payload — DLL, её exports теперь доступны через
  // refloader::get_export(base, "FunctionName").
}
```

## Шаг 9 — HTTPS cert pinning

Защита от MITM-атаки с подложным CA cert'ом:

```cpp
#include "cert_pin.hpp"

// 1) Вычисли SHA-256 от твоего server cert (только один раз):
//    openssl s_client -connect myserver.com:443 < /dev/null 2>/dev/null | \
//      openssl x509 -outform DER | openssl dgst -sha256

const uint8_t kExpectedCertSha256[32] = { /* hex bytes */ };

// 2) При HTTPS-запросе:
cert_pin::set_expected(kExpectedCertSha256);

// 3) WinHTTP callback проверит cert против pinned hash.
// Любой другой cert (даже валидный CA-signed) → connect fails.
```

## Шаг 10 — Customize stubs (опционально)

По умолчанию protection-модули шлют диагностику в `license::log_diag()`
которая в stubs/license.hpp = no-op. Если хочешь логи:

Создай свой `my_license.hpp`:
```cpp
#pragma once
#include <fstream>
namespace license {
inline void log_diag(const std::string& msg) {
  std::ofstream("protection.log", std::ios::app) << msg << "\n";
}
inline void report_debugger(const std::string& code, const std::string& hwid,
                            const std::string& reason, const std::string& details) {
  // POST на твой backend
  http::post("https://yourapp.com/api/threat-report", {{"reason", reason}, ...});
}
inline std::string current_code() { return "user-id-here"; }
inline std::string mask_key(const std::string& k) { return k.substr(0,4)+"..."; }
inline bool activate(const std::string&, const std::string&) { return true; }
inline bool check() { return true; }
inline bool verify_signed_body(const uint8_t*, size_t, const uint8_t*, size_t) { return true; }
inline void clear_local() {}
}
```

И в build script добавь `/I путь_к_твоему_my_license_dir` ПЕРЕД `/I stubs`.

## Шаг 11 — Что НЕ забыть

- **Линкуй с release CRT (`/MT`)**, не debug. Debug CRT добавляет лишние символы.
- **`/GS /guard:cf`** — stack canary + Control Flow Guard. Помогает против ROP exploits.
- **`/OPT:REF /OPT:ICF`** на линкере — удаляет unused code, merges identical functions.
- **`editbin /RELEASE`** на финальном .exe — устанавливает PE checksum, выглядит как production binary.
- НЕ строй с `/DEBUG` для релиза — PDB пути попадают в .exe.
- VMProtect / Themida поверх — опционально, ProtectionLib не конфликтует.

## FAQ

**Q: Можно использовать без license.hpp?**
A: Да. Stubs сделаны no-op. Протекция работает, только нет logging/reporting.

**Q: Что если ругается на BCryptGenRandom / другие функции?**
A: Прописал линковку `bcrypt.lib`? Должна быть в `%LIBS%`.

**Q: Crash при старте reflective load?**
A: Reflective load DLL требует чтобы entry point был `DllMain`, а не `WinMain`.
   PE должна быть IMAGE_FILE_DLL. Билди свою payload с `/DLL`.

**Q: Compile-time XOR strings работают только для константных литералов?**
A: Да, макросы _C/_S/_U/_W требуют compile-time string literal. Для динамических
   строк используй SecureString.

**Q: Можно ли использовать в anti-cheat?**
A: Технически да, но многие AC уже знают эти паттерны. Лучше сочетать
   с VMProtect / Enigma / собственным crypter'ом.
