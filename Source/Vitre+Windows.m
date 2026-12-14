/* Vitre+Windows.m - Windows' own menus and window frames

   Copyright (C) 2026 Artyom Shalkhakov

   This library is free software; you can redistribute it and/or
   modify it under the terms of the GNU Lesser General Public
   License as published by the Free Software Foundation; either
   version 2.1 of the License, or (at your option) any later version.
*/

#import "Vitre.h"

#ifdef _WIN32

#import <GNUstepGUI/GSWindowDecorationView.h>
#import "VTNativeMenu.h"
#import "VTWindowChrome.h"
#import "VTWin32.h"

@interface NSWindow (VTGNUstepPrivate)
- (GSWindowDecorationView *) windowView;
@end

/* -[NSWindow setMenu:] asks the theme to show the menu before it keeps
   it, but the window's frame leaves room for the menu bar only once
   [window menu] answers it. */
@interface NSWindow (VTMenu)
- (void) vtKeepMenu: (NSMenu *)menu;
@end

@implementation NSWindow (VTMenu)
- (void) vtKeepMenu: (NSMenu *)menu
{
  [super setMenu: menu];
}
@end

@interface NSMenu (VTGNUstepPrivate)
- (NSPopUpButtonCell *) _owningPopUp;
@end

@interface GSWindowDecorationView (VTGNUstepPrivate)
- (NSMenuView *) removeMenuView;
@end

/* The menu bar height a window was given room for. */
static const wchar_t *VTMenuHeightProperty = L"VitreMenuHeight";

/* A point on GNUstep's screen (origin at the bottom) on Windows' (origin
   at the top). */
static POINT
VTScreenPoint(NSPoint p)
{
  POINT q;

  q.x = (LONG)p.x;
  q.y = (LONG)(GetSystemMetrics(SM_CYSCREEN) - p.y);
  return q;
}

/* The main menu as the windows' menu bars show it. */
static VTNativeMenu *mainMenuBar = nil;

/* The pop-up menu Windows shows now, if any. */
static VTNativeMenu *trackedMenu = nil;

/* -[NSWindow orderWindow:relativeTo:] as it was before Vitre replaced it. */
static IMP originalOrderWindow = 0;

@implementation Vitre (Windows)

+ (void) vtRememberWindowMethods
{
  if (originalOrderWindow == 0)
    {
      originalOrderWindow = [NSWindow instanceMethodForSelector:
                                        @selector(orderWindow:relativeTo:)];
    }
}

/* Sends a chosen item's action, as GNUstep's own menus do. */
static void
VTPerform(NSMenuItem *item)
{
  if (item == nil || ![item isEnabled])
    {
      return;
    }
  [[item menu] performActionForItemAtIndex: [[item menu] indexOfItem: item]];
  [[NSApp mainMenu] update];
}

/* The height a window's menu bar takes now, on all its rows. */
static CGFloat
VTMenuBarHeight(HWND hwnd)
{
  MENUBARINFO info;

  memset(&info, 0, sizeof(info));
  info.cbSize = sizeof(info);
  if (hwnd != NULL && GetMenu(hwnd) != NULL
      && GetMenuBarInfo(hwnd, OBJID_MENU, 0, &info))
    {
      return info.rcBar.bottom - info.rcBar.top;
    }
  return GetSystemMetrics(SM_CYMENU);
}

/* The room the window has for its menu bar, which changes only with the
   window's height (-vtFitMenuBarOfWindow:): were it the bar's height as
   Windows wraps it, the content would shrink and grow back, and its
   views be laid out for the smaller size in between. */
- (float) menuHeightForWindow: (NSWindow *)window
{
  HWND hwnd = VTWindowHandle(window);
  HANDLE given = hwnd == NULL ? NULL : GetPropW(hwnd, VTMenuHeightProperty);

  if (given != NULL)
    {
      return (CGFloat)(intptr_t)given;
    }
  return VTMenuBarHeight(hwnd);
}

/* A window run modally is a dialog, which has no menu bar on Windows. */
- (void) updateMenu: (NSMenu *)menu forWindow: (NSWindow *)window
{
  HWND hwnd = VTWindowHandle(window);
  GSWindowDecorationView *view;
  HMENU old;

  if (hwnd == NULL || menu == nil || ![window canBecomeMainWindow]
      || [NSApp modalWindow] == window)
    {
      return;
    }
  if (mainMenuBar == nil)
    {
      mainMenuBar = [[VTNativeMenu alloc] initWithMenu: menu popUp: NO];
    }
  old = GetMenu(hwnd);
  SetMenu(hwnd, [mainMenuBar newHandle]);
  if (old != NULL)
    {
      DestroyMenu(old);
    }
  if ([window menu] != menu)
    {
      [window vtKeepMenu: menu];
    }
  view = [window windowView];
  [view removeMenuView];
  if (![view hasMenu])
    {
      CGFloat height = [self menuHeightForWindow: window];

      [view setHasMenu: YES];
      SetPropW(hwnd, VTMenuHeightProperty, (HANDLE)(intptr_t)height);
      [view changeWindowHeight: height];
    }
  [VTWindowChrome applyToWindow: window];
}

/* Windows wraps a menu bar onto more rows when its window narrows (and
   back when it widens); the window grows or shrinks by the difference, so
   its content keeps its size. */
