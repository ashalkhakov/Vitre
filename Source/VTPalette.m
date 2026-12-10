/* VTPalette.m - the Fluent colours of an appearance

   Copyright (C) 2026 Artyom Shalkhakov

   This library is free software; you can redistribute it and/or
   modify it under the terms of the GNU Lesser General Public
   License as published by the Free Software Foundation; either
   version 2.1 of the License, or (at your option) any later version.
*/

#import <AppKit/AppKit.h>
#import "VTAppearance.h"
#import "VTPalette.h"

typedef struct
{
  const char *name;
  unsigned int dark;
  unsigned int light;
  int highContrast;
} VTToken;

typedef struct
{
  const char *name;
  int darkShade;
  CGFloat darkOpacity;
  int lightShade;
  CGFloat lightOpacity;
  int highContrast;
} VTAccentToken;

typedef struct
{
  const char *name;
  const char *darkEdge;
  const char *lightEdge;
  const char *body;
  int edgeWidth;
  BOOL darkEdgeAtBottom;
  BOOL lightEdgeAtBottom;
} VTElevation;

typedef struct
{
  const char *name;
  const char *states[4];
} VTPart;

#include "VTTokens.inc"

#define VTCount(a) (sizeof(a) / sizeof((a)[0]))

static NSColor *
VTColorFromARGB(unsigned int argb)
{
  return [NSColor colorWithCalibratedRed: ((argb >> 16) & 0xff) / 255.0
                                   green: ((argb >> 8) & 0xff) / 255.0
                                    blue: (argb & 0xff) / 255.0
                                   alpha: ((argb >> 24) & 0xff) / 255.0];
}

/* Where GNUstep's system colours come from. */
typedef struct
{
  NSString *name;
  NSString *token;
} VTSystemColorSource;

static const VTSystemColorSource VTSystemColorSources[] = {
  {@"windowBackgroundColor", @"SolidBackgroundFillColorBase"},
  {@"windowFrameColor", @"SurfaceStrokeColorDefault"},
  {@"windowFrameTextColor", @"TextFillColorPrimary"},
  {@"controlColor", @"ControlFillColorDefault"},
  {@"controlBackgroundColor", @"ControlFillColorInputActive"},
  {@"controlTextColor", @"TextFillColorPrimary"},
  {@"disabledControlTextColor", @"TextFillColorDisabled"},
  {@"controlHighlightColor", @"ControlFillColorSecondary"},
  {@"controlLightHighlightColor", @"ControlFillColorInputActive"},
  {@"controlShadowColor", @"ControlStrokeColorSecondary"},
  {@"controlDarkShadowColor", @"ControlStrongStrokeColorDefault"},
  {@"shadowColor", @"ControlStrongStrokeColorDefault"},
  {@"textColor", @"TextFillColorPrimary"},
  {@"textBackgroundColor", @"ControlFillColorInputActive"},
  {@"labelColor", @"TextFillColorPrimary"},
  {@"secondaryLabelColor", @"TextFillColorSecondary"},
  {@"tertiaryLabelColor", @"TextFillColorTertiary"},
  {@"quaternaryLabelColor", @"TextFillColorDisabled"},
  {@"selectedTextBackgroundColor", @"AccentFillColorSelectedTextBackground"},
  {@"selectedTextColor", @"TextOnAccentFillColorSelectedText"},
  {@"highlightColor", @"AccentFillColorDefault"},
  {@"selectedControlColor", @"AccentFillColorDefault"},
  {@"selectedControlTextColor", @"TextOnAccentFillColorPrimary"},
  {@"alternateSelectedControlColor", @"AccentFillColorDefault"},
  {@"alternateSelectedControlTextColor", @"TextOnAccentFillColorPrimary"},
  {@"secondarySelectedControlColor", @"SubtleFillColorSecondary"},
  {@"keyboardFocusIndicatorColor", @"FocusStrokeColorOuter"},
  {@"gridColor", @"DividerStrokeColorDefault"},
  {@"headerColor", @"SolidBackgroundFillColorBase"},
  {@"headerTextColor", @"TextFillColorSecondary"},
  {@"rowBackgroundColor", @"ControlFillColorInputActive"},
  {@"alternateRowBackgroundColor", @"SubtleFillColorTertiary"},
  {@"scrollBarColor", @"SolidBackgroundFillColorBase"},
  {@"knobColor", @"ControlStrongFillColorDefault"},
  {@"selectedKnobColor", @"TextFillColorSecondary"},
  {@"selectedMenuItemColor", @"SubtleFillColorSecondary"},
  {@"selectedMenuItemTextColor", @"TextFillColorPrimary"},
  {@"toolTipColor", @"SolidBackgroundFillColorQuarternary"},
  {@"toolTipTextColor", @"TextFillColorPrimary"},
};

@implementation VTPalette

+ (VTPalette *) paletteWithAppearance: (VTAppearance *)appearance
{
  return [[[self alloc] initWithAppearance: appearance] autorelease];
}

- (id) init
{
  return [self initWithAppearance: nil];
}

- (id) initWithAppearance: (VTAppearance *)appearance
{
  if ((self = [super init]) != nil)
    {
      if (appearance == nil)
        {
          appearance = [[[VTAppearance alloc] init] autorelease];
        }
      _appearance = [appearance retain];
      _solid = [[NSMutableDictionary alloc] init];
    }
  return self;
}

- (void) dealloc
{
  [_appearance release];
  [_solid release];
  [super dealloc];
}

- (VTAppearance *) appearance
{
  return _appearance;
}

