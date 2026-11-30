import 'dart:io';

import 'package:flutter/scheduler.dart';
import 'package:path_provider/path_provider.dart';

/// Qurilmada qotishni o'lchash (faqat `--dart-define=FRAME_LOG=true` bilan, `--profile` da): har 16 ms dan uzun
/// kadr — qurish (UI) va chizish (raster) vaqti bilan; har 3 soniyada — kadrlar soni va eng yomoni. Ilovada o'chiq.
abstract final class FrameLog {
  static const enabled = bool.fromEnvironment('FRAME_LOG');

  static final _watch = Stopwatch();
  static int _frames = 0, _slow = 0;
  static double _worst = 0;
  static int _lastSummary = 0;

  static File? _file;
  static final _buf = StringBuffer();

  /// Natija ilova papkasidagi `Documents/perf.log` ga ham yoziladi (qurilmadan `devicectl device copy from`).
  static void start() {
    if (!enabled) return;
    _watch.start();
    SchedulerBinding.instance.addTimingsCallback(_onTimings);
    getApplicationDocumentsDirectory().then((d) {
      _file = File('${d.path}/perf.log')..writeAsStringSync('PERF start ${DateTime.now()}\n');
    }, onError: (Object _) {});
  }

  static void _log(String line) {
    // ignore: avoid_print
    print(line);
    _buf.writeln(line);
  }

  static double _ms(Duration d) => d.inMicroseconds / 1000;

  static void _onTimings(List<FrameTiming> timings) {
    for (final t in timings) {
      _frames++;
      final build = _ms(t.buildDuration), raster = _ms(t.rasterDuration), total = _ms(t.totalSpan);
      if (total > _worst) _worst = total;
      if (build > 16 || raster > 16) {
        _slow++;
        _log(
          'PERF slow t=${(_watch.elapsedMilliseconds / 1000).toStringAsFixed(1)}s '
          'build=${build.toStringAsFixed(1)} raster=${raster.toStringAsFixed(1)} total=${total.toStringAsFixed(1)}',
        );
      }
    }
    final now = _watch.elapsedMilliseconds;
    if (now - _lastSummary > 3000) {
      _lastSummary = now;
      _log(
        'PERF sum t=${(now / 1000).toStringAsFixed(0)}s frames=$_frames slow=$_slow worst=${_worst.toStringAsFixed(1)}',
      );
      // Bufer 3 soniyada bir marta faylga (kadr ichida diskka yozilmaydi).
      final f = _file;
      if (f != null && _buf.isNotEmpty) {
        try {
          f.writeAsStringSync(_buf.toString(), mode: FileMode.append);
        } catch (_) {}
        _buf.clear();
      }
    }
  }
}
