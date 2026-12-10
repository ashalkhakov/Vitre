/* Vitre+Events.m - the application's events, seen on their way

   Copyright (C) 2026 Artyom Shalkhakov

   This library is free software; you can redistribute it and/or
   modify it under the terms of the GNU Lesser General Public
   License as published by the Free Software Foundation; either
   version 2.1 of the License, or (at your option) any later version.
*/

#import "Vitre.h"
#import "VTInteraction.h"

/* -[NSApplication sendEvent:] as it was before Vitre replaced it. */
static IMP originalSendEvent = 0;

@implementation Vitre (Events)

+ (void) vtRememberEventMethods
{
  if (originalSendEvent == 0)
    {
      originalSendEvent = [NSApplication instanceMethodForSelector:
                                           @selector(sendEvent:)];
    }
}

/* Runs as -[NSApplication sendEvent:] (self is the application): hover
   and keyboard cues follow each event before it goes on as usual. */
- (void) _overrideNSApplicationMethod_sendEvent: (NSEvent *)event
{
  if ([[GSTheme theme] isKindOfClass: [Vitre class]])
    {
      [[VTInteraction sharedInteraction] noteEvent: event];
    }
  if (originalSendEvent != 0)
    {
      (*originalSendEvent)(self, @selector(sendEvent:), event);
    }
}

@end
