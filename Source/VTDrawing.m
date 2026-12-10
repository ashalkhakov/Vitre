/* VTDrawing.m - Fluent's shapes, in a palette's colours

   Copyright (C) 2026 Artyom Shalkhakov

   This library is free software; you can redistribute it and/or
   modify it under the terms of the GNU Lesser General Public
   License as published by the Free Software Foundation; either
   version 2.1 of the License, or (at your option) any later version.
*/

#import "VTDrawing.h"

/* WinUI draws a check box and a radio button 20 pixels wide; their glyphs
   are placed on that grid and scaled with the box. */
#define VTGlyphGrid 20.0

static BOOL
VTFlipped(void)
{
  NSView *view = [NSView focusView];

  return view != nil && [view isFlipped];
}

/* The one-pixel band along the visual top or bottom of rect. */
static NSRect
VTEdgeBand(NSRect rect, BOOL bottom)
{
  BOOL atMaxY = (bottom == VTFlipped());

  return NSMakeRect(NSMinX(rect),
                    atMaxY ? NSMaxY(rect) - 1.0 : NSMinY(rect),
                    NSWidth(rect), 1.0);
}

/* A point given on the glyph grid (y downward from the top) of box. */
static NSPoint
VTGridPoint(NSRect box, CGFloat x, CGFloat y)
{
  CGFloat scale = NSWidth(box) / VTGlyphGrid;

  return NSMakePoint(NSMinX(box) + x * scale,
                     VTFlipped() ? NSMinY(box) + y * scale
                                 : NSMaxY(box) - y * scale);
}

static NSRect
VTCenteredSquare(NSRect rect)
{
  CGFloat side = floor(MIN(NSWidth(rect), NSHeight(rect)));

  return NSMakeRect(floor(NSMidX(rect) - side / 2),
                    floor(NSMidY(rect) - side / 2), side, side);
}

@implementation VTDrawing

- (id) initWithPalette: (VTPalette *)palette
{
  if ((self = [super init]) != nil)
    {
      _palette = [palette retain];
    }
  return self;
}

- (void) dealloc
{
  [_palette release];
  [super dealloc];
}

- (VTPalette *) palette
{
  return _palette;
}

/* Strokes path, the outline of rect, in the brush token names: an
   elevation border or a plain colour. */
- (void) strokePath: (NSBezierPath *)path
             inRect: (NSRect)rect
              token: (NSString *)token
{
  VTElevationBorder border;

  if ([_palette isElevationBorder: token border: &border])
    {
      [border.body set];
      [path stroke];
      [NSGraphicsContext saveGraphicsState];
      [NSBezierPath clipRect: VTEdgeBand(rect, border.edgeAtBottom)];
      [border.edge set];
      [path stroke];
      [NSGraphicsContext restoreGraphicsState];
    }
  else
    {
      NSColor *color = [_palette colorForToken: token];

      if (color != nil)
        {
          [color set];
          [path stroke];
        }
    }
}

- (void) drawButtonInRect: (NSRect)rect
                   accent: (BOOL)accent
                    state: (VTControlState)state
{
  NSString *prefix = accent ? @"AccentButton" : @"Button";
  NSRect outline = NSInsetRect(rect, 0.5, 0.5);
  NSBezierPath *path;

  if (NSWidth(rect) < 2 || NSHeight(rect) < 2)
    {
      return;
    }
  path = [NSBezierPath bezierPathWithRoundedRect: outline
                                         xRadius: VTControlCornerRadius
                                         yRadius: VTControlCornerRadius];
  [path setLineWidth: 1.0];
  [[_palette colorForPart: [prefix stringByAppendingString: @"Background"]
                    state: state] set];
  [path fill];
  [self strokePath: path
            inRect: rect
             token: [_palette tokenForPart:
                                [prefix stringByAppendingString: @"BorderBrush"]
                                     state: state]];
}

- (NSColor *) buttonTextColorAccent: (BOOL)accent
                              state: (VTControlState)state
{
  return [_palette colorForPart: accent ? @"AccentButtonForeground"
                                        : @"ButtonForeground"
                          state: state];
}

