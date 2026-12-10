/* VTWindowChrome.m - what Windows draws around a window, in Vitre's look

   Copyright (C) 2026 Artyom Shalkhakov

   This library is free software; you can redistribute it and/or
   modify it under the terms of the GNU Lesser General Public
   License as published by the Free Software Foundation; either
   version 2.1 of the License, or (at your option) any later version.
*/

#import "VTWindowChrome.h"
#import "Vitre.h"

#ifdef _WIN32

#import "VTAppearance.h"
#import "VTPalette.h"
#import "VTWin32.h"
#include <windows.h>
#include <dwmapi.h>

/* DWM's attribute for a dark title bar: 20 since Windows 10 20H1, 19
   before. */
#define VTDwmDarkMode 20
#define VTDwmDarkModeBefore20H1 19

/* uxtheme's unnamed exports for the application's mode (Windows 10 1903
   and later): SetPreferredAppMode (135) and FlushMenuThemes (136). */
#define VTForceDark 2
#define VTForceLight 3
typedef int (WINAPI *VTSetPreferredAppModeFn)(int);
typedef void (WINAPI *VTFlushMenuThemesFn)(void);

/* The messages Windows sends a window to draw its menu bar, and what they
   carry. */
#define VT_WM_UAHDRAWMENU 0x0091
#define VT_WM_UAHDRAWMENUITEM 0x0092

typedef struct
{
  HMENU hmenu;
  HDC hdc;
  DWORD dwFlags;
} VTUAHMenu;

typedef union
{
  struct { DWORD cx; DWORD cy; } rgsizeBar[2];
  struct { DWORD cx; DWORD cy; } rgsizePopup[4];
} VTUAHMenuItemMetrics;

typedef struct
{
  DWORD rgcx[4];
  DWORD fUpdateMaxWidths : 2;
} VTUAHMenuPopupMetrics;

typedef struct
{
  int iPosition;
  VTUAHMenuItemMetrics umim;
  VTUAHMenuPopupMetrics umpm;
} VTUAHMenuItem;

typedef struct
{
  DRAWITEMSTRUCT dis;
  VTUAHMenu um;
  VTUAHMenuItem umi;
} VTUAHDrawMenuItem;

static const wchar_t *VTOldProcProperty = L"VitreWindowProc";

/* The palette's colours of the menu bar, while Vitre draws it. */
static BOOL drawsMenuBar = NO;
static BOOL darkTitleBar = NO;
static HBRUSH barBrush = NULL;
static HBRUSH hotBrush = NULL;
static HBRUSH pressedBrush = NULL;
static COLORREF textColor = 0;
static COLORREF disabledTextColor = 0;

static COLORREF
VTColorRef(VTPalette *palette, NSString *token)
{
  NSColor *color = [[palette solidColorForToken: token]
                     colorUsingColorSpaceName: NSCalibratedRGBColorSpace];
  CGFloat r, g, b, a;

  [color getRed: &r green: &g blue: &b alpha: &a];
  return RGB((int)(r * 255 + 0.5), (int)(g * 255 + 0.5), (int)(b * 255 + 0.5));
}

static void
VTReplaceBrush(HBRUSH *brush, COLORREF color)
{
  if (*brush != NULL)
    {
      DeleteObject(*brush);
    }
  *brush = CreateSolidBrush(color);
}

/* The menu bar's rectangle in the window's own coordinates. */
static BOOL
VTMenuBarRect(HWND hwnd, RECT *rect)
{
  MENUBARINFO info;
  RECT window;

  memset(&info, 0, sizeof(info));
  info.cbSize = sizeof(info);
  if (!GetMenuBarInfo(hwnd, OBJID_MENU, 0, &info) || !GetWindowRect(hwnd, &window))
    {
      return NO;
    }
  *rect = info.rcBar;
  OffsetRect(rect, -window.left, -window.top);
  return YES;
}

