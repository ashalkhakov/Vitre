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

/* Mostly the red a glyph was drawn in, its edges smoothed. */
static BOOL
VTReddish(unsigned int rgb)
{
  return ((rgb >> 16) & 0xff) > 0xC0 && ((rgb >> 8) & 0xff) < 0x60;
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

- (void) testAFocusedTextBoxHasAnAccentLineAlongItsBottom
{
  [self beginWidth: 100 height: 24];
  [drawing drawTextFieldInRect: NSMakeRect(0, 0, 100, 24)
                         state: VTStateFocused];
  [self end];
  XCTAssertTrue(VTNear([self pixelAtX: 50 y: 0], 0x0067C0),
                @"%06x", [self pixelAtX: 50 y: 0]);
  XCTAssertTrue(VTNear([self pixelAtX: 50 y: 1], 0x0067C0),
                @"%06x", [self pixelAtX: 50 y: 1]);
  XCTAssertFalse(VTNear([self pixelAtX: 50 y: 23], 0x0067C0),
                 @"%06x", [self pixelAtX: 50 y: 23]);
  XCTAssertTrue(VTNear([self pixelAtX: 50 y: 12],
                       [self solid: @"ControlFillColorInputActive"]),
                @"%06x", [self pixelAtX: 50 y: 12]);
}

- (void) testATextBoxAtRestIsDarkerAlongItsBottom
{
  unsigned int top, bottom;

  [self beginWidth: 100 height: 24];
  [drawing drawTextFieldInRect: NSMakeRect(0, 0, 100, 24)
                         state: VTStateRest];
  [self end];
  top = [self pixelAtX: 50 y: 23];
  bottom = [self pixelAtX: 50 y: 0];
  XCTAssertTrue((bottom & 0xff) < (top & 0xff), @"top %06x bottom %06x",
                top, bottom);
}

- (void) testTheChevronIsDrawnPointingWhereAsked
{
  NSRect rect = NSMakeRect(0, 0, 12, 12);

  [self beginWidth: 12 height: 12];
  [drawing drawChevronInRect: rect
                    pointing: NSMinYEdge
                       color: [NSColor redColor]];
  [self end];
  /* A downward chevron's tip is below its middle, its arms above. */
  XCTAssertTrue(VTReddish([self pixelAtX: 6 y: 4]),
                @"%06x", [self pixelAtX: 6 y: 4]);
  XCTAssertFalse(VTReddish([self pixelAtX: 6 y: 8]),
                 @"%06x", [self pixelAtX: 6 y: 8]);
}

- (void) testASliderFillsUpToItsValueWithTheAccent
{
  [self beginWidth: 200 height: 24];
  [drawing drawSliderTrackInRect: NSMakeRect(0, 0, 200, 24)
                         toValue: 100
                           state: VTStateRest];
  [self end];
  XCTAssertTrue(VTNear([self pixelAtX: 50 y: 12], 0x0067C0),
                @"%06x", [self pixelAtX: 50 y: 12]);
  XCTAssertTrue(VTNear([self pixelAtX: 150 y: 12],
                       [self solid: @"ControlStrongFillColorDefault"]),
                @"%06x", [self pixelAtX: 150 y: 12]);
}

- (void) testASliderThumbIsAnAccentDotInAWhiteRing
{
  [self beginWidth: 20 height: 20];
  [drawing drawSliderThumbInRect: NSMakeRect(0, 0, 20, 20)
                           state: VTStateRest];
  [self end];
  XCTAssertTrue(VTNear([self pixelAtX: 10 y: 10], 0x0067C0),
                @"%06x", [self pixelAtX: 10 y: 10]);
  XCTAssertTrue(VTNear([self pixelAtX: 10 y: 2], 0xFFFFFF),
                @"%06x", [self pixelAtX: 10 y: 2]);
}

- (void) testAProgressBarFillsItsFractionOverItsTrack
{
  [self beginWidth: 200 height: 20];
  [drawing drawProgressBarInRect: NSMakeRect(0, 0, 200, 20) fraction: 0.5];
  [self end];
  XCTAssertTrue(VTNear([self pixelAtX: 50 y: 9], 0x0067C0),
                @"%06x", [self pixelAtX: 50 y: 9]);
  XCTAssertTrue(VTNear([self pixelAtX: 150 y: 9],
                       [self solid: @"ControlStrongStrokeColorDefault"]),
                @"%06x", [self pixelAtX: 150 y: 9]);
  XCTAssertTrue(VTNear([self pixelAtX: 150 y: 15],
                       [self solid: @"SolidBackgroundFillColorBase"]),
                @"%06x", [self pixelAtX: 150 y: 15]);
}

- (void) testAProgressRingStartsAtTheTop
{
  [self beginWidth: 32 height: 32];
  [drawing drawProgressRingInRect: NSMakeRect(0, 0, 32, 32)
                         fraction: 0
                    indeterminate: YES
                            phase: 0];
  [self end];
  XCTAssertTrue(VTNear([self pixelAtX: 17 y: 30], 0x0067C0),
                @"%06x", [self pixelAtX: 17 y: 30]);
  XCTAssertTrue(VTNear([self pixelAtX: 16 y: 1],
                       [self solid: @"SolidBackgroundFillColorBase"]),
                @"%06x", [self pixelAtX: 16 y: 1]);
}

- (void) testAScrollerThumbIsAThinLineUntilExpanded
{
  unsigned int thumb = [self solid: @"ControlStrongFillColorDefault"];

  [self beginWidth: 16 height: 100];
  [drawing drawScrollerThumbInRect: NSMakeRect(0, 0, 16, 100)
                          expanded: NO
                             state: VTStateRest];
  [self end];
  XCTAssertTrue(VTNear([self pixelAtX: 7 y: 50], thumb),
                @"%06x", [self pixelAtX: 7 y: 50]);
  XCTAssertFalse(VTNear([self pixelAtX: 5 y: 50], thumb),
                 @"%06x", [self pixelAtX: 5 y: 50]);

  [self beginWidth: 16 height: 100];
  [drawing drawScrollerThumbInRect: NSMakeRect(0, 0, 16, 100)
                          expanded: YES
                             state: VTStateRest];
  [self end];
  XCTAssertTrue(VTNear([self pixelAtX: 5 y: 50], thumb),
                @"%06x", [self pixelAtX: 5 y: 50]);
}

- (void) testAListsSelectedItemHasTheAccentPillAtItsStart
{
  [self beginWidth: 200 height: 32];
  [drawing drawListSelectionInRect: NSMakeRect(0, 0, 200, 32)
                             state: VTStateRest];
  [self end];
  XCTAssertTrue(VTNear([self pixelAtX: 3 y: 16], 0x0067C0),
                @"%06x", [self pixelAtX: 3 y: 16]);
  XCTAssertTrue(VTNear([self pixelAtX: 100 y: 16],
                       [self solid: @"SubtleFillColorSecondary"]),
                @"%06x", [self pixelAtX: 100 y: 16]);
}

- (void) testAGridsSelectedRowIsTheAccentAtLowOpacity
{
  unsigned int pixel;

  [self beginWidth: 200 height: 24];
  [drawing drawGridSelectionInRect: NSMakeRect(0, 0, 200, 24)
                             state: VTStateRest];
  [self end];
  pixel = [self pixelAtX: 100 y: 12];
  /* 0x0078D4 at 0.6 over the light window background, 0xF3F3F3. */
  XCTAssertTrue(VTNear(pixel, 0x61A9E0), @"%06x", pixel);
}

- (void) testAColumnHeaderHasADividerUnderIt
{
  [self beginWidth: 100 height: 24];
  [drawing drawColumnHeaderInRect: NSMakeRect(0, 0, 100, 24)
                        separator: YES
                            state: VTStateRest];
  [self end];
  XCTAssertTrue((([self pixelAtX: 50 y: 0]) & 0xff)
                < (([self pixelAtX: 50 y: 12]) & 0xff),
                @"divider %06x body %06x", [self pixelAtX: 50 y: 0],
                [self pixelAtX: 50 y: 12]);
  XCTAssertTrue(VTNear([self pixelAtX: 50 y: 12],
                       [self solid: @"ControlFillColorInputActive"]),
                @"%06x", [self pixelAtX: 50 y: 12]);
}

- (void) testASelectedSegmentShowsThePill
{
  [self beginWidth: 80 height: 28];
  [drawing drawSegmentInRect: NSMakeRect(0, 0, 80, 28)
                 roundedLeft: YES
                roundedRight: NO
                    selected: YES
                       state: VTStateRest];
  [self end];
  XCTAssertTrue(VTNear([self pixelAtX: 40 y: 5], 0x0067C0),
                @"%06x", [self pixelAtX: 40 y: 5]);
  XCTAssertFalse(VTNear([self pixelAtX: 40 y: 14], 0x0067C0),
                 @"%06x", [self pixelAtX: 40 y: 14]);
}

- (void) testASeparatorIsOnePixelAcrossTheMiddle
{
  unsigned int background = [self solid: @"SolidBackgroundFillColorBase"];

  [self beginWidth: 100 height: 5];
  [drawing drawSeparatorInRect: NSMakeRect(0, 0, 100, 5)];
  [self end];
  XCTAssertFalse(VTNear([self pixelAtX: 50 y: 2], background),
                 @"%06x", [self pixelAtX: 50 y: 2]);
  XCTAssertTrue(VTNear([self pixelAtX: 50 y: 1], background),
                @"%06x", [self pixelAtX: 50 y: 1]);
  XCTAssertTrue(VTNear([self pixelAtX: 50 y: 3], background),
                @"%06x", [self pixelAtX: 50 y: 3]);
}

@end
