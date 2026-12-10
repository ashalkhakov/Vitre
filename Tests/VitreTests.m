#import <XCTest/XCTest.h>
#import "Vitre.h"
#import "VTAppearance.h"
#import "VTPalette.h"
#import "VTSystemSettings.h"

@interface VitreTests : XCTestCase
@end

@implementation VitreTests

- (Vitre *) themeWithFont: (NSString *)name size: (CGFloat)size dark: (BOOL)dark
{
  Vitre *theme = [[[Vitre alloc] initWithBundle: nil] autorelease];

  [theme setAppearance: [[[VTAppearance alloc] initWithDark: dark
                                               accentShades: nil
                                               systemColors: nil
                                                   fontName: name
                                                   fontSize: size]
                          autorelease]];
  return theme;
}

/* Fonts are found through the backend, which the application loads. */
+ (void) setUp
{
  [NSApplication sharedApplication];
}

#ifdef _WIN32
#define VTFamily @"Segoe UI"
#define VTRegular @"SegoeUI"
#define VTBold @"SegoeUI-Bold"
#else
#define VTFamily @"DejaVu Sans"
#define VTRegular @"DejaVuSans"
#define VTBold @"DejaVuSans-Bold"
#endif

- (void) testTheSystemFontFamilyBecomesGNUstepsFonts
{
  NSDictionary *domain;

  domain = [[[self themeWithFont: VTFamily size: 12 dark: NO]
              infoDictionary] objectForKey: @"GSThemeDomain"];
  XCTAssertEqualObjects([domain objectForKey: @"NSFont"], VTRegular);
  XCTAssertEqualObjects([domain objectForKey: @"NSBoldFont"], VTBold);
  XCTAssertEqualObjects([domain objectForKey: @"NSFontSize"], @"12");
  XCTAssertEqualObjects([domain objectForKey: @"NSLabelFontSize"], @"12");
}

- (void) testAFamilyGNUstepDoesNotHaveLeavesItsFonts
{
  NSDictionary *domain;

  domain = [[[self themeWithFont: @"No Such Family" size: 12 dark: NO]
              infoDictionary] objectForKey: @"GSThemeDomain"];
  XCTAssertNil([domain objectForKey: @"NSFont"]);
  XCTAssertNil([domain objectForKey: @"NSBoldFont"]);
}

- (void) testWithoutASystemFontGNUstepKeepsItsOwn
{
  NSDictionary *domain;

  domain = [[[self themeWithFont: nil size: 0 dark: NO]
              infoDictionary] objectForKey: @"GSThemeDomain"];
  XCTAssertNil([domain objectForKey: @"NSFont"]);
}

- (void) testColoursFollowTheAppearance
{
  Vitre *theme = [self themeWithFont: nil size: 0 dark: NO];
  NSColor *light, *dark;

  light = [[theme colors] colorWithKey: @"windowBackgroundColor"];
  [theme setAppearance: [[[VTAppearance alloc] initWithDark: YES
                                               accentShades: nil
                                               systemColors: nil
                                                   fontName: nil
                                                   fontSize: 0] autorelease]];
  dark = [[theme colors] colorWithKey: @"windowBackgroundColor"];
  XCTAssertNotNil(light);
  XCTAssertFalse([light isEqual: dark]);
  XCTAssertEqualObjects(dark, [[theme palette] solidColorForToken:
                                                 @"SolidBackgroundFillColorBase"]);
}

- (void) testWindowsDefaultPrinterIsGNUstepsDefaultPrinter
{
  NSDictionary *domain;

  domain = [[[self themeWithFont: VTFamily size: 12 dark: NO]
              infoDictionary] objectForKey: @"GSThemeDomain"];
  XCTAssertEqualObjects([domain objectForKey: @"GSWIN32DefaultPrinter"],
                        [VTSystemSettings defaultPrinterName]);
}

/* The theme as built, beside the tests (make check builds it first). */
- (NSBundle *) builtTheme
{
  NSString *path = [[[NSFileManager defaultManager] currentDirectoryPath]
                     stringByAppendingPathComponent: @"../Vitre.theme"];

  return [NSBundle bundleWithPath: [path stringByStandardizingPath]];
}

- (void) testTheBuiltThemeHasItsIconAndPreview
{
  NSBundle *bundle = [self builtTheme];
  NSDictionary *info = [bundle infoDictionary];
  Vitre *theme;

  XCTAssertNotNil(bundle);
  XCTAssertNotNil([bundle pathForResource:
    [[info objectForKey: @"GSThemeIcon"] stringByDeletingPathExtension]
                                   ofType: @"png"]);
  XCTAssertNotNil([bundle pathForResource:
    [info objectForKey: @"GSThemePreview"] ofType: nil]);
  theme = [[[Vitre alloc] initWithBundle: bundle] autorelease];
  XCTAssertEqualWithAccuracy([[theme icon] size].width, 48.0, 0.01);
}

@end
