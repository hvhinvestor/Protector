@echo off
:: build_example.cmd — собирает example.exe с ProtectionLib
setlocal enableextensions enabledelayedexpansion
cd /d "%~dp0"

set "VCVARS=C:\Program Files\Microsoft Visual Studio\18\Insiders\VC\Auxiliary\Build\vcvars64.bat"
if not exist "%VCVARS%" (
  set "VCVARS=C:\Program Files\Microsoft Visual Studio\2022\Community\VC\Auxiliary\Build\vcvars64.bat"
)
if not exist "%VCVARS%" (
  set "VCVARS=C:\Program Files (x86)\Microsoft Visual Studio\2022\BuildTools\VC\Auxiliary\Build\vcvars64.bat"
)
if not exist "%VCVARS%" (
  echo [ERROR] vcvars64.bat not found. Edit this script with your VS path.
  exit /b 1
)

echo === Sourcing MSVC environment ===
call "%VCVARS%" >nul
if errorlevel 1 ( echo [ERROR] vcvars64 failed & exit /b 1 )

set CFLAGS=/nologo /std:c++20 /EHsc /MT /O2 /Os /DNDEBUG /W3 /utf-8 ^
           /Zc:__cplusplus /GS /guard:cf ^
           /I include /I stubs

set LIBS=bcrypt.lib winhttp.lib ws2_32.lib iphlpapi.lib advapi32.lib ^
         user32.lib shell32.lib winmm.lib crypt32.lib

set LFLAGS=/link /SUBSYSTEM:CONSOLE /MACHINE:X64 /INCREMENTAL:NO ^
           /LARGEADDRESSAWARE /DYNAMICBASE /HIGHENTROPYVA /NXCOMPAT ^
           /OPT:REF /OPT:ICF

set OUT=example.exe

echo.
echo === Compiling example.exe with ProtectionLib ===
cl %CFLAGS% ^
   /Fe:%OUT% ^
   example\example.cpp ^
   src\secure_string.cpp src\syscalls.cpp src\anti_patch.cpp ^
   src\refloader.cpp src\mod_scan.cpp src\antidump.cpp ^
   src\api_resolver.cpp src\crypto_util.cpp src\integrity.cpp ^
   src\hwid.cpp src\cert_pin.cpp src\protect.cpp ^
   src\tamper.cpp src\security.cpp src\util.cpp ^
   %LFLAGS% %LIBS%

if errorlevel 1 (
  echo [ERROR] compilation failed
  del /q *.obj 2>nul
  exit /b 1
)

del /q *.obj 2>nul
editbin /RELEASE /NOLOGO %OUT% 2>nul

echo.
echo === SUCCESS ===
for %%S in (%OUT%) do echo   %%S  %%~zS bytes
echo.
echo Run:  example.exe
echo.

endlocal
exit /b 0
