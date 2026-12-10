#import <XCTest/XCTest.h>
#import <AppKit/AppKit.h>
#import "VTAppearance.h"
#import "VTPalette.h"

static unsigned int
VTARGB(NSColor *color)
{
  CGFloat r, g, b, a;

  [[color colorUsingColorSpaceName: NSCalibratedRGBColorSpace]
    getRed: &r green: &g blue: &b alpha: &a];
  return ((unsigned int)(a * 255 + 0.5) << 24)
    | ((unsigned int)(r * 255 + 0.5) << 16)
    | ((unsigned int)(g * 255 + 0.5) << 8)
    | (unsigned int)(b * 255 + 0.5);
}

@interface VTPaletteTests : XCTestCase
@end

@implementation VTPaletteTests

- (VTPalette *) paletteDark: (BOOL)dark
{
  VTAppearance *appearance;

  appearance = [[[VTAppearance alloc] initWithDark: dark
                                      accentShades: nil
                                      systemColors: nil
                                          fontName: nil
                                          fontSize: 0] autorelease];
  return [VTPalette paletteWithAppearance: appearance];
}

- (VTPalette *) highContrastPalette
{
  NSMutableArray *colors = [NSMutableArray array];
  VTAppearance *appearance;
  int i;

  for (i = 0; i < VTSystemColorCount; i++)
    {
      [colors addObject: [NSColor colorWithCalibratedRed: i / 10.0
                                                   green: 0
                                                    blue: 0
                                                   alpha: 1]];
    }
  appearance = [[[VTAppearance alloc] initWithDark: NO
                                      accentShades: nil
                                      systemColors: colors
                                          fontName: nil
                                          fontSize: 0] autorelease];
  return [VTPalette paletteWithAppearance: appearance];
}

- (void) testTokensTakeWinUIsLightAndDarkValues
{
  VTPalette *light = [self paletteDark: NO];
  VTPalette *dark = [self paletteDark: YES];

  XCTAssertEqual(VTARGB([light colorForToken: @"TextFillColorPrimary"]),
                 0xE4000000u);
  XCTAssertEqual(VTARGB([dark colorForToken: @"TextFillColorPrimary"]),
                 0xFFFFFFFFu);
  XCTAssertEqual(VTARGB([light colorForToken: @"SolidBackgroundFillColorBase"]),
                 0xFFF3F3F3u);
  XCTAssertEqual(VTARGB([dark colorForToken: @"SolidBackgroundFillColorBase"]),
                 0xFF202020u);
  XCTAssertEqual(VTARGB([dark colorForToken: @"ControlFillColorDefault"]),
                 0x0FFFFFFFu);
}

- (void) testAccentFillIsDark1InLightAndLight2InDark
{
  XCTAssertEqual(VTARGB([[self paletteDark: NO]
                          colorForToken: @"AccentFillColorDefault"]),
                 0xFF0067C0u);
  XCTAssertEqual(VTARGB([[self paletteDark: YES]
                          colorForToken: @"AccentFillColorDefault"]),
                 0xFF4CC2FFu);
  XCTAssertEqual(VTARGB([[self paletteDark: NO]
                          colorForToken: @"AccentFillColorSecondary"]) >> 24,
                 0xE6u);
}

- (void) testTheAccentsShadesAreTokens
{
  XCTAssertEqual(VTARGB([[self paletteDark: NO]
                          colorForToken: @"SystemAccentColorDark1"]),
                 0xFF0067C0u);
  XCTAssertEqual(VTARGB([[self paletteDark: NO]
                          colorForToken: @"SystemAccentColor"]),
                 0xFF0078D4u);
  XCTAssertNil([[self paletteDark: NO] colorForToken: @"SystemAccentColorDark9"]);
}

- (void) testAFocusedTextBoxsBorderHasATwoPixelAccentEdge
{
  VTPalette *palette = [self paletteDark: NO];
  NSString *token = [palette tokenForPart: @"TextControlBorderBrush"
                                    state: VTStateFocused];
  VTElevationBorder border;

  XCTAssertEqualObjects(token, @"TextControlElevationBorderFocused");
  XCTAssertTrue([palette isElevationBorder: token border: &border]);
  XCTAssertEqual(border.edgeWidth, 2.0);
  XCTAssertTrue(border.edgeAtBottom);
  XCTAssertEqual(VTARGB(border.edge), 0xFF0067C0u);
  XCTAssertTrue([[self paletteDark: YES] isElevationBorder: token
                                                     border: &border]);
  XCTAssertEqual(VTARGB(border.edge), 0xFF4CC2FFu);
}