- (NSColor *) highContrastColor: (int)systemColor forToken: (const char *)name
{
  /* WinUI's high contrast templates draw a checked or selected control in
     Highlight and its text in HighlightText, though the accent brushes
     themselves map to Window; Vitre draws through the brushes alone. */
  if (strncmp(name, "AccentFill", 10) == 0)
    {
      systemColor = VTSystemHighlight;
    }
  else if (strncmp(name, "TextOnAccent", 12) == 0
           && strstr(name, "Disabled") == NULL)
    {
      systemColor = VTSystemHighlightText;
    }
  if (systemColor < 0)
    {
      return [NSColor clearColor];
    }
  return [_appearance systemColor: systemColor];
}

- (NSColor *) colorForToken: (NSString *)token
{
  const char *name = [token UTF8String];
  BOOL dark = [_appearance isDark];
  BOOL hc = [_appearance isHighContrast];
  unsigned int i;

  if (name == NULL)
    {
      return nil;
    }
  for (i = 0; i < VTCount(VTTokens); i++)
    {
      if (strcmp(VTTokens[i].name, name) == 0)
        {
          if (hc)
            {
              return [self highContrastColor: VTTokens[i].highContrast
                                    forToken: name];
            }
          return VTColorFromARGB(dark ? VTTokens[i].dark : VTTokens[i].light);
        }
    }
  for (i = 0; i < VTCount(VTAccentTokens); i++)
    {
      if (strcmp(VTAccentTokens[i].name, name) == 0)
        {
          const VTAccentToken *t = &VTAccentTokens[i];
          NSColor *shade;
          CGFloat opacity;

          if (hc)
            {
              return [self highContrastColor: t->highContrast forToken: name];
            }
          shade = [_appearance accentShade: dark ? t->darkShade : t->lightShade];
          opacity = dark ? t->darkOpacity : t->lightOpacity;
          return opacity < 1.0 ? [shade colorWithAlphaComponent: opacity] : shade;
        }
    }
  if (strncmp(name, "SystemAccentColor", 17) == 0)
    {
      static const char *shades[] = {
        "Light3", "Light2", "Light1", "", "Dark1", "Dark2", "Dark3"
      };

      for (i = 0; i < VTCount(shades); i++)
        {
          if (strcmp(name + 17, shades[i]) == 0)
            {
              return hc ? [_appearance systemColor: VTSystemHighlight]
                        : [_appearance accentShade: i];
            }
        }
    }
  return nil;
}

- (NSString *) tokenForPart: (NSString *)part state: (VTControlState)state
{
  const char *name = [part UTF8String];
  unsigned int i;

  if (name == NULL || (int)state < VTStateRest || state > VTStateDisabled)
    {
      return nil;
    }
  for (i = 0; i < VTCount(VTParts); i++)
    {
      if (strcmp(VTParts[i].name, name) == 0)
        {
          return [NSString stringWithUTF8String: VTParts[i].states[state]];
        }
    }
  return nil;
}

- (BOOL) isElevationBorder: (NSString *)token
                    border: (VTElevationBorder *)border
{
  const char *name = [token UTF8String];
  unsigned int i;

  if (name == NULL)
    {
      return NO;
    }
  for (i = 0; i < VTCount(VTElevations); i++)
    {
      const VTElevation *e = &VTElevations[i];

      if (strcmp(e->name, name) == 0)
        {
          if (border != NULL)
            {
              border->edge = [self colorForToken:
                                     [NSString stringWithUTF8String:
                                       [_appearance isDark] ? e->darkEdge
                                                            : e->lightEdge]];
              border->body = [self colorForToken:
                                     [NSString stringWithUTF8String: e->body]];
              border->edgeWidth = e->edgeWidth;
              border->edgeAtBottom = [_appearance isDark]
                ? e->darkEdgeAtBottom : e->lightEdgeAtBottom;
            }
          return YES;
        }
    }
  return NO;
}

- (NSColor *) colorForPart: (NSString *)part state: (VTControlState)state
{
  NSString *token = [self tokenForPart: part state: state];
  VTElevationBorder border;

  if (token == nil)
    {
      return nil;
    }
  if ([self isElevationBorder: token border: &border])
    {
      return border.body;
    }
  return [self colorForToken: token];
}

- (NSColor *) solidColorForToken: (NSString *)token
{
  NSColor *solid = [_solid objectForKey: token];

  if (solid == nil)
    {
      NSColor *color = [self colorForToken: token];
      NSColor *base;
      CGFloat r, g, b, a, br, bg, bb, ba;

      if (color == nil)
        {
          return nil;
        }
      color = [color colorUsingColorSpaceName: NSCalibratedRGBColorSpace];
      [color getRed: &r green: &g blue: &b alpha: &a];
      if (a >= 1.0)
        {
          solid = color;
        }
      else
        {
          base = [[self colorForToken: @"SolidBackgroundFillColorBase"]
                   colorUsingColorSpaceName: NSCalibratedRGBColorSpace];
          [base getRed: &br green: &bg blue: &bb alpha: &ba];
          solid = [NSColor colorWithCalibratedRed: r * a + br * (1 - a)
                                            green: g * a + bg * (1 - a)
                                             blue: b * a + bb * (1 - a)
                                            alpha: 1.0];
        }
      [_solid setObject: solid forKey: token];
    }
  return solid;
}

- (NSColorList *) systemColorList
{
  NSColorList *list = [[NSColorList alloc] initWithName: @"System"
                                               fromFile: nil];
  unsigned int i;

  for (i = 0; i < VTCount(VTSystemColorSources); i++)
    {
      [list setColor: [self solidColorForToken: VTSystemColorSources[i].token]
              forKey: VTSystemColorSources[i].name];
    }
  return [list autorelease];
}

@end
