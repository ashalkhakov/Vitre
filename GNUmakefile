# Vitre: a Windows 11 theme for GNUstep.
#
#   make                 # Vitre.theme
#   make install         # into $(GNUSTEP_LIBRARY)/Themes
#   make check           # the tests (needs tools-xctest; under Xvfb when
#                        # there is no display)
#
# It builds with any GNUstep with gnustep-gui 0.31 or later: plain
# gnustep-make, gnustep-gui and gnustep-back as MSYS2 or
# gnustep/tools-windows-msvc ship them, with GCC's runtime or libobjc2. Hence manual reference counting, no blocks and no
# literals. On other systems it builds too, without what Windows answers
# (VTSystemSettings), for the tests.

ifeq ($(GNUSTEP_MAKEFILES),)
 GNUSTEP_MAKEFILES := $(shell gnustep-config --variable=GNUSTEP_MAKEFILES 2>/dev/null)
endif
ifeq ($(GNUSTEP_MAKEFILES),)
 $(error Set GNUSTEP_MAKEFILES (source GNUstep.sh).)
endif

include $(GNUSTEP_MAKEFILES)/common.make

PACKAGE_NAME = Vitre
BUNDLE_NAME = Vitre
BUNDLE_EXTENSION = .theme
VERSION = 0.1.0

Vitre_INSTALL_DIR = $(GNUSTEP_LIBRARY)/Themes
Vitre_PRINCIPAL_CLASS = Vitre
Vitre_NEEDS_GUI = yes
Vitre_OBJC_FILES = $(sort $(wildcard Source/*.m))
Vitre_RESOURCE_FILES = $(wildcard Resources/*.png)

ADDITIONAL_OBJCFLAGS += -Wall -Wno-unused-parameter -Wno-import

ifneq ($(filter mingw% windows%,$(GNUSTEP_TARGET_OS)),)
Vitre_BUNDLE_LIBS += -ldwmapi -luser32 -lgdi32 -ladvapi32 \
	-lole32 -luuid -lshell32 -lcomdlg32 -lwinspool
endif

-include GNUmakefile.preamble
include $(GNUSTEP_MAKEFILES)/bundle.make
-include GNUmakefile.postamble

XVFB = $(if $(DISPLAY),,$(shell command -v xvfb-run >/dev/null 2>&1 && echo "xvfb-run -a -s '-screen 0 1280x1024x24'"))
check::
	$(XVFB) $(MAKE) -C Tests run-tests
