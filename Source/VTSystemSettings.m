/* VTSystemSettings.m - Windows' appearance settings, read from the system

   Copyright (C) 2026 Artyom Shalkhakov

   This library is free software; you can redistribute it and/or
   modify it under the terms of the GNU Lesser General Public
   License as published by the Free Software Foundation; either
   version 2.1 of the License, or (at your option) any later version.
*/

#import <AppKit/AppKit.h>
#import "VTAppearance.h"
#import "VTSystemSettings.h"

#ifdef _WIN32
#include <windows.h>

static const wchar_t *VTPersonalizeKey
  = L"Software\\Microsoft\\Windows\\CurrentVersion\\Themes\\Personalize";
static const wchar_t *VTAccentKey
  = L"Software\\Microsoft\\Windows\\CurrentVersion\\Explorer\\Accent";

static NSColor *
VTColorFromCOLORREF(COLORREF c)
{
  return [NSColor colorWithCalibratedRed: GetRValue(c) / 255.0
                                   green: GetGValue(c) / 255.0
                                    blue: GetBValue(c) / 255.0
                                   alpha: 1.0];
}
#endif

@implementation VTSystemSettings

+ (BOOL) appsUseDarkTheme
{
  NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
#ifdef _WIN32
  DWORD value = 1;
  DWORD size = sizeof(value);
#endif

  if ([defaults objectForKey: @"VitreDark"] != nil)
    {
      return [defaults boolForKey: @"VitreDark"];
    }
#ifdef _WIN32
  if (RegGetValueW(HKEY_CURRENT_USER, VTPersonalizeKey, L"AppsUseLightTheme",
                   RRF_RT_REG_DWORD, NULL, &value, &size) != ERROR_SUCCESS)
    {
      return NO;
    }
  return value == 0;
#else
  return NO;
#endif
}

+ (NSData *) accentPalette
{
#ifdef _WIN32
  unsigned char bytes[64];
  DWORD size = sizeof(bytes);

  if (RegGetValueW(HKEY_CURRENT_USER, VTAccentKey, L"AccentPalette",
                   RRF_RT_REG_BINARY, NULL, bytes, &size) != ERROR_SUCCESS)
    {
      return nil;
    }
  return [NSData dataWithBytes: bytes length: size];
#else
  return nil;
#endif
}

+ (NSArray *) highContrastColors
{
#ifdef _WIN32
  static const int indexes[VTSystemColorCount] = {
    COLOR_WINDOW, COLOR_WINDOWTEXT, COLOR_HIGHLIGHT, COLOR_HIGHLIGHTTEXT,
    COLOR_BTNFACE, COLOR_BTNTEXT, COLOR_GRAYTEXT, COLOR_HOTLIGHT
  };
  HIGHCONTRASTW hc;
  NSMutableArray *colors;
  int i;

  memset(&hc, 0, sizeof(hc));
  hc.cbSize = sizeof(hc);
  if (!SystemParametersInfoW(SPI_GETHIGHCONTRAST, sizeof(hc), &hc, 0)
      || (hc.dwFlags & HCF_HIGHCONTRASTON) == 0)
    {
      return nil;
    }
  colors = [NSMutableArray arrayWithCapacity: VTSystemColorCount];
  for (i = 0; i < VTSystemColorCount; i++)
    {
      [colors addObject: VTColorFromCOLORREF(GetSysColor(indexes[i]))];
    }
  return colors;
#else
  return nil;
#endif
}

#ifdef _WIN32
static BOOL
VTMessageFont(LOGFONTW *font)
{
  NONCLIENTMETRICSW metrics;

  memset(&metrics, 0, sizeof(metrics));
  metrics.cbSize = sizeof(metrics);
  if (!SystemParametersInfoW(SPI_GETNONCLIENTMETRICS, sizeof(metrics),
                             &metrics, 0))
    {
      return NO;
    }
  *font = metrics.lfMessageFont;
  return YES;
}
#endif

+ (NSString *) messageFontName
{
#ifdef _WIN32
  LOGFONTW font;

  if (!VTMessageFont(&font) || font.lfFaceName[0] == 0)
    {
      return nil;
    }
  return [NSString stringWithCharacters: (const unichar *)font.lfFaceName
                                 length: wcslen(font.lfFaceName)];
#else
  return nil;
#endif
}

+ (CGFloat) messageFontSize
{
#ifdef _WIN32
  LOGFONTW font;
  HDC screen;
  int dpi;
  LONG height;

  if (!VTMessageFont(&font) || font.lfHeight == 0)
    {
      return 0;
    }
  screen = GetDC(NULL);
  dpi = GetDeviceCaps(screen, LOGPIXELSY);
  ReleaseDC(NULL, screen);
  if (dpi <= 0)
    {
      dpi = 96;
    }
  height = font.lfHeight < 0 ? -font.lfHeight : font.lfHeight;
  return (CGFloat)height * 96.0 / dpi;
#else
  return 0;
#endif
}

+ (NSString *) defaultPrinterName
{
#ifdef _WIN32
  DWORD length = 0;
  NSMutableData *buffer;

  GetDefaultPrinterW(NULL, &length);
  if (length == 0)
    {
      return nil;
    }
  buffer = [NSMutableData dataWithLength: length * sizeof(WCHAR)];
  if (!GetDefaultPrinterW((WCHAR *)[buffer mutableBytes], &length))
    {
      return nil;
    }
  return [NSString stringWithCharacters: (const unichar *)[buffer bytes]
                                 length: wcslen((WCHAR *)[buffer bytes])];
#else
  return nil;
#endif
}

@end
