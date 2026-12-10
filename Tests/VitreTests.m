#import <XCTest/XCTest.h>
#import "Vitre.h"
#import "VTAppearance.h"
#import "VTPalette.h"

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

- (void) testTheSystemFontBecomesGNUstepsFont
{
  NSDictionary *domain;

  domain = [[[self themeWithFont: @"Segoe UI" size: 12 dark: NO]
              infoDictionary] objectForKey: @"GSThemeDomain"];
  XCTAssertEqualObjects([domain objectForKey: @"NSFont"], @"Segoe UI");
  XCTAssertEqualObjects([domain objectForKey: @"NSFontSize"], @"12");
  XCTAssertEqualObjects([domain objectForKey: @"NSLabelFontSize"], @"12");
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

@end
