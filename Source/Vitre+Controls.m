/* Vitre+Controls.m - text boxes, borders, steppers, sliders, progress

   Copyright (C) 2026 Artyom Shalkhakov

   This library is free software; you can redistribute it and/or
   modify it under the terms of the GNU Lesser General Public
   License as published by the Free Software Foundation; either
   version 2.1 of the License, or (at your option) any later version.
*/

#import "Vitre.h"
#import "VTDrawing.h"
#import "VTInteraction.h"

@interface NSTextFieldCell (VTPrivate)
- (void) _drawBackgroundWithFrame: (NSRect)frame inView: (NSView *)view;
@end

/* -[NSTextFieldCell _drawBackgroundWithFrame:inView:] as it was before
   Vitre replaced it. */
static IMP originalTextFieldBackground = 0;

/* The steps of the indeterminate animations, at GNUstep's twelve frames a
   second: a bar's sweep takes two seconds, a ring's turn one. */
#define VTBarSweepSteps 24
#define VTRingTurnSteps 12

/* Where a text box draws its text: WinUI's TextBox stands its text off
   its border, more across than up and down. */
#define VTTextBoxInsetX 4.0
#define VTTextBoxInsetY 2.0

@implementation Vitre (Controls)

+ (void) vtRememberControlMethods
{
  if (originalTextFieldBackground == 0)
    {
      originalTextFieldBackground = [NSTextFieldCell instanceMethodForSelector:
                                     @selector(_drawBackgroundWithFrame:inView:)];
    }
}

/* Whether a text field is drawn as WinUI's TextBox. */
static BOOL
VTIsTextBox(NSView *view)
{
  return [view isKindOfClass: [NSTextField class]]
    && [(NSTextField *)view isBezeled]
    && ![(NSTextField *)view isBordered];
}

static VTControlState
VTTextBoxState(NSTextField *field)
{
  if (![field isEnabled])
    {
      return VTStateDisabled;
    }
  if ([field currentEditor] != nil)
    {
      return VTStateFocused;
    }
  if (field == [[VTInteraction sharedInteraction] hoveredView])
    {
      return VTStateHover;
    }
  return VTStateRest;
}

- (void) drawBorderType: (NSBorderType)aType
                  frame: (NSRect)frame
                   view: (NSView *)view
{
  VTDrawing *drawing = [self drawing];

  switch (aType)
    {
      case NSBezelBorder:
        if (VTIsTextBox(view))
          {
            [drawing drawTextFieldInRect: frame
                                   state: VTTextBoxState((NSTextField *)view)];
            break;
          }
        /* Fall through. */
      case NSGrooveBorder:
        [drawing drawBorderInRect: frame rounded: YES];
        break;
      case NSLineBorder:
        [drawing drawBorderInRect: frame rounded: NO];
        break;
      default:
        break;
    }
}

- (NSSize) sizeForBorderType: (NSBorderType)aType
{
  switch (aType)
    {
      case NSLineBorder:
        return NSMakeSize(1, 1);
      case NSBezelBorder:
        return NSMakeSize(VTTextBoxInsetX, VTTextBoxInsetY);
      case NSGrooveBorder:
        return NSMakeSize(2, 2);
      default:
        return NSZeroSize;
    }
}

/* Runs as -[NSTextFieldCell _drawBackgroundWithFrame:inView:] (self is the
   cell): a text box's fill is its border's, drawn with it, unless the
   field was given a colour of its own. */
- (void) _overrideNSTextFieldCellMethod__drawBackgroundWithFrame: (NSRect)frame
                                                          inView: (NSView *)view
{
  NSTextFieldCell *cell = (NSTextFieldCell *)self;

  if ([[GSTheme theme] isKindOfClass: [Vitre class]]
      && VTIsTextBox(view) && [(NSTextField *)view cell] == cell)
    {
      NSColor *background = [cell backgroundColor];

      if (background == nil
          || [background isEqual: [NSColor textBackgroundColor]]
          || [background isEqual: [NSColor controlBackgroundColor]])
        {
          return;
        }
    }
  if (originalTextFieldBackground != 0)
    {
      ((void (*)(id, SEL, NSRect, NSView *))originalTextFieldBackground)
        (self, @selector(_drawBackgroundWithFrame:inView:), frame, view);
    }
}

/* A stepper's body: its frame, less the room Aqua's frames leave. */
static NSRect
VTStepperBody(NSRect frame)
{
  return NSInsetRect(frame, 1, 1);
}

