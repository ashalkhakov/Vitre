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
| **Interfacer** turns what the system has into objects, and back | `VTSystemSettings`, `VTControlImages`, `VTNativeMenu`, `VTWindowChrome`, `VTFileDialog`, `VTPrintDialog` |
| **Controller** stands in for GNUstep's own, handing work to an interfacer | `VTOpenPanel`, `VTSavePanel`, `VTPrintPanel`, `VTPageLayout` |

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
- **Which colour a part has in a state** (rest, PointerOver, Pressed or,
  for a text box, Focused, Disabled) is WinUI's own choice, kept in `VTPalette`'s part table: drawing
  asks for "ButtonBackground in Pressed", never for a token it picked.
- **How a control's part looks** (its shape, its border, its glyph) is
  `VTDrawing`'s; it is told the rectangle and the state and decides nothing
  about the cell it draws for.
- **Which state a GNUstep cell is in** at rest, under the pointer, pressed
  or disabled is `VTInteraction`'s (`-stateOfCell:`); what more a kind of
  control shows (the default button, a focused text box, a dragged slider)
  is `Vitre`'s, in the category of the controls it draws (`Vitre+Buttons`,
  `Vitre+Controls`, `Vitre+Views`).
- **What a scroller's track shows** is the scroller's
  (`NSScroller (VTTrack)`, `-vtTrackColor`): the background of what it
  scrolls, else the scroll view's, else the window's, else the system's
  window background, the first that is a colour which shows. A document
  view that keeps no colour (nil) or a clear one never leaves the track
  unpainted.
- **What GNUstep is told** (its system colours, its fonts, its defaults) is
  `Vitre`'s, through GSTheme's own methods: `-colors`, `-infoDictionary`'s
  `GSThemeDomain`, its drawing methods, and `_override<Class>Method_<sel>`
  where GNUstep asks no theme (a button's title colour, a text box's
  fill, the application's events). An override keeps the method it replaced (`+vtRemember…`), since
  GSTheme gives it back only for the class itself, not for subclasses.
- **What Windows draws itself** (title bars, the menu bar, pop-up menus)
  is put in Vitre's look by `VTWindowChrome`, and an NSMenu becomes a Win32
  menu through `VTNativeMenu`; only these two, with `VTSystemSettings`,
  `VTFileDialog`, `VTPrintDialog` and the conversions of `VTWin32`, hold
  Win32 code. `Vitre+Windows` is the theme's side: GSTheme's menu
  methods, and the window about to show.
- **Which panel GNUstep makes** for open, save, print and page setup is
  `Vitre`'s (`Vitre+Panels`): on Windows its own subclasses, which show
  Windows' dialogs. **Whether Windows' dialog can show a panel** is the
  panel's (`-vtFitsNativeDialog`): an accessory view, a delegate that
  hides names, or files and folders chosen together are GNUstep's panel's
  alone, and it is shown instead. What the panel was given goes into the
  dialog, and what was chosen comes back, through `VTFileDialog` and
  `VTPrintDialog`; a print info's paper as Windows numbers it is
  `NSPrintInfo (VTWindowsPaper)`'s.
- **When the appearance is read again** is `Vitre`'s: Windows tells no
  GNUstep application that Settings changed, so it reads it whenever the
  application comes to the front and when the backend reactivates the
  theme (WM_THEMECHANGED).
- **A free C function** is only for a colour's arithmetic, or for turning a
  value into Windows' form (a point, a COLORREF).

## Cards

### Vitre (`GSTheme`)
- **Knows:** the palette and the drawing of the appearance it was made or
  last refreshed with.
- **Decides:** what a kind of control shows beyond its cell's state: a
  button's accent, a text box's focus, a slider being dragged, a scroll
  bar expanded under the pointer, a selection drawn as a list's (outlines)
  or a grid's (tables, browsers); GNUstep's name for the system's font.
- **Does:** gives GNUstep its system colours (`-colors`) and its defaults,
  the system's message font and Windows' default printer among them
  (`-infoDictionary`); draws buttons,
  text boxes, borders, steppers, sliders, progress indicators, scrollers,
  tables and outlines with their headers, browsers, boxes, tab views,
  segmented controls and the focus frame; installs its images when it activates; takes a new
  appearance (`-setAppearance:`), reading Windows' again when the
  application comes to the front. On Windows it puts the main menu in each
  window's menu bar (a window ordered in after the menu was set included; not one run modally, a dialog), keeping the window's content its size as the bar wraps
  onto more rows or fewer, shows context menus and pop-up buttons' menus as
  Windows' own, validates each menu as Windows opens it, and sends the
  action of what was chosen; hands GNUstep
  the open, save, print and page setup panels that show Windows' dialogs.
- **Collaborates with:** `VTAppearance`, `VTPalette`, `VTDrawing`,
  `VTControlImages`, `VTInteraction`, `VTNativeMenu`, `VTWindowChrome`,
  `VTOpenPanel`, `VTSavePanel`, `VTPrintPanel`, `VTPageLayout`.

### VTDrawing
- **Knows:** its palette.
- **Does:** draws a button's body, a check box, a radio button, a text box,
  a border, a chevron, a stepper, a slider's track and thumb, a progress bar
  or ring, a scroll bar's thumb and arrows, a list's or a grid's selection,
  the accent pill, a column header, a card, a separator, a segment, and the
  focus visual, in a rectangle and a state; answers a button title's
  colour.
- **Collaborates with:** `VTPalette`.

### VTInteraction
- **Knows:** the control under the pointer that shows a hover state; the
  one the left button went down in; whether the keys have been used since
  the last click.
- **Decides:** the state a cell is drawn in: disabled, pressed, under the
  pointer, at rest.
- **Does:** follows the application's events; has what they change drawn
  again; asks windows for the pointer's moves.

### VTControlImages
- **Does:** makes GNUstep's named images (check boxes, radio buttons, the
  arrows of pop-up buttons, menus, outlines and browsers, sliders' knobs) draw through a
  `VTDrawing`, so every cell showing them follows the appearance.
- **Collaborates with:** `VTDrawing`.

### VTNativeMenu (Windows)
- **Knows:** the NSMenu it builds from, the item each command of the
  menus it built stands for, and the NSMenu each of those menus shows.
- **Does:** builds a menu bar or a pop-up, its items enabled, checked and
  nested as the NSMenu's are; shows a menu it built with its items enabled
  and checked as they are now.
- **Collaborates with:** `NSMenuItem (VTNativeMenu)`, which decides an
  item's title as Windows shows it: the letter that chooses it, and its
  shortcut ("&Save\tCtrl+S").

### VTWindowChrome (Windows)
- **Knows:** the colours of the menu bar, and whether title bars and
  pop-up menus are dark.
- **Does:** sets a window's title bar dark or light (DWM), the
  application's pop-up menus (uxtheme's preferred mode), and draws a
  window's menu bar on the window's background (WM_UAHDRAWMENU,
  WM_UAHDRAWMENUITEM); leaves all of it to Windows in high contrast. Tells
  the theme when a window with a menu bar changes size (WM_SIZE), since
  the bar may have wrapped, and when one of a window's menus is about to
  open (WM_INITMENUPOPUP).
