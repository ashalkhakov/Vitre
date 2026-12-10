/* VTAppearance.h - the look Windows asks the theme for

   Copyright (C) 2026 Artyom Shalkhakov

   This library is free software; you can redistribute it and/or
   modify it under the terms of the GNU Lesser General Public
   License as published by the Free Software Foundation; either
   version 2.1 of the License, or (at your option) any later version.
*/

#ifndef VTAppearance_h
#define VTAppearance_h

#import <Foundation/Foundation.h>

@class NSColor;

/* The accent colour and the six shades Windows derives from it, in the
   order of the AccentPalette registry value. */
typedef enum
{
  VTAccentLight3 = 0,
  VTAccentLight2,
  VTAccentLight1,
  VTAccentBase,
  VTAccentDark1,
  VTAccentDark2,
  VTAccentDark3
} VTAccentShade;

#define VTAccentShadeCount 7

/* The colours a high contrast theme sets (GetSysColor's). */
typedef enum
{
  VTSystemWindow = 0,
  VTSystemWindowText,
  VTSystemHighlight,
  VTSystemHighlightText,
  VTSystemButtonFace,
  VTSystemButtonText,
  VTSystemGrayText,
  VTSystemHotlight
} VTSystemColor;

#define VTSystemColorCount 8

/* Light or dark, the accent's shades, high contrast and its colours, and
   the font Windows uses for messages: what the user chose in Settings. */
@interface VTAppearance : NSObject
{
  BOOL _dark;
  BOOL _highContrast;
  NSColor *_accent[VTAccentShadeCount];
  NSColor *_system[VTSystemColorCount];
  NSString *_fontName;
  CGFloat _fontSize;
}

/* What Windows has now (VTSystemSettings); elsewhere, light, the default
   accent, no high contrast and no font of its own. */
+ (VTAppearance *) currentAppearance;

/* Windows 11's default accent (blue) and its shades. */
+ (NSArray *) defaultAccentShades;

/* The seven shades in an AccentPalette value (eight RGBA quadruples, the
   last unused); nil when the value is not one. */
+ (NSArray *) accentShadesFromPalette: (NSData *)palette;

/* shades: seven colours, or nil for the default accent. systemColors: the
   eight high contrast colours, or nil when high contrast is off. fontName:
   nil to leave the font to GNUstep. */
- (id) initWithDark: (BOOL)dark
       accentShades: (NSArray *)shades
       systemColors: (NSArray *)systemColors
           fontName: (NSString *)fontName
           fontSize: (CGFloat)fontSize;

- (BOOL) isDark;
- (BOOL) isHighContrast;
- (NSColor *) accentShade: (VTAccentShade)shade;
/* nil unless high contrast is on. */
- (NSColor *) systemColor: (VTSystemColor)color;
- (NSString *) fontName;
- (CGFloat) fontSize;

- (BOOL) isEqualToAppearance: (VTAppearance *)other;

@end

#endif
