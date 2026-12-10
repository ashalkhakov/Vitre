# Patches for the MSVC toolchain's GNUstep

CI builds gnustep/tools-windows-msvc with its GUI (`build.bat --with-gui
--patches <this folder>`), which applies each `<project>-*.patch` here to
that project's checkout after the toolchain's own patches.

- `gnustep-gui-icu-libs-only-when-found.patch`: libs-gui's configure sets
  `ICU_LIBS` to `-licui18n -licuuc -licudata -lm` even when its test link
  with them failed, and the library is then linked with them; under MSVC
  none exists (the toolchain uses Windows' own ICU), so gnustep-gui does
  not link. With it, they are used only when the test link succeeded.
