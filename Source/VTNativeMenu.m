/* VTNativeMenu.m - an NSMenu as a Win32 menu

   Copyright (C) 2026 Artyom Shalkhakov

   This library is free software; you can redistribute it and/or
   modify it under the terms of the GNU Lesser General Public
   License as published by the Free Software Foundation; either
   version 2.1 of the License, or (at your option) any later version.
*/

#import "VTNativeMenu.h"

/* What Windows calls the key a GNUstep modifier default names. */
static NSString *
VTModifierName(NSString *defaultName, NSString *fallback)
{
  NSString *name = [[NSUserDefaults standardUserDefaults]
                     stringForKey: defaultName];

  if ([name hasPrefix: @"Control"])
    {
      return @"Ctrl";
    }
  if ([name hasPrefix: @"Alt"] || [name hasPrefix: @"Meta"])
    {
      return @"Alt";
    }
  if ([name hasPrefix: @"Super"] || [name hasPrefix: @"Hyper"])
    {
      return @"Win";
    }
  return fallback;
}

@implementation NSMenuItem (VTNativeMenu)

- (NSString *) vtNativeKeyEquivalent
{
  NSString *key = [self keyEquivalent];
  NSUInteger mask = [self keyEquivalentModifierMask];
  NSMutableString *text;
  unichar c;

  if ([key length] == 0)
    {
      return nil;
    }
  c = [key characterAtIndex: 0];
  text = [NSMutableString string];
  if (mask & NSCommandKeyMask)
    {
      [text appendFormat: @"%@+", VTModifierName(@"GSFirstCommandKey", @"Ctrl")];
    }
  if (mask & NSControlKeyMask)
    {
      [text appendFormat: @"%@+", VTModifierName(@"GSFirstControlKey", @"Ctrl")];
    }
  if (mask & NSAlternateKeyMask)
    {
      [text appendFormat: @"%@+", VTModifierName(@"GSFirstAlternateKey", @"Alt")];
    }
  if ((mask & NSShiftKeyMask) || (c >= 'A' && c <= 'Z'))
    {
      [text appendString: @"Shift+"];
    }
  if (c >= NSF1FunctionKey && c <= NSF35FunctionKey)
    {
      [text appendFormat: @"F%d", (int)(c - NSF1FunctionKey + 1)];
    }
  else if (c == NSDeleteFunctionKey || c == 0x7f)
    {
      [text appendString: @"Del"];
    }
  else if (c == '\r' || c == '\n')
    {
      [text appendString: @"Enter"];
    }
  else if (c == 0x1b)
    {
      [text appendString: @"Esc"];
    }
  else if (c == '\t')
    {
      [text appendString: @"Tab"];
    }
  else if (c == ' ')
    {
      [text appendString: @"Space"];
    }
  else if (c < 0x20 || (c >= 0xF700 && c <= 0xF8FF))
    {
      return nil;
    }
  else
    {
      [text appendString: [key uppercaseString]];
    }
  return text;
}

- (NSString *) vtNativeTitleAvoiding: (NSMutableSet *)marked
{
  NSString *title = [self title];
  NSMutableString *result = [NSMutableString string];
  NSCharacterSet *letters = [NSCharacterSet alphanumericCharacterSet];
  NSString *shortcut = [self vtNativeKeyEquivalent];
  BOOL placed = NO;
  NSUInteger i;

  for (i = 0; i < [title length]; i++)
    {
      unichar c = [title characterAtIndex: i];

      if (c == '&')
        {
          [result appendString: @"&&"];
          continue;
        }
      if (!placed && [letters characterIsMember: c])
        {
          NSString *letter = [[NSString stringWithCharacters: &c length: 1]
                               lowercaseString];

          if (![marked containsObject: letter])
            {
              [marked addObject: letter];
              [result appendString: @"&"];
              placed = YES;
            }
        }
      [result appendFormat: @"%C", c];
    }
  if (shortcut != nil)
    {
      [result appendFormat: @"\t%@", shortcut];
    }
  return result;
}

@end

#ifdef _WIN32

/* Win32 commands are 16 bits; 0 means none was chosen. */
#define VTFirstCommand 1

@interface NSMenu (VTNativeMenuPrivate)
- (NSPopUpButtonCell *) _owningPopUp;
@end

@implementation VTNativeMenu

- (id) initWithMenu: (NSMenu *)menu popUp: (BOOL)popUp
{
  if ((self = [super init]) != nil)
    {
      _menu = [menu retain];
      _items = [[NSMutableArray alloc] init];
      _popUp = popUp;
    }
  return self;
}

