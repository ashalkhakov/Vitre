#import "VTShowcaseController.h"

#ifdef _WIN32
#include <windows.h>

/* The whole window as Windows shows it, its frame and menu bar too. */
static NSBitmapImageRep *
VTWindowPicture(NSWindow *window)
{
  HWND hwnd = (HWND)(intptr_t)[window windowNumber];
  NSBitmapImageRep *rep;
  BITMAPINFO info;
  unsigned char *p;
  HDC screen, memory;
  HBITMAP bitmap;
  RECT rect;
  int w, h, i;

  GetWindowRect(hwnd, &rect);
  w = rect.right - rect.left;
  h = rect.bottom - rect.top;
  screen = GetDC(NULL);
  memory = CreateCompatibleDC(screen);
  bitmap = CreateCompatibleBitmap(screen, w, h);
  SelectObject(memory, bitmap);
  PrintWindow(hwnd, memory, 2 /* PW_RENDERFULLCONTENT */);
  rep = [[[NSBitmapImageRep alloc] initWithBitmapDataPlanes: NULL
                                                 pixelsWide: w
                                                 pixelsHigh: h
                                              bitsPerSample: 8
                                            samplesPerPixel: 4
                                                   hasAlpha: YES
                                                   isPlanar: NO
                                             colorSpaceName: NSDeviceRGBColorSpace
                                                bytesPerRow: w * 4
                                               bitsPerPixel: 32] autorelease];
  memset(&info, 0, sizeof(info));
  info.bmiHeader.biSize = sizeof(info.bmiHeader);
  info.bmiHeader.biWidth = w;
  info.bmiHeader.biHeight = -h;
  info.bmiHeader.biPlanes = 1;
  info.bmiHeader.biBitCount = 32;
  info.bmiHeader.biCompression = BI_RGB;
  GetDIBits(memory, bitmap, 0, h, [rep bitmapData], &info, DIB_RGB_COLORS);
  for (i = 0, p = [rep bitmapData]; i < w * h; i++, p += 4)
    {
      unsigned char b = p[0];

      p[0] = p[2];
      p[2] = b;
      p[3] = 255;
    }
  DeleteObject(bitmap);
  DeleteDC(memory);
  ReleaseDC(NULL, screen);
  return rep;
}
#endif

/* The files the table lists, and the folders the outline and the browser
   show. */
static NSArray *
VTFiles(void)
{
  static NSArray *files = nil;

  if (files == nil)
    {
      NSMutableArray *rows = [[NSMutableArray alloc] init];
      int i;

      for (i = 1; i <= 24; i++)
        {
          [rows addObject: [NSArray arrayWithObjects:
            [NSString stringWithFormat: @"Report %02d.txt", i],
            i % 3 == 0 ? @"Folder" : @"Text",
            [NSString stringWithFormat: @"%d KB", i * 7], nil]];
        }
      files = rows;
    }
  return files;
}

static NSDictionary *
VTFolders(void)
{
  static NSDictionary *folders = nil;

  if (folders == nil)
    {
      folders = [[NSDictionary alloc] initWithObjectsAndKeys:
        [NSArray arrayWithObjects: @"Documents", @"Pictures", @"Music", nil],
        @"",
        [NSArray arrayWithObjects: @"Letters", @"Reports", @"Taxes", nil],
        @"Documents",
        [NSArray arrayWithObjects: @"2025", @"2026", nil], @"Pictures",
        [NSArray arrayWithObjects: @"March", @"April", nil], @"Reports",
        nil];
    }
  return folders;
}

static NSArray *
VTChildren(id item)
{
  NSArray *children = [VTFolders() objectForKey: item == nil ? @"" : item];

  return children != nil ? children : [NSArray array];
}

@interface VTShowcaseController (Folders)
- (NSArray *) browserFolders: (NSBrowser *)sender column: (NSInteger)column;
@end

@implementation VTShowcaseController

