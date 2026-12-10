/* VTFileDialog.m - Windows' common item dialog for an NSSavePanel

   Copyright (C) 2026 Artyom Shalkhakov

   This library is free software; you can redistribute it and/or
   modify it under the terms of the GNU Lesser General Public
   License as published by the Free Software Foundation; either
   version 2.1 of the License, or (at your option) any later version.
*/

#define COBJMACROS

#import "VTFileDialog.h"

#ifdef _WIN32

#define interface struct
#include <windows.h>
#include <shobjidl.h>
#include <shlobj.h>
#undef interface

#import "VTFilePanels.h"
#import "VTWin32.h"

@protocol VTFileDialogDelegate <NSObject>
- (BOOL) panel: (id)sender validateURL: (NSURL *)url error: (NSError **)error;
- (BOOL) panel: (id)sender isValidFilename: (NSString *)filename;
- (NSString *) panel: (id)sender
 userEnteredFilename: (NSString *)filename
           confirmed: (BOOL)flag;
- (void) panel: (id)sender directoryDidChange: (NSString *)path;
- (void) panelSelectionDidChange: (id)sender;
@end

@interface VTFileDialog (Events)
- (BOOL) vtAcceptsResultOf: (IFileDialog *)dialog;
- (void) vtFolderChangedIn: (IFileDialog *)dialog;
- (void) vtSelectionChanged;
@end

static NSString *
VTPathOfItem(IShellItem *item)
{
  PWSTR wide = NULL;
  NSString *path = nil;

  if (SUCCEEDED(IShellItem_GetDisplayName(item, SIGDN_FILESYSPATH, &wide)))
    {
      path = VTStringFromWide(wide);
      CoTaskMemFree(wide);
    }
  return path;
}

/* The paths a dialog has chosen: every item of an open dialog's, or the
   one of a save dialog's. */
static NSArray *
VTPathsOfDialog(IFileDialog *dialog)
{
  NSMutableArray *paths = [NSMutableArray array];
  IFileOpenDialog *open = NULL;
  IShellItemArray *items = NULL;
  IShellItem *item = NULL;

  if (SUCCEEDED(IFileDialog_QueryInterface(dialog, &IID_IFileOpenDialog,
                                           (void **)&open)))
    {
      if (SUCCEEDED(IFileOpenDialog_GetResults(open, &items)))
        {
          DWORD count = 0;
          DWORD i;

          IShellItemArray_GetCount(items, &count);
          for (i = 0; i < count; i++)
            {
              if (SUCCEEDED(IShellItemArray_GetItemAt(items, i, &item)))
                {
                  NSString *path = VTPathOfItem(item);

                  if (path != nil)
                    {
                      [paths addObject: path];
                    }
                  IShellItem_Release(item);
                }
            }
          IShellItemArray_Release(items);
        }
      IFileOpenDialog_Release(open);
      if ([paths count] > 0)
        {
          return paths;
        }
    }
  if (SUCCEEDED(IFileDialog_GetResult(dialog, &item)))
    {
      NSString *path = VTPathOfItem(item);

      if (path != nil)
        {
          [paths addObject: path];
        }
      IShellItem_Release(item);
    }
  return paths;
}

/* IFileDialogEvents, for one showing of a dialog: passes what happens in
   it to the VTFileDialog that showed it. */
typedef struct VTDialogEvents
{
  IFileDialogEvents events;
  LONG references;
  VTFileDialog *owner;
} VTDialogEvents;

static HRESULT STDMETHODCALLTYPE
VTEventsQueryInterface(IFileDialogEvents *this, REFIID riid, void **object)
{
  if (IsEqualIID(riid, &IID_IUnknown)
      || IsEqualIID(riid, &IID_IFileDialogEvents))
    {
      *object = this;
      IFileDialogEvents_AddRef(this);
      return S_OK;
    }
  *object = NULL;
  return E_NOINTERFACE;
}

static ULONG STDMETHODCALLTYPE
VTEventsAddRef(IFileDialogEvents *this)
{
  return InterlockedIncrement(&((VTDialogEvents *)this)->references);
}

static ULONG STDMETHODCALLTYPE
VTEventsRelease(IFileDialogEvents *this)
{
  return InterlockedDecrement(&((VTDialogEvents *)this)->references);
}

