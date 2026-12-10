#import <AppKit/AppKit.h>

/* Shows the showcase windows (controls, and views: lists, tables, a
   browser, tabs, boxes) and the File menu's panels (open, save as, page
   setup, print); with the VitreSnapshot default set to a path, writes the
   controls window there as a PNG, the views window next to it
   (name-views.png) and, on Windows with VitreSnapshotDialogs set, each
   panel (name-open.png, name-save.png, name-pagesetup.png,
   name-print.png), answering it with key presses; then quits, with a
   failure if a picture could not be written. It is the views' data source: a few
   files and folders. */
@interface VTShowcaseController : NSObject
{
  IBOutlet NSWindow *window;
  IBOutlet NSButton *mixedCheckBox;
  IBOutlet NSProgressIndicator *determinateBar;
  IBOutlet NSProgressIndicator *indeterminateBar;
  IBOutlet NSProgressIndicator *spinner;
  IBOutlet NSSlider *slider;
  IBOutlet NSSlider *disabledSlider;
  IBOutlet NSSlider *verticalSlider;
  IBOutlet NSWindow *viewsWindow;
  IBOutlet NSTableView *table;
  IBOutlet NSOutlineView *outline;
  IBOutlet NSBrowser *browser;
  IBOutlet NSSegmentedControl *segments;
}
@end
