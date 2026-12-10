/* VTControlImages.m - the images GNUstep's cells take, drawn by Vitre

   Copyright (C) 2026 Artyom Shalkhakov

   This library is free software; you can redistribute it and/or
   modify it under the terms of the GNU Lesser General Public
   License as published by the Free Software Foundation; either
   version 2.1 of the License, or (at your option) any later version.
*/

#import "VTControlImages.h"
#import "VTDrawing.h"

#define VTControlImageSide 16.0
/* Room after the box, so that a title next to it stands off as Windows'
   does (8 pixels; GNUstep's cells add 2). */
#define VTControlImageGap 6.0

/* The drawers of the installed images, kept while their images are. */
static NSMutableDictionary *installed = nil;

@implementation VTControlImages

+ (NSArray *) names
{
  return [NSArray arrayWithObjects: @"GSSwitch", @"GSSwitchSelected",
                  @"GSSwitchMixed", @"GSRadio", @"GSRadioSelected", nil];
}

- (id) initWithName: (NSString *)name drawing: (VTDrawing *)drawing
{
  if ((self = [super init]) != nil)
    {
      _name = [name copy];
      _drawing = [drawing retain];
    }
  return self;
}

- (void) dealloc
{
  [_name release];
  [_drawing release];
  [super dealloc];
}

- (void) drawRepresentation: (NSCustomImageRep *)rep
{
  NSRect rect = NSMakeRect(0, 0, VTControlImageSide, VTControlImageSide);

  if ([_name hasPrefix: @"GSRadio"])
    {
      [_drawing drawRadioButtonInRect: rect
                                   on: [_name hasSuffix: @"Selected"]
                                state: VTStateRest];
    }
  else
    {
      VTControlValue value = [_name hasSuffix: @"Selected"] ? VTValueOn
        : [_name hasSuffix: @"Mixed"] ? VTValueMixed : VTValueOff;

      [_drawing drawCheckBoxInRect: rect value: value state: VTStateRest];
    }
}

+ (void) installWithDrawing: (VTDrawing *)drawing
{
  NSEnumerator *e = [[self names] objectEnumerator];
  NSSize size = NSMakeSize(VTControlImageSide + VTControlImageGap,
                           VTControlImageSide);
  NSString *name;

  if (installed == nil)
    {
      installed = [[NSMutableDictionary alloc] init];
    }
  while ((name = [e nextObject]) != nil)
    {
      NSImage *image = [NSImage imageNamed: name];
      VTControlImages *drawer;
      NSCustomImageRep *rep;
      NSArray *reps;
      NSUInteger i;

      if (image == nil)
        {
          image = [[[NSImage alloc] initWithSize: size] autorelease];
          [image setName: name];
        }
      drawer = [[[self alloc] initWithName: name drawing: drawing]
                 autorelease];
      [installed setObject: drawer forKey: name];

      reps = [[[image representations] copy] autorelease];
      for (i = 0; i < [reps count]; i++)
        {
          [image removeRepresentation: [reps objectAtIndex: i]];
        }
      rep = [[[NSCustomImageRep alloc]
               initWithDrawSelector: @selector(drawRepresentation:)
                           delegate: drawer] autorelease];
      [rep setSize: size];
      [image setSize: size];
      [image setCacheMode: NSImageCacheNever];
      [image addRepresentation: rep];
    }
}

@end
