// `flutter drive --profile` uchun xost tomoni (integration_test/perf_device_scroll_test.dart).
// Natija (`reportData` — har ssenariy kadr statistikasi) build/ ga yoziladi:
// `build/perf_device_scroll.json`.
import 'package:integration_test/integration_test_driver.dart';

Future<void> main() => integrationDriver(
  timeout: const Duration(minutes: 40),
  responseDataCallback: (data) async {
    if (data != null) await writeResponseData(data, testOutputFilename: 'perf_device_scroll');
  },
);
