/* VTFilePanels.m - open and save panels as Windows' own file dialogs

   Copyright (C) 2026 Artyom Shalkhakov

   This library is free software; you can redistribute it and/or
   modify it under the terms of the GNU Lesser General Public
   License as published by the Free Software Foundation; either
   version 2.1 of the License, or (at your option) any later version.
*/

#import "VTFilePanels.h"

#ifdef _WIN32
#import "VTFileDialog.h"
#endif

@interface NSSavePanel (VTGNUstepPrivate)
- (void) _updateDefaultDirectory;
@end

static NSString *
VTPatternForType(NSString *type)
{
  return [type length] == 0 ? @"*.*" : [@"*." stringByAppendingString: type];
}

static NSString *
VTLocalized(NSString *key)
{
  return [[NSBundle bundleForClass: [VTSavePanel class]]
           localizedStringForKey: key value: key table: nil];
}

@implementation NSSavePanel (VTFileDialog)

- (BOOL) vtFitsNativeDialog
{
  id delegate = [self delegate];

  if ([self accessoryView] != nil)
    {
      return NO;
    }
  if ([delegate respondsToSelector: @selector(panel:shouldShowFilename:)]
      || [delegate respondsToSelector: @selector(panel:shouldEnableURL:)])
    {
      return NO;
    }
  if ([self isKindOfClass: [NSOpenPanel class]])
    {
      NSOpenPanel *open = (NSOpenPanel *)self;

      if ([open canChooseFiles] && [open canChooseDirectories])
        {
          return NO;
        }
      if (![open canChooseFiles] && ![open canChooseDirectories])
        {
          return NO;
        }
    }
  return YES;
}

- (NSArray *) vtFileTypeFilters
{
  NSArray *types = [self allowedFileTypes];
  NSMutableArray *filters = [NSMutableArray array];
  NSMutableArray *names = [NSMutableArray array];
  NSMutableArray *patterns = [NSMutableArray array];
  BOOL open = [self isKindOfClass: [NSOpenPanel class]];
  BOOL anyName = !open && [self allowsOtherFileTypes];
  NSEnumerator *e;
  NSString *type;

  if ([types count] == 0)
    {
      return filters;
    }
  e = [types objectEnumerator];
  while ((type = [e nextObject]) != nil)
    {
      NSString *pattern;

      if ([type length] == 0 || [type isEqualToString: @"*"])
        {
          anyName = YES;
          continue;
        }
      pattern = VTPatternForType(type);
      if ([patterns containsObject: pattern])
        {
          continue;
        }
      [names addObject: [type uppercaseString]];
      [patterns addObject: pattern];
      if (!open)
        {
          [filters addObject: [NSArray arrayWithObjects:
            [NSString stringWithFormat: @"%@ (%@)",
                      [type uppercaseString], pattern],
            pattern, nil]];
        }
    }
  if (open && [patterns count] > 0)
    {
      NSString *all = [patterns componentsJoinedByString: @";"];

      [filters addObject: [NSArray arrayWithObjects:
        [NSString stringWithFormat: @"%@ (%@)",
                  [names componentsJoinedByString: @", "], all],
        all, nil]];
    }
  if (anyName)
    {
      [filters addObject: [NSArray arrayWithObjects:
        [NSString stringWithFormat: @"%@ (*.*)", VTLocalized(@"All files")],
        @"*.*", nil]];
    }
  return filters;
}

- (NSInteger) vtRunNativeDialogForDirectory: (NSString *)directory
                                       file: (NSString *)name
                                     window: (NSWindow *)window
{
#ifdef _WIN32
  VTFileDialog *dialog;
  NSInteger code;

  if (![self vtFitsNativeDialog])
    {
      return VTNoNativeDialog;
    }
  if ([directory length] == 0)
    {
      directory = [self directory];
    }
  if ([name length] == 0)
    {
      name = [self nameFieldStringValue];
    }
  dialog = [[VTFileDialog alloc] initWithPanel: self];
  code = [dialog runForWindow: window directory: directory file: name];
  if (code == NSOKButton)
    {
      [self vtTakePaths: [dialog paths]];
    }
  [dialog release];
  return code;
#else
  return VTNoNativeDialog;
#endif
}