- (void) applicationDidFinishLaunching: (NSNotification *)notification
{
  NSString *snapshot;

  [NSBundle loadNibNamed: @"ShowcaseWindow" owner: self];
  /* GNUstep reads a XIB's mixed state as on (NSCell keeps one bit of it),
     neither a slider's value nor a progress indicator's, and hides a
     stopped progress indicator the XIB says to display. */
  [mixedCheckBox setAllowsMixedState: YES];
  [mixedCheckBox setState: NSMixedState];
  [slider setDoubleValue: 40];
  [disabledSlider setDoubleValue: 70];
  [verticalSlider setDoubleValue: 30];
  [determinateBar setDoubleValue: 40];
  [determinateBar setDisplayedWhenStopped: YES];
  [indeterminateBar startAnimation: self];
  [spinner startAnimation: self];
  [NSBundle loadNibNamed: @"ShowcaseViews" owner: self];
  [table selectRowIndexes: [NSIndexSet indexSetWithIndex: 2]
     byExtendingSelection: NO];
  [outline expandItem: @"Documents"];
  [outline selectRowIndexes: [NSIndexSet indexSetWithIndex: 2]
       byExtendingSelection: NO];
  [browser setPath: @"/Documents/Reports"];
  /* Nor does it read which segment a XIB selects. */
  [segments setSelectedSegment: 1];
  [viewsWindow orderFront: self];
  [window makeKeyAndOrderFront: self];
  snapshot = [[NSUserDefaults standardUserDefaults]
               stringForKey: @"VitreSnapshot"];
  if (snapshot != nil)
    {
      [self performSelector: @selector(writeSnapshot:)
                 withObject: snapshot
                 afterDelay: 0.5];
    }
}

- (void) writeWindow: (NSWindow *)aWindow toFile: (NSString *)path
{
  NSBitmapImageRep *rep;
  NSData *png;

  [aWindow display];
#ifdef _WIN32
  rep = VTWindowPicture(aWindow);
#else
  {
    NSView *view = [[aWindow contentView] superview];

    [view lockFocus];
    rep = [[[NSBitmapImageRep alloc] initWithFocusedViewRect: [view bounds]]
            autorelease];
    [view unlockFocus];
  }
#endif
  png = [rep representationUsingType: NSPNGFileType
                          properties: [NSDictionary dictionary]];
  if (![png writeToFile: path atomically: YES])
    {
      NSLog(@"Showcase: could not write %@", path);
    }
}

- (void) writeSnapshot: (NSString *)path
{
  NSString *views = [[[path stringByDeletingPathExtension]
                       stringByAppendingString: @"-views"]
                      stringByAppendingPathExtension: @"png"];

  [self writeWindow: window toFile: path];
  [viewsWindow makeKeyAndOrderFront: self];
  [self writeWindow: viewsWindow toFile: views];
  [NSApp terminate: self];
}

/* The table: the files. */

- (NSInteger) numberOfRowsInTableView: (NSTableView *)aTableView
{
  return [VTFiles() count];
}

- (id) tableView: (NSTableView *)aTableView
objectValueForTableColumn: (NSTableColumn *)column
             row: (NSInteger)row
{
  NSArray *names = [NSArray arrayWithObjects: @"name", @"kind", @"size", nil];
  NSUInteger field = [names indexOfObject: [column identifier]];

  if (field == NSNotFound)
    {
      return nil;
    }
  return [[VTFiles() objectAtIndex: row] objectAtIndex: field];
}

/* The outline: the folders. */

- (NSInteger) outlineView: (NSOutlineView *)anOutlineView
   numberOfChildrenOfItem: (id)item
{
  return [VTChildren(item) count];
}

- (id) outlineView: (NSOutlineView *)anOutlineView
             child: (NSInteger)index
            ofItem: (id)item
{
  return [VTChildren(item) objectAtIndex: index];
}

- (BOOL) outlineView: (NSOutlineView *)anOutlineView
    isItemExpandable: (id)item
{
  return [VTChildren(item) count] > 0;
}

- (id) outlineView: (NSOutlineView *)anOutlineView
objectValueForTableColumn: (NSTableColumn *)column
            byItem: (id)item
{
  return item;
}

/* The browser: the folders again. */

- (NSInteger) browser: (NSBrowser *)sender numberOfRowsInColumn: (NSInteger)column
{
  return [[self browserFolders: sender column: column] count];
}

- (NSArray *) browserFolders: (NSBrowser *)sender column: (NSInteger)column
{
  NSString *parent = column == 0 ? nil
    : [[sender selectedCellInColumn: column - 1] stringValue];

  return VTChildren(parent);
}

- (void) browser: (NSBrowser *)sender
 willDisplayCell: (id)cell
           atRow: (NSInteger)row
          column: (NSInteger)column
{
  NSString *name = [[self browserFolders: sender column: column]
                     objectAtIndex: row];

  [cell setStringValue: name];
  [cell setLeaf: [VTChildren(name) count] == 0];
}

- (NSString *) browser: (NSBrowser *)sender titleOfColumn: (NSInteger)column
{
  return column == 0 ? @"Places"
    : [[sender selectedCellInColumn: column - 1] stringValue];
}

- (BOOL) applicationShouldTerminateAfterLastWindowClosed: (NSApplication *)app
{
  return YES;
}

@end
