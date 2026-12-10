/* Vitre.m - a Windows 11 theme for GNUstep

   Copyright (C) 2026 Artyom Shalkhakov

   This library is free software; you can redistribute it and/or
   modify it under the terms of the GNU Lesser General Public
   License as published by the Free Software Foundation; either
   version 2.1 of the License, or (at your option) any later version.
*/

#import "Vitre.h"
#import "VTAppearance.h"
#import "VTPalette.h"

@implementation Vitre

- (id) initWithBundle: (NSBundle *)bundle
{
  if ((self = [super initWithBundle: bundle]) != nil)
    {
      [self setAppearance: [VTAppearance currentAppearance]];
    }
  return self;
}

- (void) dealloc
{
  [_palette release];
  [_systemColors release];
  [_info release];
  [super dealloc];
}

- (VTPalette *) palette
{
  return _palette;
}

- (void) setAppearance: (VTAppearance *)appearance
{
  VTPalette *palette = [[VTPalette alloc] initWithAppearance: appearance];

  [_palette release];
  _palette = palette;
  [_systemColors release];
  _systemColors = nil;
  [_info release];
  _info = nil;
}

- (NSColorList *) colors
{
  if (_systemColors == nil)
    {
      _systemColors = [[_palette systemColorList] retain];
    }
  return _systemColors;
}

/* The theme's defaults (GSThemeDomain) with the system's message font
   added, so that GNUstep's fonts are the ones Windows' own windows use. */
- (NSDictionary *) infoDictionary
{
  if (_info == nil)
    {
      NSMutableDictionary *info;
      NSMutableDictionary *domain;
      VTAppearance *appearance = [_palette appearance];

      info = [[[super infoDictionary] mutableCopy] autorelease];
      if (info == nil)
        {
          info = [NSMutableDictionary dictionary];
        }
      domain = [[[info objectForKey: @"GSThemeDomain"] mutableCopy]
                 autorelease];
      if (domain == nil)
        {
          domain = [NSMutableDictionary dictionary];
        }
      if ([appearance fontName] != nil)
        {
          NSString *size;

          size = [NSString stringWithFormat: @"%g",
                           (double)[appearance fontSize]];
          [domain setObject: [appearance fontName] forKey: @"NSFont"];
          [domain setObject: size forKey: @"NSFontSize"];
          [domain setObject: size forKey: @"NSLabelFontSize"];
        }
      [info setObject: domain forKey: @"GSThemeDomain"];
      _info = [info copy];
    }
  return _info;
}

@end