- (void) dealloc
{
  [_menu release];
  [_items release];
  [super dealloc];
}

- (NSMenuItem *) itemForCommand: (UINT)command
{
  if (command < VTFirstCommand
      || command - VTFirstCommand >= [_items count])
    {
      return nil;
    }
  return [_items objectAtIndex: command - VTFirstCommand];
}

static void
VTAppend(HMENU handle, UINT flags, UINT_PTR idOrMenu, NSString *title)
{
  NSUInteger length = [title length];
  unichar *chars = malloc((length + 1) * sizeof(unichar));

  [title getCharacters: chars];
  chars[length] = 0;
  AppendMenuW(handle, flags, idOrMenu, (const wchar_t *)chars);
  free(chars);
}

- (HMENU) newHandleOf: (NSMenu *)menu popUp: (BOOL)popUp
{
  NSPopUpButtonCell *owner = [menu _owningPopUp];
  BOOL pullsDown = owner != nil && [owner pullsDown];
  NSArray *items = [menu itemArray];
  NSMutableSet *marked = [NSMutableSet set];
  HMENU handle = popUp ? CreatePopupMenu() : CreateMenu();
  NSUInteger i;

  for (i = 0; i < [items count]; i++)
    {
      NSMenuItem *item = [items objectAtIndex: i];
      UINT flags;

      /* A pull-down's first item is its title, not a choice. */
      if (i == 0 && pullsDown)
        {
          continue;
        }
      if ([item isSeparatorItem])
        {
          AppendMenuW(handle, MF_SEPARATOR, 0, NULL);
          continue;
        }
      flags = MF_STRING;
      if (![item isEnabled])
        {
          flags |= MF_GRAYED;
        }
      if (owner != nil && !pullsDown)
        {
          if (item == [owner selectedItem])
            {
              flags |= MF_CHECKED;
            }
        }
      else if ([item state] == NSOnState)
        {
          flags |= MF_CHECKED;
        }
      if ([item hasSubmenu] && [[item submenu] numberOfItems] > 0)
        {
          HMENU sub = [self newHandleOf: [item submenu] popUp: YES];

          VTAppend(handle, (flags & ~MF_CHECKED) | MF_POPUP, (UINT_PTR)sub,
                   [item vtNativeTitleAvoiding: marked]);
        }
      else
        {
          [_items addObject: item];
          VTAppend(handle, flags,
                   VTFirstCommand + [_items count] - 1,
                   [item vtNativeTitleAvoiding: marked]);
        }
    }
  return handle;
}

- (NSMenu *) menuOfHandle: (HMENU)handle
{
  int count = GetMenuItemCount(handle);
  int i;

  for (i = 0; i < count; i++)
    {
      HMENU sub = GetSubMenu(handle, i);

      if (sub != NULL)
        {
          NSMenu *inner = [self menuOfHandle: sub];

          if (inner != nil)
            {
              return [inner supermenu];
            }
        }
      else
        {
          NSMenuItem *item = [self itemForCommand: GetMenuItemID(handle, i)];

          if (item != nil)
            {
              return [item menu];
            }
        }
    }
  return nil;
}

- (void) showItemsOfHandle: (HMENU)handle
{
  NSMenu *menu = [self menuOfHandle: handle];
  NSPopUpButtonCell *owner = [menu _owningPopUp];
  BOOL showsState = owner == nil || [owner pullsDown];
  int count = GetMenuItemCount(handle);
  int i;

  for (i = 0; i < count; i++)
    {
      HMENU sub = GetSubMenu(handle, i);
      NSMenuItem *item = nil;

      if (sub != NULL)
        {
          NSMenu *inner = [self menuOfHandle: sub];
          NSInteger index = inner == nil ? -1
            : [menu indexOfItemWithSubmenu: inner];

          if (index >= 0)
            {
              item = (NSMenuItem *)[menu itemAtIndex: index];
            }
        }
      else
        {
          item = [self itemForCommand: GetMenuItemID(handle, i)];
        }
      if (item == nil)
        {
          continue;
        }
      EnableMenuItem(handle, i, MF_BYPOSITION
                     | ([item isEnabled] ? MF_ENABLED : MF_GRAYED));
      if (sub == NULL && showsState)
        {
          CheckMenuItem(handle, i, MF_BYPOSITION
                        | ([item state] == NSOnState
                           ? MF_CHECKED : MF_UNCHECKED));
        }
    }
}

- (HMENU) newHandle
{
  [_items removeAllObjects];
  return [self newHandleOf: _menu popUp: _popUp];
}

@end

#endif
