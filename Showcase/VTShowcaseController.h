#import <AppKit/AppKit.h>

/* Shows the showcase window; with the VitreSnapshot default set to a
   path, writes the window's content there as a PNG and quits. */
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
}
@end
