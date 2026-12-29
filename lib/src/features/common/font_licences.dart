import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Adds the licences of the two typefaces to the app's licence page.
void registerFontLicences() => LicenseRegistry.addLicense(() async* {
      for (final font in const ['Gabarito', 'Figtree']) {
        yield LicenseEntryWithLineBreaks(
          [font],
          await rootBundle.loadString('assets/fonts/OFL-$font.txt'),
        );
      }
    });
