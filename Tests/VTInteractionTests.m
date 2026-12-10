#import <XCTest/XCTest.h>
#import <AppKit/AppKit.h>
#import "VTInteraction.h"

@interface VTInteractionTests : XCTestCase
@end

@implementation VTInteractionTests

- (void) testACellsStateIsDisabledThenPressedThenAtRest
{
  VTInteraction *interaction = [VTInteraction sharedInteraction];
  NSButtonCell *cell = [[[NSButtonCell alloc] initTextCell: @"OK"]
                         autorelease];

  XCTAssertEqual([interaction stateOfCell: cell], VTStateRest);
  [cell setHighlighted: YES];
  XCTAssertEqual([interaction stateOfCell: cell], VTStatePressed);
  [cell setEnabled: NO];
  XCTAssertEqual([interaction stateOfCell: cell], VTStateDisabled);
}

@end
