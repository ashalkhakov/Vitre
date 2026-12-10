/* VTNativeMenu.h - an NSMenu as a Win32 menu

   Copyright (C) 2026 Artyom Shalkhakov

   This library is free software; you can redistribute it and/or
   modify it under the terms of the GNU Lesser General Public
   License as published by the Free Software Foundation; either
   version 2.1 of the License, or (at your option) any later version.
*/

#ifndef VTNativeMenu_h
#define VTNativeMenu_h

#import <AppKit/AppKit.h>

/* What Windows shows for an item. */
@interface NSMenuItem (VTNativeMenu)

/* The title with an ampersand before the letter that chooses it (marked
   is the set of letters taken among its siblings, and is added to), and
   its shortcut after a tab: "&Save\tCtrl+S". */
- (NSString *) vtNativeTitleAvoiding: (NSMutableSet *)marked;

/* The shortcut as Windows writes it ("Ctrl+Shift+S", "F5"), or nil. */
- (NSString *) vtNativeKeyEquivalent;

@end

#ifdef _WIN32
#include <windows.h>

/* Builds Win32 menus (a window's menu bar, a pop-up) from an NSMenu and
   knows which NSMenuItem each command of theirs stands for. Commands are
   numbered in the order of the menu's items, so every window's bar built
   from the same menu gives the same item the same command. */
@interface VTNativeMenu : NSObject
{
  NSMenu *_menu;
  NSMutableArray *_items;
  BOOL _popUp;
}

- (id) initWithMenu: (NSMenu *)menu popUp: (BOOL)popUp;

/* A new Win32 menu of the menu's items as they are now; its owner (a
   window, or the caller once it is shown) destroys it. */
- (HMENU) newHandle;

/* The item a command of a menu built here stands for, or nil. */
- (NSMenuItem *) itemForCommand: (UINT)command;

/* The NSMenu a menu built here (the bar, the pop-up, or one of their
   menus) shows, or nil. */
- (NSMenu *) menuOfHandle: (HMENU)handle;

/* Shows the items of a menu built here enabled and checked as they are
   now. */
- (void) showItemsOfHandle: (HMENU)handle;

@end

#endif

#endif
