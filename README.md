# Vitre

A GNUstep theme that makes an application look and behave like a native
Windows 11 one: Fluent's controls in the light or dark mode, accent colour,
contrast theme and font the user chose in Settings, with Windows' own title
bars, menus, and Open, Save As, Print and Page Setup dialogs.

It is a plain GNUstep theme bundle, written with manual reference counting
and without blocks, so it builds and runs with any GNUstep on Windows with
gnustep-gui 0.31 or later, such as MSYS2's packages. (gnustep/tools-windows-msvc
is not one: it builds gnustep-back headless only, so nothing it runs is drawn
on screen.) Off Windows it builds too (with GCC and its runtime as well),
without the system's settings, which is how its tests run in CI.

## Building

```sh
. /path/to/GNUstep.sh        # or GNUstep's own shell
make
make install                 # into $(GNUSTEP_LIBRARY)/Themes
make check                   # the tests: an XCTest bundle (tools-xctest)
```

## Installing a release

Each release has Vitre.theme built for each Windows GNUstep, since a theme
loads only into the GNUstep it was built with:

| Your GNUstep | The zip |
|---|---|
| MSYS2's packages, CLANG64 | `vitre-<version>-msys2-clang64-x86_64.zip` |
| MSYS2's packages, UCRT64 | `vitre-<version>-msys2-ucrt64-x86_64.zip` |

Unzip it into a `Themes` folder GNUstep searches: your own,
`%USERPROFILE%\GNUstep\Library\Themes`, or the system's
(`gnustep-config --variable=GNUSTEP_SYSTEM_LIBRARY`, then `Themes`).
Applications that bundle Vitre on our GNUstep stack take
`vitre-<version>-windows-clang64-x86_64.tar.xz`.

## Using it

For every application of a user:

```sh
defaults write NSGlobalDomain GSTheme Vitre
```

or for one run: `MyApp.exe -GSTheme Vitre`.

It follows Windows' light or dark mode; to have one application always
light or always dark, set its `VitreDark` default (`defaults write MyApp
VitreDark YES`).

Printing goes through Windows' Print dialog, but what is printed is
GNUstep's: it renders the pages as PostScript and sends them to the printer
as they are. A printer that takes PostScript prints them; any other, and
Microsoft Print to PDF, gets data it cannot read (Print to PDF writes an
empty file). To get a PDF, choose Print to file in the dialog: the file is
written as PDF, or as PostScript when given a `.ps` name.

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
the whole window, frame and menu bar too, which needs a desktop session;
with `-VitreSnapshotDialogs YES` also each dialog, to `file-open.png`,
`file-save.png`, `file-pagesetup.png` and `file-print.png`, answered with
key presses);
`-VitreDark YES` shows them dark.

## Where its colours come from

From WinUI 3's own theme resources: `Scripts/fluent-tokens.py` turns
microsoft-ui-xaml's `Common_themeresources_any.xaml` and the controls'
`*_themeresources.xaml` into `Source/VTTokens.inc`: the colour tokens, and
which token each part of a control takes in each state. The accent and its shades are the ones Windows keeps
(`AccentPalette`), and in a contrast theme every colour is one the theme
sets.

## How it is checked

Every push is built on each GNUstep above, on our own stack (Linux and
Windows), and on Debian's packages (GCC); the tests run where GNUstep's
XCTest builds (it needs blocks, which GCC lacks), and everywhere the Showcase
runs with the theme and its windows are kept with the run
([.github/workflows/build.yml](.github/workflows/build.yml)).

How the code is laid out, and which object does what:
[docs/DESIGN.md](docs/DESIGN.md).

## Licence

GNU Lesser General Public License, version 2.1 or later ([LICENSE](LICENSE)).
