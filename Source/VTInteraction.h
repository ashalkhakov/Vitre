/* VTInteraction.h - what the user is doing with the pointer and the keys

   Copyright (C) 2026 Artyom Shalkhakov

   This library is free software; you can redistribute it and/or
   modify it under the terms of the GNU Lesser General Public
   License as published by the Free Software Foundation; either
   version 2.1 of the License, or (at your option) any later version.
*/

#ifndef VTInteraction_h
#define VTInteraction_h

#import <AppKit/AppKit.h>

/* Windows shows a control's hover state under the pointer, and the
   keyboard focus visual only once the keys are in use (a click hides it
   again). VTInteraction follows the application's events for both, and
   has the views whose look they change drawn again. */
@interface VTInteraction : NSObject
{
  NSView *_hovered;
  BOOL _keyboardCues;
}

+ (VTInteraction *) sharedInteraction;

/* Takes an event the application is about to send. */
- (void) noteEvent: (NSEvent *)event;

/* The control under the pointer that shows its hover state, or nil. */
- (NSView *) hoveredView;

/* Whether focus visuals show: the keys were used since the last click. */
- (BOOL) showsKeyboardCues;

/* Forgets view, if it is the one under the pointer. */
- (void) forgetView: (NSView *)view;

@end

#endif
