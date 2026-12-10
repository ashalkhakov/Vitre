# Patches for GNUstep's XCTest

The MSVC job builds gnustep/tools-xctest from source and applies these
first.

- `catch-and-finally-apart.patch`: Clang (20 to 22) crashes generating code
  for an `@try` that has both `@catch` and `@finally` when it targets
  x86_64-pc-windows-msvc with the GNUstep runtime. Each such statement
  becomes an `@try`/`@catch` inside an `@try`/`@finally`, which compiles
  and behaves the same.
