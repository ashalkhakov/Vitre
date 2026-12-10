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

/* The band width pixels deep along the visual top or bottom of rect. */
static NSRect
VTEdgeBand(NSRect rect, BOOL bottom, CGFloat width)
{
  BOOL atMaxY = (bottom == VTFlipped());

  return NSMakeRect(NSMinX(rect),
                    atMaxY ? NSMaxY(rect) - width : NSMinY(rect),
                    NSWidth(rect), width);
}

/* center moved dx to the right and dy down, as seen on screen. */
static NSPoint
VTOffset(NSPoint center, CGFloat dx, CGFloat dy)
{
  return NSMakePoint(center.x + dx, VTFlipped() ? center.y + dy
                                                : center.y - dy);
}

static NSBezierPath *
VTRoundedPath(NSRect rect, CGFloat radius)
{
  radius = MIN(radius, MIN(NSWidth(rect), NSHeight(rect)) / 2);
  return [NSBezierPath bezierPathWithRoundedRect: rect
                                         xRadius: radius
                                         yRadius: radius];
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
      NSRect band = VTEdgeBand(rect, border.edgeAtBottom, border.edgeWidth);

      [border.body set];
      [path stroke];
      [NSGraphicsContext saveGraphicsState];
      [NSBezierPath clipRect: band];
      [border.edge set];
      [path stroke];
      if (border.edgeWidth > 1)
        {
          [path addClip];
          NSRectFillUsingOperation(band, NSCompositeSourceOver);
        }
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

- (void) drawTextFieldInRect: (NSRect)rect state: (VTControlState)state
{
  NSBezierPath *path;

  if (NSWidth(rect) < 2 || NSHeight(rect) < 2)
    {
      return;
    }
  path = VTRoundedPath(NSInsetRect(rect, 0.5, 0.5), VTControlCornerRadius);
  [path setLineWidth: 1.0];
  [[_palette colorForPart: @"TextControlBackground" state: state] set];
  [path fill];
  [self strokePath: path
            inRect: rect
             token: [_palette tokenForPart: @"TextControlBorderBrush"
                                     state: state]];
}

- (void) drawBorderInRect: (NSRect)rect rounded: (BOOL)rounded
{
  NSBezierPath *path;

  if (NSWidth(rect) < 2 || NSHeight(rect) < 2)
    {
      return;
    }
  if (rounded)
    {
      path = VTRoundedPath(NSInsetRect(rect, 0.5, 0.5), VTControlCornerRadius);
    }
  else
    {
      path = [NSBezierPath bezierPathWithRect: NSInsetRect(rect, 0.5, 0.5)];
    }
  [path setLineWidth: 1.0];
  [[_palette colorForToken: @"SurfaceStrokeColorDefault"] set];
  [path stroke];
}

- (void) drawChevronInRect: (NSRect)rect
                  pointing: (NSRectEdge)edge
                     color: (NSColor *)color
{
  /* WinUI's chevron glyph at 12 pixels: 8 across, 4 deep. */
  CGFloat half = floor(MIN(8.0, MIN(NSWidth(rect), NSHeight(rect)) - 2) / 2);
  NSPoint c = NSMakePoint(floor(NSMidX(rect)) + 0.5,
                          floor(NSMidY(rect)) + 0.5);
  CGFloat depth = half / 2;
  NSBezierPath *path = [NSBezierPath bezierPath];

  if (half < 2)
    {
      return;
    }
  switch (edge)
    {
      case NSMaxYEdge:
        [path moveToPoint: VTOffset(c, -half, depth)];
        [path lineToPoint: VTOffset(c, 0, -depth)];
        [path lineToPoint: VTOffset(c, half, depth)];
        break;
      case NSMinXEdge:
        [path moveToPoint: VTOffset(c, depth, -half)];
        [path lineToPoint: VTOffset(c, -depth, 0)];
        [path lineToPoint: VTOffset(c, depth, half)];
        break;
      case NSMaxXEdge:
        [path moveToPoint: VTOffset(c, -depth, -half)];
        [path lineToPoint: VTOffset(c, depth, 0)];
        [path lineToPoint: VTOffset(c, -depth, half)];
        break;
      default:
        [path moveToPoint: VTOffset(c, -half, -depth)];
        [path lineToPoint: VTOffset(c, 0, depth)];
        [path lineToPoint: VTOffset(c, half, -depth)];
        break;
    }
  [path setLineWidth: 1.0];
  [path setLineCapStyle: NSRoundLineCapStyle];
  [path setLineJoinStyle: NSRoundLineJoinStyle];
  [color set];
  [path stroke];
}

/* The colour of a spin button's or a combo box's chevron. */
- (NSColor *) glyphColorForState: (VTControlState)state
{
  return [_palette colorForToken:
                     state == VTStateDisabled ? @"TextFillColorDisabled"
                     : state == VTStatePressed ? @"TextFillColorTertiary"
                     : @"TextFillColorSecondary"];
}

- (void) drawStepperInRect: (NSRect)rect
                    upRect: (NSRect)upRect
                  downRect: (NSRect)downRect
                   upState: (VTControlState)upState
                 downState: (VTControlState)downState
{
  VTControlState bodyState = upState == VTStateDisabled
    ? VTStateDisabled : VTStateRest;
  NSBezierPath *path;
  int i;

  if (NSWidth(rect) < 6 || NSHeight(rect) < 6)
    {
      return;
    }
  [self drawButtonInRect: rect accent: NO state: bodyState];
  path = VTRoundedPath(NSInsetRect(rect, 1, 1), VTControlCornerRadius - 1);
  for (i = 0; i < 2; i++)
    {
      NSRect half = i == 0 ? upRect : downRect;
      VTControlState state = i == 0 ? upState : downState;

      if (state == VTStateHover || state == VTStatePressed)
        {
          [NSGraphicsContext saveGraphicsState];
          [path addClip];
          [[_palette colorForPart: @"ButtonBackground" state: state] set];
          NSRectFillUsingOperation(NSIntersectionRect(half, rect),
                                   NSCompositeSourceOver);
          [NSGraphicsContext restoreGraphicsState];
        }
      [self drawChevronInRect: half
                     pointing: i == 0 ? NSMaxYEdge : NSMinYEdge
                        color: [self glyphColorForState: state]];
    }
}

- (void) drawSliderTrackInRect: (NSRect)rect
                       toValue: (CGFloat)value
                         state: (VTControlState)state
{
  BOOL horizontal = NSWidth(rect) >= NSHeight(rect);
  /* WinUI's track is 4 pixels thick. */
  CGFloat thickness = 4.0;
  NSRect track, filled;

  if (horizontal)
    {
      track = NSMakeRect(NSMinX(rect),
                         floor(NSMidY(rect) - thickness / 2),
                         NSWidth(rect), thickness);
      filled = track;
      filled.size.width = MAX(0, MIN(value, NSMaxX(rect)) - NSMinX(rect));
    }
  else
    {
      track = NSMakeRect(floor(NSMidX(rect) - thickness / 2),
                         NSMinY(rect), thickness, NSHeight(rect));
      filled = track;
      if (VTFlipped())
        {
          filled.origin.y = MAX(NSMinY(rect), value);
          filled.size.height = MAX(0, NSMaxY(rect) - NSMinY(filled));
        }
      else
        {
          filled.size.height = MAX(0, MIN(value, NSMaxY(rect)) - NSMinY(rect));
        }
    }
  [[_palette colorForPart: @"SliderTrackFill" state: state] set];
  [VTRoundedPath(track, thickness / 2) fill];
  if (NSWidth(filled) > 0 && NSHeight(filled) > 0)
    {
      [[_palette colorForPart: @"SliderTrackValueFill" state: state] set];
      [VTRoundedPath(filled, thickness / 2) fill];
    }
}

- (void) drawSliderThumbInRect: (NSRect)rect state: (VTControlState)state
{
  /* WinUI's thumb is 20 across; its accent dot is 12 at rest, 14 under
     the pointer and 10 pressed, as a radio button's. */
  NSRect box = VTCenteredSquare(rect);
  CGFloat side = MIN(20.0, NSWidth(box));
  CGFloat scale = side / 20.0;
  CGFloat dotSide = (state == VTStateHover ? 14.0
                     : state == VTStatePressed ? 10.0 : 12.0) * scale;
  NSRect circle = NSMakeRect(NSMidX(box) - side / 2, NSMidY(box) - side / 2,
                             side, side);
  NSBezierPath *path;

  if (side < 6)
    {
      return;
    }
  path = [NSBezierPath bezierPathWithOvalInRect:
                         NSInsetRect(circle, 0.5, 0.5)];
  [path setLineWidth: 1.0];
  [[_palette colorForToken: @"ControlSolidFillColorDefault"] set];
  [path fill];
  [self strokePath: path inRect: circle token: @"CircleElevationBorder"];
  path = [NSBezierPath bezierPathWithOvalInRect:
                         NSMakeRect(NSMidX(circle) - dotSide / 2,
                                    NSMidY(circle) - dotSide / 2,
                                    dotSide, dotSide)];
  [[_palette colorForPart: @"SliderThumbBackground" state: state] set];
  [path fill];
}

/* The bar of a progress bar: its long side's line, 3 pixels thick across
   the middle of rect. */
static NSRect
VTProgressBand(NSRect rect, CGFloat thickness)
{
  if (NSWidth(rect) >= NSHeight(rect))
    {
      return NSMakeRect(NSMinX(rect), floor(NSMidY(rect) - thickness / 2),
                        NSWidth(rect), thickness);
    }
  return NSMakeRect(floor(NSMidX(rect) - thickness / 2), NSMinY(rect),
                    thickness, NSHeight(rect));
}

/* The part of band from start to end (fractions of its length, from the
   left or the bottom). */
static NSRect
VTProgressPart(NSRect band, CGFloat start, CGFloat end)
{
  BOOL horizontal = NSWidth(band) >= NSHeight(band);
  CGFloat length = horizontal ? NSWidth(band) : NSHeight(band);
  CGFloat from = MAX(0, start) * length, to = MIN(1, end) * length;

  if (to <= from)
    {
      return NSZeroRect;
    }
  if (horizontal)
    {
      return NSMakeRect(NSMinX(band) + from, NSMinY(band), to - from,
                        NSHeight(band));
    }
  if (VTFlipped())
    {
      return NSMakeRect(NSMinX(band), NSMaxY(band) - to, NSWidth(band),
                        to - from);
    }
  return NSMakeRect(NSMinX(band), NSMinY(band) + from, NSWidth(band),
                    to - from);
}

- (void) drawProgressTrackInRect: (NSRect)rect
{
  [[_palette colorForToken: @"ControlStrongStrokeColorDefault"] set];
  NSRectFillUsingOperation(VTProgressBand(rect, 1.0), NSCompositeSourceOver);
}

- (void) drawProgressPart: (NSRect)part
{
  if (NSWidth(part) > 0 && NSHeight(part) > 0)
    {
      [[_palette colorForToken: @"AccentFillColorDefault"] set];
      [VTRoundedPath(part, 1.5) fill];
    }
}

- (void) drawProgressBarInRect: (NSRect)rect fraction: (CGFloat)fraction
{
  [self drawProgressTrackInRect: rect];
  [self drawProgressPart: VTProgressPart(VTProgressBand(rect, 3.0), 0,
                                         fraction)];
}

- (void) drawIndeterminateProgressBarInRect: (NSRect)rect
                                      phase: (CGFloat)phase
{
  /* A segment 40% of the bar long sweeps from before its start to past its
     end. */
  CGFloat start = phase * 1.4 - 0.4;

  [self drawProgressTrackInRect: rect];
  [self drawProgressPart: VTProgressPart(VTProgressBand(rect, 3.0), start,
                                         start + 0.4)];
}

- (void) drawProgressRingInRect: (NSRect)rect
                       fraction: (CGFloat)fraction
                  indeterminate: (BOOL)indeterminate
                          phase: (CGFloat)phase
{
  NSRect box = VTCenteredSquare(rect);
  /* WinUI's ring is 32 across, 4 thick. */
  CGFloat thickness = MAX(1.5, NSWidth(box) / 8);
  CGFloat radius = (NSWidth(box) - thickness) / 2;
  NSPoint center = NSMakePoint(NSMidX(box), NSMidY(box));
  BOOL flipped = VTFlipped();
  CGFloat top = flipped ? 270 : 90;
  CGFloat start, sweep;
  NSBezierPath *path;

  if (radius < 2)
    {
      return;
    }
  if (indeterminate)
    {
      start = phase * 360;
      sweep = 100;
    }
  else
    {
      start = 0;
      sweep = MAX(0, MIN(1, fraction)) * 360;
      if (sweep <= 0)
        {
          return;
        }
    }
  /* Clockwise on screen from the top. */
  path = [NSBezierPath bezierPath];
  if (flipped)
    {
      [path appendBezierPathWithArcWithCenter: center
                                       radius: radius
                                   startAngle: top + start
                                     endAngle: top + start + sweep
                                    clockwise: NO];
    }
  else
    {
      [path appendBezierPathWithArcWithCenter: center
                                       radius: radius
                                   startAngle: top - start
                                     endAngle: top - start - sweep
                                    clockwise: YES];
    }
  [path setLineWidth: thickness];
  [path setLineCapStyle: NSRoundLineCapStyle];
  [[_palette colorForToken: @"AccentFillColorDefault"] set];
  [path stroke];
}

- (void) drawScrollerThumbInRect: (NSRect)rect
                        expanded: (BOOL)expanded
                           state: (VTControlState)state
{
  /* WinUI's thumb is 6 thick with a radius of 3; collapsed, a line of 2. */
  CGFloat thickness = expanded ? 6.0 : 2.0;
  BOOL horizontal = NSWidth(rect) > NSHeight(rect);
  NSRect thumb;

  if (horizontal)
    {
      thumb = NSMakeRect(NSMinX(rect) + 2, floor(NSMidY(rect) - thickness / 2),
                         NSWidth(rect) - 4, thickness);
    }
  else
    {
      thumb = NSMakeRect(floor(NSMidX(rect) - thickness / 2), NSMinY(rect) + 2,
                         thickness, NSHeight(rect) - 4);
    }
  if (NSWidth(thumb) <= 0 || NSHeight(thumb) <= 0)
    {
      return;
    }
  [[_palette colorForPart: @"ScrollBarThumbFill" state: state] set];
  [VTRoundedPath(thumb, thickness / 2) fill];
}

- (void) drawScrollerArrowInRect: (NSRect)rect
                        pointing: (NSRectEdge)edge
                           state: (VTControlState)state
{
  /* WinUI's arrow glyph is 8 pixels, 0.875 of it pressed. */
  CGFloat half = (state == VTStatePressed ? 3.5 : 4.0);
  CGFloat depth = half * 0.75;
  NSPoint c = NSMakePoint(NSMidX(rect), NSMidY(rect));
  NSColor *background;
  NSBezierPath *path = [NSBezierPath bezierPath];

  background = [_palette colorForPart: @"ScrollBarButtonBackground"
                                state: state];
  if (background != nil)
    {
      [background set];
      [VTRoundedPath(NSInsetRect(rect, 1, 1), VTControlCornerRadius) fill];
    }
  switch (edge)
    {
      case NSMaxYEdge:
        [path moveToPoint: VTOffset(c, -half, depth / 2)];
        [path lineToPoint: VTOffset(c, half, depth / 2)];
        [path lineToPoint: VTOffset(c, 0, -depth / 2)];
        break;
      case NSMinXEdge:
        [path moveToPoint: VTOffset(c, depth / 2, -half)];
        [path lineToPoint: VTOffset(c, depth / 2, half)];
        [path lineToPoint: VTOffset(c, -depth / 2, 0)];
        break;
      case NSMaxXEdge:
        [path moveToPoint: VTOffset(c, -depth / 2, -half)];
        [path lineToPoint: VTOffset(c, -depth / 2, half)];
        [path lineToPoint: VTOffset(c, depth / 2, 0)];
        break;
      default:
        [path moveToPoint: VTOffset(c, -half, -depth / 2)];
        [path lineToPoint: VTOffset(c, half, -depth / 2)];
        [path lineToPoint: VTOffset(c, 0, depth / 2)];
        break;
    }
  [path closePath];
  [[_palette colorForPart: @"ScrollBarButtonArrowForeground" state: state]
    set];
  [path fill];
}

- (void) drawSelectionIndicatorInRect: (NSRect)rect disabled: (BOOL)disabled
{
  if (NSWidth(rect) <= 0 || NSHeight(rect) <= 0)
    {
      return;
    }
  [[_palette colorForToken: disabled ? @"AccentFillColorDisabled"
                                     : @"AccentFillColorDefault"] set];
  [VTRoundedPath(rect, 1.5) fill];
}

- (void) drawListSelectionInRect: (NSRect)rect state: (VTControlState)state
{
  NSRect item = NSInsetRect(rect, 2, 1);
  /* WinUI's pill: 3 wide, 16 high on a 40-pixel item, centred. */
  CGFloat height = MIN(16.0, MAX(4.0, NSHeight(item) - 8));

  if (NSWidth(item) < 4 || NSHeight(item) < 2)
    {
      return;
    }
  [[_palette colorForPart: @"ListViewItemBackgroundSelected" state: state]
    set];
  [VTRoundedPath(item, VTControlCornerRadius) fill];
  [self drawSelectionIndicatorInRect:
          NSMakeRect(NSMinX(item), floor(NSMidY(item) - height / 2),
                     3, height)
                            disabled: state == VTStateDisabled];
}

/* WinUI's ListAccentLowOpacity. */
#define VTListAccentLowOpacity 0.6

- (void) drawGridSelectionInRect: (NSRect)rect state: (VTControlState)state
{
  NSRect row = NSInsetRect(rect, 2, 1);
  NSColor *accent;

  if (NSWidth(row) < 4 || NSHeight(row) < 2)
    {
      return;
    }
  accent = state == VTStateDisabled
    ? [_palette colorForToken: @"AccentFillColorDisabled"]
    : [[_palette colorForToken: @"SystemAccentColor"]
        colorWithAlphaComponent: VTListAccentLowOpacity];
  [accent set];
  [VTRoundedPath(row, VTControlCornerRadius) fill];
}

- (void) drawColumnHeaderInRect: (NSRect)rect
                      separator: (BOOL)separator
                          state: (VTControlState)state
{
  NSColor *divider = [_palette colorForToken: @"DividerStrokeColorDefault"];

  [[_palette solidColorForToken: @"ControlFillColorInputActive"] set];
  NSRectFill(rect);
  if (state == VTStateHover || state == VTStatePressed)
    {
      [[_palette colorForToken: state == VTStatePressed
                                 ? @"SubtleFillColorTertiary"
                                 : @"SubtleFillColorSecondary"] set];
      NSRectFillUsingOperation(rect, NSCompositeSourceOver);
    }
  [divider set];
  NSRectFillUsingOperation(VTEdgeBand(rect, YES, 1), NSCompositeSourceOver);
  if (separator && NSHeight(rect) > 10)
    {
      NSRectFillUsingOperation(NSMakeRect(NSMaxX(rect) - 1, NSMinY(rect) + 4,
                                          1, NSHeight(rect) - 8),
                               NSCompositeSourceOver);
    }
}

- (void) drawCardInRect: (NSRect)rect hole: (NSRect)hole
{
  NSBezierPath *path;

  if (NSWidth(rect) < 2 || NSHeight(rect) < 2)
    {
      return;
    }
  path = VTRoundedPath(NSInsetRect(rect, 0.5, 0.5), VTControlCornerRadius);
  [path setLineWidth: 1.0];
  [[_palette colorForToken: @"CardBackgroundFillColorDefault"] set];
  [path fill];
  [NSGraphicsContext saveGraphicsState];
  if (!NSIsEmptyRect(hole))
    {
      NSBezierPath *clip = [NSBezierPath bezierPathWithRect:
                                           NSInsetRect(rect, -1, -1)];

      [clip appendBezierPathWithRect: hole];
      [clip setWindingRule: NSEvenOddWindingRule];
      [clip addClip];
    }
  [[_palette colorForToken: @"CardStrokeColorDefault"] set];
  [path stroke];
  [NSGraphicsContext restoreGraphicsState];
}

- (void) drawSeparatorInRect: (NSRect)rect
{
  NSRect line;

  if (NSWidth(rect) >= NSHeight(rect))
    {
      line = NSMakeRect(NSMinX(rect), floor(NSMidY(rect)), NSWidth(rect), 1);
    }
  else
    {
      line = NSMakeRect(floor(NSMidX(rect)), NSMinY(rect), 1, NSHeight(rect));
    }
  [[_palette colorForToken: @"DividerStrokeColorDefault"] set];
  NSRectFillUsingOperation(line, NSCompositeSourceOver);
}

- (void) drawSegmentInRect: (NSRect)rect
               roundedLeft: (BOOL)roundedLeft
              roundedRight: (BOOL)roundedRight
                  selected: (BOOL)selected
                     state: (VTControlState)state
{
  CGFloat radius = VTControlCornerRadius;
  NSRect trough = NSInsetRect(rect, 0.5, 0.5);
  NSBezierPath *path;

  if (NSWidth(rect) < 6 || NSHeight(rect) < 6)
    {
      return;
    }
  /* The trough runs on past the ends it does not have, so that only the
     control's own ends are rounded and outlined. */
  if (!roundedLeft)
    {
      trough.origin.x -= 2 * radius;
      trough.size.width += 2 * radius;
    }
  if (!roundedRight)
    {
      trough.size.width += 2 * radius;
    }
  [NSGraphicsContext saveGraphicsState];
  [NSBezierPath clipRect: rect];
  path = VTRoundedPath(trough, radius);
  [path setLineWidth: 1.0];
  [[_palette colorForToken: @"ControlAltFillColorSecondary"] set];
  [path fill];
  [[_palette colorForToken: @"ControlStrokeColorDefault"] set];
  [path stroke];
  [NSGraphicsContext restoreGraphicsState];
  if (selected)
    {
      NSRect raised = NSInsetRect(rect, 2, 2);
      /* The pill under the label: 16 across, 3 high. */
      NSRect pill = NSMakeRect(floor(NSMidX(raised) - 8), 0, 16, 3);

      path = VTRoundedPath(NSInsetRect(raised, 0.5, 0.5), radius - 1);
      [path setLineWidth: 1.0];
      [[_palette colorForPart: @"ButtonBackground"
                        state: state == VTStateDisabled ? VTStateDisabled
                                                        : VTStateRest] set];
      [path fill];
      [self strokePath: path inRect: raised token: @"ControlElevationBorder"];
      pill.origin.y = VTFlipped() ? NSMaxY(raised) - 3 - 2 : NSMinY(raised) + 2;
      [self drawSelectionIndicatorInRect: pill
                                disabled: state == VTStateDisabled];
    }
  else if (state == VTStatePressed || state == VTStateHover)
    {
      [[_palette colorForToken: state == VTStatePressed
                                 ? @"SubtleFillColorTertiary"
                                 : @"SubtleFillColorSecondary"] set];
      [VTRoundedPath(NSInsetRect(rect, 2, 2), radius - 1) fill];
    }
}

@end
