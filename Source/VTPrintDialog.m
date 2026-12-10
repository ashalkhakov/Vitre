/* VTPrintDialog.m - Windows' Print and Page Setup dialogs for a print info

   Copyright (C) 2026 Artyom Shalkhakov

   This library is free software; you can redistribute it and/or
   modify it under the terms of the GNU Lesser General Public
   License as published by the Free Software Foundation; either
   version 2.1 of the License, or (at your option) any later version.
*/

#import "VTPrintDialog.h"

#ifdef _WIN32

#import "VTFilePanels.h"
#import "VTPrintPanels.h"
#import "VTWin32.h"

#include <windows.h>
#include <commdlg.h>
#include <winspool.h>

/* The last page the Print dialog takes when the document does not say
   how many it has. */
#define VTUnknownLastPage 9999

/* The window a print dialog belongs to: Windows' print dialogs need
   one, so the desktop when the application has none. */
static HWND
VTPrintDialogOwner(NSWindow *window)
{
  HWND owner = VTDialogOwner(window);

  return owner != NULL ? owner : GetDesktopWindow();
}

/* A DEVNAMES naming printer, for a dialog to start on it. */
static HGLOBAL
VTNewDevNames(NSString *printer)
{
  NSUInteger length = [printer length];
  SIZE_T size = sizeof(DEVNAMES) + (length + 3) * sizeof(WCHAR);
  HGLOBAL handle = GlobalAlloc(GHND, size);
  DEVNAMES *names;
  WCHAR *text;

  if (handle == NULL)
    {
      return NULL;
    }
  names = (DEVNAMES *)GlobalLock(handle);
  text = (WCHAR *)names;
  names->wDriverOffset = sizeof(DEVNAMES) / sizeof(WCHAR);
  names->wDeviceOffset = names->wDriverOffset + 1;
  names->wOutputOffset = names->wDeviceOffset + length + 1;
  [printer getCharacters: (unichar *)(text + names->wDeviceOffset)
                   range: NSMakeRange(0, length)];
  GlobalUnlock(handle);
  return handle;
}

static void
VTFreeGlobal(HGLOBAL handle)
{
  if (handle != NULL)
    {
      GlobalFree(handle);
    }
}

@implementation VTPrintDialog

- (id) initWithPrintInfo: (NSPrintInfo *)info
{
  if ((self = [super init]) != nil)
    {
      _info = [info retain];
    }
  return self;
}

- (void) dealloc
{
  [_info release];
  [super dealloc];
}

- (NSString *) printerName
{
  NSString *name = nil;

  NS_DURING
    {
      name = [[_info printer] name];
    }
  NS_HANDLER
    {
      name = nil;
    }
  NS_ENDHANDLER
  return name;
}

/* The printer driver's DEVMODE for the print info's printer, with the
   info's orientation, paper, copies and collation. */
- (HGLOBAL) newDevMode
{
  NSString *printer = [self printerName];
  NSMutableDictionary *dictionary = [_info dictionary];
  HANDLE handle = NULL;
  HGLOBAL memory = NULL;
  DEVMODEW *mode;
  WCHAR *name;
  LONG size;
  int paper;
  int copies;

  if ([printer length] == 0)
    {
      return NULL;
    }
  name = VTWideString(printer);
  if (!OpenPrinterW(name, &handle, NULL))
    {
      return NULL;
    }
  size = DocumentPropertiesW(NULL, handle, name, NULL, NULL, 0);
  if (size > 0)
    {
      memory = GlobalAlloc(GHND, size);
    }
  if (memory == NULL)
    {
      ClosePrinter(handle);
      return NULL;
    }
  mode = (DEVMODEW *)GlobalLock(memory);
  if (DocumentPropertiesW(NULL, handle, name, mode, NULL, DM_OUT_BUFFER)
      != IDOK)
    {
      GlobalUnlock(memory);
      GlobalFree(memory);
      ClosePrinter(handle);
      return NULL;
    }
  mode->dmOrientation = [_info orientation] == NSLandscapeOrientation
    ? DMORIENT_LANDSCAPE : DMORIENT_PORTRAIT;
  mode->dmFields |= DM_ORIENTATION;
  paper = [NSPrintInfo vtWindowsPaperForName: [_info paperName]];
  if (paper != 0)
    {
      mode->dmPaperSize = paper;
      mode->dmFields |= DM_PAPERSIZE;
    }
  copies = [[dictionary objectForKey: NSPrintCopies] intValue];
  if (copies > 0)
    {
      mode->dmCopies = copies;
      mode->dmFields |= DM_COPIES;
    }
  if ([dictionary objectForKey: NSPrintMustCollate] != nil)
    {
      mode->dmCollate = [[dictionary objectForKey: NSPrintMustCollate]
                          boolValue] ? DMCOLLATE_TRUE : DMCOLLATE_FALSE;
      mode->dmFields |= DM_COLLATE;
    }
  DocumentPropertiesW(NULL, handle, name, mode, mode,
                      DM_IN_BUFFER | DM_OUT_BUFFER);
  GlobalUnlock(memory);
  ClosePrinter(handle);
  return memory;
}

