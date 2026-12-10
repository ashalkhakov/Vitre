#!/bin/bash
# Vitre on gnustep/tools-windows-msvc's GNUstep: GNUstep's XCTest built and
# installed into it, then make, make check, and the Showcase run with the
# theme, its windows written to out/. Run from MSYS's shell in the
# repository's root, with Windows' Clang and the toolchain's bin on PATH and
# GNUSTEP_ROOT naming the toolchain (C:\GNUstep\x64\Release), as CI does.
set -eo pipefail
root=$(cygpath -u "${GNUSTEP_ROOT:?GNUSTEP_ROOT names the toolchain}")
makefiles=$("$root/bin/gnustep-config" --variable=GNUSTEP_MAKEFILES)
. "$makefiles/GNUstep.sh"
set -u

xctest=${RUNNER_TEMP:-/tmp}/xctest
rm -rf "$xctest"
git clone -q https://github.com/gnustep/tools-xctest "$xctest"
git -C "$xctest" checkout -q "${XCTEST_COMMIT:-master}"
for v in "ADDITIONAL_OBJCFLAGS=-g0" "ADDITIONAL_OBJCFLAGS=-O0" "ADDITIONAL_OBJCFLAGS=-gdwarf" "CC=/c/Program Files/LLVM/bin/clang.exe"; do
  make -C "$xctest" clean >/dev/null 2>&1 || true
  if make -C "$xctest" "$v" >/dev/null 2>&1; then echo "DIAG $v: ok"; else echo "DIAG $v: fails"; fi
done
"/c/Program Files/LLVM/bin/clang.exe" --version | head -1 || true
make -C "$xctest" clean >/dev/null 2>&1 || true
make -C "$xctest" -j"$(nproc)"
make -C "$xctest" install

make -j"$(nproc)"
make check
make -C Showcase -j"$(nproc)"
mkdir -p out
timeout 300 ./Showcase/Showcase.app/Showcase.exe \
  -GSTheme "$(cygpath -w "$PWD/Vitre.theme")" \
  -VitreSnapshot "$(cygpath -w "$PWD/out/showcase.png")"
test -s out/showcase.png && test -s out/showcase-views.png
