# Patches for GNUstep's XCTest

The MSVC job builds gnustep/tools-xctest from source and applies these
first.

- `catch-and-finally-apart.patch`: Clang (20 to 22) crashes generating code
  for an `@try` that has both `@catch` and `@finally` when it targets
  x86_64-pc-windows-msvc with the GNUstep runtime. Each such statement
  becomes an `@try`/`@catch` inside an `@try`/`@finally`, which compiles
  and behaves the same.
- `export-for-windows-dlls.patch`: with Clang on Windows, a class, function
  or variable used from another DLL must be declared dllimport there and
  dllexport in its own (MinGW's linker imports them by itself; MSVC's
  does not). XCTest's headers declare none, so neither the xctest tool nor
  a test bundle links. `XCTEST_EXPORT_CLASS` and `XCTEST_EXPORT` (in the
  new XCTestExport.h) do so, as gnustep-base's `GS_EXPORT_CLASS` and
  `GS_EXPORT` do; elsewhere they are empty and `extern`.
