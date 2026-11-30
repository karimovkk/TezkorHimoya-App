import 'package:tezkor_himoya_app/core/network/json_read.dart';

/// LiveKit manzilini `ws(s)://` ko'rinishiga keltiradi (web `livekitUrl`:
/// `http(s)://` → `ws(s)://`). Bo'sh qiymat — null (`CallSession.fromJson`
/// standart `Env.livekitUrl` ni oladi).
///
/// Vaqtinchalik: yadrodagi `livekitWsUrl` `replaceFirst(..., r'ws$1://')`
/// ishlatadi, Dart esa `$1` ni almashtirmaydi (`ws$1://...` chiqadi). Shu
/// sabab manzil `CallSession.fromJson` ga tayyor holda beriladi; yadro
/// tuzatilgach ham zarari yo'q (ikki marta qo'llash natijani o'zgartirmaydi).
String? urgentLivekitUrl(Object? v) => strOrNull(v)?.replaceFirstMapped(
      RegExp('^http(s?)://', caseSensitive: false),
      (m) => 'ws${m[1]}://',
    );
