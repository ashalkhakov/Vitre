#import <XCTest/XCTest.h>
#import "VTScrollerTrack.h"

/* A document view with a background colour of its own, as a canvas keeps
   one: nil until it is given one. */
@interface VTCanvasDocument : NSView
{
  NSColor *backgroundColor;
}
- (NSColor *) backgroundColor;
- (void) setBackgroundColor: (NSColor *)colour;
@end

@implementation VTCanvasDocument
- (NSColor *) backgroundColor
{
  return backgroundColor;
}
- (void) setBackgroundColor: (NSColor *)colour
{
  ASSIGN(backgroundColor, colour);
}
- (void) dealloc
{
  RELEASE(backgroundColor);
  [super dealloc];
}
@end

@interface VTScrollerTrackTests : XCTestCase
{
  NSWindow *window;
  NSScrollView *scrollView;
  VTCanvasDocument *document;
}
@end

@implementation VTScrollerTrackTests

+ (void) setUp
{
  [NSApplication sharedApplication];
}

- (void) setUp
{
  window = [[NSWindow alloc] initWithContentRect: NSMakeRect(0, 0, 200, 200)
                                       styleMask: NSTitledWindowMask
                                         backing: NSBackingStoreBuffered
                                           defer: YES];
  scrollView = [[NSScrollView alloc] initWithFrame: NSMakeRect(0, 0, 200, 200)];
  [scrollView setHasVerticalScroller: YES];
  document = [[VTCanvasDocument alloc] initWithFrame: NSMakeRect(0, 0, 400, 400)];
  [scrollView setDocumentView: document];
  [[window contentView] addSubview: scrollView];
}

- (void) tearDown
{
  RELEASE(document);
  RELEASE(scrollView);
  RELEASE(window);
}

- (BOOL) shows: (NSColor *)colour
{
  return colour != nil && [colour alphaComponent] > 0.0;
}

- (void) testATrackTakesTheBackgroundOfWhatItScrolls
{
  [document setBackgroundColor: [NSColor redColor]];
  XCTAssertEqualObjects([[scrollView verticalScroller] vtTrackColor],
                        [NSColor redColor]);
}

- (void) testADocumentWithNoColourLeavesItToTheScrollView
{
  [scrollView setBackgroundColor: [NSColor blueColor]];
  [scrollView setDrawsBackground: YES];
  XCTAssertEqualObjects([[scrollView verticalScroller] vtTrackColor],
                        [NSColor blueColor]);
}

- (void) testATrackIsNeverLeftUnpainted
{
  [document setBackgroundColor: [NSColor clearColor]];
  [scrollView setDrawsBackground: NO];
  [window setBackgroundColor: [NSColor clearColor]];
  XCTAssertTrue([self shows: [[scrollView verticalScroller] vtTrackColor]]);

  [document setBackgroundColor: nil];
  XCTAssertTrue([self shows: [[scrollView verticalScroller] vtTrackColor]]);
}

@end