- (void) vtTakePaths: (NSArray *)paths
{
  NSString *path = [paths count] > 0 ? [paths objectAtIndex: 0] : nil;

  if (path == nil)
    {
      return;
    }
  [_fullFileName release];
  _fullFileName = [path copy];
  [_directory release];
  _directory = [[path stringByDeletingLastPathComponent] copy];
  if ([self respondsToSelector: @selector(_updateDefaultDirectory)])
    {
      [self _updateDefaultDirectory];
    }
}

- (void) vtEndSheetWithCode: (NSInteger)code
                   delegate: (id)delegate
             didEndSelector: (SEL)didEndSelector
                contextInfo: (void *)contextInfo
{
  void (*didEnd)(id, SEL, id, NSInteger, void *);

  if (delegate == nil || didEndSelector == 0)
    {
      return;
    }
  didEnd = (void (*)(id, SEL, id, NSInteger, void *))
    [delegate methodForSelector: didEndSelector];
  if (didEnd != 0)
    {
      didEnd(delegate, didEndSelector, self, code, contextInfo);
    }
}

@end

@implementation VTSavePanel

- (NSInteger) runModalForDirectory: (NSString *)path file: (NSString *)name
{
  NSInteger code = [self vtRunNativeDialogForDirectory: path
                                                  file: name
                                                window: nil];

  if (code == VTNoNativeDialog)
    {
      return [super runModalForDirectory: path file: name];
    }
  return code;
}

- (NSInteger) runModalForDirectory: (NSString *)path
                              file: (NSString *)name
                  relativeToWindow: (NSWindow *)window
{
  NSInteger code = [self vtRunNativeDialogForDirectory: path
                                                  file: name
                                                window: window];

  if (code == VTNoNativeDialog)
    {
      return [super runModalForDirectory: path
                                    file: name
                        relativeToWindow: window];
    }
  return code;
}

- (void) beginSheetForDirectory: (NSString *)path
                           file: (NSString *)name
                 modalForWindow: (NSWindow *)window
                  modalDelegate: (id)delegate
                 didEndSelector: (SEL)didEndSelector
                    contextInfo: (void *)contextInfo
{
  NSInteger code = [self vtRunNativeDialogForDirectory: path
                                                  file: name
                                                window: window];

  if (code == VTNoNativeDialog)
    {
      [super beginSheetForDirectory: path
                               file: name
                     modalForWindow: window
                      modalDelegate: delegate
                     didEndSelector: didEndSelector
                        contextInfo: contextInfo];
      return;
    }
  [self vtEndSheetWithCode: code
                  delegate: delegate
            didEndSelector: didEndSelector
               contextInfo: contextInfo];
}

- (void) beginSheetModalForWindow: (NSWindow *)window
                completionHandler: (GSSavePanelCompletionHandler)handler
{
  NSInteger code = [self vtRunNativeDialogForDirectory: nil
                                                  file: nil
                                                window: window];

  if (code == VTNoNativeDialog)
    {
      [super beginSheetModalForWindow: window completionHandler: handler];
      return;
    }
  CALL_BLOCK(handler, code);
}

- (void) beginWithCompletionHandler: (GSSavePanelCompletionHandler)handler
{
  NSInteger code = [self vtRunNativeDialogForDirectory: nil
                                                  file: nil
                                                window: nil];

  if (code == VTNoNativeDialog)
    {
      [super beginWithCompletionHandler: handler];
      return;
    }
  CALL_BLOCK(handler, code);
}

@end

@implementation VTOpenPanel

