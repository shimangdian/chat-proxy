import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';

bool get isAppleMobile {
  if (kIsWeb) {
    return false;
  }
  return Platform.isIOS;
}

bool get isDesktop {
  if (kIsWeb) {
    return false;
  }
  return Platform.isMacOS || Platform.isWindows || Platform.isLinux;
}
