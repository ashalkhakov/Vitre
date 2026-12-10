/* VTInteraction.m - what the user is doing with the pointer and the keys

   Copyright (C) 2026 Artyom Shalkhakov

   This library is free software; you can redistribute it and/or
   modify it under the terms of the GNU Lesser General Public
   License as published by the Free Software Foundation; either
   version 2.1 of the License, or (at your option) any later version.
*/

#import "VTInteraction.h"

/* Whether view is one that draws a hover state: a bordered button. */
static BOOL
VTShowsHover(NSView *view)
{
  if ([view isKindOfClass: [NSButton class]])
    {
      NSButtonCell *cell = [(NSButton *)view cell];

      return [cell isKindOfClass: [NSButtonCell class]]
        && [cell isBordered] && [cell isEnabled];
    }
  return NO;
}

@implementation VTInteraction

+ (VTInteraction *) sharedInteraction
{
  static VTInteraction *shared = nil;

  if (shared == nil)
    {
      shared = [[self alloc] init];
    }
  return shared;
}

- (NSView *) hoveredView
{
  return _hovered;
}

- (BOOL) showsKeyboardCues
{
  return _keyboardCues;
}

- (void) forgetView: (NSView *)view
{
  if (view == _hovered)
    {
      [_hovered release];
      _hovered = nil;
    }
}

- (void) setHovered: (NSView *)view
{
  if (view != _hovered)
    {
      [_hovered setNeedsDisplay: YES];
      [_hovered release];
      _hovered = [view retain];
      [_hovered setNeedsDisplay: YES];
    }
}

- (void) setKeyboardCues: (BOOL)flag inWindow: (NSWindow *)window
{
  if (flag != _keyboardCues)
    {
      NSResponder *responder = [window firstResponder];

      _keyboardCues = flag;
      if ([responder isKindOfClass: [NSView class]])
        {
          [(NSView *)responder setNeedsDisplay: YES];
        }
    }
}

/* The hovering view under the pointer of a mouse event, if any. */
- (NSView *) viewUnderEvent: (NSEvent *)event
{
  NSWindow *window = [event window];
  NSView *frameView = [[window contentView] superview];
  NSView *view;

  if (frameView == nil)
    {
      return nil;
    }
  view = [frameView hitTest: [event locationInWindow]];
  while (view != nil && !VTShowsHover(view))
    {
      if ([view isKindOfClass: [NSControl class]])
        {
          return nil;
        }
      view = [view superview];
    }
  return view;
}

- (void) noteEvent: (NSEvent *)event
{
  NSWindow *window = [event window];

  /* Hover needs the pointer's moves, which GNUstep sends a window only
     when it asks for them. */
  if (window != nil && ![window acceptsMouseMovedEvents])
    {
      [window setAcceptsMouseMovedEvents: YES];
    }
  switch ([event type])
    {
      case NSKeyDown:
        [self setKeyboardCues: YES inWindow: [event window]];
        break;
      case NSLeftMouseDown:
      case NSRightMouseDown:
      case NSOtherMouseDown:
        [self setKeyboardCues: NO inWindow: [event window]];
        [self setHovered: [self viewUnderEvent: event]];
        break;
      case NSMouseMoved:
      case NSLeftMouseUp:
        [self setHovered: [self viewUnderEvent: event]];
        break;
      case NSMouseExited:
        if ([event window] == [_hovered window])
          {
            [self setHovered: nil];
          }
        break;
      default:
        break;
    }
}

@end
