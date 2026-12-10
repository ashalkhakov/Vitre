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
#define VTChevronSide 12.0
#define VTThumbSide 20.0

/* The drawers of the installed images, kept while their images are. */
static NSMutableDictionary *installed = nil;

@implementation VTControlImages

+ (NSArray *) names
{
  return [NSArray arrayWithObjects: @"GSSwitch", @"GSSwitchSelected",
                  @"GSSwitchMixed", @"GSRadio", @"GSRadioSelected",
                  @"common_Nibble", @"common_3DArrowDown",
                  @"common_3DArrowUp", @"common_3DArrowLeft",
                  @"common_3DArrowRight", @"common_3DArrowRightH",
                  @"common_ArrowRightH", @"common_ArrowDownH",
                  @"common_SliderHoriz", @"common_SliderVert", nil];
}

/* The size of the named image. */
static NSSize
VTImageSize(NSString *name)
{
  if ([name hasPrefix: @"common_Slider"])
    {
      return NSMakeSize(VTThumbSide, VTThumbSide);
    }
  if ([name hasPrefix: @"common_"])
    {
      return NSMakeSize(VTChevronSide, VTChevronSide);
    }
  return NSMakeSize(VTControlImageSide + VTControlImageGap,
                    VTControlImageSide);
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
  NSSize size = VTImageSize(_name);
  NSRect rect = NSMakeRect(0, 0, size.width, size.height);

  if ([_name hasPrefix: @"GSRadio"])
    {
      rect.size.width = VTControlImageSide;
      [_drawing drawRadioButtonInRect: rect
                                   on: [_name hasSuffix: @"Selected"]
                                state: VTStateRest];
    }
  else if ([_name hasPrefix: @"GSSwitch"])
    {
      VTControlValue value = [_name hasSuffix: @"Selected"] ? VTValueOn
        : [_name hasSuffix: @"Mixed"] ? VTValueMixed : VTValueOff;

      rect.size.width = VTControlImageSide;
      [_drawing drawCheckBoxInRect: rect value: value state: VTStateRest];
    }
  else if ([_name hasPrefix: @"common_Slider"])
    {
      [_drawing drawSliderThumbInRect: rect state: VTStateRest];
    }
  else
    {
      /* A name ending in H is the image a highlighted cell shows. */
      NSString *arrow = [_name hasSuffix: @"H"]
        ? [_name substringToIndex: [_name length] - 1] : _name;
      NSRectEdge edge = [arrow hasSuffix: @"Up"] ? NSMaxYEdge
        : [arrow hasSuffix: @"Left"] ? NSMinXEdge
        : [arrow hasSuffix: @"Right"] ? NSMaxXEdge : NSMinYEdge;

      [_drawing drawChevronInRect: rect
                         pointing: edge
                            color: [[_drawing palette] colorForToken:
                                                 @"TextFillColorSecondary"]];
    }
}

+ (void) installWithDrawing: (VTDrawing *)drawing
{
  NSEnumerator *e = [[self names] objectEnumerator];
  NSString *name;

  if (installed == nil)
    {
      installed = [[NSMutableDictionary alloc] init];
    }
  while ((name = [e nextObject]) != nil)
    {
      NSImage *image = [NSImage imageNamed: name];
      NSSize size = VTImageSize(name);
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
