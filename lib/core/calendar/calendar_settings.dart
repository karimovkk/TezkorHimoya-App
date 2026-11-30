import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart' show immutable;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:tezkor_himoya_app/core/calendar/calendar_zone.dart';

/// Kalendar sozlamalari (2026-11-24, iOS "Sozlamalar → Kalendar" bilan bir
/// xil): hafta qaysi kundan boshlanadi, yangi voqeaning standart eslatmasi
/// (vaqtli va kun bo'yi voqealar uchun alohida), standart kalendar (voqea
/// turi), hafta raqamlari, vaqt mintaqasini tanlash va bayram kunlari.
/// Faqat shu telefonda saqlanadi (maxfiy emas; `shared_preferences`).
///
/// Yashirilgan kalendarlar bu yerda EMAS — ular sahifa ichida (har kirishda
/// hammasi ko'rinadi: "Avtomatik filtr yo'q" qoidasi).
@immutable
class CalendarSettings {
  const CalendarSettings({
    this.sundayFirst = false,
    this.timedAlert = defaultTimedAlert,
    this.allDayAlert = defaultAllDayAlert,
    this.defaultType = defaultTypeKey,
    this.weekNumbers = false,
    this.zoneId = '',
    this.holidays = true,
  });

  /// Hafta yakshanbadan boshlanadi (standart — dushanba).
  final bool sundayFirst;

  /// Vaqtli voqeaning standart eslatmasi (daqiqa oldin; null — eslatmasiz).
  final int? timedAlert;

  /// Kun bo'yi voqeaning standart eslatmasi: kun boshidan (00:00) necha
  /// daqiqa oldin (manfiy — o'sha kuni, masalan −540 = 09:00); null — yo'q.
  final int? allDayAlert;

  /// Yangi voqeaning turi (standart kalendar).
  final String defaultType;
  final bool weekNumbers;

  /// Vaqt mintaqasi ('' — telefon vaqti; [CalendarZone.of]).
  final String zoneId;

  /// Bayram kunlarini ko'rsatish (`GET /calendar/business-hours` → `holidays`).
  final bool holidays;

  static const defaultTimedAlert = 30;
  static const defaultAllDayAlert = -540;
  static const defaultTypeKey = 'hearing';

  CalendarZone get zone => CalendarZone.of(zoneId);

  /// Hafta boshi: `DateTime.monday` yoki `DateTime.sunday`.
  int get weekStart => sundayFirst ? DateTime.sunday : DateTime.monday;

  CalendarSettings copyWith({
    bool? sundayFirst,
    int? Function()? timedAlert,
    int? Function()? allDayAlert,
    String? defaultType,
    bool? weekNumbers,
    String? zoneId,
    bool? holidays,
  }) => CalendarSettings(
    sundayFirst: sundayFirst ?? this.sundayFirst,
    timedAlert: timedAlert == null ? this.timedAlert : timedAlert(),
    allDayAlert: allDayAlert == null ? this.allDayAlert : allDayAlert(),
    defaultType: defaultType ?? this.defaultType,
    weekNumbers: weekNumbers ?? this.weekNumbers,
    zoneId: zoneId ?? this.zoneId,
    holidays: holidays ?? this.holidays,
  );

  Map<String, Object?> toJson() => {
    'sunday_first': sundayFirst,
    'timed_alert': timedAlert,
    'all_day_alert': allDayAlert,
    'type': defaultType,
    'week_numbers': weekNumbers,
    'zone': zoneId,
    'holidays': holidays,
  };

