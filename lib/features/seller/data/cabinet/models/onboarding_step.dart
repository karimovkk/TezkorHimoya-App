import 'package:tezkor_himoya_app/core/network/json_read.dart';

/// Onboarding qadami: `profile`, `identity`, `documents`, `services`, `pricing`.
class OnboardingStep {
  const OnboardingStep({required this.key, required this.title, required this.required, required this.completed});

  final String key;

  /// Server sarlavhasi (o'zbekcha); ilova o'z tarjimasini afzal ko'radi.
  final String title;

  /// Faqat `required: false` bo'lsa ixtiyoriy.
  final bool required;
  final bool completed;

  factory OnboardingStep.fromJson(Map<String, dynamic> j) => OnboardingStep(
        key: str(j['key']).trim(),
        title: str(j['title']).trim(),
        required: j['required'] != false,
        completed: boolOf(j['completed']),
      );
}
