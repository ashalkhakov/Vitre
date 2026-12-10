# Patches for GNUstep's XCTest

The MSVC job builds gnustep/tools-xctest from source and applies these
first.

- `catch-and-finally-apart.patch`: Clang (20 to 22), targeting
  x86_64-pc-windows-msvc with the GNUstep runtime, crashes on an `@try`
  that has both `@catch` and `@finally`; nested so that the `@finally`
  holds `@try`/`@catch` of its own, it compiles, but the normal path out
  of the `@try` becomes unreachable (an `int 3`). XCTest's three such
  statements each end with `@catch (id …)`, which catches everything, so
  their `@finally` code follows them as plain code instead.
- `export-for-windows-dlls.patch`: with Clang on Windows, a class, function
  or variable used from another DLL must be declared dllimport there and
  dllexport in its own (MinGW's linker imports them by itself; MSVC's
  does not). XCTest's headers declare none, so neither the xctest tool nor
  a test bundle links. `XCTEST_EXPORT_CLASS` and `XCTEST_EXPORT` (in the
  new XCTestExport.h) do so, as gnustep-base's `GS_EXPORT_CLASS` and
  `GS_EXPORT` do; elsewhere they are empty and `extern`.
