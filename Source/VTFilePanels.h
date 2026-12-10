/* VTFilePanels.h - open and save panels as Windows' own file dialogs

   Copyright (C) 2026 Artyom Shalkhakov

   This library is free software; you can redistribute it and/or
   modify it under the terms of the GNU Lesser General Public
   License as published by the Free Software Foundation; either
   version 2.1 of the License, or (at your option) any later version.
*/

#ifndef VTFilePanels_h
#define VTFilePanels_h

#import <AppKit/AppKit.h>

/* What a run of a panel answers when Windows' dialog cannot show it. */
#define VTNoNativeDialog NSIntegerMin

/* What a panel asks of Windows' file dialog. */
@interface NSSavePanel (VTFileDialog)

/* Whether Windows' dialog can show everything the panel was given: not
   an accessory view, a delegate that hides or disables names, or (an
   open panel) a choice of files and folders together, which only
   GNUstep's own panel offers. */
- (BOOL) vtFitsNativeDialog;

/* The dialog's file type list, as [name, pattern] pairs ("TXT (*.txt)",
   "*.txt"): a save panel has one per allowed type, an open panel one for
   all of them; then "All files" if any name is allowed. Empty when the
   panel allows every type. */
- (NSArray *) vtFileTypeFilters;

/* Shows Windows' dialog in front of window (or the main window) for
   directory and name, takes what was chosen and answers NSOKButton or
   NSCancelButton; VTNoNativeDialog off Windows or when it does not fit. */
- (NSInteger) vtRunNativeDialogForDirectory: (NSString *)directory
                                       file: (NSString *)name
                                     window: (NSWindow *)window;

/* Takes the paths chosen in Windows' dialog as the panel's result. */
- (void) vtTakePaths: (NSArray *)paths;

/* Ends a sheet as NSApp would: tells delegate's didEndSelector. */
- (void) vtEndSheetWithCode: (NSInteger)code
                   delegate: (id)delegate
             didEndSelector: (SEL)didEndSelector
                contextInfo: (void *)contextInfo;

@end

/* GSTheme's save panel on Windows: Windows' own Save As dialog, or
   GNUstep's panel where that does not fit. */
@interface VTSavePanel : NSSavePanel
@end

/* GSTheme's open panel on Windows: Windows' own Open dialog (or its
   folder picker), or GNUstep's panel where that does not fit. */
@interface VTOpenPanel : NSOpenPanel
{
  NSArray *_vtPaths;
}
@end

#endif