static HRESULT STDMETHODCALLTYPE
VTEventsOnFileOk(IFileDialogEvents *this, IFileDialog *dialog)
{
  return [((VTDialogEvents *)this)->owner vtAcceptsResultOf: dialog]
    ? S_OK : S_FALSE;
}

static HRESULT STDMETHODCALLTYPE
VTEventsOnFolderChanging(IFileDialogEvents *this, IFileDialog *dialog,
                         IShellItem *folder)
{
  return S_OK;
}

static HRESULT STDMETHODCALLTYPE
VTEventsOnFolderChange(IFileDialogEvents *this, IFileDialog *dialog)
{
  [((VTDialogEvents *)this)->owner vtFolderChangedIn: dialog];
  return S_OK;
}

static HRESULT STDMETHODCALLTYPE
VTEventsOnSelectionChange(IFileDialogEvents *this, IFileDialog *dialog)
{
  [((VTDialogEvents *)this)->owner vtSelectionChanged];
  return S_OK;
}

static HRESULT STDMETHODCALLTYPE
VTEventsOnShareViolation(IFileDialogEvents *this, IFileDialog *dialog,
                         IShellItem *item,
                         FDE_SHAREVIOLATION_RESPONSE *response)
{
  *response = FDESVR_DEFAULT;
  return S_OK;
}

static HRESULT STDMETHODCALLTYPE
VTEventsOnTypeChange(IFileDialogEvents *this, IFileDialog *dialog)
{
  return S_OK;
}

static HRESULT STDMETHODCALLTYPE
VTEventsOnOverwrite(IFileDialogEvents *this, IFileDialog *dialog,
                    IShellItem *item, FDE_OVERWRITE_RESPONSE *response)
{
  *response = FDEOR_DEFAULT;
  return S_OK;
}

static IFileDialogEventsVtbl VTEventsVtbl = {
  VTEventsQueryInterface,
  VTEventsAddRef,
  VTEventsRelease,
  VTEventsOnFileOk,
  VTEventsOnFolderChanging,
  VTEventsOnFolderChange,
  VTEventsOnSelectionChange,
  VTEventsOnShareViolation,
  VTEventsOnTypeChange,
  VTEventsOnOverwrite
};

/* Whether a panel's title or label is GNUstep's own default, which
   Windows' dialog has its own words for. */
static BOOL
VTIsGNUstepDefault(NSString *string, NSString *key)
{
  NSString *local = [[NSBundle bundleForClass: [NSSavePanel class]]
                      localizedStringForKey: key value: key table: nil];

  return [string length] == 0
    || [string isEqualToString: key] || [string isEqualToString: local];
}

@implementation VTFileDialog

- (id) initWithPanel: (NSSavePanel *)panel
{
  if ((self = [super init]) != nil)
    {
      _panel = [panel retain];
    }
  return self;
}

- (void) dealloc
{
  [_panel release];
  [_paths release];
  [super dealloc];
}

- (NSArray *) paths
{
  return _paths;
}

- (BOOL) isOpen
{
  return [_panel isKindOfClass: [NSOpenPanel class]];
}

- (void) setOptionsOf: (IFileDialog *)dialog
{
  FILEOPENDIALOGOPTIONS options = 0;

  IFileDialog_GetOptions(dialog, &options);
  options |= FOS_FORCEFILESYSTEM | FOS_PATHMUSTEXIST;
  if ([self isOpen])
    {
      NSOpenPanel *open = (NSOpenPanel *)_panel;

      if ([open canChooseDirectories])
        {
          options |= FOS_PICKFOLDERS;
        }
      else
        {
          options |= FOS_FILEMUSTEXIST;
        }
      if ([open allowsMultipleSelection])
        {
          options |= FOS_ALLOWMULTISELECT;
        }
      if (![open resolvesAliases])
        {
          options |= FOS_NODEREFERENCELINKS;
        }
    }
  else
    {
      options |= FOS_OVERWRITEPROMPT | FOS_NOREADONLYRETURN;
      if ([[_panel allowedFileTypes] count] > 0
          && ![_panel allowsOtherFileTypes])
        {
          options |= FOS_STRICTFILETYPES;
        }
    }
  if ([_panel showsHiddenFiles])
    {
      options |= FOS_FORCESHOWHIDDEN;
    }
  IFileDialog_SetOptions(dialog, options);
}

