/* VTPrintDialog.h - Windows' Print and Page Setup dialogs for a print info

   Copyright (C) 2026 Artyom Shalkhakov

   This library is free software; you can redistribute it and/or
   modify it under the terms of the GNU Lesser General Public
   License as published by the Free Software Foundation; either
   version 2.1 of the License, or (at your option) any later version.
*/

#ifndef VTPrintDialog_h
#define VTPrintDialog_h

#ifdef _WIN32

#import <AppKit/AppKit.h>

/* Shows PrintDlgEx or PageSetupDlg for an NSPrintInfo: its printer,
   paper, orientation, copies, page range and margins go in as a DEVMODE
   and DEVNAMES, and what the user chose comes back into it. */
@interface VTPrintDialog : NSObject
{
  NSPrintInfo *_info;
}

- (id) initWithPrintInfo: (NSPrintInfo *)info;

/* Each shows its dialog in front of window (or the key or main window)
   and answers NSOKButton (the print info changed) or NSCancelButton;
   VTNoNativeDialog when Windows could not show it. */
- (NSInteger) runPrintForWindow: (NSWindow *)window;
- (NSInteger) runPageSetupForWindow: (NSWindow *)window;

@end

#endif

#endif
