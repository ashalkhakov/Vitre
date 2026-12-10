#import <XCTest/XCTest.h>
#import <AppKit/AppKit.h>
#import "VTAppearance.h"
#import "VTSystemSettings.h"

@interface VTSystemSettingsTests : XCTestCase
@end

@implementation VTSystemSettingsTests

#ifdef _WIN32

- (void) testWindowsHasAnAccentPalette
{
  NSData *palette = [VTSystemSettings accentPalette];

  XCTAssertEqual([palette length], (NSUInteger)32);
  XCTAssertNotNil([VTAppearance accentShadesFromPalette: palette]);
}

- (void) testWindowsHasAMessageFont
{
  XCTAssertTrue([[VTSystemSettings messageFontName] length] > 0);
  XCTAssertTrue([VTSystemSettings messageFontSize] >= 8);
  XCTAssertTrue([VTSystemSettings messageFontSize] <= 48);
}

- (void) testTheDarkDefaultDecidesForOneApplication
{
  NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];

  [defaults setBool: YES forKey: @"VitreDark"];
  XCTAssertTrue([VTSystemSettings appsUseDarkTheme]);
  [defaults setBool: NO forKey: @"VitreDark"];
  XCTAssertFalse([VTSystemSettings appsUseDarkTheme]);
  [defaults removeObjectForKey: @"VitreDark"];
}

- (void) testTheCurrentAppearanceIsWhatWindowsHas
{
  VTAppearance *appearance = [VTAppearance currentAppearance];

  XCTAssertEqual([appearance isDark], [VTSystemSettings appsUseDarkTheme]);
  XCTAssertEqual([appearance isHighContrast],
                 [VTSystemSettings highContrastColors] != nil);
  XCTAssertEqualObjects([appearance fontName],
                        [VTSystemSettings messageFontName]);
}

#else

- (void) testElsewhereTheDarkDefaultStandsForWindowsSetting
{
  NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];

  [defaults setBool: YES forKey: @"VitreDark"];
  XCTAssertTrue([VTSystemSettings appsUseDarkTheme]);
  [defaults removeObjectForKey: @"VitreDark"];
  XCTAssertFalse([VTSystemSettings appsUseDarkTheme]);
  XCTAssertNil([VTSystemSettings accentPalette]);
  XCTAssertNil([VTSystemSettings highContrastColors]);
  XCTAssertNil([VTSystemSettings messageFontName]);
}

#endif

@end
