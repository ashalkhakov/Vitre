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
   CheckBox, RadioButton, TextBox, ComboBox, NumberBox's spin buttons,
   Slider, ProgressBar, ProgressRing, the focus visual) into the focused view, each in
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

/* A text box (TextBox's template): its fill and border, the accent line
   along its bottom while it has the focus (VTStateFocused). */
- (void) drawTextFieldInRect: (NSRect)rect state: (VTControlState)state;

/* A border that is not a control's own (NSBox's, a scroll view's): a line,
   or a rounded one for a bezel or a groove. */
- (void) drawBorderInRect: (NSRect)rect rounded: (BOOL)rounded;

/* The chevron WinUI draws in combo boxes and spin buttons, pointing at
   edge as seen on screen (NSMaxYEdge up), centred in rect. */
- (void) drawChevronInRect: (NSRect)rect
                  pointing: (NSRectEdge)edge
                     color: (NSColor *)color;

/* A stepper: two spin buttons, up over down, in one body. */
- (void) drawStepperInRect: (NSRect)rect
                    upRect: (NSRect)upRect
                  downRect: (NSRect)downRect
                   upState: (VTControlState)upState
                 downState: (VTControlState)downState;

/* A slider's track along the long side of rect, filled with the value's
   colour from its minimum (the left, or the bottom) to value, a position
   along the same axis as the track. */
- (void) drawSliderTrackInRect: (NSRect)rect
                       toValue: (CGFloat)value
                         state: (VTControlState)state;

/* A slider's thumb, centred in rect. */
- (void) drawSliderThumbInRect: (NSRect)rect state: (VTControlState)state;

/* A determinate progress bar along the long side of rect, fraction (0 to
   1) of the way. */
- (void) drawProgressBarInRect: (NSRect)rect fraction: (CGFloat)fraction;

/* An indeterminate progress bar at phase (0 to 1) of its sweep. */
- (void) drawIndeterminateProgressBarInRect: (NSRect)rect
                                      phase: (CGFloat)phase;

/* A progress ring centred in rect: fraction of the circle from the top,
   or, when indeterminate, an arc turned phase (0 to 1) of the way. */
- (void) drawProgressRingInRect: (NSRect)rect
                       fraction: (CGFloat)fraction
                  indeterminate: (BOOL)indeterminate
                          phase: (CGFloat)phase;

@end

#endif
