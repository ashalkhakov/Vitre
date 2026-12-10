# Showcase: a window of controls drawn by whichever theme is in use, to
# look at Vitre with (and to take a picture of it):
#
#   make -C Showcase
#   openapp Showcase/Showcase.app -GSTheme "$PWD/Vitre.theme"
#   openapp Showcase/Showcase.app -GSTheme "$PWD/Vitre.theme" \
#       -VitreSnapshot /tmp/controls.png      # writes the windows, then quits

ifeq ($(GNUSTEP_MAKEFILES),)
 GNUSTEP_MAKEFILES := $(shell gnustep-config --variable=GNUSTEP_MAKEFILES 2>/dev/null)
endif
ifeq ($(GNUSTEP_MAKEFILES),)
 $(error Set GNUSTEP_MAKEFILES (source GNUstep.sh).)
endif

include $(GNUSTEP_MAKEFILES)/common.make

APP_NAME = Showcase
Showcase_OBJC_FILES = main.m VTShowcaseController.m
Showcase_RESOURCE_FILES = Resources/MainMenu.xib Resources/ShowcaseWindow.xib \
	Resources/ShowcaseViews.xib
Showcase_MAIN_MODEL_FILE = MainMenu

ADDITIONAL_OBJCFLAGS += -Wall -Wno-unused-parameter -Wno-import

ifneq ($(filter mingw% windows%,$(GNUSTEP_TARGET_OS)),)
Showcase_GUI_LIBS += -lgdi32 -luser32
endif

-include GNUmakefile.preamble
include $(GNUSTEP_MAKEFILES)/application.make
-include GNUmakefile.postamble
