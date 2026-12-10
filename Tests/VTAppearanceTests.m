#import <XCTest/XCTest.h>
#import <AppKit/AppKit.h>
#import "VTAppearance.h"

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

@interface VTAppearanceTests : XCTestCase
@end

@implementation VTAppearanceTests

- (NSData *) windowsDefaultPalette
{
  static const unsigned char bytes[32] = {
    0x99, 0xEB, 0xFF, 0x00, 0x4C, 0xC2, 0xFF, 0x00,
    0x00, 0x91, 0xF8, 0x00, 0x00, 0x78, 0xD4, 0x00,
    0x00, 0x67, 0xC0, 0x00, 0x00, 0x3E, 0x92, 0x00,
    0x00, 0x1A, 0x68, 0x00, 0xF7, 0x63, 0x0C, 0x00
  };
  return [NSData dataWithBytes: bytes length: sizeof(bytes)];
}

- (void) testAccentPaletteGivesSevenShadesLightestFirst
{
  NSArray *shades;

  shades = [VTAppearance accentShadesFromPalette: [self windowsDefaultPalette]];
  XCTAssertEqual([shades count], (NSUInteger)VTAccentShadeCount);
  XCTAssertEqual(VTRGB([shades objectAtIndex: VTAccentLight3]), 0x99EBFFu);
  XCTAssertEqual(VTRGB([shades objectAtIndex: VTAccentBase]), 0x0078D4u);
  XCTAssertEqual(VTRGB([shades objectAtIndex: VTAccentDark3]), 0x001A68u);
}

- (void) testShortAccentPaletteIsNoPalette
{
  NSData *palette = [[self windowsDefaultPalette] subdataWithRange:
                                                    NSMakeRange(0, 28)];

  XCTAssertNil([VTAppearance accentShadesFromPalette: palette]);
  XCTAssertNil([VTAppearance accentShadesFromPalette: nil]);
}

- (void) testWithoutShadesTheAccentIsWindowsDefault
{
  VTAppearance *appearance = [[[VTAppearance alloc] init] autorelease];

  XCTAssertFalse([appearance isDark]);
  XCTAssertEqual(VTRGB([appearance accentShade: VTAccentBase]), 0x0078D4u);
  XCTAssertEqual(VTRGB([appearance accentShade: VTAccentDark1]), 0x0067C0u);
  XCTAssertEqualObjects([VTAppearance defaultAccentShades],
                        [VTAppearance accentShadesFromPalette:
                                        [self windowsDefaultPalette]]);
}

- (void) testHighContrastIsOnWithItsEightColours
{
  NSMutableArray *colors = [NSMutableArray array];
  VTAppearance *appearance;
  int i;

  for (i = 0; i < VTSystemColorCount; i++)
    {
      [colors addObject: [NSColor blackColor]];
    }
  [colors replaceObjectAtIndex: VTSystemHighlight
                    withObject: [NSColor colorWithCalibratedRed: 0
                                                          green: 1
                                                           blue: 1
                                                          alpha: 1]];
  appearance = [[[VTAppearance alloc] initWithDark: YES
                                      accentShades: nil
                                      systemColors: colors
                                          fontName: nil
                                          fontSize: 0] autorelease];
  XCTAssertTrue([appearance isHighContrast]);
  XCTAssertEqual(VTRGB([appearance systemColor: VTSystemHighlight]), 0x00FFFFu);

  [colors removeLastObject];
  appearance = [[[VTAppearance alloc] initWithDark: NO
                                      accentShades: nil
                                      systemColors: colors
                                          fontName: nil
                                          fontSize: 0] autorelease];
  XCTAssertFalse([appearance isHighContrast]);
  XCTAssertNil([appearance systemColor: VTSystemHighlight]);
}

- (void) testAFontNeedsANameAndASize
{
  VTAppearance *named, *unsized;

  named = [[[VTAppearance alloc] initWithDark: NO
                                 accentShades: nil
                                 systemColors: nil
                                     fontName: @"Segoe UI"
                                     fontSize: 12] autorelease];
  unsized = [[[VTAppearance alloc] initWithDark: NO
                                   accentShades: nil
                                   systemColors: nil
                                       fontName: @"Segoe UI"
                                       fontSize: 0] autorelease];
  XCTAssertEqualObjects([named fontName], @"Segoe UI");
  XCTAssertEqual([named fontSize], (CGFloat)12);
  XCTAssertNil([unsized fontName]);
}

- (void) testAppearancesAreEqualWhenEverythingIs
{
  NSArray *shades = [VTAppearance defaultAccentShades];
  NSMutableArray *green = [[shades mutableCopy] autorelease];
  VTAppearance *a, *b, *c, *d;

  [green replaceObjectAtIndex: VTAccentBase
                   withObject: [NSColor colorWithCalibratedRed: 0
                                                         green: 0.5
                                                          blue: 0
                                                         alpha: 1]];
  a = [[[VTAppearance alloc] initWithDark: YES accentShades: shades
                             systemColors: nil fontName: @"Segoe UI"
                                 fontSize: 12] autorelease];
  b = [[[VTAppearance alloc] initWithDark: YES accentShades: nil
                             systemColors: nil fontName: @"Segoe UI"
                                 fontSize: 12] autorelease];
  c = [[[VTAppearance alloc] initWithDark: NO accentShades: shades
                             systemColors: nil fontName: @"Segoe UI"
                                 fontSize: 12] autorelease];
  d = [[[VTAppearance alloc] initWithDark: YES accentShades: green
                             systemColors: nil fontName: @"Segoe UI"
                                 fontSize: 12] autorelease];
  XCTAssertTrue([a isEqualToAppearance: b]);
  XCTAssertFalse([a isEqualToAppearance: c]);
  XCTAssertFalse([a isEqualToAppearance: d]);
}

@end
