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

/* The states WinUI's control templates have a brush for: rest,
   PointerOver, Pressed, Disabled. */
typedef enum
{
  VTStateRest = 0,
  VTStateHover,
  VTStatePressed,
  VTStateDisabled
} VTControlState;

/* A text control is never pressed: WinUI gives it a Focused state in that
   place. */
#define VTStateFocused VTStatePressed

/* An elevation border (ControlElevationBorder and the like): an edge at
   the top or bottom in one colour, edgeWidth pixels deep, the rest of the
   outline in another. */
typedef struct
{
  NSColor *edge;
  NSColor *body;
  CGFloat edgeWidth;
  BOOL edgeAtBottom;
} VTElevationBorder;

/* WinUI 3's colour tokens (Common_themeresources_any.xaml of
   microsoft-ui-xaml) for one appearance: the light or dark value, the
   accent's shade, or in high contrast the system colour WinUI maps it to.
   Tokens are named as WinUI names them, without "Brush":
   "TextFillColorPrimary", "ControlFillColorDefault", "AccentFillColorDefault";
   the accent's shades are "SystemAccentColor", "SystemAccentColorLight1"
   and the rest. */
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

/* The brush a part of a control (WinUI's names: "ButtonBackground",
   "CheckBoxCheckBackgroundFillChecked") takes in a state: a token, or an
   elevation border's name; nil for an unknown part. */
- (NSString *) tokenForPart: (NSString *)part state: (VTControlState)state;

/* The colour of a part in a state; an elevation border answers its body's
   colour. */
- (NSColor *) colorForPart: (NSString *)part state: (VTControlState)state;

/* Whether token names an elevation border, and if so its colours. */
- (BOOL) isElevationBorder: (NSString *)token
                    border: (VTElevationBorder *)border;

/* GNUstep's system colours (NSColor's controlColor, textColor and the
   rest) named "System", as GSTheme's -colors returns them. */
- (NSColorList *) systemColorList;

@end

#endif
