/* VTWindowChrome.h - what Windows draws around a window, in Vitre's look

   Copyright (C) 2026 Artyom Shalkhakov

   This library is free software; you can redistribute it and/or
   modify it under the terms of the GNU Lesser General Public
   License as published by the Free Software Foundation; either
   version 2.1 of the License, or (at your option) any later version.
*/

#ifndef VTWindowChrome_h
#define VTWindowChrome_h

#import <AppKit/AppKit.h>

#ifdef _WIN32

@class VTPalette;

/* Windows draws a window's title bar, its menu bar and the application's
   pop-up menus. VTWindowChrome has them follow the palette: the title bar
   and the pop-up menus dark in dark mode (DWM's immersive dark mode, the
   application's preferred mode in uxtheme), the menu bar on the window's
   background in the palette's colours (drawing it on Windows' own
   WM_UAHDRAWMENU messages). In high contrast all of it is Windows' own. */
@interface VTWindowChrome : NSObject

/* Takes palette as the one windows are drawn in from now on, and sets the
   application's pop-up menus dark or light. */
+ (void) usePalette: (VTPalette *)palette;

/* Puts the chrome on a window that is about to show: its title bar's
   mode, and the drawing of its menu bar. */
+ (void) applyToWindow: (NSWindow *)window;

@end

#endif

#endif
