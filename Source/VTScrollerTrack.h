/* VTScrollerTrack.h - what a scroller's track shows

   Copyright (C) 2026 Artyom Shalkhakov

   This library is free software; you can redistribute it and/or
   modify it under the terms of the GNU Lesser General Public
   License as published by the Free Software Foundation; either
   version 2.1 of the License, or (at your option) any later version.
*/

#ifndef VTScrollerTrack_h
#define VTScrollerTrack_h

#import <AppKit/AppKit.h>

@interface NSScroller (VTTrack)
/* The background of what it scrolls (a table's, a browser column's
   matrix, a text view's), else the scroll view's, else the window's,
   else the system's window background: the first that is a colour
   which shows, never nil or clear. */
- (NSColor *) vtTrackColor;
@end

#endif
