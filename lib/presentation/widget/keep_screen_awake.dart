import 'package:flutter/widgets.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

/// The player can cover a song. Closing it must leave the reader awake.
mixin KeepScreenAwake<T extends StatefulWidget> on State<T> {
  static int _readers = 0;

  @override
  void initState() {
    super.initState();
    if (++_readers == 1) WakelockPlus.enable();
  }

  @override
  void dispose() {
    if (--_readers == 0) WakelockPlus.disable();
    super.dispose();
  }
}