  /// Buzilgan yoki eski yozuv — standart qiymatlar (xato tashlamaydi).
  factory CalendarSettings.fromJson(Object? raw) {
    if (raw is! Map) return const CalendarSettings();
    int? alert(Object? v, int fallback) => v == null ? null : (v is num ? v.toInt() : fallback);
    final type = raw['type'];
    final zone = raw['zone'];
    return CalendarSettings(
      sundayFirst: raw['sunday_first'] == true,
      timedAlert: raw.containsKey('timed_alert') ? alert(raw['timed_alert'], defaultTimedAlert) : defaultTimedAlert,
      allDayAlert: raw.containsKey('all_day_alert')
          ? alert(raw['all_day_alert'], defaultAllDayAlert)
          : defaultAllDayAlert,
      defaultType: type is String && type.trim().isNotEmpty ? type.trim() : defaultTypeKey,
      weekNumbers: raw['week_numbers'] == true,
      zoneId: zone is String ? CalendarZone.of(zone).id : '',
      holidays: raw['holidays'] != false,
    );
  }

  static CalendarSettings parse(String? text) {
    if (text == null || text.trim().isEmpty) return const CalendarSettings();
    try {
      return CalendarSettings.fromJson(jsonDecode(text));
    } catch (_) {
      return const CalendarSettings();
    }
  }

  @override
  bool operator ==(Object other) =>
      other is CalendarSettings &&
      other.sundayFirst == sundayFirst &&
      other.timedAlert == timedAlert &&
      other.allDayAlert == allDayAlert &&
      other.defaultType == defaultType &&
      other.weekNumbers == weekNumbers &&
      other.zoneId == zoneId &&
      other.holidays == holidays;

  @override
  int get hashCode => Object.hash(sundayFirst, timedAlert, allDayAlert, defaultType, weekNumbers, zoneId, holidays);
}

/// Sozlamalar qayerda saqlanadi (testlarda — xotirada).
abstract class CalendarSettingsStore {
  Future<String?> read();
  Future<void> write(String value);
}

/// Telefon xotirasi (`shared_preferences`, kalit [key]). O'qib bo'lmasa — null.
class PrefsCalendarSettingsStore implements CalendarSettingsStore {
  const PrefsCalendarSettingsStore();

  static const key = 'calendar_settings';

  @override
  Future<String?> read() async {
    try {
      return (await SharedPreferences.getInstance()).getString(key);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> write(String value) async {
    try {
      await (await SharedPreferences.getInstance()).setString(key, value);
    } catch (_) {}
  }
}

/// Xotiradagi ombor (testlar va ko'rinishlar uchun).
class MemoryCalendarSettingsStore implements CalendarSettingsStore {
  MemoryCalendarSettingsStore([this.value]);

  String? value;
  int writes = 0;

  @override
  Future<String?> read() async => value;

  @override
  Future<void> write(String v) async {
    value = v;
    writes++;
  }
}

final calendarSettingsStoreProvider = Provider<CalendarSettingsStore>((ref) => const PrefsCalendarSettingsStore());

/// Kalendar sozlamalari: avval standart qiymatlar, xotiradan o'qilgach —
/// saqlangani (bosh sahifa kalendari ham shuni o'qiydi).
final calendarSettingsProvider = NotifierProvider<CalendarSettingsController, CalendarSettings>(
  CalendarSettingsController.new,
);

class CalendarSettingsController extends Notifier<CalendarSettings> {
  var _changed = false;

  @override
  CalendarSettings build() {
    final store = ref.watch(calendarSettingsStoreProvider);
    _changed = false;
    unawaited(_load(store));
    return const CalendarSettings();
  }

  Future<void> _load(CalendarSettingsStore store) async {
    final raw = await store.read();
    if (!ref.mounted || _changed) return;
    final next = CalendarSettings.parse(raw);
    if (next != state) state = next;
  }

  /// O'zgartiradi va saqlaydi.
  Future<void> save(CalendarSettings next) async {
    _changed = true;
    if (next == state) return;
    state = next;
    await ref.read(calendarSettingsStoreProvider).write(jsonEncode(next.toJson()));
  }
}

/// Ekrandagi vaqt mintaqasi (sozlamalardan).
final calendarZoneProvider = Provider<CalendarZone>((ref) => ref.watch(calendarSettingsProvider.select((s) => s.zone)));
