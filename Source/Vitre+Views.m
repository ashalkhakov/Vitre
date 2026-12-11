/* Vitre+Views.m - scrollers, lists, tables, browsers, boxes, tabs, segments

   Copyright (C) 2026 Artyom Shalkhakov

   This library is free software; you can redistribute it and/or
   modify it under the terms of the GNU Lesser General Public
   License as published by the Free Software Foundation; either
   version 2.1 of the License, or (at your option) any later version.
*/

#import "Vitre.h"
#import "VTDrawing.h"
#import "VTInteraction.h"
#import "VTScrollerTrack.h"

/* WinUI's scroll bar is 12 across collapsed to its thumb; Vitre's keeps
   room for its arrow buttons, as Windows' own scroll bars do. */
#define VTScrollerWidth 16.0

/* The height of a tab strip: WinUI's SelectorBar items, 32 high. */
#define VTTabStripHeight 32.0
/* The room on each side of a tab's label. */
#define VTTabPadding 12.0

@implementation Vitre (Views)

/* Scrollers */

- (float) defaultScrollerWidth
{
  NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];

  if ([defaults objectForKey: @"GSScrollerDefaultWidth"] != nil)
    {
      return [defaults floatForKey: @"GSScrollerDefaultWidth"];
    }
  return VTScrollerWidth;
}

- (void) drawScrollerRect: (NSRect)rect
                   inView: (NSView *)view
                  hitPart: (NSScrollerPart)hitPart
             isHorizontal: (BOOL)isHorizontal
{
  NSScroller *scroller = (NSScroller *)view;
  VTDrawing *drawing = [self drawing];
  VTInteraction *interaction = [VTInteraction sharedInteraction];
  BOOL enabled = [scroller isEnabled];
  /* WinUI shows its arrows and full thumb only while the pointer is on
     the scroll bar or it is being used. */
  BOOL expanded = enabled && (scroller == [interaction hoveredView]
                              || hitPart != NSScrollerNoPart);
  VTControlState thumbState = enabled ? VTStateRest : VTStateDisabled;
  NSRect knob = [scroller rectForPart: NSScrollerKnob];
  int i;

  [[scroller vtTrackColor] set];
  NSRectFill(NSIntersectionRect([scroller bounds], rect));
  if (!NSIsEmptyRect(knob))
    {
      [drawing drawScrollerThumbInRect: knob
                              expanded: expanded
                                 state: thumbState];
    }
  if (!expanded)
    {
      return;
    }
  for (i = 0; i < 2; i++)
    {
      NSScrollerPart part = i == 0 ? NSScrollerDecrementLine
                                   : NSScrollerIncrementLine;
      NSRect arrow = [scroller rectForPart: part];
      NSRectEdge edge;

      if (NSIsEmptyRect(arrow))
        {
          continue;
        }
      if (isHorizontal)
        {
          edge = i == 0 ? NSMinXEdge : NSMaxXEdge;
        }
      else
        {
          edge = i == 0 ? NSMaxYEdge : NSMinYEdge;
        }
      [drawing drawScrollerArrowInRect: arrow
                              pointing: edge
                                 state: hitPart == part ? VTStatePressed
                                                        : VTStateHover];
    }
}

- (void) drawScrollViewRect: (NSRect)rect inView: (NSView *)view
{
  NSScrollView *scrollView = (NSScrollView *)view;

  if ([scrollView borderType] != NSNoBorder)
    {
      [[self drawing] drawBorderInRect: [scrollView bounds] rounded: NO];
    }
}

/* The bezels and grooves GNUstep draws itself (a browser's columns, a
   colour well, the cells of old code): Fluent's one-pixel line. They
   answer the rectangle inside them, as GNUstep's do. */
- (NSRect) vtDrawBorder: (NSRect)border clip: (NSRect)clip
{
  [NSGraphicsContext saveGraphicsState];
  if (!NSIsEmptyRect(clip))
    {
      NSRectClip(clip);
    }
  [[self drawing] drawBorderInRect: border rounded: NO];
  [NSGraphicsContext restoreGraphicsState];
  return NSInsetRect(border, 2, 2);
}

