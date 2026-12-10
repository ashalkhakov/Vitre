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

/* GNUstep's cells show named images: check boxes and radio buttons
   (GSSwitch, GSSwitchSelected, GSSwitchMixed, GSRadio, GSRadioSelected),
   pop-up buttons' and menus' arrows (common_Nibble, common_3DArrowDown and
   the other directions), outlines' and browsers' (common_ArrowRightH,
   common_ArrowDownH, common_3DArrowRightH), sliders' knobs (common_SliderHoriz,
   common_SliderVert, whose size sets the knob's). Installing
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