static void
VTDrawMenuItem(VTUAHDrawMenuItem *item)
{
  wchar_t text[256];
  MENUITEMINFOW info;
  UINT state = item->dis.itemState;
  HBRUSH background = barBrush;
  RECT rect = item->dis.rcItem;
  UINT format = DT_CENTER | DT_SINGLELINE | DT_VCENTER;

  memset(&info, 0, sizeof(info));
  info.cbSize = sizeof(info);
  info.fMask = MIIM_STRING;
  info.dwTypeData = text;
  info.cch = 255;
  text[0] = 0;
  GetMenuItemInfoW(item->um.hmenu, item->umi.iPosition, TRUE, &info);

  if (state & ODS_SELECTED)
    {
      background = pressedBrush;
    }
  else if (state & ODS_HOTLIGHT)
    {
      background = hotBrush;
    }
  FillRect(item->um.hdc, &rect, barBrush);
  if (background != barBrush)
    {
      HGDIOBJ oldBrush = SelectObject(item->um.hdc, background);
      HGDIOBJ oldPen = SelectObject(item->um.hdc, GetStockObject(NULL_PEN));

      RoundRect(item->um.hdc, rect.left, rect.top + 2, rect.right + 1,
                rect.bottom - 1, 8, 8);
      SelectObject(item->um.hdc, oldPen);
      SelectObject(item->um.hdc, oldBrush);
    }
  if (state & ODS_NOACCEL)
    {
      format |= DT_HIDEPREFIX;
    }
  SetBkMode(item->um.hdc, TRANSPARENT);
  SetTextColor(item->um.hdc, (state & (ODS_GRAYED | ODS_DISABLED | ODS_INACTIVE))
               ? disabledTextColor : textColor);
  DrawTextW(item->um.hdc, text, -1, &rect, format);
}

/* Windows draws a light line under the menu bar, over anything drawn on
   WM_UAHDRAWMENU; it is painted over again after the frame. */
static void
VTCoverMenuBarLine(HWND hwnd)
{
  RECT rect;
  HDC dc;

  if (!VTMenuBarRect(hwnd, &rect))
    {
      return;
    }
  rect.top = rect.bottom;
  rect.bottom += 1;
  dc = GetWindowDC(hwnd);
  FillRect(dc, &rect, barBrush);
  ReleaseDC(hwnd, dc);
}

static LRESULT CALLBACK
VTWindowProc(HWND hwnd, UINT message, WPARAM wParam, LPARAM lParam)
{
  WNDPROC old = (WNDPROC)GetPropW(hwnd, VTOldProcProperty);
  LRESULT result;

  if (old == NULL)
    {
      return DefWindowProcW(hwnd, message, wParam, lParam);
    }
  if (drawsMenuBar)
    {
      switch (message)
        {
          case VT_WM_UAHDRAWMENU:
            {
              VTUAHMenu *menu = (VTUAHMenu *)lParam;
              RECT rect;

              if (VTMenuBarRect(hwnd, &rect))
                {
                  FillRect(menu->hdc, &rect, barBrush);
                }
              return 0;
            }
          case VT_WM_UAHDRAWMENUITEM:
            VTDrawMenuItem((VTUAHDrawMenuItem *)lParam);
            return 0;
          case WM_NCPAINT:
          case WM_NCACTIVATE:
            result = CallWindowProcW(old, hwnd, message, wParam, lParam);
            VTCoverMenuBarLine(hwnd);
            return result;
          default:
            break;
        }
    }
  if (message == WM_SIZE && GetMenu(hwnd) != NULL)
    {
      NSWindow *window = GSWindowWithNumber((int)(intptr_t)hwnd);
      GSTheme *theme = [GSTheme theme];

      if (window != nil && [theme isKindOfClass: [Vitre class]])
        {
          [NSObject cancelPreviousPerformRequestsWithTarget: theme
                                                   selector: @selector(vtFitMenuBarOfWindow:)
                                                     object: window];
          [theme performSelector: @selector(vtFitMenuBarOfWindow:)
                      withObject: window
                      afterDelay: 0];
        }
    }
  if (message == WM_INITMENUPOPUP && !HIWORD(lParam))
    {
      GSTheme *theme = [GSTheme theme];

      if ([theme isKindOfClass: [Vitre class]])
        {
          [(Vitre *)theme vtValidateMenuHandle: (void *)wParam];
        }
    }
  if (message == WM_NCDESTROY)
    {
      SetWindowLongPtrW(hwnd, GWLP_WNDPROC, (LONG_PTR)old);
      RemovePropW(hwnd, VTOldProcProperty);
    }
  return CallWindowProcW(old, hwnd, message, wParam, lParam);
}

