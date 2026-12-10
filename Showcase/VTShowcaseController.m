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

- (void) writeSnapshot: (NSString *)path
{
  NSBitmapImageRep *rep;
  NSData *png;

  [window display];
#ifdef _WIN32
  rep = VTWindowPicture(window);
#else
  {
    NSView *view = [[window contentView] superview];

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
  [NSApp terminate: self];
}

- (BOOL) applicationShouldTerminateAfterLastWindowClosed: (NSApplication *)app
{
  return YES;
}

@end
