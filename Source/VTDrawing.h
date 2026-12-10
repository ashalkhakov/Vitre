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
   Slider, ProgressBar, ProgressRing, ScrollBar, ListViewItem, the column
   headers, cards, SelectorBar, the focus visual) into the focused view, each in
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

/* A scroll bar's thumb across the middle of rect: WinUI's thin line while
   the pointer is away, its full thumb (expanded) under the pointer. */
- (void) drawScrollerThumbInRect: (NSRect)rect
                        expanded: (BOOL)expanded
                           state: (VTControlState)state;

/* A scroll bar's arrow button, its triangle pointing at edge as seen on
   screen. */
- (void) drawScrollerArrowInRect: (NSRect)rect
                        pointing: (NSRectEdge)edge
                           state: (VTControlState)state;

/* A list's or a tree's selected item (ListViewItem's, TreeViewItem's):
   its rounded fill and the accent pill at its start. */
- (void) drawListSelectionInRect: (NSRect)rect state: (VTControlState)state;

/* A grid's selected row (the toolkit DataGrid's): the accent at
   ListAccentLowOpacity, rounded as a list item is. */
- (void) drawGridSelectionInRect: (NSRect)rect state: (VTControlState)state;

/* The accent pill that marks a selection (a list's, a selector bar's),
   filling rect. */
- (void) drawSelectionIndicatorInRect: (NSRect)rect disabled: (BOOL)disabled;

/* A column header: its fill, the divider under it, and with separator the
   line at its end. */
- (void) drawColumnHeaderInRect: (NSRect)rect
                      separator: (BOOL)separator
                          state: (VTControlState)state;

/* A card (a group of controls): its fill and outline, the outline left
   open where hole is (a title on it). */
- (void) drawCardInRect: (NSRect)rect hole: (NSRect)hole;

/* A one-pixel divider along the long side of rect, across its middle. */
- (void) drawSeparatorInRect: (NSRect)rect;

/* One segment of a segmented control: the control's trough, rounded at
   the ends it has, and the selected segment raised on it with its pill. */
- (void) drawSegmentInRect: (NSRect)rect
               roundedLeft: (BOOL)roundedLeft
              roundedRight: (BOOL)roundedRight
                  selected: (BOOL)selected
                     state: (VTControlState)state;

/* A progress ring centred in rect: fraction of the circle from the top,
   or, when indeterminate, an arc turned phase (0 to 1) of the way. */
- (void) drawProgressRingInRect: (NSRect)rect
                       fraction: (CGFloat)fraction
                  indeterminate: (BOOL)indeterminate
                          phase: (CGFloat)phase;

@end

#endif
