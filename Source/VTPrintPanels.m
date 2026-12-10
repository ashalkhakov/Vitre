/* VTPrintPanels.m - the print panel and page layout as Windows' dialogs

   Copyright (C) 2026 Artyom Shalkhakov

   This library is free software; you can redistribute it and/or
   modify it under the terms of the GNU Lesser General Public
   License as published by the Free Software Foundation; either
   version 2.1 of the License, or (at your option) any later version.
*/

#import "VTPrintPanels.h"
#import "VTFilePanels.h"

#ifdef _WIN32
#import "VTPrintDialog.h"
#endif

CGFloat
VTPointsFromHundredthsOfMillimetre(long value)
{
  return (CGFloat)value * 72.0 / 2540.0;
}

long
VTHundredthsOfMillimetreFromPoints(CGFloat value)
{
  return (long)(value * 2540.0 / 72.0 + (value < 0 ? -0.5 : 0.5));
}

/* Windows' papers (DMPAPER_ codes) that PPD files name, upright, in
   points. */
typedef struct
{
  int code;
  const char *name;
  CGFloat width;
  CGFloat height;
} VTWindowsPaper;

static const VTWindowsPaper VTWindowsPapers[] = {
  { 1, "Letter", 612, 792 },
  { 3, "Tabloid", 792, 1224 },
  { 5, "Legal", 612, 1008 },
  { 7, "Executive", 522, 756 },
  { 8, "A3", 842, 1191 },
  { 9, "A4", 595, 842 },
  { 11, "A5", 420, 595 },
  { 12, "B4", 729, 1032 },
  { 13, "B5", 516, 729 },
  { 20, "Env10", 297, 684 },
  { 27, "EnvDL", 312, 624 },
  { 28, "EnvC5", 459, 649 },
  { 66, "A2", 1191, 1684 },
  { 70, "A6", 297, 420 }
};

#define VTWindowsPaperCount \
  (sizeof(VTWindowsPapers) / sizeof(VTWindowsPapers[0]))

static const VTWindowsPaper *
VTPaperWithCode(int code)
{
  unsigned i;

  for (i = 0; i < VTWindowsPaperCount; i++)
    {
      if (VTWindowsPapers[i].code == code)
        {
          return &VTWindowsPapers[i];
        }
    }
  return NULL;
}

@implementation NSPrintInfo (VTWindowsPaper)

+ (NSString *) vtPaperNameForWindowsPaper: (int)code
{
  const VTWindowsPaper *paper = VTPaperWithCode(code);

  return paper == NULL ? nil : [NSString stringWithUTF8String: paper->name];
}

+ (int) vtWindowsPaperForName: (NSString *)name
{
  unsigned i;

  for (i = 0; i < VTWindowsPaperCount; i++)
    {
      if ([name caseInsensitiveCompare:
             [NSString stringWithUTF8String: VTWindowsPapers[i].name]]
          == NSOrderedSame)
        {
          return VTWindowsPapers[i].code;
        }
    }
  return 0;
}

+ (NSSize) vtSizeOfWindowsPaper: (int)code
{
  const VTWindowsPaper *paper = VTPaperWithCode(code);

  return paper == NULL
    ? NSZeroSize : NSMakeSize(paper->width, paper->height);
}

- (void) vtTakePaperNamed: (NSString *)name
                     size: (NSSize)uprightSize
              orientation: (NSPrintingOrientation)orientation
{
  NSMutableDictionary *dictionary = [self dictionary];
  NSSize size = uprightSize;

  if (name != nil)
    {
      [dictionary setObject: name forKey: NSPrintPaperName];
    }
  if (size.width > 0 && size.height > 0)
    {
      if ((orientation == NSLandscapeOrientation)
          != (size.width > size.height))
        {
          size = NSMakeSize(size.height, size.width);
        }
      [dictionary setObject: [NSValue valueWithSize: size]
                     forKey: NSPrintPaperSize];
    }
  [self setOrientation: orientation];
}

