/* VTFileDialog.h - Windows' common item dialog for an NSSavePanel

   Copyright (C) 2026 Artyom Shalkhakov

   This library is free software; you can redistribute it and/or
   modify it under the terms of the GNU Lesser General Public
   License as published by the Free Software Foundation; either
   version 2.1 of the License, or (at your option) any later version.
*/

#ifndef VTFileDialog_h
#define VTFileDialog_h

#ifdef _WIN32

#import <AppKit/AppKit.h>

/* Shows a panel as IFileOpenDialog or IFileSaveDialog: its title, prompt,
   name label, message, directory, name, file types and options go in;
   the delegate is asked as GNUstep's panel asks it (a name entered, a
   name valid, the directory or selection changed); the paths chosen come
   out. */
@interface VTFileDialog : NSObject
{
  NSSavePanel *_panel;
  NSArray *_paths;
}

- (id) initWithPanel: (NSSavePanel *)panel;

/* Shows the dialog, owned by window (or the main window), and answers
   NSOKButton or NSCancelButton; VTNoNativeDialog when Windows has no
   such dialog to show (COM not available on this thread). */
- (NSInteger) runForWindow: (NSWindow *)window
                 directory: (NSString *)directory
                      file: (NSString *)name;

/* The paths chosen, after NSOKButton. */
- (NSArray *) paths;

@end

#endif

#endif
