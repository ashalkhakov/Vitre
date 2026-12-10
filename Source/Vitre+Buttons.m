/* Vitre+Buttons.m - push buttons, check boxes, radio buttons and focus

   Copyright (C) 2026 Artyom Shalkhakov

   This library is free software; you can redistribute it and/or
   modify it under the terms of the GNU Lesser General Public
   License as published by the Free Software Foundation; either
   version 2.1 of the License, or (at your option) any later version.
*/

#import "Vitre.h"
#import "VTDrawing.h"
#import "VTInteraction.h"

/* -[NSButtonCell textColor] as it was before Vitre replaced it (GSTheme's
   -overriddenMethod:for: finds it only for NSButtonCell itself, not for
   the cells of its subclasses). */
static IMP originalButtonTextColor = 0;

@implementation Vitre (Buttons)

+ (void) vtRememberButtonMethods
{
  if (originalButtonTextColor == 0)
    {
      originalButtonTextColor = [NSButtonCell instanceMethodForSelector:
                                                @selector(textColor)];
    }
}

/* Whether a button cell is its window's default button: the one Return
   presses, which Windows draws in the accent colour. */
static BOOL
VTIsDefaultButton(NSButtonCell *cell)
{
  NSString *key = [cell keyEquivalent];

  return [key isEqualToString: @"\r"] || [key isEqualToString: @"\n"];
}

/* The state WinUI would draw a button cell in, and whether it shows
   accent: the default button, or a toggle button that is on. */
static VTControlState
VTButtonState(NSButtonCell *cell, BOOL *accent)
{
  if (accent != NULL)
    {
      BOOL toggledOn = [cell state] != NSOffState
        && ([cell showsStateBy]
            & (NSChangeGrayCellMask | NSChangeBackgroundCellMask)) != 0;

      *accent = toggledOn || VTIsDefaultButton(cell);
    }
  if (![cell isEnabled])
    {
      return VTStateDisabled;
    }
  if ([cell isHighlighted])
    {
      return VTStatePressed;
    }
  if ([cell controlView] != nil
      && [cell controlView] == [[VTInteraction sharedInteraction] hoveredView])
    {
      return VTStateHover;
    }
  return VTStateRest;
}

/* The part of a button's frame its body takes: rounded push buttons leave
   room around them, as their frames (sized for Aqua's shadowed bezel)
   expect. */
static NSRect
VTButtonBody(NSRect frame, int style)
{
  switch (style)
    {
      case NSRoundedBezelStyle:
      case NSTexturedRoundedBezelStyle:
      case NSRoundRectBezelStyle:
        if (NSHeight(frame) >= 24)
          {
            return NSInsetRect(frame, 2, 2);
          }
        return NSInsetRect(frame, 1, 1);
      default:
        return frame;
    }
}

