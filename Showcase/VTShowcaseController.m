#import "VTShowcaseController.h"

@implementation VTShowcaseController

- (void) applicationDidFinishLaunching: (NSNotification *)notification
{
  NSString *snapshot;

  [NSBundle loadNibNamed: @"ShowcaseWindow" owner: self];
  /* GNUstep reads a XIB's mixed state as on (NSCell keeps one bit of it). */
  [mixedCheckBox setAllowsMixedState: YES];
  [mixedCheckBox setState: NSMixedState];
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
  NSView *view = [[window contentView] superview];
  NSBitmapImageRep *rep;
  NSData *png;

  [window display];
  [view lockFocus];
  rep = [[[NSBitmapImageRep alloc] initWithFocusedViewRect: [view bounds]]
          autorelease];
  [view unlockFocus];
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