- (void) setTextsOf: (IFileDialog *)dialog
{
  NSString *title = [_panel title];
  NSString *label = [_panel nameFieldLabel];
  NSString *message = [_panel message];

  if (!VTIsGNUstepDefault(title, [self isOpen] ? @"Open" : @"Save"))
    {
      IFileDialog_SetTitle(dialog, VTWideString(title));
    }
  if (!VTIsGNUstepDefault(label, @"Name:"))
    {
      IFileDialog_SetFileNameLabel(dialog, VTWideString(label));
    }
  if ([message length] > 0)
    {
      IFileDialogCustomize *customize = NULL;

      if (SUCCEEDED(IFileDialog_QueryInterface(dialog,
                                               &IID_IFileDialogCustomize,
                                               (void **)&customize)))
        {
          IFileDialogCustomize_AddText(customize, 1, VTWideString(message));
          IFileDialogCustomize_Release(customize);
        }
    }
}

- (void) setTypesOf: (IFileDialog *)dialog
{
  NSArray *filters = [_panel vtFileTypeFilters];
  NSUInteger count = [filters count];
  COMDLG_FILTERSPEC *specs;
  NSUInteger i;

  if (count == 0
      || ([self isOpen] && [(NSOpenPanel *)_panel canChooseDirectories]))
    {
      return;
    }
  specs = (COMDLG_FILTERSPEC *)[[NSMutableData dataWithLength:
    count * sizeof(COMDLG_FILTERSPEC)] mutableBytes];
  for (i = 0; i < count; i++)
    {
      NSArray *filter = [filters objectAtIndex: i];

      specs[i].pszName = VTWideString([filter objectAtIndex: 0]);
      specs[i].pszSpec = VTWideString([filter objectAtIndex: 1]);
    }
  IFileDialog_SetFileTypes(dialog, (UINT)count, specs);
  IFileDialog_SetFileTypeIndex(dialog, 1);
  if (![self isOpen])
    {
      NSString *first = [[_panel allowedFileTypes] objectAtIndex: 0];

      if ([first length] > 0 && ![first isEqualToString: @"*"])
        {
          IFileDialog_SetDefaultExtension(dialog, VTWideString(first));
        }
    }
}

- (void) setPlaceOf: (IFileDialog *)dialog
          directory: (NSString *)directory
               file: (NSString *)name
{
  BOOL isDirectory = NO;

  if ([directory length] > 0
      && [[NSFileManager defaultManager] fileExistsAtPath: directory
                                              isDirectory: &isDirectory]
      && isDirectory)
    {
      IShellItem *folder = NULL;

      if (SUCCEEDED(SHCreateItemFromParsingName(
                      VTWideString(VTWindowsPath(directory)), NULL,
                                                &IID_IShellItem,
                                                (void **)&folder)))
        {
          IFileDialog_SetFolder(dialog, folder);
          IShellItem_Release(folder);
        }
    }
  if ([name length] > 0)
    {
      IFileDialog_SetFileName(dialog, VTWideString([name lastPathComponent]));
    }
}

- (NSInteger) runForWindow: (NSWindow *)window
                 directory: (NSString *)directory
                      file: (NSString *)name
{
  NSAutoreleasePool *pool;
  IFileDialog *dialog = NULL;
  VTDialogEvents events;
  DWORD cookie = 0;
  BOOL advised;
  HRESULT shown;

  if (FAILED(CoInitializeEx(NULL, COINIT_APARTMENTTHREADED
                                  | COINIT_DISABLE_OLE1DDE)))
    {
      return VTNoNativeDialog;
    }
  if (FAILED(CoCreateInstance([self isOpen] ? &CLSID_FileOpenDialog
                                            : &CLSID_FileSaveDialog,
                              NULL, CLSCTX_INPROC_SERVER, &IID_IFileDialog,
                              (void **)&dialog)))
    {
      CoUninitialize();
      return VTNoNativeDialog;
    }
  [_paths release];
  _paths = nil;

  pool = [NSAutoreleasePool new];
  [self setOptionsOf: dialog];
  [self setTextsOf: dialog];
  [self setTypesOf: dialog];
  [self setPlaceOf: dialog directory: directory file: name];

  events.events.lpVtbl = &VTEventsVtbl;
  events.references = 1;
  events.owner = self;
  advised = SUCCEEDED(IFileDialog_Advise(dialog, &events.events, &cookie));

  shown = IFileDialog_Show(dialog, VTDialogOwner(window));
  if (SUCCEEDED(shown) && _paths == nil)
    {
      _paths = [VTPathsOfDialog(dialog) retain];
    }

  if (advised)
    {
      IFileDialog_Unadvise(dialog, cookie);
    }
  IFileDialog_Release(dialog);
  [pool release];
  CoUninitialize();
  return SUCCEEDED(shown) && [_paths count] > 0 ? NSOKButton : NSCancelButton;
}

