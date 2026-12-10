#import <XCTest/XCTest.h>
#import <AppKit/AppKit.h>
#import "Vitre.h"
#import "VTFilePanels.h"
#import "VTPrintPanels.h"

@interface VTHidingDelegate : NSObject
@end

@implementation VTHidingDelegate
- (BOOL) panel: (id)sender shouldShowFilename: (NSString *)filename
{
  return NO;
}
@end

@interface VTPanelTests : XCTestCase
@end

@implementation VTPanelTests

+ (void) setUp
{
  [NSApplication sharedApplication];
}

/* An absolute folder on any system. */
- (NSString *) folder
{
  return [NSTemporaryDirectory() stringByStandardizingPath];
}

- (NSArray *) filter: (NSString *)name pattern: (NSString *)pattern
{
  return [NSArray arrayWithObjects: name, pattern, nil];
}

- (void) testASavePanelListsEachTypeAndAllFilesWhenOthersAreAllowed
{
  VTSavePanel *panel = [[[VTSavePanel alloc] init] autorelease];

  [panel setAllowedFileTypes: [NSArray arrayWithObjects: @"txt", @"rtf", nil]];
  [panel setAllowsOtherFileTypes: NO];
  XCTAssertEqualObjects([panel vtFileTypeFilters],
    ([NSArray arrayWithObjects:
      [self filter: @"TXT (*.txt)" pattern: @"*.txt"],
      [self filter: @"RTF (*.rtf)" pattern: @"*.rtf"], nil]));
  [panel setAllowsOtherFileTypes: YES];
  XCTAssertEqualObjects([[[panel vtFileTypeFilters] lastObject]
                          objectAtIndex: 1], @"*.*");
}

- (void) testAnOpenPanelListsItsTypesTogether
{
  VTOpenPanel *panel = [[[VTOpenPanel alloc] init] autorelease];

  [panel setAllowedFileTypes: [NSArray arrayWithObjects: @"txt", @"rtf", nil]];
  XCTAssertEqualObjects([panel vtFileTypeFilters],
    ([NSArray arrayWithObject:
      [self filter: @"TXT, RTF (*.txt;*.rtf)" pattern: @"*.txt;*.rtf"]]));
  [panel setAllowedFileTypes: [NSArray arrayWithObjects: @"txt", @"", nil]];
  XCTAssertEqual([[panel vtFileTypeFilters] count], (NSUInteger)2);
  [panel setAllowedFileTypes: nil];
  XCTAssertEqual([[panel vtFileTypeFilters] count], (NSUInteger)0);
}

- (void) testWindowsDialogTakesNoAccessoryHidingDelegateOrFilesWithFolders
{
  VTOpenPanel *panel = [[[VTOpenPanel alloc] init] autorelease];
  VTHidingDelegate *delegate = [[[VTHidingDelegate alloc] init] autorelease];
  NSView *view = [[[NSView alloc] initWithFrame: NSMakeRect(0, 0, 10, 10)]
                   autorelease];

  [panel setCanChooseFiles: YES];
  [panel setCanChooseDirectories: NO];
  XCTAssertTrue([panel vtFitsNativeDialog]);
  [panel setCanChooseDirectories: YES];
  XCTAssertFalse([panel vtFitsNativeDialog]);
  [panel setCanChooseFiles: NO];
  XCTAssertTrue([panel vtFitsNativeDialog]);
  [panel setAccessoryView: view];
  XCTAssertFalse([panel vtFitsNativeDialog]);
  [panel setAccessoryView: nil];
  [panel setDelegate: delegate];
  XCTAssertFalse([panel vtFitsNativeDialog]);
  [panel setDelegate: nil];
}