@implementation VTWindowChrome

+ (void) usePalette: (VTPalette *)palette
{
  static VTSetPreferredAppModeFn setPreferredAppMode = NULL;
  static VTFlushMenuThemesFn flushMenuThemes = NULL;
  static BOOL looked = NO;
  VTAppearance *appearance = [palette appearance];
  NSEnumerator *e;
  NSWindow *window;

  drawsMenuBar = ![appearance isHighContrast];
  darkTitleBar = [appearance isDark] && ![appearance isHighContrast];
  if (drawsMenuBar)
    {
      VTReplaceBrush(&barBrush,
                     VTColorRef(palette, @"SolidBackgroundFillColorBase"));
      VTReplaceBrush(&hotBrush,
                     VTColorRef(palette, @"SubtleFillColorSecondary"));
      VTReplaceBrush(&pressedBrush,
                     VTColorRef(palette, @"SubtleFillColorTertiary"));
      textColor = VTColorRef(palette, @"TextFillColorPrimary");
      disabledTextColor = VTColorRef(palette, @"TextFillColorDisabled");
    }

  if (!looked)
    {
      HMODULE uxtheme = LoadLibraryW(L"uxtheme.dll");

      looked = YES;
      if (uxtheme != NULL)
        {
          setPreferredAppMode = (VTSetPreferredAppModeFn)
            GetProcAddress(uxtheme, MAKEINTRESOURCEA(135));
          flushMenuThemes = (VTFlushMenuThemesFn)
            GetProcAddress(uxtheme, MAKEINTRESOURCEA(136));
        }
    }
  if (setPreferredAppMode != NULL)
    {
      setPreferredAppMode(darkTitleBar ? VTForceDark : VTForceLight);
      if (flushMenuThemes != NULL)
        {
          flushMenuThemes();
        }
    }

  e = [[NSApp windows] objectEnumerator];
  while ((window = [e nextObject]) != nil)
    {
      [self applyToWindow: window];
    }
}

+ (void) applyToWindow: (NSWindow *)window
{
  HWND hwnd = VTWindowHandle(window);
  int dark = darkTitleBar ? 1 : 0;

  if (hwnd == NULL || !IsWindow(hwnd))
    {
      return;
    }
  if (FAILED(DwmSetWindowAttribute(hwnd, VTDwmDarkMode, &dark, sizeof(dark))))
    {
      DwmSetWindowAttribute(hwnd, VTDwmDarkModeBefore20H1, &dark, sizeof(dark));
    }
  if (GetPropW(hwnd, VTOldProcProperty) == NULL)
    {
      LONG_PTR old = GetWindowLongPtrW(hwnd, GWLP_WNDPROC);

      if (old != 0 && old != (LONG_PTR)VTWindowProc)
        {
          SetPropW(hwnd, VTOldProcProperty, (HANDLE)old);
          SetWindowLongPtrW(hwnd, GWLP_WNDPROC, (LONG_PTR)VTWindowProc);
        }
    }
  if (GetMenu(hwnd) != NULL)
    {
      DrawMenuBar(hwnd);
    }
  RedrawWindow(hwnd, NULL, NULL, RDW_FRAME | RDW_INVALIDATE);
}

@end

#endif