@end

@implementation VTFileDialog (Events)

/* Asks the delegate about a name as GNUstep's panel does on OK: a save
   panel's name as entered, then each path chosen. */
- (BOOL) vtAcceptsResultOf: (IFileDialog *)dialog
{
  NSAutoreleasePool *pool = [NSAutoreleasePool new];
  id<VTFileDialogDelegate> delegate = (id)[_panel delegate];
  NSMutableArray *paths;
  NSEnumerator *e;
  NSString *path;
  BOOL accepted = YES;

  NS_DURING
    {
      paths = [NSMutableArray arrayWithArray: VTPathsOfDialog(dialog)];
      if (![self isOpen] && [paths count] > 0
          && [delegate respondsToSelector:
               @selector(panel:userEnteredFilename:confirmed:)])
        {
          NSString *chosen = [paths objectAtIndex: 0];
          NSString *entered;

          entered = [delegate panel: _panel
                userEnteredFilename: [chosen lastPathComponent]
                          confirmed: YES];
          if (entered == nil)
            {
              accepted = NO;
            }
          else
            {
              [paths replaceObjectAtIndex: 0 withObject:
                [[chosen stringByDeletingLastPathComponent]
                  stringByAppendingPathComponent: entered]];
            }
        }
      e = [paths objectEnumerator];
      while (accepted && (path = [e nextObject]) != nil)
        {
          if ([delegate respondsToSelector:
                 @selector(panel:isValidFilename:)]
              && ![delegate panel: _panel isValidFilename: path])
            {
              accepted = NO;
            }
          else if ([delegate respondsToSelector:
                      @selector(panel:validateURL:error:)])
            {
              NSError *error = nil;

              if (![delegate panel: _panel
                       validateURL: [NSURL fileURLWithPath: path]
                             error: &error])
                {
                  IOleWindow *window = NULL;
                  HWND handle = NULL;

                  accepted = NO;
                  if (error != nil
                      && SUCCEEDED(IFileDialog_QueryInterface(dialog,
                                     &IID_IOleWindow, (void **)&window)))
                    {
                      IOleWindow_GetWindow(window, &handle);
                      IOleWindow_Release(window);
                      MessageBoxW(handle,
                                  VTWideString([error localizedDescription]),
                                  VTWideString([_panel title]),
                                  MB_OK | MB_ICONWARNING);
                    }
                }
            }
        }
      if (accepted)
        {
          [_paths release];
          _paths = [paths copy];
        }
    }
  NS_HANDLER
    {
      NSLog(@"Vitre: the panel's delegate raised %@", localException);
      accepted = NO;
    }
  NS_ENDHANDLER
  [pool release];
  return accepted;
}

- (void) vtFolderChangedIn: (IFileDialog *)dialog
{
  NSAutoreleasePool *pool = [NSAutoreleasePool new];
  id<VTFileDialogDelegate> delegate = (id)[_panel delegate];
  IShellItem *folder = NULL;

  if ([delegate respondsToSelector: @selector(panel:directoryDidChange:)]
      && SUCCEEDED(IFileDialog_GetFolder(dialog, &folder)))
    {
      NSString *path = VTPathOfItem(folder);

      IShellItem_Release(folder);
      NS_DURING
        {
          if (path != nil)
            {
              [delegate panel: _panel directoryDidChange: path];
            }
        }
      NS_HANDLER
        {
          NSLog(@"Vitre: the panel's delegate raised %@", localException);
        }
      NS_ENDHANDLER
    }
  [pool release];
}

- (void) vtSelectionChanged
{
  NSAutoreleasePool *pool = [NSAutoreleasePool new];
  id<VTFileDialogDelegate> delegate = (id)[_panel delegate];

  NS_DURING
    {
      if ([delegate respondsToSelector: @selector(panelSelectionDidChange:)])
        {
          [delegate panelSelectionDidChange: _panel];
        }
    }
  NS_HANDLER
    {
      NSLog(@"Vitre: the panel's delegate raised %@", localException);
    }
  NS_ENDHANDLER
  [pool release];
}

@end

#endif