- (NSRect) drawGrayBezel: (NSRect)border withClip: (NSRect)clip
{
  return [self vtDrawBorder: border clip: clip];
}

- (NSRect) drawWhiteBezel: (NSRect)border withClip: (NSRect)clip
{
  return [self vtDrawBorder: border clip: clip];
}

- (NSRect) drawDarkBezel: (NSRect)border withClip: (NSRect)clip
{
  return [self vtDrawBorder: border clip: clip];
}

- (NSRect) drawLightBezel: (NSRect)border withClip: (NSRect)clip
{
  return [self vtDrawBorder: border clip: clip];
}

- (NSRect) drawGroove: (NSRect)border withClip: (NSRect)clip
{
  return [self vtDrawBorder: border clip: clip];
}

/* Tables and outlines */

- (void) highlightTableViewSelectionInClipRect: (NSRect)clipRect
                                        inView: (NSView *)view
                              selectingColumns: (BOOL)selectingColumns
{
  NSTableView *tableView = (NSTableView *)view;
  VTDrawing *drawing = [self drawing];
  VTControlState state = [tableView isEnabled] ? VTStateRest
                                               : VTStateDisabled;
  NSIndexSet *selected;
  NSUInteger index;

  selected = selectingColumns ? [tableView selectedColumnIndexes]
                              : [tableView selectedRowIndexes];
  for (index = [selected firstIndex]; index != NSNotFound;
       index = [selected indexGreaterThanIndex: index])
    {
      NSRect area = selectingColumns ? [tableView rectOfColumn: index]
                                     : [tableView rectOfRow: index];

      if (NSIntersectsRect(area, clipRect))
        {
          if (!selectingColumns)
            {
              /* A row's selection spans what shows of it, as a list
                 item's does. */
              area.origin.x = NSMinX([tableView visibleRect]);
              area.size.width = NSWidth([tableView visibleRect]);
            }
          if (selectingColumns
              || ![tableView isKindOfClass: [NSOutlineView class]])
            {
              [drawing drawGridSelectionInRect: area state: state];
            }
          else
            {
              [drawing drawListSelectionInRect: area state: state];
            }
        }
    }
}

static VTControlState
VTHeaderState(GSThemeControlState state)
{
  return state == GSThemeHighlightedState
    || state == GSThemeHighlightedFirstResponderState
    ? VTStatePressed : VTStateRest;
}

- (void) drawTableHeaderCell: (NSTableHeaderCell *)cell
                   withFrame: (NSRect)cellFrame
                      inView: (NSView *)controlView
                       state: (GSThemeControlState)state
{
  [[self drawing] drawColumnHeaderInRect: cellFrame
                               separator: YES
                                   state: VTHeaderState(state)];
}

- (NSColor *) tableHeaderTextColorForState: (GSThemeControlState)state
{
  return [[self palette] colorForToken:
                           VTHeaderState(state) == VTStatePressed
                           ? @"TextFillColorPrimary"
                           : @"TextFillColorSecondary"];
}

- (void) drawTableCornerView: (NSView *)cornerView withClip: (NSRect)aRect
{
  [NSGraphicsContext saveGraphicsState];
  NSRectClip(aRect);
  [[self drawing] drawColumnHeaderInRect: [cornerView bounds]
                               separator: NO
                                   state: VTStateRest];
  [NSGraphicsContext restoreGraphicsState];
}

/* Browsers */

- (NSColor *) browserHeaderTextColor
{
  return [[self palette] colorForToken: @"TextFillColorSecondary"];
}

- (void) drawBrowserHeaderCell: (NSTableHeaderCell *)cell
                     withFrame: (NSRect)rect
                        inView: (NSView *)view
{
  [[self drawing] drawColumnHeaderInRect: rect
                               separator: NO
                                   state: VTStateRest];
}

/* A browser's selected cell is selected as a grid's row (its text starts
   where a list's pill would be); what is in it is drawn as GNUstep draws
   an unselected one. */
