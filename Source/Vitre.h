/* Vitre.h - a Windows 11 theme for GNUstep

   Copyright (C) 2026 Artyom Shalkhakov

   This library is free software; you can redistribute it and/or
   modify it under the terms of the GNU Lesser General Public
   License as published by the Free Software Foundation; either
   version 2.1 of the License, or (at your option) any later version.
*/

#ifndef Vitre_h
#define Vitre_h

#import <AppKit/AppKit.h>
#import <GNUstepGUI/GSTheme.h>

@class VTAppearance;
@class VTDrawing;
@class VTPalette;

/* The theme: hands GNUstep the colours and fonts of the appearance Windows
   has now, and draws its controls in Fluent's shapes through VTPalette's
   colours. */
@interface Vitre : GSTheme
{
  VTPalette *_palette;
  VTDrawing *_drawing;
  NSColorList *_systemColors;
  NSDictionary *_info;
}

/* The palette of the appearance the theme was made (or last refreshed)
   with. */
- (VTPalette *) palette;

/* What draws the controls, in the palette's colours. */
- (VTDrawing *) drawing;

/* Takes appearance as the one Windows has now: the colours, the defaults
   and everything drawn follow it. */
- (void) setAppearance: (VTAppearance *)appearance;

@end

#ifdef _WIN32
@interface Vitre (Windows)
/* Gives window as much room for its menu bar as the bar now takes, which
   changes as Windows wraps it onto more rows or fewer. */
- (void) vtFitMenuBarOfWindow: (NSWindow *)window;
/* Validates the menu that an HMENU of a window's menu bar or of a pop-up
   shows, as Windows is about to open it, and has Windows show its items
   enabled and checked as they now are. */
- (void) vtValidateMenuHandle: (void *)handle;
@end
#endif

#endif
