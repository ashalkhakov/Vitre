# Vitre's tests: an XCTest bundle (GNUstep's tools-xctest) built from the
# theme's own sources.
#
#   make -C Tests run-tests
#   # or from the root: make check

ifeq ($(GNUSTEP_MAKEFILES),)
 GNUSTEP_MAKEFILES := $(shell gnustep-config --variable=GNUSTEP_MAKEFILES 2>/dev/null)
endif
ifeq ($(GNUSTEP_MAKEFILES),)
 $(error Set GNUSTEP_MAKEFILES (source GNUstep.sh).)
endif

include $(GNUSTEP_MAKEFILES)/common.make

BUNDLE_NAME = VitreTests
VitreTests_NEEDS_GUI = yes
VitreTests_OBJC_FILES = \
	$(sort $(wildcard *Tests.m)) \
	$(sort $(wildcard ../Source/*.m))
VitreTests_INCLUDE_DIRS = -I../Source
VitreTests_OBJC_LIBS += -lXCTest

ADDITIONAL_OBJCFLAGS += -Wall -Wno-unused-parameter -Wno-import

ifneq ($(filter mingw% windows%,$(GNUSTEP_TARGET_OS)),)
VitreTests_OBJC_LIBS += -ldwmapi -luser32 -lgdi32 -ladvapi32 \
	-lole32 -luuid -lshell32 -lcomdlg32 -lwinspool
endif

XCTEST ?= xctest

-include GNUmakefile.preamble
include $(GNUSTEP_MAKEFILES)/bundle.make
-include GNUmakefile.postamble

.PHONY: run-tests
run-tests: all
	$(XCTEST) "$(BUNDLE_NAME).bundle"
