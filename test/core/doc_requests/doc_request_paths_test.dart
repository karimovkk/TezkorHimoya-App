import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/core/doc_requests/doc_request_paths.dart';

void main() {
  const api = 'https://api.example.uz';
  String? path(String s) => docRequestFilePath(s, apiBase: api);

  test('relative paths and the exact API origin are accepted', () {
    expect(path('/workspace/files/f1/download'), '/workspace/files/f1/download');
    expect(path(' /workspace/files/f1/download?v=2 '), '/workspace/files/f1/download?v=2');
    expect(path('https://api.example.uz/workspace/files/f1'), '/workspace/files/f1');
    expect(path('HTTPS://API.EXAMPLE.UZ/workspace/files/f1?sig=a'), '/workspace/files/f1?sig=a');
    expect(path('/api/backend/workspace/files/f1'), '/workspace/files/f1');
    expect(path('/workspace/files/f1#frag'), '/workspace/files/f1');
  });

  test('a foreign host, scheme or port never gets the Bearer token', () {
    expect(path('https://evil.example.uz/workspace/files/f1'), isNull);
    expect(path('https://api.example.uz.evil.com/workspace/files/f1'), isNull);
    expect(path('http://api.example.uz/workspace/files/f1'), isNull);
    expect(path('https://api.example.uz:8443/workspace/files/f1'), isNull);
    expect(path('https://user@api.example.uz/workspace/files/f1'), isNull);
    expect(path('//evil.com/workspace/files/f1'), isNull);
    expect(path('ftp://api.example.uz/f'), isNull);
    expect(path('javascript:alert(1)'), isNull);
  });

  test('traversal and odd characters are rejected', () {
    expect(path('/workspace/../auth/me'), isNull);
    expect(path('/workspace/%2e%2e/auth/me'), isNull);
    expect(path('/workspace/%2F/x'), isNull);
    expect(path(r'/workspace\files'), isNull);
    expect(path('/workspace//files'), isNull);
    expect(path('/work space/files'), isNull);
    expect(path('https://api.example.uz/a/../b'), isNull);
    expect(path(''), isNull);
    expect(path('/'), isNull);
    expect(path('files/f1'), isNull);
  });
}
