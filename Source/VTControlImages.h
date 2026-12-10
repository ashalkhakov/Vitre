/* VTControlImages.h - the images GNUstep's cells take, drawn by Vitre

   Copyright (C) 2026 Artyom Shalkhakov

   This library is free software; you can redistribute it and/or
   modify it under the terms of the GNU Lesser General Public
   License as published by the Free Software Foundation; either
   version 2.1 of the License, or (at your option) any later version.
*/

#ifndef VTControlImages_h
#define VTControlImages_h

#import <AppKit/AppKit.h>

@class VTDrawing;

/* GNUstep's check boxes and radio buttons show named images (GSSwitch,
   GSSwitchSelected, GSSwitchMixed, GSRadio, GSRadioSelected). Installing
   gives each of those images one representation that draws it through a
   VTDrawing each time it is shown, so that every cell holding it follows
   the appearance. Activating another theme loads them from their files
   again (GSTheme's -activate). */
@interface VTControlImages : NSObject
{
  NSString *_name;
  VTDrawing *_drawing;
}

/* The names of the images installed. */
+ (NSArray *) names;

/* Makes the named images draw through drawing. */
+ (void) installWithDrawing: (VTDrawing *)drawing;

@end

#endif
