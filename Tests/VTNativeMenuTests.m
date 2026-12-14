#import <XCTest/XCTest.h>
#import <AppKit/AppKit.h>
#import "VTNativeMenu.h"
#import "Vitre.h"
#import "VTWin32.h"

@interface VTNativeMenuTests : XCTestCase
{
  CGFloat smallestContent;
  BOOL allowsSave;
}
@end

@implementation VTNativeMenuTests

/* Menus and windows need the application. */
+ (void) setUp
{
  [NSApplication sharedApplication];
}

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

/* The theme as built, beside the tests (make check builds it first). */
- (Vitre *) builtTheme
{
  NSString *path = [[[NSFileManager defaultManager] currentDirectoryPath]
                     stringByAppendingPathComponent: @"../Vitre.theme"];

  return [[[Vitre alloc] initWithBundle:
    [NSBundle bundleWithPath: [path stringByStandardizingPath]]] autorelease];
}

/* A main menu with the menus named. */
- (NSMenu *) mainMenuWith: (NSArray *)titles
{
  NSMenu *main = [[[NSMenu alloc] initWithTitle: @"Main"] autorelease];
  NSEnumerator *e = [titles objectEnumerator];
  NSString *title;

  while ((title = [e nextObject]) != nil)
    {
      [[main addItemWithTitle: title action: NULL keyEquivalent: @""]
        setSubmenu: [[[NSMenu alloc] initWithTitle: title] autorelease]];
    }
  return main;
}

- (void) contentFrameChanged: (NSNotification *)notification
{
  smallestContent = MIN(smallestContent,
                        [[notification object] frame].size.height);
}

/* Shows a window with theme current and main as the application's main
   menu, sizes its content, lets the run loop finish what that started,
   and answers the window's content height and how much taller than its
   content the window is beyond its title bar and borders; the smallest
   height the content had since it was sized is in smallestContent. */
- (NSSize) contentAndMenuHeightsOfWindowWithTheme: (Vitre *)theme
                                         mainMenu: (NSMenu *)main
                                            width: (CGFloat)width
                                      contentSize: (NSSize)size
                                       menuHeight: (CGFloat *)menuHeight
{
  GSTheme *previous = [[GSTheme theme] retain];
  NSMenu *previousMenu = [[NSApp mainMenu] retain];
  NSUInteger style = NSTitledWindowMask | NSClosableWindowMask;
  NSWindow *window;
  NSSize heights;

  [GSTheme setTheme: theme];
  window = [[NSWindow alloc]
             initWithContentRect: NSMakeRect(100, 100, width, 200)
                       styleMask: style
                         backing: NSBackingStoreBuffered
                           defer: NO];
  [window setReleasedWhenClosed: NO];
  [window orderFront: nil];
  [NSApp setMainMenu: main];
  [window setContentSize: size];
  smallestContent = [[window contentView] frame].size.height;
  [[window contentView] setPostsFrameChangedNotifications: YES];
  [[NSNotificationCenter defaultCenter]
    addObserver: self
       selector: @selector(contentFrameChanged:)
           name: NSViewFrameDidChangeNotification
         object: [window contentView]];
  [[NSRunLoop currentRunLoop] runUntilDate:
    [NSDate dateWithTimeIntervalSinceNow: 0.3]];

  XCTAssertTrue(GetMenu(VTWindowHandle(window)) != NULL);
  XCTAssertEqual([window menu], main);
  *menuHeight = [theme menuHeightForWindow: window];
  heights.width = [[window contentView] frame].size.height;
  heights.height = [window frame].size.height
    - [NSWindow frameRectForContentRect:
                  NSMakeRect(0, 0, size.width, size.height)
                              styleMask: style].size.height;

  [[NSNotificationCenter defaultCenter] removeObserver: self];
  [window close];
  [window release];
  [NSApp setMainMenu: previousMenu];
  [previousMenu release];
  [GSTheme setTheme: previous];
  [previous release];
  return heights;
}

- (void) testAWindowKeepsItsContentSizeUnderTheMainMenuBar
{
  CGFloat bar;
  NSSize heights = [self contentAndMenuHeightsOfWindowWithTheme: [self builtTheme]
    mainMenu: [self mainMenuWith: [NSArray arrayWithObject: @"File"]]
       width: 300
 contentSize: NSMakeSize(300, 180)
  menuHeight: &bar];

  XCTAssertEqualWithAccuracy(heights.width, 180, 0.5);
  XCTAssertEqualWithAccuracy(heights.height, bar, 0.5);
}

- (void) testAWindowGrowsWhenItsMenuBarWrapsOntoMoreRows
{
  CGFloat bar;
  NSSize heights = [self contentAndMenuHeightsOfWindowWithTheme: [self builtTheme]
    mainMenu: [self mainMenuWith: [NSArray arrayWithObjects: @"Calculator",
                @"File", @"Edit", @"View", @"Convert", @"Window", @"Help", nil]]
       width: 600
 contentSize: NSMakeSize(150, 180)
  menuHeight: &bar];

  XCTAssertGreaterThan(bar, GetSystemMetrics(SM_CYMENU) + 1);
  XCTAssertEqualWithAccuracy(heights.width, 180, 0.5);
  XCTAssertEqualWithAccuracy(smallestContent, 180, 0.5);
  XCTAssertEqualWithAccuracy(heights.height, bar, 0.5);
}

