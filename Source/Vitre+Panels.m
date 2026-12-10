/* Vitre+Panels.m - Windows' own open, save, print and page setup dialogs

   Copyright (C) 2026 Artyom Shalkhakov

   This library is free software; you can redistribute it and/or
   modify it under the terms of the GNU Lesser General Public
   License as published by the Free Software Foundation; either
   version 2.1 of the License, or (at your option) any later version.
*/

#import "Vitre.h"
#import "VTFilePanels.h"
#import "VTPrintPanels.h"

/* The panels GNUstep makes through the theme: on Windows, ones that show
   Windows' own dialogs; elsewhere GNUstep's. */
@implementation Vitre (Panels)

- (Class) openPanelClass
{
#ifdef _WIN32
  return [VTOpenPanel class];
#else
  return [super openPanelClass];
#endif
}

- (Class) savePanelClass
{
#ifdef _WIN32
  return [VTSavePanel class];
#else
  return [super savePanelClass];
#endif
}

- (Class) printPanelClass
{
#ifdef _WIN32
  return [VTPrintPanel class];
#else
  return [super printPanelClass];
#endif
}

- (Class) pageLayoutClass
{
#ifdef _WIN32
  return [VTPageLayout class];
#else
  return [super pageLayoutClass];
#endif
}

@end