@end

@implementation VTPrintPanel

- (BOOL) vtFitsNativeDialog
{
  return [self accessoryView] == nil
    && [[self accessoryControllers] count] == 0;
}

- (NSInteger) vtRunNativeWithPrintInfo: (NSPrintInfo *)info
                                window: (NSWindow *)window
{
#ifdef _WIN32
  VTPrintDialog *dialog;
  NSInteger code;

  if (![self vtFitsNativeDialog] || info == nil)
    {
      return VTNoNativeDialog;
    }
  dialog = [[VTPrintDialog alloc] initWithPrintInfo: info];
  code = [dialog runPrintForWindow: window];
  [dialog release];
  return code;
#else
  return VTNoNativeDialog;
#endif
}

- (NSInteger) runModalWithPrintInfo: (NSPrintInfo *)info
{
  NSInteger code = [self vtRunNativeWithPrintInfo: info window: nil];

  if (code == VTNoNativeDialog)
    {
      return [super runModalWithPrintInfo: info];
    }
  return code;
}

- (void) beginSheetWithPrintInfo: (NSPrintInfo *)info
                  modalForWindow: (NSWindow *)window
                        delegate: (id)delegate
                  didEndSelector: (SEL)didEndSelector
                     contextInfo: (void *)contextInfo
{
  NSInteger code = [self vtRunNativeWithPrintInfo: info window: window];
  void (*didEnd)(id, SEL, id, NSInteger, void *);

  if (code == VTNoNativeDialog)
    {
      [super beginSheetWithPrintInfo: info
                      modalForWindow: window
                            delegate: delegate
                      didEndSelector: didEndSelector
                         contextInfo: contextInfo];
      return;
    }
  if (delegate != nil && didEndSelector != 0)
    {
      didEnd = (void (*)(id, SEL, id, NSInteger, void *))
        [delegate methodForSelector: didEndSelector];
      didEnd(delegate, didEndSelector, self, code, contextInfo);
    }
}

@end

@implementation VTPageLayout

- (NSInteger) vtRunNativeWithPrintInfo: (NSPrintInfo *)info
                                window: (NSWindow *)window
{
#ifdef _WIN32
  VTPrintDialog *dialog;
  NSInteger code;

  if ([self accessoryView] != nil || info == nil)
    {
      return VTNoNativeDialog;
    }
  dialog = [[VTPrintDialog alloc] initWithPrintInfo: info];
  code = [dialog runPageSetupForWindow: window];
  [dialog release];
  return code;
#else
  return VTNoNativeDialog;
#endif
}

- (NSInteger) runModalWithPrintInfo: (NSPrintInfo *)info
{
  NSInteger code = [self vtRunNativeWithPrintInfo: info window: nil];

  if (code == VTNoNativeDialog)
    {
      return [super runModalWithPrintInfo: info];
    }
  return code;
}

- (void) beginSheetWithPrintInfo: (NSPrintInfo *)info
                  modalForWindow: (NSWindow *)window
                        delegate: (id)delegate
                  didEndSelector: (SEL)didEndSelector
                     contextInfo: (void *)contextInfo
{
  NSInteger code = [self vtRunNativeWithPrintInfo: info window: window];
  void (*didEnd)(id, SEL, id, NSInteger, void *);

  if (code == VTNoNativeDialog)
    {
      [super beginSheetWithPrintInfo: info
                      modalForWindow: window
                            delegate: delegate
                      didEndSelector: didEndSelector
                         contextInfo: contextInfo];
      return;
    }
  if (delegate != nil && didEndSelector != 0)
    {
      didEnd = (void (*)(id, SEL, id, NSInteger, void *))
        [delegate methodForSelector: didEndSelector];
      didEnd(delegate, didEndSelector, self, code, contextInfo);
    }
}

@end