- (void) testAWindowOrderedInAfterTheMainMenuHasItsMenuBar
{
  GSTheme *previous = [[GSTheme theme] retain];
  NSMenu *previousMenu = [[NSApp mainMenu] retain];
  NSMenu *main = [self mainMenuWith: [NSArray arrayWithObject: @"File"]];
  NSWindow *window;

  [GSTheme setTheme: [self builtTheme]];
  [NSApp setMainMenu: main];
  [[NSRunLoop currentRunLoop] runUntilDate:
    [NSDate dateWithTimeIntervalSinceNow: 0.3]];
  window = [[NSWindow alloc]
             initWithContentRect: NSMakeRect(100, 100, 300, 200)
                       styleMask: NSTitledWindowMask | NSClosableWindowMask
                         backing: NSBackingStoreBuffered
                           defer: NO];
  [window setReleasedWhenClosed: NO];
  [window orderFront: nil];
  [[NSRunLoop currentRunLoop] runUntilDate:
    [NSDate dateWithTimeIntervalSinceNow: 0.3]];

  XCTAssertTrue(GetMenu(VTWindowHandle(window)) != NULL);
  XCTAssertEqual([window menu], main);

  [window close];
  [window release];
  [NSApp setMainMenu: previousMenu];
  [previousMenu release];
  [GSTheme setTheme: previous];
  [previous release];
}

- (void) testAWindowRunModallyHasNoMenuBar
{
  GSTheme *previous = [[GSTheme theme] retain];
  NSMenu *previousMenu = [[NSApp mainMenu] retain];
  NSMenu *main = [self mainMenuWith: [NSArray arrayWithObject: @"File"]];
  NSWindow *window;
  NSModalSession session;

  [GSTheme setTheme: [self builtTheme]];
  [NSApp setMainMenu: main];
  [[NSRunLoop currentRunLoop] runUntilDate:
    [NSDate dateWithTimeIntervalSinceNow: 0.3]];
  window = [[NSWindow alloc]
             initWithContentRect: NSMakeRect(100, 100, 300, 200)
                       styleMask: NSTitledWindowMask | NSClosableWindowMask
                         backing: NSBackingStoreBuffered
                           defer: NO];
  [window setReleasedWhenClosed: NO];
  session = [NSApp beginModalSessionForWindow: window];
  [NSApp runModalSession: session];

  XCTAssertTrue(GetMenu(VTWindowHandle(window)) == NULL);
  [(Vitre *)[GSTheme theme] updateAllWindowsWithMenu: main];
  XCTAssertTrue(GetMenu(VTWindowHandle(window)) == NULL);

  [NSApp endModalSession: session];
  [window close];
  [window release];
  [NSApp setMainMenu: previousMenu];
  [previousMenu release];
  [GSTheme setTheme: previous];
  [previous release];
}

- (void) vtTestSave: (id)sender
{
}

- (BOOL) validateMenuItem: (NSMenuItem *)item
{
  [item setState: allowsSave ? NSOnState : NSOffState];
  return allowsSave;
}

- (void) testAMenuShowsItsItemsAsValidatedWhenItOpens
{
  GSTheme *previous = [[GSTheme theme] retain];
  NSMenu *previousMenu = [[NSApp mainMenu] retain];
  NSMenu *main = [self mainMenuWith: [NSArray arrayWithObject: @"File"]];
  NSMenu *file = [[main itemAtIndex: 0] submenu];
  NSMenuItem *save = (NSMenuItem *)[file addItemWithTitle: @"Save"
                                     action: @selector(vtTestSave:)
                              keyEquivalent: @"s"];
  NSWindow *window;
  HWND hwnd;
  HMENU sub;

  [save setTarget: self];
  [GSTheme setTheme: [self builtTheme]];
  window = [[NSWindow alloc]
             initWithContentRect: NSMakeRect(100, 100, 300, 200)
                       styleMask: NSTitledWindowMask | NSClosableWindowMask
                         backing: NSBackingStoreBuffered
                           defer: NO];
  [window setReleasedWhenClosed: NO];
  [window orderFront: nil];
  allowsSave = NO;
  [file update];
  [NSApp setMainMenu: main];
  [[NSRunLoop currentRunLoop] runUntilDate:
    [NSDate dateWithTimeIntervalSinceNow: 0.3]];
  hwnd = VTWindowHandle(window);
  sub = GetSubMenu(GetMenu(hwnd), [main indexOfItemWithSubmenu: file]);
  XCTAssertTrue(sub != NULL);
  XCTAssertTrue((GetMenuState(sub, 0, MF_BYPOSITION) & MF_GRAYED) != 0);

  allowsSave = YES;
  SendMessageW(hwnd, WM_INITMENUPOPUP, (WPARAM)sub, MAKELPARAM(0, FALSE));
  XCTAssertEqual(GetMenuState(sub, 0, MF_BYPOSITION) & MF_GRAYED, 0u);
  XCTAssertTrue((GetMenuState(sub, 0, MF_BYPOSITION) & MF_CHECKED) != 0);

  [window close];
  [window release];
  [NSApp setMainMenu: previousMenu];
  [previousMenu release];
  [GSTheme setTheme: previous];
  [previous release];
}

#endif

@end
