/* VTWin32.h - GNUstep's values in Windows' form

   Copyright (C) 2026 Artyom Shalkhakov

   This library is free software; you can redistribute it and/or
   modify it under the terms of the GNU Lesser General Public
   License as published by the Free Software Foundation; either
   version 2.1 of the License, or (at your option) any later version.
*/

#ifndef VTWin32_h
#define VTWin32_h

#ifdef _WIN32

#import <AppKit/AppKit.h>
#include <windows.h>

/* A string as a NUL-terminated UTF-16 one, in a buffer that lives as long
   as the current autorelease pool. */
WCHAR *VTWideString(NSString *string);

/* A path as Windows writes it: backslashes, not GNUstep's slashes. */
NSString *VTWindowsPath(NSString *path);

/* A string from a NUL-terminated UTF-16 one. */
NSString *VTStringFromWide(const WCHAR *wide);

/* The Win32 window of a GNUstep window. */
HWND VTWindowHandle(NSWindow *window);

/* The window a dialog belongs to: window, else the key window, else the
   main window; NULL when there is none. */
HWND VTDialogOwner(NSWindow *window);

#endif

#endif