- (void) drawButton: (NSRect)frame
                 in: (NSCell *)cell
               view: (NSView *)view
              style: (int)style
              state: (GSThemeControlState)state
{
  VTDrawing *drawing = [self drawing];
  VTControlState vtState = VTStateRest;
  BOOL accent = NO;

  if ([cell isKindOfClass: [NSButtonCell class]])
    {
      vtState = VTButtonState((NSButtonCell *)cell, &accent);
    }
  else if (state == GSThemeDisabledState)
    {
      vtState = VTStateDisabled;
    }
  else if (state == GSThemeHighlightedState
           || state == GSThemeHighlightedFirstResponderState)
    {
      vtState = VTStatePressed;
    }

  switch (style)
    {
      case NSCircularBezelStyle:
      case NSHelpButtonBezelStyle:
        {
          NSRect body = NSInsetRect(frame, 2, 2);
          CGFloat side = MIN(NSWidth(body), NSHeight(body));
          NSRect circle = NSMakeRect(NSMidX(body) - side / 2,
                                     NSMidY(body) - side / 2, side, side);
          NSBezierPath *path;

          path = [NSBezierPath bezierPathWithOvalInRect:
                                 NSInsetRect(circle, 0.5, 0.5)];
          [[[drawing palette] colorForPart: accent ? @"AccentButtonBackground"
                                                   : @"ButtonBackground"
                                     state: vtState] set];
          [path fill];
          [[[drawing palette] colorForToken: @"ControlStrokeColorSecondary"]
            set];
          [path stroke];
          if (style == NSHelpButtonBezelStyle)
            {
              NSDictionary *attributes;
              NSAttributedString *mark;
              NSSize size;

              attributes = [NSDictionary dictionaryWithObjectsAndKeys:
                [NSFont systemFontOfSize: 0], NSFontAttributeName,
                [drawing buttonTextColorAccent: accent state: vtState],
                NSForegroundColorAttributeName, nil];
              mark = [[[NSAttributedString alloc] initWithString: @"?"
                                                     attributes: attributes]
                       autorelease];
              size = [mark size];
              [mark drawAtPoint: NSMakePoint(NSMidX(circle) - size.width / 2,
                                             NSMidY(circle) - size.height / 2)];
            }
        }
        break;
      case NSDisclosureBezelStyle:
      case NSRoundedDisclosureBezelStyle:
      case NSRecessedBezelStyle:
        [super drawButton: frame in: cell view: view style: style state: state];
        break;
      default:
        [drawing drawButtonInRect: VTButtonBody(frame, style)
                           accent: accent
                            state: vtState];
        break;
    }
}

- (GSThemeMargins) buttonMarginsForCell: (NSCell *)cell
                                  style: (int)style
                                  state: (GSThemeControlState)state
{
  GSThemeMargins margins;
  NSRect body = VTButtonBody(NSMakeRect(0, 0, 100, 100), style);
  CGFloat inset = NSMinX(body);

  switch (style)
    {
      case NSDisclosureBezelStyle:
      case NSRoundedDisclosureBezelStyle:
      case NSRecessedBezelStyle:
        return [super buttonMarginsForCell: cell style: style state: state];
      case NSCircularBezelStyle:
      case NSHelpButtonBezelStyle:
        margins.left = margins.right = margins.top = margins.bottom = 4;
        return margins;
      default:
        margins.left = margins.right = inset + 4;
        margins.top = margins.bottom = inset + 1;
        return margins;
    }
}

/* Windows does not move a pressed button's content. */
- (NSSize) buttonPushInOffsetForCell: (NSCell *)cell
{
  return NSZeroSize;
}

/* Windows shows no Return symbol on the default button: the accent says
   which one it is. */
- (void) setKeyEquivalent: (NSString *)key
            forButtonCell: (NSButtonCell *)cell
{
  if ([cell image] == [NSImage imageNamed: @"common_ret"])
    {
      [cell setImage: nil];
      [cell setAlternateImage: nil];
    }
}

/* Windows draws the focus visual only once the keys are in use. */
- (void) drawFocusFrame: (NSRect)frame view: (NSView *)view
{
  if ([[VTInteraction sharedInteraction] showsKeyboardCues])
    {
      [[self drawing] drawFocusRingInRect: frame
                                   radius: VTControlCornerRadius];
    }
}

/* Runs as -[NSButtonCell textColor] (self is the cell): a bordered push
   button's title takes WinUI's foreground for its body; anything else is
   as GNUstep has it. */
- (NSColor *) _overrideNSButtonCellMethod_textColor
{
  NSButtonCell *cell = (NSButtonCell *)self;
  GSTheme *theme = [GSTheme theme];

  if ([theme isKindOfClass: [Vitre class]]
      && [cell isBordered]
      && [cell image] == nil
      && ![cell isKindOfClass: [NSPopUpButtonCell class]]
      && ![cell isKindOfClass: [NSMenuItemCell class]])
    {
      BOOL accent = NO;
      VTControlState state = VTButtonState(cell, &accent);

      return [[(Vitre *)theme drawing] buttonTextColorAccent: accent
                                                       state: state];
    }
  if (originalButtonTextColor != 0)
    {
      return (*originalButtonTextColor)(self, @selector(textColor));
    }
  return [NSColor controlTextColor];
}

@end
