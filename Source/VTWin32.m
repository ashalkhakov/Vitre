/* VTWin32.m - GNUstep's values in Windows' form

   Copyright (C) 2026 Artyom Shalkhakov

   This library is free software; you can redistribute it and/or
   modify it under the terms of the GNU Lesser General Public
   License as published by the Free Software Foundation; either
   version 2.1 of the License, or (at your option) any later version.
*/

#import "VTWin32.h"

#ifdef _WIN32

WCHAR *
VTWideString(NSString *string)
{
  NSUInteger length = [string length];
  NSMutableData *data;

  data = [NSMutableData dataWithLength: (length + 1) * sizeof(WCHAR)];
  [string getCharacters: (unichar *)[data mutableBytes]
                  range: NSMakeRange(0, length)];
  return (WCHAR *)[data mutableBytes];
}

NSString *
VTWindowsPath(NSString *path)
{
  return [path stringByReplacingOccurrencesOfString: @"/" withString: @"\\"];
}

NSString *
VTStringFromWide(const WCHAR *wide)
{
  return [NSString stringWithCharacters: (const unichar *)wide
                                 length: wcslen(wide)];
}

HWND
VTWindowHandle(NSWindow *window)
{
  return (HWND)(intptr_t)[window windowNumber];
}

HWND
VTDialogOwner(NSWindow *window)
{
  if (window == nil)
    {
      window = [NSApp keyWindow];
    }
  if (window == nil)
    {
      window = [NSApp mainWindow];
    }
  return window == nil ? NULL : VTWindowHandle(window);
}

#endif
