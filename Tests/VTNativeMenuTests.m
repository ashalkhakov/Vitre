#import <XCTest/XCTest.h>
#import <AppKit/AppKit.h>
#import "VTNativeMenu.h"

@interface VTNativeMenuTests : XCTestCase
@end

@implementation VTNativeMenuTests

- (NSMenuItem *) itemTitled: (NSString *)title
                        key: (NSString *)key
                  modifiers: (NSUInteger)modifiers
{
  NSMenuItem *item = [[[NSMenuItem alloc] initWithTitle: title
                                                 action: NULL
                                          keyEquivalent: key] autorelease];

  [item setKeyEquivalentModifierMask: modifiers];
  return item;
}

- (void) testAShortcutIsWrittenAsWindowsWritesIt
{
  XCTAssertEqualObjects([[self itemTitled: @"Save" key: @"s"
                                modifiers: NSCommandKeyMask]
                          vtNativeKeyEquivalent], @"Ctrl+S");
  XCTAssertEqualObjects([[self itemTitled: @"Redo" key: @"Z"
                                modifiers: NSCommandKeyMask]
                          vtNativeKeyEquivalent], @"Ctrl+Shift+Z");
  XCTAssertEqualObjects([[self itemTitled: @"Help" key: @""
                                modifiers: 0]
                          vtNativeKeyEquivalent], @"F1");
  XCTAssertNil([[self itemTitled: @"About" key: @"" modifiers: 0]
                 vtNativeKeyEquivalent]);
}

- (void) testSiblingsChooseDifferentLetters
{
  NSMutableSet *marked = [NSMutableSet set];

  XCTAssertEqualObjects([[self itemTitled: @"Save" key: @"s"
                                modifiers: NSCommandKeyMask]
                          vtNativeTitleAvoiding: marked],
                        @"&Save\tCtrl+S");
  XCTAssertEqualObjects([[self itemTitled: @"Save As…" key: @""
                                modifiers: 0]
                          vtNativeTitleAvoiding: marked],
                        @"S&ave As…");
  XCTAssertEqualObjects([[self itemTitled: @"Fish & Chips" key: @""
                                modifiers: 0]
                          vtNativeTitleAvoiding: marked],
                        @"&Fish && Chips");
}

#ifdef _WIN32

- (NSString *) stringOf: (HMENU)handle at: (int)position
{
  wchar_t text[256];
  int length = GetMenuStringW(handle, position, text, 255, MF_BYPOSITION);

  return [NSString stringWithCharacters: (const unichar *)text
                                 length: length];
}

- (void) testAMenuBarHasTheMenusItemsAndChoosesThem
{
  NSMenu *main = [[[NSMenu alloc] initWithTitle: @"Main"] autorelease];
  NSMenu *file = [[[NSMenu alloc] initWithTitle: @"File"] autorelease];
  NSMenuItem *save = [self itemTitled: @"Save" key: @"s"
                            modifiers: NSCommandKeyMask];
  VTNativeMenu *native;
  HMENU bar, sub;

  [file addItem: [self itemTitled: @"Open…" key: @"o"
                        modifiers: NSCommandKeyMask]];
  [file addItem: [NSMenuItem separatorItem]];
  [file addItem: save];
  [[main addItemWithTitle: @"File" action: NULL keyEquivalent: @""]
    setSubmenu: file];

  native = [[[VTNativeMenu alloc] initWithMenu: main popUp: NO] autorelease];
  bar = [native newHandle];
  XCTAssertEqual(GetMenuItemCount(bar), 1);
  XCTAssertEqualObjects([self stringOf: bar at: 0], @"&File");
  sub = GetSubMenu(bar, 0);
  XCTAssertEqual(GetMenuItemCount(sub), 3);
  XCTAssertEqualObjects([self stringOf: sub at: 2], @"&Save\tCtrl+S");
  XCTAssertTrue((GetMenuState(sub, 1, MF_BYPOSITION) & MF_SEPARATOR) != 0);
  XCTAssertEqual([native itemForCommand: GetMenuItemID(sub, 2)], save);
  XCTAssertNil([native itemForCommand: 0]);
  DestroyMenu(bar);
}

#endif

@end