- **Collaborates with:** `VTPalette`, `Vitre`.

### VTAppearance
- **Knows:** light or dark, the accent's seven shades, whether high contrast
  is on and its eight colours, the message font's name and size.
- **Decides:** which shades an AccentPalette value holds; the default accent
  when Windows has none; whether two appearances are the same.
- **Does:** makes the appearance Windows has now (`+currentAppearance`).
- **Collaborates with:** `VTSystemSettings`.

### VTPalette
- **Knows:** every WinUI colour token's light and dark value and the system
  colour high contrast takes for it, the accent's shades, the elevation
  borders (their edge in each theme and its width), and each
  control part's token in each state (`VTTokens.inc`, made by
  `Scripts/fluent-tokens.py` from WinUI's own resources).
- **Decides:** a token's colour in its appearance, translucent or laid over
  the window's background; a part's token in a state; which token each of
  GNUstep's system colours is.
- **Collaborates with:** `VTAppearance`.

### VTSystemSettings
- **Does:** reads Windows' AppsUseLightTheme, AccentPalette, high contrast
  colours, message font and default printer; off Windows answers as Windows does with nothing
  set. The `VitreDark` default, where it is set, decides light or dark in
  place of Windows' setting.

### VTOpenPanel, VTSavePanel (Windows)
- **Knows:** (an open panel) the paths chosen in Windows' dialog.
- **Decides:** (`NSSavePanel (VTFileDialog)`) whether Windows' dialog can
  show the panel; its list of file types as the dialog takes it.
- **Does:** runs as GNUstep's panel does (modal, as a sheet, with a
  completion handler), showing Windows' Open or Save As dialog, or
  GNUstep's panel where that does not fit; answers the paths chosen.
- **Collaborates with:** `VTFileDialog`.

### VTFileDialog (Windows)
- **Knows:** the panel it shows, and the paths chosen.
- **Does:** shows IFileOpenDialog (or its folder picker) or
  IFileSaveDialog with the panel's title, name label, message, folder,
  name, file types and options; asks the panel's delegate what GNUstep's
  panel asks it (a name entered, a name valid, the folder or the selection
  changed).

### VTPrintPanel, VTPageLayout (Windows)
- **Does:** runs as GNUstep's print panel and page layout do (modal or as
  a sheet), showing Windows' Print or Page Setup dialog, or GNUstep's
  panel when the application added a view of its own.
- **Collaborates with:** `VTPrintDialog`.

### VTPrintDialog (Windows)
- **Knows:** the print info it shows.
- **Does:** shows PrintDlgEx or PageSetupDlg starting on the info's
  printer, paper, orientation, copies, collation, page range and margins
  (a DEVMODE and DEVNAMES), and puts what was chosen back in it; asks
  where a job printed to a file goes.
- **Collaborates with:** `NSPrintInfo (VTWindowsPaper)`, which knows
  Windows' paper numbers by their PPD names and sizes.