- (void) testUnknownTokenHasNoColour
{
  XCTAssertNil([[self paletteDark: NO] colorForToken: @"NoSuchToken"]);
  XCTAssertNil([[self paletteDark: NO] solidColorForToken: @"NoSuchToken"]);
}

- (void) testSolidColourIsTheTokenOverTheWindowBackground
{
  /* #B3FFFFFF over #F3F3F3: 0.7 * 255 + 0.3 * 243 = 251.4 */
  XCTAssertEqual(VTARGB([[self paletteDark: NO]
                          solidColorForToken: @"ControlFillColorDefault"]),
                 0xFFFBFBFBu);
  /* #0FFFFFFF over #202020: 32 + 223 * 15 / 255 = 45.1 */
  XCTAssertEqual(VTARGB([[self paletteDark: YES]
                          solidColorForToken: @"ControlFillColorDefault"]),
                 0xFF2D2D2Du);
}

- (void) testHighContrastTakesTheSystemColours
{
  VTPalette *hc = [self highContrastPalette];
  VTAppearance *appearance = [hc appearance];

  XCTAssertEqualObjects([hc colorForToken: @"TextFillColorPrimary"],
                        [appearance systemColor: VTSystemWindowText]);
  XCTAssertEqualObjects([hc colorForToken: @"TextFillColorDisabled"],
                        [appearance systemColor: VTSystemGrayText]);
  XCTAssertEqualObjects([hc colorForToken: @"SolidBackgroundFillColorBase"],
                        [appearance systemColor: VTSystemWindow]);
  XCTAssertEqualObjects([hc colorForToken: @"ControlFillColorDefault"],
                        [appearance systemColor: VTSystemButtonFace]);
  XCTAssertEqualObjects([hc colorForToken: @"AccentFillColorDefault"],
                        [appearance systemColor: VTSystemHighlight]);
  XCTAssertEqualObjects([hc colorForToken: @"TextOnAccentFillColorPrimary"],
                        [appearance systemColor: VTSystemHighlightText]);
}

- (void) testSystemColourListHasEveryGNUstepColourOpaque
{
  static NSString *names[] = {
    @"alternateRowBackgroundColor", @"alternateSelectedControlColor",
    @"alternateSelectedControlTextColor", @"controlBackgroundColor",
    @"controlColor", @"controlDarkShadowColor", @"controlHighlightColor",
    @"controlLightHighlightColor", @"controlShadowColor", @"controlTextColor",
    @"disabledControlTextColor", @"gridColor", @"headerColor",
    @"headerTextColor", @"highlightColor", @"keyboardFocusIndicatorColor",
    @"knobColor", @"labelColor", @"quaternaryLabelColor",
    @"rowBackgroundColor", @"scrollBarColor", @"secondaryLabelColor",
    @"secondarySelectedControlColor", @"selectedControlColor",
    @"selectedControlTextColor", @"selectedKnobColor",
    @"selectedMenuItemColor", @"selectedMenuItemTextColor",
    @"selectedTextBackgroundColor", @"selectedTextColor", @"shadowColor",
    @"tertiaryLabelColor", @"textBackgroundColor", @"textColor",
    @"toolTipColor", @"toolTipTextColor", @"windowBackgroundColor",
    @"windowFrameColor", @"windowFrameTextColor"
  };
  NSColorList *list = [[self paletteDark: YES] systemColorList];
  unsigned int i;

  XCTAssertEqualObjects([list name], @"System");
  for (i = 0; i < sizeof(names) / sizeof(names[0]); i++)
    {
      NSColor *color = [list colorWithKey: names[i]];

      XCTAssertNotNil(color, @"%@", names[i]);
      XCTAssertEqual(VTARGB(color) >> 24, 0xFFu, @"%@", names[i]);
    }
  XCTAssertEqual(VTARGB([list colorWithKey: @"windowBackgroundColor"]),
                 0xFF202020u);
}

@end
