/* VTPrintPanels.h - the print panel and page layout as Windows' dialogs

   Copyright (C) 2026 Artyom Shalkhakov

   This library is free software; you can redistribute it and/or
   modify it under the terms of the GNU Lesser General Public
   License as published by the Free Software Foundation; either
   version 2.1 of the License, or (at your option) any later version.
*/

#ifndef VTPrintPanels_h
#define VTPrintPanels_h

#import <AppKit/AppKit.h>
#import <GNUstepGUI/GSTheme.h>

/* Points from Windows' hundredths of a millimetre, and back. */
CGFloat VTPointsFromHundredthsOfMillimetre(long value);
long VTHundredthsOfMillimetreFromPoints(CGFloat value);

/* The paper of a print info as Windows names it: DMPAPER_ codes. */
@interface NSPrintInfo (VTWindowsPaper)

/* The PPD name of a DMPAPER_ code ("A4" for 9), or nil. */
+ (NSString *) vtPaperNameForWindowsPaper: (int)code;

/* The DMPAPER_ code of a PPD paper name, or 0. */
+ (int) vtWindowsPaperForName: (NSString *)name;

/* The size of a DMPAPER_ code, upright, in points; NSZeroSize if it is
   not one of the papers named here. */
+ (NSSize) vtSizeOfWindowsPaper: (int)code;

/* Takes a paper (name may be nil), its upright size and the orientation:
   the size is turned to match the orientation. */
- (void) vtTakePaperNamed: (NSString *)name
                     size: (NSSize)uprightSize
              orientation: (NSPrintingOrientation)orientation;

@end

/* GSTheme's print panel on Windows: Windows' Print dialog, or GNUstep's
   panel when the application added views of its own to it. */
@interface VTPrintPanel : GSPrintPanel
@end

/* GSTheme's page layout on Windows: Windows' Page Setup dialog, or
   GNUstep's panel when the application added a view of its own. */
@interface VTPageLayout : GSPageLayout
@end

#endif