/* Takes what a dialog chose: the printer of names, and the orientation,
   paper (of uprightSize, in points, when the DEVMODE names none we know),
   copies and collation of mode. */
- (void) takeDevNames: (HGLOBAL)names
              devMode: (HGLOBAL)mode
           uprightSize: (NSSize)uprightSize
{
  NSMutableDictionary *dictionary = [_info dictionary];

  if (names != NULL)
    {
      DEVNAMES *devNames = (DEVNAMES *)GlobalLock(names);
      const WCHAR *device = (const WCHAR *)devNames + devNames->wDeviceOffset;
      NSString *printer = VTStringFromWide(device);

      GlobalUnlock(names);
      if ([printer length] > 0 && ![printer isEqual: [self printerName]])
        {
          NS_DURING
            {
              [_info setPrinter: [NSPrinter printerWithName: printer]];
            }
          NS_HANDLER
            {
              NSLog(@"Vitre: GNUstep has no printer %@", printer);
            }
          NS_ENDHANDLER
        }
    }
  if (mode != NULL)
    {
      DEVMODEW *devMode = (DEVMODEW *)GlobalLock(mode);
      NSPrintingOrientation orientation = [_info orientation];
      NSString *paperName = nil;
      NSSize size = uprightSize;

      if (devMode->dmFields & DM_ORIENTATION)
        {
          orientation = devMode->dmOrientation == DMORIENT_LANDSCAPE
            ? NSLandscapeOrientation : NSPortraitOrientation;
        }
      if (devMode->dmFields & DM_PAPERSIZE)
        {
          paperName = [NSPrintInfo
                        vtPaperNameForWindowsPaper: devMode->dmPaperSize];
          if (paperName != nil)
            {
              size = [NSPrintInfo vtSizeOfWindowsPaper: devMode->dmPaperSize];
            }
        }
      if (paperName == nil
          && (devMode->dmFields & DM_PAPERWIDTH)
          && (devMode->dmFields & DM_PAPERLENGTH))
        {
          size = NSMakeSize(
            VTPointsFromHundredthsOfMillimetre(devMode->dmPaperWidth * 10),
            VTPointsFromHundredthsOfMillimetre(devMode->dmPaperLength * 10));
        }
      [_info vtTakePaperNamed: paperName size: size orientation: orientation];
      if (devMode->dmFields & DM_COPIES)
        {
          [dictionary setObject:
                        [NSNumber numberWithInt: MAX(1, devMode->dmCopies)]
                         forKey: NSPrintCopies];
        }
      if (devMode->dmFields & DM_COLLATE)
        {
          [dictionary setObject: [NSNumber numberWithBool:
                                   devMode->dmCollate == DMCOLLATE_TRUE]
                         forKey: NSPrintMustCollate];
        }
      GlobalUnlock(mode);
    }
}

/* Asks where a job printed to a file goes, as GNUstep's print panel
   does; answers whether it was given a place. */
- (BOOL) takeSavePath
{
  NSSavePanel *panel = [NSSavePanel savePanel];

  [panel setAllowedFileTypes: [NSArray arrayWithObjects: @"pdf", @"ps", nil]];
  if ([panel runModal] != NSOKButton)
    {
      return NO;
    }
  [[_info dictionary] setObject: [panel filename] forKey: NSPrintSavePath];
  [_info setJobDisposition: NSPrintSaveJob];
  return YES;
}

