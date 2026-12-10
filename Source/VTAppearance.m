/* VTAppearance.m - the look Windows asks the theme for

   Copyright (C) 2026 Artyom Shalkhakov

   This library is free software; you can redistribute it and/or
   modify it under the terms of the GNU Lesser General Public
   License as published by the Free Software Foundation; either
   version 2.1 of the License, or (at your option) any later version.
*/

#import <AppKit/AppKit.h>
#import "VTAppearance.h"
#import "VTSystemSettings.h"

static NSColor *
VTColorFromRGB(unsigned int rgb)
{
  return [NSColor colorWithCalibratedRed: ((rgb >> 16) & 0xff) / 255.0
                                   green: ((rgb >> 8) & 0xff) / 255.0
                                    blue: (rgb & 0xff) / 255.0
                                   alpha: 1.0];
}

static BOOL
VTSameColor(NSColor *a, NSColor *b)
{
  if (a == b)
    {
      return YES;
    }
  if (a == nil || b == nil)
    {
      return NO;
    }
  return [a isEqual: b];
}

@implementation VTAppearance

+ (VTAppearance *) currentAppearance
{
  NSArray *shades;

  shades = [self accentShadesFromPalette: [VTSystemSettings accentPalette]];
  return [[[self alloc]
            initWithDark: [VTSystemSettings appsUseDarkTheme]
            accentShades: shades
            systemColors: [VTSystemSettings highContrastColors]
                fontName: [VTSystemSettings messageFontName]
                fontSize: [VTSystemSettings messageFontSize]] autorelease];
}

+ (NSArray *) defaultAccentShades
{
  static NSArray *shades = nil;

  if (shades == nil)
    {
      static const unsigned int rgb[VTAccentShadeCount] = {
        0x99EBFF, 0x4CC2FF, 0x0091F8, 0x0078D4, 0x0067C0, 0x003E92, 0x001A68
      };
      NSMutableArray *a = [NSMutableArray arrayWithCapacity: VTAccentShadeCount];
      int i;

      for (i = 0; i < VTAccentShadeCount; i++)
        {
          [a addObject: VTColorFromRGB(rgb[i])];
        }
      shades = [a copy];
    }
  return shades;
}

+ (NSArray *) accentShadesFromPalette: (NSData *)palette
{
  const unsigned char *bytes;
  NSMutableArray *shades;
  int i;

  if (palette == nil || [palette length] < 4 * (VTAccentShadeCount + 1))
    {
      return nil;
    }
  bytes = [palette bytes];
  shades = [NSMutableArray arrayWithCapacity: VTAccentShadeCount];
  for (i = 0; i < VTAccentShadeCount; i++)
    {
      const unsigned char *q = bytes + 4 * i;

      [shades addObject: VTColorFromRGB((q[0] << 16) | (q[1] << 8) | q[2])];
    }
  return shades;
}

- (id) init
{
  return [self initWithDark: NO
               accentShades: nil
               systemColors: nil
                   fontName: nil
                   fontSize: 0];
}

- (id) initWithDark: (BOOL)dark
       accentShades: (NSArray *)shades
       systemColors: (NSArray *)systemColors
           fontName: (NSString *)fontName
           fontSize: (CGFloat)fontSize
{
  if ((self = [super init]) != nil)
    {
      int i;

      if ([shades count] != VTAccentShadeCount)
        {
          shades = [[self class] defaultAccentShades];
        }
      _dark = dark;
      for (i = 0; i < VTAccentShadeCount; i++)
        {
          _accent[i] = [[shades objectAtIndex: i] retain];
        }
      _highContrast = ([systemColors count] == VTSystemColorCount);
      if (_highContrast)
        {
          for (i = 0; i < VTSystemColorCount; i++)
            {
              _system[i] = [[systemColors objectAtIndex: i] retain];
            }
        }
      if (fontName != nil && fontSize > 0)
        {
          _fontName = [fontName copy];
          _fontSize = fontSize;
        }
    }
  return self;
}

- (void) dealloc
{
  int i;

  for (i = 0; i < VTAccentShadeCount; i++)
    {
      [_accent[i] release];
    }
  for (i = 0; i < VTSystemColorCount; i++)
    {
      [_system[i] release];
    }
  [_fontName release];
  [super dealloc];
}

- (BOOL) isDark
{
  return _dark;
}

- (BOOL) isHighContrast
{
  return _highContrast;
}

- (NSColor *) accentShade: (VTAccentShade)shade
{
  if ((int)shade < 0 || shade >= VTAccentShadeCount)
    {
      return nil;
    }
  return _accent[shade];
}

- (NSColor *) systemColor: (VTSystemColor)color
{
  if ((int)color < 0 || color >= VTSystemColorCount)
    {
      return nil;
    }
  return _system[color];
}

- (NSString *) fontName
{
  return _fontName;
}

- (CGFloat) fontSize
{
  return _fontSize;
}

- (BOOL) isEqualToAppearance: (VTAppearance *)other
{
  int i;

  if (other == self)
    {
      return YES;
    }
  if (other == nil
      || _dark != [other isDark]
      || _highContrast != [other isHighContrast]
      || _fontSize != [other fontSize]
      || !(_fontName == [other fontName]
           || [_fontName isEqualToString: [other fontName]]))
    {
      return NO;
    }
  for (i = 0; i < VTAccentShadeCount; i++)
    {
      if (!VTSameColor(_accent[i], [other accentShade: i]))
        {
          return NO;
        }
    }
  for (i = 0; i < VTSystemColorCount; i++)
    {
      if (!VTSameColor(_system[i], [other systemColor: i]))
        {
          return NO;
        }
    }
  return YES;
}

- (BOOL) isEqual: (id)other
{
  return [other isKindOfClass: [VTAppearance class]]
    && [self isEqualToAppearance: other];
}

- (NSUInteger) hash
{
  return (_dark ? 1 : 0) | (_highContrast ? 2 : 0) | ([_accent[VTAccentBase] hash] << 2);
}

- (NSString *) description
{
  return [NSString stringWithFormat: @"<%@ %s%s accent %@ font %@ %g>",
                   [self class], _dark ? "dark" : "light",
                   _highContrast ? " high-contrast" : "",
                   _accent[VTAccentBase], _fontName, (double)_fontSize];
}

@end
