import 'package:app_herdeiros/widgets/update_bar.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Aceita somente build novo com SHA-256', () {
    final asset = {
      'name': 'herdeiros-4.apk',
      'digest': 'sha256:${'a' * 64}',
      'browser_download_url':
          'https://github.com/deartis/app_herdeiros/releases/download/v1.1.2/herdeiros-4.apk',
    };
    final release = {
      'assets': [asset],
    };
    expect(newerApk(release, 3)?['build'], 4);
    expect(newerApk(release, 4), isNull);
    asset['digest'] = '';
    expect(newerApk(release, 3), isNull);
  });
}
