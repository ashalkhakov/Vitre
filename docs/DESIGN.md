# Design

Vitre's objects are designed by their responsibilities (Wirfs-Brock and
Wilkerson's Responsibility-Driven Design; Wirfs-Brock and McKean, *Object
Design: Roles, Responsibilities, and Collaborations*). Each responsibility,
something an object knows, does or decides, has one owner: the object that
holds the information it needs. Others ask that object; they do not work it
out again.

## Roles

| Role | Here |
|---|---|
| **Information holder** knows facts and answers questions about them | `VTAppearance`, `VTPalette` |
| **Service provider** does one kind of work on request | — |
| **Coordinator** runs a process by asking others, deciding little | `Vitre` |
| **Interfacer** turns what the system has into objects, and back | `VTSystemSettings` |

## Where a responsibility goes

- **What Windows has set** (light or dark, the accent, high contrast, the
  message font) is read by `VTSystemSettings` alone, and only there is there
  Win32 code for it. Everything else asks a `VTAppearance`, which can also be
  made by hand: that is how the tests, and any system without Windows'
  settings, get one.
- **Which colour a part of a control has** is a Fluent token, named as WinUI
  names it, that `VTPalette` answers for its appearance. Drawing code never
  holds a colour value of its own; a colour WinUI does not have is a token
  missing from the palette.
- **What GNUstep is told** (its system colours, its fonts, its defaults) is
  `Vitre`'s, through GSTheme's own methods: `-colors`, `-infoDictionary`'s
  `GSThemeDomain`.
- **A free C function** is only for a colour's arithmetic.

## Cards

### Vitre (`GSTheme`)
- **Knows:** the palette of the appearance it was made or last refreshed
  with.
- **Does:** gives GNUstep its system colours (`-colors`) and its defaults,
  the system's message font among them (`-infoDictionary`); takes a new
  appearance (`-setAppearance:`).
- **Collaborates with:** `VTAppearance`, `VTPalette`.

### VTAppearance
- **Knows:** light or dark, the accent's seven shades, whether high contrast
  is on and its eight colours, the message font's name and size.
- **Decides:** which shades an AccentPalette value holds; the default accent
  when Windows has none; whether two appearances are the same.
- **Does:** makes the appearance Windows has now (`+currentAppearance`).
- **Collaborates with:** `VTSystemSettings`.

### VTPalette
- **Knows:** every WinUI colour token's light and dark value and the system
  colour high contrast takes for it (`VTTokens.inc`, made by
  `Scripts/fluent-tokens.py` from WinUI's own resources).
- **Decides:** a token's colour in its appearance, translucent or laid over
  the window's background; which token each of GNUstep's system colours is.
- **Collaborates with:** `VTAppearance`.

### VTSystemSettings
- **Does:** reads Windows' AppsUseLightTheme, AccentPalette, high contrast
  colours and message font; off Windows answers as Windows does with nothing
  set (the `VitreDark` default stands for dark mode).