- (NSRect) stepperUpButtonRectWithFrame: (NSRect)frame
{
  NSRect body = VTStepperBody(frame);
  CGFloat half = floor(NSHeight(body) / 2);

  return NSMakeRect(NSMinX(body), NSMaxY(body) - half, NSWidth(body), half);
}

- (NSRect) stepperDownButtonRectWithFrame: (NSRect)frame
{
  NSRect body = VTStepperBody(frame);
  CGFloat half = floor(NSHeight(body) / 2);

  return NSMakeRect(NSMinX(body), NSMinY(body), NSWidth(body), half);
}

- (void) drawStepperCell: (NSCell *)cell
               withFrame: (NSRect)cellFrame
                  inView: (NSView *)controlView
             highlightUp: (BOOL)highlightUp
           highlightDown: (BOOL)highlightDown
{
  BOOL enabled = [cell isEnabled];

  [[self drawing]
    drawStepperInRect: VTStepperBody(cellFrame)
               upRect: [self stepperUpButtonRectWithFrame: cellFrame]
             downRect: [self stepperDownButtonRectWithFrame: cellFrame]
              upState: !enabled ? VTStateDisabled
                       : highlightUp ? VTStatePressed : VTStateRest
            downState: !enabled ? VTStateDisabled
                       : highlightDown ? VTStatePressed : VTStateRest];
}

static BOOL
VTIsLinearSlider(NSCell *cell)
{
  return [cell isKindOfClass: [NSSliderCell class]]
    && [(NSSliderCell *)cell sliderType] == NSLinearSlider;
}

/* A slider is pressed while its knob is dragged, which leaves its cell
   unhighlighted. */
static VTControlState
VTSliderState(NSCell *cell)
{
  VTInteraction *interaction = [VTInteraction sharedInteraction];
  NSView *view = [cell controlView];

  if ([cell isEnabled] && view != nil && view == [interaction pressedView])
    {
      return VTStatePressed;
    }
  return [interaction stateOfCell: cell];
}

/* Fluent's slider has no bezel. */
- (void) drawSliderBorderAndBackground: (NSBorderType)aType
                                 frame: (NSRect)cellFrame
                                inCell: (NSCell *)cell
                          isHorizontal: (BOOL)horizontal
{
  if (!VTIsLinearSlider(cell))
    {
      [super drawSliderBorderAndBackground: aType
                                     frame: cellFrame
                                    inCell: cell
                              isHorizontal: horizontal];
    }
}

- (void) drawBarInside: (NSRect)rect
                inCell: (NSCell *)cell
               flipped: (BOOL)flipped
{
  NSRect knob;

  if (!VTIsLinearSlider(cell))
    {
      [super drawBarInside: rect inCell: cell flipped: flipped];
      return;
    }
  knob = [(NSSliderCell *)cell knobRectFlipped: flipped];
  [[self drawing] drawSliderTrackInRect: rect
                                toValue: NSWidth(rect) >= NSHeight(rect)
                                         ? NSMidX(knob) : NSMidY(knob)
                                  state: VTSliderState(cell)];
}

- (void) drawKnobInCell: (NSCell *)cell
{
  NSView *view = [cell controlView];

  if (!VTIsLinearSlider(cell))
    {
      [super drawKnobInCell: cell];
      return;
    }
  [[self drawing] drawSliderThumbInRect:
                    [(NSSliderCell *)cell knobRectFlipped: [view isFlipped]]
                                  state: VTSliderState(cell)];
}

- (void) drawProgressIndicator: (NSProgressIndicator *)progress
                    withBounds: (NSRect)bounds
                      withClip: (NSRect)rect
                       atCount: (int)count
                      forValue: (double)val
{
  VTDrawing *drawing = [self drawing];
  unsigned int step = (unsigned int)count;

  if ([progress style] == NSProgressIndicatorSpinningStyle)
    {
      [drawing drawProgressRingInRect: bounds
                             fraction: val
                        indeterminate: [progress isIndeterminate]
                                phase: (step % VTRingTurnSteps)
                                       / (CGFloat)VTRingTurnSteps];
    }
  else if ([progress isIndeterminate])
    {
      [drawing drawIndeterminateProgressBarInRect: bounds
                                            phase: (step % VTBarSweepSteps)
                                                   / (CGFloat)VTBarSweepSteps];
    }
  else
    {
      [drawing drawProgressBarInRect: bounds fraction: val];
    }
}

@end
