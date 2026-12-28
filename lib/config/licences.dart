import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Credits for the open source parts Flutter can't list by itself: FFmpeg
/// (its licence, LGPL, requires this) and the lyric fonts. They appear in
/// About > Open source licences, next to the automatic ones.
void registerLicences() {
  LicenseRegistry.addLicense(() async* {
    yield const LicenseEntryWithLineBreaks(['FFmpeg'], _ffmpegCredit);
    for (final f in ['FFmpeg-NOTICE', 'LGPLv3', 'GPLv3']) {
      yield LicenseEntryWithLineBreaks(['FFmpeg'], await rootBundle.loadString('assets/licences/$f.txt'));
    }
    yield LicenseEntryWithLineBreaks(['Lyric fonts'], await rootBundle.loadString('assets/fonts/OFL-license.txt'));
  });
}

const _ffmpegCredit = '''
This app uses FFmpeg and FFmpegKit, licensed under the GNU Lesser General Public License, version 3 or later. They are separate library files (.so) inside the app, used without changes by us.

Source code of the exact version used:
FFmpeg n8.1.3: https://github.com/arthenica/FFmpeg/tree/n8.1.3
FFmpegKit and build scripts: https://github.com/sk3llo/ffmpeg-kit/tree/android-apple-8.1.3

You may replace these libraries with your own modified versions, and take the app apart as needed to fix problems in such changes. If you can't get the source from the links above, email alif@optimistcreative.studio.

FFmpeg is a trademark of Fabrice Bellard, originator of the FFmpeg project.''';