- (void) testAnOpenPanelAnswersThePathsChosen
{
  VTOpenPanel *panel = [[[VTOpenPanel alloc] init] autorelease];
  NSString *folder = [self folder];
  NSArray *paths = [NSArray arrayWithObjects:
    [folder stringByAppendingPathComponent: @"a.txt"],
    [folder stringByAppendingPathComponent: @"b.txt"], nil];

  [panel vtTakePaths: paths];
  XCTAssertEqualObjects([panel filenames], paths);
  XCTAssertEqualObjects([[[[panel URLs] objectAtIndex: 1] path]
                          lastPathComponent], @"b.txt");
  XCTAssertEqualObjects([panel directory], folder);
}

- (void) testASavePanelAnswersThePathChosen
{
  VTSavePanel *panel = [[[VTSavePanel alloc] init] autorelease];
  NSString *folder = [self folder];
  NSString *path = [folder stringByAppendingPathComponent: @"report.txt"];

  [panel setAllowedFileTypes: nil];
  [panel vtTakePaths: [NSArray arrayWithObject: path]];
  XCTAssertEqualObjects([panel filename], path);
  XCTAssertEqualObjects([panel directory], folder);
}

#ifndef _WIN32
- (void) testOffWindowsThereIsNoNativeDialog
{
  VTSavePanel *panel = [[[VTSavePanel alloc] init] autorelease];

  XCTAssertEqual([panel vtRunNativeDialogForDirectory: nil
                                                 file: nil
                                               window: nil],
                 VTNoNativeDialog);
}
#endif

- (void) testTheThemeHandsOutWindowsPanelsOnWindowsOnly
{
  Vitre *theme = [[[Vitre alloc] initWithBundle: nil] autorelease];

#ifdef _WIN32
  XCTAssertEqual([theme openPanelClass], [VTOpenPanel class]);
  XCTAssertEqual([theme savePanelClass], [VTSavePanel class]);
  XCTAssertEqual([theme printPanelClass], [VTPrintPanel class]);
  XCTAssertEqual([theme pageLayoutClass], [VTPageLayout class]);
#else
  XCTAssertEqual([theme openPanelClass], [NSOpenPanel class]);
  XCTAssertEqual([theme savePanelClass], [NSSavePanel class]);
#endif
}

- (void) testWindowsPapersHaveTheirPPDNamesAndSizes
{
  NSSize a4 = [NSPrintInfo vtSizeOfWindowsPaper: 9];

  XCTAssertEqualObjects([NSPrintInfo vtPaperNameForWindowsPaper: 9], @"A4");
  XCTAssertEqual([NSPrintInfo vtWindowsPaperForName: @"letter"], 1);
  XCTAssertEqual([NSPrintInfo vtWindowsPaperForName: @"Folio"], 0);
  XCTAssertNil([NSPrintInfo vtPaperNameForWindowsPaper: 999]);
  XCTAssertEqualWithAccuracy(a4.width, 595.0, 0.01);
  XCTAssertEqualWithAccuracy(a4.height, 842.0, 0.01);
}

- (void) testAPrintInfoTakesAPaperTurnedToItsOrientation
{
  NSPrintInfo *info = [[[NSPrintInfo alloc] initWithDictionary: nil]
                        autorelease];

  [info vtTakePaperNamed: @"A4"
                    size: NSMakeSize(595, 842)
             orientation: NSLandscapeOrientation];
  XCTAssertEqualObjects([info paperName], @"A4");
  XCTAssertEqual([info orientation], NSLandscapeOrientation);
  XCTAssertEqualWithAccuracy([info paperSize].width, 842.0, 0.01);
  XCTAssertEqualWithAccuracy([info paperSize].height, 595.0, 0.01);
}

- (void) testHundredthsOfAMillimetreAndPointsConvert
{
  XCTAssertEqualWithAccuracy(VTPointsFromHundredthsOfMillimetre(2540),
                             72.0, 0.0001);
  XCTAssertEqual(VTHundredthsOfMillimetreFromPoints(72), 2540L);
  XCTAssertEqual(VTHundredthsOfMillimetreFromPoints(
                   VTPointsFromHundredthsOfMillimetre(2000)), 2000L);
}

@end
