#import <XCTest/XCTest.h>
#import <AppKit/AppKit.h>
#import "VTAppearance.h"
#import "VTDrawing.h"
#import "VTPalette.h"

/* 0xRRGGBB of a colour, opaque. */
static unsigned int
VTRGB(NSColor *color)
{
  CGFloat r, g, b, a;

  [[color colorUsingColorSpaceName: NSCalibratedRGBColorSpace]
    getRed: &r green: &g blue: &b alpha: &a];
  return ((unsigned int)(r * 255 + 0.5) << 16)
    | ((unsigned int)(g * 255 + 0.5) << 8)
    | (unsigned int)(b * 255 + 0.5);
}

static BOOL
VTNear(unsigned int a, unsigned int b)
{
  int i;

  for (i = 0; i < 24; i += 8)
    {
      int d = (int)((a >> i) & 0xff) - (int)((b >> i) & 0xff);

      if (d > 3 || d < -3)
        {
          return NO;
        }
    }
  return YES;
}

@interface VTDrawingTests : XCTestCase
{
  VTDrawing *drawing;
  NSBitmapImageRep *bitmap;
  NSGraphicsContext *context;
}
@end

@implementation VTDrawingTests

- (void) useDark: (BOOL)dark
{
  VTAppearance *appearance;

  appearance = [[[VTAppearance alloc] initWithDark: dark
                                      accentShades: nil
                                      systemColors: nil
                                          fontName: nil
                                          fontSize: 0] autorelease];
  [drawing release];
  drawing = [[VTDrawing alloc] initWithPalette:
                                 [VTPalette paletteWithAppearance: appearance]];
}

/* Starts drawing into a fresh bitmap of the window's background. */
- (void) beginWidth: (int)width height: (int)height
{
  [bitmap release];
  bitmap = [[NSBitmapImageRep alloc]
             initWithBitmapDataPlanes: NULL
                           pixelsWide: width
                           pixelsHigh: height
                        bitsPerSample: 8
                      samplesPerPixel: 4
                             hasAlpha: YES
                             isPlanar: NO
                       colorSpaceName: NSCalibratedRGBColorSpace
                          bytesPerRow: 0
                         bitsPerPixel: 0];
  context = [NSGraphicsContext graphicsContextWithBitmapImageRep: bitmap];
  [NSGraphicsContext saveGraphicsState];
  [NSGraphicsContext setCurrentContext: context];
  [[[drawing palette] solidColorForToken: @"SolidBackgroundFillColorBase"] set];
  NSRectFill(NSMakeRect(0, 0, width, height));
}

- (void) end
{
  [context flushGraphics];
  [NSGraphicsContext restoreGraphicsState];
}

/* The pixel at x, y counted from the bottom left, as drawing counts. */
- (unsigned int) pixelAtX: (int)x y: (int)y
{
  return VTRGB([bitmap colorAtX: x y: [bitmap pixelsHigh] - 1 - y]);
}

- (unsigned int) solid: (NSString *)token
{
  return VTRGB([[drawing palette] solidColorForToken: token]);
}

/* Drawing needs the backend, which the application loads. */
+ (void) setUp
{
  [NSApplication sharedApplication];
}

- (void) setUp
{
  [self useDark: NO];
}

- (void) tearDown
{
  [drawing release];
  drawing = nil;
  [bitmap release];
  bitmap = nil;
}

- (void) testTheDefaultButtonIsFilledWithTheAccent
{
  [self beginWidth: 100 height: 32];
  [drawing drawButtonInRect: NSMakeRect(0, 0, 100, 32)
                     accent: YES
                      state: VTStateRest];
  [self end];
  XCTAssertTrue(VTNear([self pixelAtX: 50 y: 16], 0x0067C0),
                @"%06x", [self pixelAtX: 50 y: 16]);
}

