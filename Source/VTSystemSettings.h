/* VTSystemSettings.h - Windows' appearance settings, read from the system

   Copyright (C) 2026 Artyom Shalkhakov

   This library is free software; you can redistribute it and/or
   modify it under the terms of the GNU Lesser General Public
   License as published by the Free Software Foundation; either
   version 2.1 of the License, or (at your option) any later version.
*/

#ifndef VTSystemSettings_h
#define VTSystemSettings_h

#import <Foundation/Foundation.h>

/* Reads what Settings > Personalization, Accessibility and Printers set:
   the registry's AppsUseLightTheme and AccentPalette, SPI_GETHIGHCONTRAST
   with GetSysColor, SPI_GETNONCLIENTMETRICS's message font, the default
   printer. Off Windows each
   answers as Windows does with nothing set. The user default VitreDark (a
   boolean), where it is set, decides light or dark in place of
   AppsUseLightTheme: for one application, or off Windows. */
@interface VTSystemSettings : NSObject

+ (BOOL) appsUseDarkTheme;
/* The AccentPalette value, or nil. */
+ (NSData *) accentPalette;
/* The eight colours of VTSystemColor's order while high contrast is on,
   else nil. */
+ (NSArray *) highContrastColors;
/* The message font's face and its height in 96-dpi pixels; nil and 0 off
   Windows. */
+ (NSString *) messageFontName;
+ (CGFloat) messageFontSize;
/* The printer Windows prints to unless told otherwise; nil off Windows
   or when there is none. */
+ (NSString *) defaultPrinterName;

@end

#endif
