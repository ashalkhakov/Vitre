/* Vitre.m - a Windows 11 theme for GNUstep

   Copyright (C) 2026 Artyom Shalkhakov

   This library is free software; you can redistribute it and/or
   modify it under the terms of the GNU Lesser General Public
   License as published by the Free Software Foundation; either
   version 2.1 of the License, or (at your option) any later version.
*/

#import "Vitre.h"
#import "VTAppearance.h"
#import "VTControlImages.h"
#import "VTDrawing.h"
#import "VTPalette.h"

@interface Vitre (OriginalMethods)
+ (void) vtRememberButtonMethods;
+ (void) vtRememberEventMethods;
@end

@implementation Vitre

+ (void) initialize
{
  if (self == [Vitre class])
    {
      [self vtRememberButtonMethods];
      [self vtRememberEventMethods];
    }
}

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
  [_drawing release];
  [_systemColors release];
  [_info release];
  [super dealloc];
}

- (VTPalette *) palette
{
  return _palette;
}

- (VTDrawing *) drawing
{
  return _drawing;
}

- (void) setAppearance: (VTAppearance *)appearance
{
  VTPalette *palette = [[VTPalette alloc] initWithAppearance: appearance];

  [_palette release];
  _palette = palette;
  [_drawing release];
  _drawing = [[VTDrawing alloc] initWithPalette: palette];
  [_systemColors release];
  _systemColors = nil;
  [_info release];
  _info = nil;
  if ([GSTheme theme] == self)
    {
      [VTControlImages installWithDrawing: _drawing];
    }
}

/* GSTheme's activation loads the named images from their files; Vitre's
   own are put in after it, and the windows drawn again with them. */
- (void) activate
{
  NSEnumerator *e;
  NSWindow *window;

  [super activate];
  [VTControlImages installWithDrawing: _drawing];
  e = [[NSApp windows] objectEnumerator];
  while ((window = [e nextObject]) != nil)
    {
      [[[window contentView] superview] setNeedsDisplay: YES];
    }
}

- (NSColorList *) colors
{
  if (_systemColors == nil)
    {
      _systemColors = [[_palette systemColorList] retain];
    }
  return _systemColors;
}

/* GNUstep's name for the upright font of family closest to weight (5 is
   regular, 9 bold, as NSFontManager counts), or nil when the family is
   not one GNUstep knows. */
- (NSString *) vtFontOfFamily: (NSString *)family weight: (int)weight
{
  NSArray *members = nil;
  NSString *best = nil;
  int bestDistance = 1000;
  NSUInteger i;

  NS_DURING
    {
      members = [[NSFontManager sharedFontManager]
                  availableMembersOfFontFamily: family];
    }
  NS_HANDLER
    {
      members = nil;
    }
  NS_ENDHANDLER
  for (i = 0; i < [members count]; i++)
    {
      NSArray *member = [members objectAtIndex: i];
      int distance;

      if ([member count] < 4
          || ([[member objectAtIndex: 3] unsignedIntValue] & NSItalicFontMask))
        {
          continue;
        }
      distance = abs([[member objectAtIndex: 2] intValue] - weight);
      if (distance < bestDistance)
        {
          bestDistance = distance;
          best = [member objectAtIndex: 0];
        }
    }
  return best;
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
          NSString *regular = [self vtFontOfFamily: [appearance fontName]
                                            weight: 5];
          NSString *bold = [self vtFontOfFamily: [appearance fontName]
                                         weight: 9];
          NSString *size = [NSString stringWithFormat: @"%g",
                                     (double)[appearance fontSize]];

          if (regular != nil)
            {
              [domain setObject: regular forKey: @"NSFont"];
              [domain setObject: size forKey: @"NSFontSize"];
              [domain setObject: size forKey: @"NSLabelFontSize"];
            }
          if (bold != nil && ![bold isEqualToString: regular])
            {
              [domain setObject: bold forKey: @"NSBoldFont"];
            }
        }
      [info setObject: domain forKey: @"GSThemeDomain"];
      _info = [info copy];
    }
  return _info;
}

@end