- (void) drawCheckBoxInRect: (NSRect)rect
                      value: (VTControlValue)value
                      state: (VTControlState)state
{
  NSRect box = VTCenteredSquare(rect);
  CGFloat scale = NSWidth(box) / VTGlyphGrid;
  CGFloat radius = MAX(2.0, VTControlCornerRadius * scale);
  NSString *which;
  NSBezierPath *path;

  if (NSWidth(box) < 4)
    {
      return;
    }
  which = value == VTValueOn ? @"Checked"
    : value == VTValueMixed ? @"Indeterminate" : @"Unchecked";
  path = [NSBezierPath bezierPathWithRoundedRect: NSInsetRect(box, 0.5, 0.5)
                                         xRadius: radius
                                         yRadius: radius];
  [path setLineWidth: 1.0];
  [[_palette colorForPart: [@"CheckBoxCheckBackgroundFill"
                             stringByAppendingString: which]
                    state: state] set];
  [path fill];
  [self strokePath: path
            inRect: box
             token: [_palette tokenForPart: [@"CheckBoxCheckBackgroundStroke"
                                              stringByAppendingString: which]
                                     state: state]];
  if (value == VTValueOff)
    {
      return;
    }

  [[_palette colorForPart: [@"CheckBoxCheckGlyphForeground"
                             stringByAppendingString: which]
                    state: state] set];
  path = [NSBezierPath bezierPath];
  if (value == VTValueOn)
    {
      [path moveToPoint: VTGridPoint(box, 5.5, 10.5)];
      [path lineToPoint: VTGridPoint(box, 8.5, 13.5)];
      [path lineToPoint: VTGridPoint(box, 14.5, 7.0)];
      [path setLineWidth: MAX(1.0, 1.4 * scale)];
      [path setLineCapStyle: NSRoundLineCapStyle];
      [path setLineJoinStyle: NSRoundLineJoinStyle];
      [path stroke];
    }
  else
    {
      [path moveToPoint: VTGridPoint(box, 6.0, 10.0)];
      [path lineToPoint: VTGridPoint(box, 14.0, 10.0)];
      [path setLineWidth: MAX(1.0, 1.4 * scale)];
      [path setLineCapStyle: NSRoundLineCapStyle];
      [path stroke];
    }
}

- (void) drawRadioButtonInRect: (NSRect)rect
                            on: (BOOL)on
                         state: (VTControlState)state
{
  NSRect box = VTCenteredSquare(rect);
  CGFloat scale = NSWidth(box) / VTGlyphGrid;
  NSBezierPath *path;

  if (NSWidth(box) < 4)
    {
      return;
    }
  path = [NSBezierPath bezierPathWithOvalInRect: NSInsetRect(box, 0.5, 0.5)];
  [path setLineWidth: 1.0];
  [[_palette colorForPart: on ? @"RadioButtonOuterEllipseCheckedFill"
                              : @"RadioButtonOuterEllipseFill"
                    state: state] set];
  [path fill];
  [self strokePath: path
            inRect: box
             token: [_palette tokenForPart:
                                on ? @"RadioButtonOuterEllipseCheckedStroke"
                                   : @"RadioButtonOuterEllipseStroke"
                                     state: state]];
  if (on)
    {
      /* WinUI's glyph: 12 at rest, 14 under the pointer, 10 pressed. */
      CGFloat glyph = state == VTStateHover ? 14.0
        : state == VTStatePressed ? 10.0 : 12.0;
      CGFloat side = glyph * scale;
      NSRect dot = NSMakeRect(NSMidX(box) - side / 2, NSMidY(box) - side / 2,
                              side, side);

      path = [NSBezierPath bezierPathWithOvalInRect: dot];
      [path setLineWidth: 1.0];
      [[_palette colorForPart: @"RadioButtonCheckGlyphFill" state: state] set];
      [path fill];
      [self strokePath: path
                inRect: dot
                 token: [_palette tokenForPart:
                                    @"RadioButtonCheckGlyphStrokeChecked"
                                         state: state]];
    }
}

- (void) drawFocusRingInRect: (NSRect)rect radius: (CGFloat)radius
{
  NSBezierPath *outer, *inner;

  if (NSWidth(rect) < 6 || NSHeight(rect) < 6)
    {
      return;
    }
  outer = [NSBezierPath bezierPathWithRoundedRect: NSInsetRect(rect, 1.0, 1.0)
                                          xRadius: radius
                                          yRadius: radius];
  [outer setLineWidth: 2.0];
  [[_palette colorForToken: @"FocusStrokeColorOuter"] set];
  [outer stroke];
  inner = [NSBezierPath bezierPathWithRoundedRect: NSInsetRect(rect, 2.5, 2.5)
                                          xRadius: MAX(0, radius - 1.5)
                                          yRadius: MAX(0, radius - 1.5)];
  [inner setLineWidth: 1.0];
  [[_palette colorForToken: @"FocusStrokeColorInner"] set];
  [inner stroke];
}

@end
