# Vitre

A GNUstep theme that makes an application look and behave like a native
Windows 11 one: Fluent's controls in the light or dark mode, accent colour,
contrast theme and font the user chose in Settings, with Windows' own title
bars, menus, and Open, Save As, Print and Page Setup dialogs.

It is a plain GNUstep theme bundle, written with manual reference counting
and without blocks, so it builds and runs with any GNUstep on Windows: the
MSYS2 packages (GCC's runtime or clang's libobjc2) as well as
gnustep/tools-windows-msvc. Off Windows it builds too, without the system's
settings, which is how its tests run in CI.

## Building

```sh
. /path/to/GNUstep.sh        # or GNUstep's own shell
make
make install                 # into $(GNUSTEP_LIBRARY)/Themes
make check                   # the tests: an XCTest bundle (tools-xctest)
```

## Using it

For every application of a user:

```sh
defaults write NSGlobalDomain GSTheme Vitre
```

or for one run: `MyApp.exe -GSTheme Vitre`.

It follows Windows' light or dark mode; to have one application always
light or always dark, set its `VitreDark` default (`defaults write MyApp
VitreDark YES`).

## Looking at it

`Showcase/` has two windows: controls in every state, and views (a
table, an outline, a browser, tabs, a group box, a segmented control);
its File menu opens the panels:

```sh
make -C Showcase
openapp Showcase/Showcase.app -GSTheme "$PWD/Vitre.theme"
```

With `-VitreSnapshot file.png` it writes the controls window to that
picture and the views window to `file-views.png`, and quits (on Windows
the whole window, frame and menu bar too, and then each dialog to
`file-open.png`, `file-save.png`, `file-pagesetup.png` and
`file-print.png`; that needs a desktop session);
`-VitreDark YES` shows them dark.

## Where its colours come from

From WinUI 3's own theme resources: `Scripts/fluent-tokens.py` turns
microsoft-ui-xaml's `Common_themeresources_any.xaml` and the controls'
`*_themeresources.xaml` into `Source/VTTokens.inc`: the colour tokens, and
which token each part of a control takes in each state. The accent and its shades are the ones Windows keeps
(`AccentPalette`), and in a contrast theme every colour is one the theme
sets.

How the code is laid out, and which object does what:
[docs/DESIGN.md](docs/DESIGN.md).

## Licence

GNU Lesser General Public License, version 2.1 or later ([LICENSE](LICENSE)).
