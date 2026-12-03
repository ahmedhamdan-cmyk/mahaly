import 'package:flutter_test/flutter_test.dart';
import 'package:abu_omar_erp/local_server.dart';

void main() {
  test('AppMetaInfo fallback values are present', () {
    expect(AppMetaInfo.fallback.appName.isNotEmpty, true);
    expect(AppMetaInfo.fallback.version.isNotEmpty, true);
  });
}