- (void) dealloc
{
  [_vtPaths release];
  [super dealloc];
}

- (NSInteger) vtRunNativeDialogForDirectory: (NSString *)directory
                                       file: (NSString *)name
                                     window: (NSWindow *)window
{
  [_vtPaths release];
  _vtPaths = nil;
  return [super vtRunNativeDialogForDirectory: directory
                                         file: name
                                       window: window];
}

- (void) vtTakePaths: (NSArray *)paths
{
  [super vtTakePaths: paths];
  [_vtPaths release];
  _vtPaths = [paths copy];
}

- (NSArray *) filenames
{
  if (_vtPaths != nil)
    {
      return [[_vtPaths copy] autorelease];
    }
  return [super filenames];
}

- (NSInteger) runModalForDirectory: (NSString *)path file: (NSString *)name
{
  NSInteger code = [self vtRunNativeDialogForDirectory: path
                                                  file: name
                                                window: nil];

  if (code == VTNoNativeDialog)
    {
      return [super runModalForDirectory: path file: name];
    }
  return code;
}

- (NSInteger) runModalForDirectory: (NSString *)path
                              file: (NSString *)name
                  relativeToWindow: (NSWindow *)window
{
  NSInteger code = [self vtRunNativeDialogForDirectory: path
                                                  file: name
                                                window: window];

  if (code == VTNoNativeDialog)
    {
      return [super runModalForDirectory: path
                                    file: name
                        relativeToWindow: window];
    }
  return code;
}

- (void) beginSheetForDirectory: (NSString *)path
                           file: (NSString *)name
                 modalForWindow: (NSWindow *)window
                  modalDelegate: (id)delegate
                 didEndSelector: (SEL)didEndSelector
                    contextInfo: (void *)contextInfo
{
  NSInteger code = [self vtRunNativeDialogForDirectory: path
                                                  file: name
                                                window: window];

  if (code == VTNoNativeDialog)
    {
      [super beginSheetForDirectory: path
                               file: name
                     modalForWindow: window
                      modalDelegate: delegate
                     didEndSelector: didEndSelector
                        contextInfo: contextInfo];
      return;
    }
  [self vtEndSheetWithCode: code
                  delegate: delegate
            didEndSelector: didEndSelector
               contextInfo: contextInfo];
}

- (void) beginForDirectory: (NSString *)path
                      file: (NSString *)name
                     types: (NSArray *)fileTypes
          modelessDelegate: (id)delegate
            didEndSelector: (SEL)didEndSelector
               contextInfo: (void *)contextInfo
{
  NSInteger code;

  [self setAllowedFileTypes: fileTypes];
  code = [self vtRunNativeDialogForDirectory: path file: name window: nil];
  if (code == VTNoNativeDialog)
    {
      [super beginForDirectory: path
                          file: name
                         types: fileTypes
              modelessDelegate: delegate
                didEndSelector: didEndSelector
                   contextInfo: contextInfo];
      return;
    }
  [self vtEndSheetWithCode: code
                  delegate: delegate
            didEndSelector: didEndSelector
               contextInfo: contextInfo];
}

- (void) beginSheetModalForWindow: (NSWindow *)window
                completionHandler: (GSSavePanelCompletionHandler)handler
{
  NSInteger code = [self vtRunNativeDialogForDirectory: nil
                                                  file: nil
                                                window: window];

  if (code == VTNoNativeDialog)
    {
      [super beginSheetModalForWindow: window completionHandler: handler];
      return;
    }
  CALL_BLOCK(handler, code);
}

- (void) beginWithCompletionHandler: (GSSavePanelCompletionHandler)handler
{
  NSInteger code = [self vtRunNativeDialogForDirectory: nil
                                                  file: nil
                                                window: nil];

  if (code == VTNoNativeDialog)
    {
      [super beginWithCompletionHandler: handler];
      return;
    }
  CALL_BLOCK(handler, code);
}

@end