- (void) drawBrowserInteriorWithFrame: (NSRect)cellFrame
                             withCell: (NSBrowserCell *)cell
                               inView: (NSView *)controlView
                            withImage: (NSImage *)theImage
                       alternateImage: (NSImage *)alternateImage
                        isHighlighted: (BOOL)isHighlighted
                                state: (int)state
                               isLeaf: (BOOL)isLeaf
{
  if (isHighlighted || state)
    {
      [[self drawing] drawGridSelectionInRect: cellFrame
                                        state: [cell isEnabled]
                                               ? VTStateRest
                                               : VTStateDisabled];
    }
  [super drawBrowserInteriorWithFrame: cellFrame
                             withCell: cell
                               inView: controlView
                            withImage: theImage
                       alternateImage: alternateImage
                        isHighlighted: NO
                                state: 0
                               isLeaf: isLeaf];
}

/* Boxes */

- (void) drawBoxInClipRect: (NSRect)clipRect
                   boxType: (NSBoxType)boxType
                borderType: (NSBorderType)borderType
                    inView: (NSBox *)box
{
  NSTitlePosition position = [box titlePosition];
  NSRect hole = NSZeroRect;

  if (boxType == NSBoxCustom)
    {
      [super drawBoxInClipRect: clipRect
                       boxType: boxType
                    borderType: borderType
                        inView: box];
      return;
    }
  if (boxType == NSBoxSeparator)
    {
      [[self drawing] drawSeparatorInRect: [box borderRect]];
      return;
    }
  [[[box window] backgroundColor] set];
  NSRectFill(clipRect);
  if (borderType != NSNoBorder)
    {
      if (position == NSAtTop || position == NSAtBottom)
        {
          hole = NSInsetRect([box titleRect], -2, 0);
        }
      [[self drawing] drawCardInRect: [box borderRect] hole: hole];
    }
  if (position != NSNoTitle)
    {
      [[box titleCell] drawWithFrame: [box titleRect] inView: box];
    }
}

/* Tab views: WinUI's SelectorBar over a card. */

static BOOL
VTHasTabStrip(NSTabViewType type)
{
  return type == NSTopTabsBezelBorder || type == NSBottomTabsBezelBorder;
}

- (CGFloat) tabHeightForType: (NSTabViewType)type
{
  if (VTHasTabStrip(type))
    {
      return VTTabStripHeight;
    }
  return [super tabHeightForType: type];
}

- (NSRect) tabViewContentRectForBounds: (NSRect)aRect
                           tabViewType: (NSTabViewType)type
                               tabView: (NSTabView *)view
{
  NSRect background = [self tabViewBackgroundRectForBounds: aRect
                                               tabViewType: type];

  switch (type)
    {
      case NSTopTabsBezelBorder:
      case NSBottomTabsBezelBorder:
      case NSNoTabsBezelBorder:
      case NSNoTabsLineBorder:
        return NSInsetRect(background, 1, 1);
      case NSNoTabsNoBorder:
        return background;
      default:
        return [super tabViewContentRectForBounds: aRect
                                      tabViewType: type
                                          tabView: view];
    }
}

