/* VTPalette.h - the Fluent colours of an appearance

   Copyright (C) 2026 Artyom Shalkhakov

   This library is free software; you can redistribute it and/or
   modify it under the terms of the GNU Lesser General Public
   License as published by the Free Software Foundation; either
   version 2.1 of the License, or (at your option) any later version.
*/

#ifndef VTPalette_h
#define VTPalette_h

#import <Foundation/Foundation.h>

@class NSColor;
@class NSColorList;
@class VTAppearance;

/* WinUI 3's colour tokens (Common_themeresources_any.xaml of
   microsoft-ui-xaml) for one appearance: the light or dark value, the
   accent's shade, or in high contrast the system colour WinUI maps it to.
   Tokens are named as WinUI names them, without "Brush":
   "TextFillColorPrimary", "ControlFillColorDefault", "AccentFillColorDefault". */
@interface VTPalette : NSObject
{
  VTAppearance *_appearance;
  NSMutableDictionary *_solid;
}

+ (VTPalette *) paletteWithAppearance: (VTAppearance *)appearance;
- (id) initWithAppearance: (VTAppearance *)appearance;

- (VTAppearance *) appearance;

/* The token's colour, translucent where WinUI's is; nil for an unknown
   token. */
- (NSColor *) colorForToken: (NSString *)token;

/* The token's colour laid over the window's background
   (SolidBackgroundFillColorBase), opaque: for what GNUstep draws without
   blending. */
- (NSColor *) solidColorForToken: (NSString *)token;

/* GNUstep's system colours (NSColor's controlColor, textColor and the
   rest) named "System", as GSTheme's -colors returns them. */
- (NSColorList *) systemColorList;

@end

#endif