- (NSInteger) runPrintForWindow: (NSWindow *)window
{
  NSAutoreleasePool *pool = [NSAutoreleasePool new];
  NSMutableDictionary *dictionary = [_info dictionary];
  int first = [[dictionary objectForKey: NSPrintFirstPage] intValue];
  int last = [[dictionary objectForKey: NSPrintLastPage] intValue];
  id allPages = [dictionary objectForKey: NSPrintAllPages];
  PRINTDLGEXW dialog;
  PRINTPAGERANGE range;
  NSInteger code = NSCancelButton;
  HRESULT result;

  memset(&dialog, 0, sizeof(dialog));
  if (first < 1)
    {
      first = 1;
    }
  if (last < first)
    {
      last = first;
    }
  range.nFromPage = first;
  range.nToPage = last;
  dialog.lStructSize = sizeof(dialog);
  dialog.hwndOwner = VTPrintDialogOwner(window);
  dialog.hDevMode = [self newDevMode];
  if ([[self printerName] length] > 0)
    {
      dialog.hDevNames = VTNewDevNames([self printerName]);
    }
  dialog.Flags = PD_USEDEVMODECOPIESANDCOLLATE | PD_NOSELECTION
    | PD_NOCURRENTPAGE;
  if (allPages != nil && ![allPages boolValue])
    {
      dialog.Flags |= PD_PAGENUMS;
    }
  dialog.nMinPage = 1;
  dialog.nMaxPage = [dictionary objectForKey: NSPrintLastPage] != nil
    ? MAX(last, first) : VTUnknownLastPage;
  dialog.nPageRanges = 1;
  dialog.nMaxPageRanges = 1;
  dialog.lpPageRanges = &range;
  dialog.nCopies = 1;
  dialog.nStartPage = START_PAGE_GENERAL;

  result = PrintDlgExW(&dialog);
  if (FAILED(result))
    {
      VTFreeGlobal(dialog.hDevMode);
      VTFreeGlobal(dialog.hDevNames);
      [pool release];
      return VTNoNativeDialog;
    }
  if (dialog.dwResultAction != PD_RESULT_CANCEL)
    {
      [self takeDevNames: dialog.hDevNames
                 devMode: dialog.hDevMode
              uprightSize: [_info paperSize]];
      if ((dialog.Flags & PD_PAGENUMS) && dialog.nPageRanges > 0)
        {
          [dictionary setObject:
            [NSNumber numberWithInt: dialog.lpPageRanges[0].nFromPage]
                         forKey: NSPrintFirstPage];
          [dictionary setObject:
            [NSNumber numberWithInt:
              dialog.lpPageRanges[dialog.nPageRanges - 1].nToPage]
                         forKey: NSPrintLastPage];
          [dictionary setObject: [NSNumber numberWithBool: NO]
                         forKey: NSPrintAllPages];
        }
      else
        {
          [dictionary setObject: [NSNumber numberWithBool: YES]
                         forKey: NSPrintAllPages];
        }
    }
  if (dialog.dwResultAction == PD_RESULT_PRINT)
    {
      if (!(dialog.Flags & PD_PRINTTOFILE))
        {
          [_info setJobDisposition: NSPrintSpoolJob];
          code = NSOKButton;
        }
      else if ([self takeSavePath])
        {
          code = NSOKButton;
        }
    }
  VTFreeGlobal(dialog.hDevMode);
  VTFreeGlobal(dialog.hDevNames);
  [pool release];
  return code;
}

- (NSInteger) runPageSetupForWindow: (NSWindow *)window
{
  NSAutoreleasePool *pool = [NSAutoreleasePool new];
  PAGESETUPDLGW dialog;
  NSSize upright;
  long left = VTHundredthsOfMillimetreFromPoints([_info leftMargin]);
  long top = VTHundredthsOfMillimetreFromPoints([_info topMargin]);
  long right = VTHundredthsOfMillimetreFromPoints([_info rightMargin]);
  long bottom = VTHundredthsOfMillimetreFromPoints([_info bottomMargin]);

  memset(&dialog, 0, sizeof(dialog));
  dialog.lStructSize = sizeof(dialog);
  dialog.hwndOwner = VTPrintDialogOwner(window);
  dialog.hDevMode = [self newDevMode];
  if ([[self printerName] length] > 0)
    {
      dialog.hDevNames = VTNewDevNames([self printerName]);
    }
  dialog.Flags = PSD_INHUNDREDTHSOFMILLIMETERS | PSD_MARGINS;
  dialog.rtMargin.left = left;
  dialog.rtMargin.top = top;
  dialog.rtMargin.right = right;
  dialog.rtMargin.bottom = bottom;

  if (!PageSetupDlgW(&dialog))
    {
      DWORD error = CommDlgExtendedError();

      VTFreeGlobal(dialog.hDevMode);
      VTFreeGlobal(dialog.hDevNames);
      [pool release];
      return error == 0 ? NSCancelButton : VTNoNativeDialog;
    }
  upright = NSMakeSize(
    VTPointsFromHundredthsOfMillimetre(MIN(dialog.ptPaperSize.x,
                                           dialog.ptPaperSize.y)),
    VTPointsFromHundredthsOfMillimetre(MAX(dialog.ptPaperSize.x,
                                           dialog.ptPaperSize.y)));
  [self takeDevNames: dialog.hDevNames
             devMode: dialog.hDevMode
          uprightSize: upright];
  if (dialog.rtMargin.left != left)
    {
      [_info setLeftMargin:
               VTPointsFromHundredthsOfMillimetre(dialog.rtMargin.left)];
    }
  if (dialog.rtMargin.top != top)
    {
      [_info setTopMargin:
               VTPointsFromHundredthsOfMillimetre(dialog.rtMargin.top)];
    }
  if (dialog.rtMargin.right != right)
    {
      [_info setRightMargin:
               VTPointsFromHundredthsOfMillimetre(dialog.rtMargin.right)];
    }
  if (dialog.rtMargin.bottom != bottom)
    {
      [_info setBottomMargin:
               VTPointsFromHundredthsOfMillimetre(dialog.rtMargin.bottom)];
    }
  VTFreeGlobal(dialog.hDevMode);
  VTFreeGlobal(dialog.hDevNames);
  [pool release];
  return NSOKButton;
}

@end

#endif