- (void) drawTabViewRect: (NSRect)rect
                  inView: (NSView *)view
               withItems: (NSArray *)items
            selectedItem: (NSTabViewItem *)selected
{
  NSTabView *tabView = (NSTabView *)view;
  NSTabViewType type = [tabView tabViewType];
  NSRect bounds = [tabView bounds];
  NSRect background = [self tabViewBackgroundRectForBounds: bounds
                                               tabViewType: type];
  VTDrawing *drawing = [self drawing];
  BOOL truncate = [tabView allowsTruncatedLabels];
  BOOL stripOnTop;
  NSRect strip;
  CGFloat x;
  NSUInteger i;

  switch (type)
    {
      case NSNoTabsNoBorder:
        return;
      case NSNoTabsBezelBorder:
      case NSNoTabsLineBorder:
        [drawing drawCardInRect: background hole: NSZeroRect];
        return;
      case NSTopTabsBezelBorder:
      case NSBottomTabsBezelBorder:
        break;
      default:
        [super drawTabViewRect: rect
                        inView: view
                     withItems: items
                  selectedItem: selected];
        return;
    }

  [drawing drawCardInRect: background hole: NSZeroRect];
  /* The strip is the part of the bounds the card leaves. */
  stripOnTop = (type == NSTopTabsBezelBorder);
  strip = bounds;
  strip.size.height = VTTabStripHeight;
  if (NSMinY(background) > NSMinY(bounds))
    {
      strip.origin.y = NSMinY(bounds);
    }
  else
    {
      strip.origin.y = NSMaxY(background);
    }

  x = NSMinX(bounds) + 4;
  for (i = 0; i < [items count]; i++)
    {
      NSTabViewItem *item = [items objectAtIndex: i];
      NSSize label = [item sizeOfLabel: truncate];
      NSRect tab = NSMakeRect(x, NSMinY(strip),
                              label.width + 2 * VTTabPadding,
                              NSHeight(strip));
      NSRect labelRect = NSMakeRect(x + VTTabPadding, NSMinY(strip),
                                    label.width, NSHeight(strip));

      [item drawLabel: truncate inRect: labelRect];
      /* The item takes clicks over the whole tab: it keeps the rectangle
         it was last drawn in, so it is drawn once more there, clipped
         away. */
      [NSGraphicsContext saveGraphicsState];
      NSRectClip(NSMakeRect(NSMinX(tab), NSMinY(tab), 0, 0));
      [item drawLabel: truncate inRect: tab];
      [NSGraphicsContext restoreGraphicsState];

      if (item == selected)
        {
          /* The pill under the label, on the card's side of the strip. */
          NSRect pill = NSMakeRect(floor(NSMidX(labelRect) - 8), 0, 16, 3);
          BOOL nearMaxY = (stripOnTop == [tabView isFlipped]);

          pill.origin.y = nearMaxY ? NSMaxY(strip) - 3 - 3
                                   : NSMinY(strip) + 3;
          [drawing drawSelectionIndicatorInRect: pill disabled: NO];
        }
      x = NSMaxX(tab);
    }
}

/* Segmented controls */

- (void) drawSegmentedControlSegment: (NSCell *)cell
                           withFrame: (NSRect)cellFrame
                              inView: (NSView *)controlView
                               style: (NSSegmentStyle)style
                               state: (GSThemeControlState)state
                         roundedLeft: (BOOL)roundedLeft
                        roundedRight: (BOOL)roundedRight
{
  [[self drawing] drawSegmentInRect: cellFrame
                        roundedLeft: roundedLeft
                       roundedRight: roundedRight
                           selected: state == GSThemeSelectedState
                              state: [cell isEnabled] ? VTStateRest
                                                      : VTStateDisabled];
}

@end

/* A colour counts when it is there and shows: a document view that keeps
   no colour of its own (nil) or a clear one leaves the track unpainted,
   which a window's buffer shows as black. */
static BOOL
VTShows(NSColor *colour)
{
  return colour != nil && [colour alphaComponent] > 0.0;
}

@implementation NSScroller (VTTrack)

- (NSColor *) vtTrackColor
{
  NSView *superview = [self superview];
  NSColor *colour;

  if ([superview isKindOfClass: [NSScrollView class]])
    {
      NSScrollView *scrollView = (NSScrollView *)superview;
      id document = [scrollView documentView];

      if ([document respondsToSelector: @selector(backgroundColor)]
          && (![document respondsToSelector: @selector(drawsBackground)]
              || [document drawsBackground]))
        {
          colour = [document backgroundColor];
          if (VTShows(colour))
            {
              return colour;
            }
        }
      if ([scrollView drawsBackground])
        {
          colour = [scrollView backgroundColor];
          if (VTShows(colour))
            {
              return colour;
            }
        }
    }
  colour = [[self window] backgroundColor];
  if (VTShows(colour))
    {
      return colour;
    }
  return [NSColor windowBackgroundColor];
}

@end
