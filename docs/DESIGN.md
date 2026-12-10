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
| **Information holder** knows facts and answers questions about them | `VTAppearance`, `VTPalette`, `VTInteraction` |
| **Service provider** does one kind of work on request | `VTDrawing` |
| **Coordinator** runs a process by asking others, deciding little | `Vitre` |
| **Interfacer** turns what the system has into objects, and back | `VTSystemSettings`, `VTControlImages` |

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
- **Which colour a part has in a state** (rest, PointerOver, Pressed,
  Disabled) is WinUI's own choice, kept in `VTPalette`'s part table: drawing
  asks for "ButtonBackground in Pressed", never for a token it picked.
- **How a control's part looks** (its shape, its border, its glyph) is
  `VTDrawing`'s; it is told the rectangle and the state and decides nothing
  about the cell it draws for.
- **Which state a GNUstep cell is in** (pressed, hovered, the default button)
  is `Vitre`'s, in the category of the controls it draws (`Vitre+Buttons`):
  it reads the cell and asks `VTInteraction` what the pointer and keys do.
- **What GNUstep is told** (its system colours, its fonts, its defaults) is
  `Vitre`'s, through GSTheme's own methods: `-colors`, `-infoDictionary`'s
  `GSThemeDomain`, its drawing methods, and `_override<Class>Method_<sel>`
  where GNUstep asks no theme (a button's title colour, the application's
  events). An override keeps the method it replaced (`+vtRemember…`), since
  GSTheme gives it back only for the class itself, not for subclasses.
- **A free C function** is only for a colour's arithmetic.

## Cards

### Vitre (`GSTheme`)
- **Knows:** the palette and the drawing of the appearance it was made or
  last refreshed with.
- **Decides:** which state a cell is drawn in and whether it shows accent;
  GNUstep's name for the system's font.
- **Does:** gives GNUstep its system colours (`-colors`) and its defaults,
  the system's message font among them (`-infoDictionary`); draws buttons
  and the focus frame; installs its images when it activates; takes a new
  appearance (`-setAppearance:`).
- **Collaborates with:** `VTAppearance`, `VTPalette`, `VTDrawing`,
  `VTControlImages`, `VTInteraction`.

### VTDrawing
- **Knows:** its palette.
- **Does:** draws a button's body, a check box, a radio button and the
  focus visual in a rectangle and a state; answers a button title's colour.
- **Collaborates with:** `VTPalette`.

### VTInteraction
- **Knows:** the control under the pointer that shows a hover state;
  whether the keys have been used since the last click.
- **Does:** follows the application's events; has what they change drawn
  again; asks windows for the pointer's moves.

### VTControlImages
- **Does:** makes GNUstep's named check box and radio button images draw
  through a `VTDrawing`, so every cell showing them follows the appearance.
- **Collaborates with:** `VTDrawing`.

### VTAppearance
- **Knows:** light or dark, the accent's seven shades, whether high contrast
  is on and its eight colours, the message font's name and size.
- **Decides:** which shades an AccentPalette value holds; the default accent
  when Windows has none; whether two appearances are the same.
- **Does:** makes the appearance Windows has now (`+currentAppearance`).
- **Collaborates with:** `VTSystemSettings`.

### VTPalette
- **Knows:** every WinUI colour token's light and dark value and the system
  colour high contrast takes for it, the elevation borders, and each
  control part's token in each state (`VTTokens.inc`, made by
  `Scripts/fluent-tokens.py` from WinUI's own resources).
- **Decides:** a token's colour in its appearance, translucent or laid over
  the window's background; a part's token in a state; which token each of
  GNUstep's system colours is.
- **Collaborates with:** `VTAppearance`.

### VTSystemSettings
- **Does:** reads Windows' AppsUseLightTheme, AccentPalette, high contrast
  colours and message font; off Windows answers as Windows does with nothing
  set (the `VitreDark` default stands for dark mode).