- (void) testAButtonTakesItsStatesFill
{
  VTControlState states[3] = { VTStateRest, VTStateHover, VTStatePressed };
  NSString *tokens[3] = { @"ControlFillColorDefault",
                          @"ControlFillColorSecondary",
                          @"ControlFillColorTertiary" };
  int i;

  for (i = 0; i < 3; i++)
    {
      [self beginWidth: 100 height: 32];
      [drawing drawButtonInRect: NSMakeRect(0, 0, 100, 32)
                         accent: NO
                          state: states[i]];
      [self end];
      XCTAssertTrue(VTNear([self pixelAtX: 50 y: 16], [self solid: tokens[i]]),
                    @"%@: %06x", tokens[i], [self pixelAtX: 50 y: 16]);
    }
}

- (void) testInLightModeAButtonsBottomEdgeIsDarker
{
  unsigned int top, bottom;

  [self beginWidth: 100 height: 32];
  [drawing drawButtonInRect: NSMakeRect(0, 0, 100, 32)
                     accent: NO
                      state: VTStateRest];
  [self end];
  top = [self pixelAtX: 50 y: 31];
  bottom = [self pixelAtX: 50 y: 0];
  XCTAssertTrue((bottom & 0xff) < (top & 0xff), @"top %06x bottom %06x",
                top, bottom);
}

- (void) testInDarkModeAButtonsTopEdgeIsLighter
{
  unsigned int top, bottom;

  [self useDark: YES];
  [self beginWidth: 100 height: 32];
  [drawing drawButtonInRect: NSMakeRect(0, 0, 100, 32)
                     accent: NO
                      state: VTStateRest];
  [self end];
  top = [self pixelAtX: 50 y: 31];
  bottom = [self pixelAtX: 50 y: 0];
  XCTAssertTrue((top & 0xff) > (bottom & 0xff), @"top %06x bottom %06x",
                top, bottom);
}

- (void) testACheckedBoxIsAccentWithAGlyphOnIt
{
  [self beginWidth: 20 height: 20];
  [drawing drawCheckBoxInRect: NSMakeRect(0, 0, 20, 20)
                        value: VTValueOn
                        state: VTStateRest];
  [self end];
  XCTAssertTrue(VTNear([self pixelAtX: 3 y: 16], 0x0067C0),
                @"%06x", [self pixelAtX: 3 y: 16]);
  /* The check mark's corner, on the grid at (8.5, 13.5) from the top. */
  XCTAssertTrue(VTNear([self pixelAtX: 8 y: 6], 0xFFFFFF),
                @"%06x", [self pixelAtX: 8 y: 6]);
}

- (void) testAnUncheckedBoxShowsTheBackgroundThroughItsFill
{
  [self beginWidth: 20 height: 20];
  [drawing drawCheckBoxInRect: NSMakeRect(0, 0, 20, 20)
                        value: VTValueOff
                        state: VTStateRest];
  [self end];
  XCTAssertTrue(VTNear([self pixelAtX: 10 y: 10],
                       [self solid: @"ControlAltFillColorSecondary"]),
                @"%06x", [self pixelAtX: 10 y: 10]);
}

- (void) testASelectedRadioButtonHasAWhiteDotOnAccent
{
  [self beginWidth: 20 height: 20];
  [drawing drawRadioButtonInRect: NSMakeRect(0, 0, 20, 20)
                              on: YES
                           state: VTStateRest];
  [self end];
  XCTAssertTrue(VTNear([self pixelAtX: 10 y: 10], 0xFFFFFF),
                @"%06x", [self pixelAtX: 10 y: 10]);
  XCTAssertTrue(VTNear([self pixelAtX: 10 y: 2], 0x0067C0),
                @"%06x", [self pixelAtX: 10 y: 2]);
}

- (void) testTheFocusRingIsTheOuterStrokeOutside
{
  [self beginWidth: 60 height: 30];
  [drawing drawFocusRingInRect: NSMakeRect(0, 0, 60, 30) radius: 4];
  [self end];
  XCTAssertTrue(VTNear([self pixelAtX: 30 y: 0],
                       [self solid: @"FocusStrokeColorOuter"]),
                @"%06x", [self pixelAtX: 30 y: 0]);
  XCTAssertTrue(VTNear([self pixelAtX: 30 y: 2],
                       [self solid: @"FocusStrokeColorInner"]),
                @"%06x", [self pixelAtX: 30 y: 2]);
}

@end