- (void) vtFitMenuBarOfWindow: (NSWindow *)window
{
  HWND hwnd = VTWindowHandle(window);
  CGFloat given;
  CGFloat height;

  if (hwnd == NULL || GetMenu(hwnd) == NULL
      || ![[window windowView] hasMenu])
    {
      return;
    }
  given = (CGFloat)(intptr_t)GetPropW(hwnd, VTMenuHeightProperty);
  height = VTMenuBarHeight(hwnd);
  if (height != given)
    {
      SetPropW(hwnd, VTMenuHeightProperty, (HANDLE)(intptr_t)height);
      [[window windowView] changeWindowHeight: height - given];
    }
}

/* GNUstep validates a submenu's items only while its own menu window is
   up, which a Win32 menu never puts up. */
- (void) vtValidateMenuHandle: (void *)handle
{
  VTNativeMenu *native = trackedMenu != nil ? trackedMenu : mainMenuBar;
  NSMenu *menu = [native menuOfHandle: (HMENU)handle];

  if (menu != nil)
    {
      [menu update];
      [native showItemsOfHandle: (HMENU)handle];
    }
}

- (void) setMenu: (NSMenu *)menu forWindow: (NSWindow *)window
{
  [self updateMenu: menu forWindow: window];
}

- (void) updateAllWindowsWithMenu: (NSMenu *)menu
{
  NSEnumerator *e;
  NSWindow *window;

  if (menu != nil && menu != [NSApp mainMenu])
    {
      return;
    }
  [mainMenuBar release];
  mainMenuBar = nil;
  e = [[NSApp windows] objectEnumerator];
  while ((window = [e nextObject]) != nil)
    {
      [self updateMenu: menu forWindow: window];
    }
}

- (void) processCommand: (void *)context
{
  UINT command = LOWORD((WPARAM)context);

  VTPerform([mainMenuBar itemForCommand: command]);
}

/* Shows menu as Windows' pop-up menu at a point on the screen, and sends
   the action of the item chosen. */
- (void) vtTrackMenu: (NSMenu *)menu
             atPoint: (NSPoint)point
            inWindow: (NSWindow *)window
{
  VTNativeMenu *native;
  HMENU handle;
  POINT where;
  UINT command;
  HWND owner = VTWindowHandle(window != nil ? window : [NSApp mainWindow]);

  if (menu == nil)
    {
      return;
    }
  [menu update];
  native = [[[VTNativeMenu alloc] initWithMenu: menu popUp: YES] autorelease];
  handle = [native newHandle];
  where = VTScreenPoint(point);
  trackedMenu = native;
  command = TrackPopupMenu(handle, TPM_LEFTALIGN | TPM_RETURNCMD
                                     | TPM_RIGHTBUTTON,
                           where.x, where.y, 0, owner, NULL);
  trackedMenu = nil;
  DestroyMenu(handle);
  if (command != 0)
    {
      NSMenuItem *item = [native itemForCommand: command];
      NSPopUpButtonCell *popUp = [menu _owningPopUp];

      if (popUp != nil && ![popUp pullsDown])
        {
          [popUp selectItem: item];
          [NSApp sendAction: [popUp action]
                         to: [popUp target]
                       from: [popUp controlView]];
        }
      else
        {
          VTPerform(item);
        }
    }
}

- (void) rightMouseDisplay: (NSMenu *)menu forEvent: (NSEvent *)event
{
  NSWindow *window = [event window];

  [self vtTrackMenu: menu
            atPoint: [window convertBaseToScreen: [event locationInWindow]]
           inWindow: window];
}

- (void) displayPopUpMenu: (NSMenuView *)menuView
            withCellFrame: (NSRect)cellFrame
        controlViewWindow: (NSWindow *)window
            preferredEdge: (NSRectEdge)edge
             selectedItem: (int)selectedItem
{
  /* Below the control, as Windows' drop-downs open. */
  [self vtTrackMenu: [menuView menu]
            atPoint: NSMakePoint(NSMinX(cellFrame), NSMinY(cellFrame))
           inWindow: window];
}

- (BOOL) doesProcessEventsForPopUpMenu
{
  return YES;
}

/* Runs as -[NSWindow orderWindow:relativeTo:] (self is the window): the
   title bar and the menu bar take Vitre's look before Windows shows
   them, and a window that can be main and has no menu bar is given the
   main menu's; GNUstep gives the windows a menu bar only when the main
   menu is set or changes, so a window ordered in after that has none. */
- (void) _overrideNSWindowMethod_orderWindow: (NSWindowOrderingMode)place
                                  relativeTo: (NSInteger)otherWin
{
  if (place != NSWindowOut
      && [[GSTheme theme] isKindOfClass: [Vitre class]])
    {
      [VTWindowChrome applyToWindow: (NSWindow *)self];
    }
  if (originalOrderWindow != 0)
    {
      ((void (*)(id, SEL, NSWindowOrderingMode, NSInteger))originalOrderWindow)
        (self, @selector(orderWindow:relativeTo:), place, otherWin);
    }
  if (place != NSWindowOut
      && [[GSTheme theme] isKindOfClass: [Vitre class]]
      && [NSApp mainMenu] != nil
      && GetMenu(VTWindowHandle((NSWindow *)self)) == NULL)
    {
      [(Vitre *)[GSTheme theme] updateMenu: [NSApp mainMenu]
                                 forWindow: (NSWindow *)self];
    }
}

@end

#else

@implementation Vitre (Windows)

+ (void) vtRememberWindowMethods
{
}

@end

#endif
