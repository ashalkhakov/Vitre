/* VTDrawing.h - Fluent's shapes, in a palette's colours

   Copyright (C) 2026 Artyom Shalkhakov

   This library is free software; you can redistribute it and/or
   modify it under the terms of the GNU Lesser General Public
   License as published by the Free Software Foundation; either
   version 2.1 of the License, or (at your option) any later version.
*/

#ifndef VTDrawing_h
#define VTDrawing_h

#import <AppKit/AppKit.h>

#import "VTPalette.h"

typedef enum
{
  VTValueOff = 0,
  VTValueOn,
  VTValueMixed
} VTControlValue;

/* WinUI's ControlCornerRadius and OverlayCornerRadius. */
#define VTControlCornerRadius 4.0
#define VTOverlayCornerRadius 8.0

/* Draws the parts of Fluent's controls (WinUI 3's templates: Button,
   CheckBox, RadioButton, the focus visual) into the focused view, each in
   the colours of its palette. A rectangle is the part's own: the caller
   decides where it goes. */
@interface VTDrawing : NSObject
{
  VTPalette *_palette;
}

- (id) initWithPalette: (VTPalette *)palette;
- (VTPalette *) palette;

/* A button's body: the accent button (the default one) or a standard
   one. */
- (void) drawButtonInRect: (NSRect)rect
                   accent: (BOOL)accent
                    state: (VTControlState)state;

/* The colour of a button's title. */
- (NSColor *) buttonTextColorAccent: (BOOL)accent
                              state: (VTControlState)state;

- (void) drawCheckBoxInRect: (NSRect)rect
                      value: (VTControlValue)value
                      state: (VTControlState)state;

- (void) drawRadioButtonInRect: (NSRect)rect
                            on: (BOOL)on
                         state: (VTControlState)state;

/* The keyboard focus visual: a two-pixel outer and a one-pixel inner
   stroke, inside rect. */
- (void) drawFocusRingInRect: (NSRect)rect radius: (CGFloat)radius;

@end

#endif
