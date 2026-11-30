// AI yordamchi uchun soxta ma'lumot (ko'rinish va simulyator sayohati).
// Faqat `aiRepositoryProvider` almashtiriladi: sessiya, socket, prefs va
// router — chaqiruvchida (`base_fakes.dart`). Tarmoqqa hech narsa ketmaydi.
//
// Yangi savolga [answerDelay] dan keyin tayyor javob keladi (kutish ko'rinishi
// ham ko'rinsin); `holdAnswers: true` — javob hech qachon kelmaydi.
import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:tezkor_himoya_app/features/ai/data/ai_repository.dart';
import 'package:tezkor_himoya_app/features/ai/data/models/ai_chat.dart';
import 'package:tezkor_himoya_app/features/ai/data/models/ai_contract.dart';
import 'package:tezkor_himoya_app/features/ai/data/models/ai_reply.dart';
import 'package:tezkor_himoya_app/features/ai/data/models/ai_thread.dart';

/// Tarixdagi birinchi chat: savol va manbali uzun javob, shartnoma fayli.
/// Yo'l: `Routes.aiChat(aiPreviewChatId)`.
const aiPreviewChatId = 'ai-preview-wages';

/// Namuna savol (bosh sahifadan `?q=` bilan yoki yangi chatda).
const aiPreviewQuestion = "Ish haqim 3 oydan beri to'lanmayapti. Nima qilishim kerak?";

/// [holdAnswers] — yangi savolga javob kelmaydi (kutish holati);
/// [answerDelay] — javob kechikishi; [guestQuestionsUsed] — mehmon bergan
/// savollar soni (2 — mehmon savollari tugagan).
List<Override> aiPreviewOverrides({
  bool holdAnswers = false,
  Duration answerDelay = const Duration(seconds: 2),
  int guestQuestionsUsed = 0,
}) => [
  aiRepositoryProvider.overrideWithValue(
    PreviewAiRepository(holdAnswers: holdAnswers, answerDelay: answerDelay, guestUsed: guestQuestionsUsed),
  ),
];

/// Namuna javob (agent formati: qisqa javob, raqamli qoidalar, iqtibos,
/// qo'shimcha savollar va manba satri).
const aiPreviewAnswer =
    "**Qisqa javob:** Ish beruvchi ish haqini belgilangan muddatlarda to'lashi shart. "
    "Kechiktirilgan har bir kun uchun sizga kompensatsiya hisoblanadi.\n\n"
    "1. Mehnat kodeksining [161-moddasi](https://lex.uz/docs/6257288#6260021) bo'yicha ish haqi har yarim oyda "
    "kamida bir marta to'lanadi:\n"
    "> «Ish haqi har yarim oyda kamida bir marta, ichki mehnat tartibi qoidalarida belgilangan kunlarda to'lanadi.»\n\n"
    "2. Ish haqi kechiktirilsa, ish beruvchi kechiktirilgan har bir kun uchun "
    "[165-moddaga](https://lex.uz/docs/6257288#6260102) muvofiq javob beradi.\n\n"
    "3. Avval ish beruvchiga yozma ariza bering. Javob bo'lmasa — Davlat mehnat inspeksiyasiga yoki sudga "
    "murojaat qiling.\n\n"
    "_Ariza namunasi quyidagi faylda._\n\n"
    "**Aniqroq javob uchun:**\n"
    "- Mehnat shartnomangiz yozma tuzilganmi?\n"
    "- Ish haqi qaysi oydan beri to'lanmayapti?\n\n"
    "_Manba: lex.uz — O'zbekiston Respublikasi Mehnat kodeksi_";

class PreviewAiRepository implements AiRepository {
  PreviewAiRepository({this.holdAnswers = false, this.answerDelay = const Duration(seconds: 2), this.guestUsed = 0});

  final bool holdAnswers;
  final Duration answerDelay;

  /// Mehmon bergan savollar (xotirada).
  int guestUsed;
  int _created = 0;
  final _hold = Completer<void>();
  late final List<AiChat> _chats = _history(DateTime.now().toUtc());

  @override
  Future<String> guestClientId() async => 'preview-guest';

  @override
  int get guestQuestions => guestUsed;

  @override
  Future<void> setGuestQuestions(int count) async => guestUsed = count;

  @override
  Future<List<AiChat>> chats(String clientId, {required bool guest}) async => guest ? const [] : _chats;

  @override
  Future<AiChat> createChat(String clientId, String title, {required bool guest}) async {
    _created++;
    return AiChat(id: 'ai-preview-new-$_created', title: title, updatedAt: DateTime.now().toUtc());
  }

  @override
  Future<AiThread> thread(String clientId, String chatId, {required bool guest}) async {
    final title = _chats.where((c) => c.id == chatId).map((c) => c.title).firstOrNull ?? aiPreviewQuestion;
    return AiThread.fromJson({
      'messages': [
        {'id': '$chatId-q', 'role': 'user', 'content': chatId == aiPreviewChatId ? aiPreviewQuestion : title},
        {..._answerJson(chatId == aiPreviewChatId), 'id': '$chatId-a'},
      ],
      if (chatId == aiPreviewChatId) 'contracts': [_contract],
    });
  }

  @override
  Future<AiReply> ask(String clientId, String chatId, String content, {required bool guest}) async {
    if (holdAnswers) await _hold.future;
    await Future<void>.delayed(answerDelay);
    return AiReply.fromJson({
      'assistant_message': _answerJson(true),
      'contracts': [_contract],
    });
  }

  @override
  Future<DownloadedFile> contractFile(AiContract contract) async => DownloadedFile(
    bytes: utf8.encode('%PDF-1.4 preview'),
    fileName: contract.displayFileName,
    contentType: 'application/pdf',
  );

  static const _contract = {
    'id': 'ai-preview-contract',
    'contract_type': "Ish haqini to'lash to'g'risida ariza",
    'file_name': 'ish-haqi-ariza.pdf',
    'mime_type': 'application/pdf',
    'download_url': '/contracts/ai-preview-contract/file',
  };

  static Map<String, dynamic> _answerJson(bool full) => {
    'role': 'assistant',
    'content': full
        ? aiPreviewAnswer
        : "**Qisqa javob:** Ha, buning uchun yozma ariza va hujjatlar kerak bo'ladi. "
              "Batafsil ma'lumot uchun vaziyatingizni yozing.",
    'sources': full
        ? [
            {
              'title': "Mehnat kodeksi, 161-modda. Ish haqini to'lash muddatlari",
              'url': 'https://lex.uz/docs/6257288#6260021',
              'snippet':
                  "«Ish haqi har yarim oyda kamida bir marta, ichki mehnat tartibi qoidalarida "
                  "belgilangan kunlarda to'lanadi.»",
            },
            {
              'title': "Mehnat kodeksi, 165-modda. Ish haqini kechiktirganlik uchun javobgarlik",
              'url': 'https://lex.uz/docs/6257288#6260102',
            },
          ]
        : const [],
  };

  static List<AiChat> _history(DateTime now) => [
    AiChat(
      id: aiPreviewChatId,
      title: "Ish haqim 3 oydan beri to'lanmayapti",
      lastMessage: "**Qisqa javob:** Ish beruvchi ish haqini belgilangan muddatlarda to'lashi shart.",
      updatedAt: now.subtract(const Duration(minutes: 25)),
    ),
    AiChat(
      id: 'ai-preview-rent',
      title: 'Ijara shartnomasini qanday tuzaman?',
      lastMessage: "Shartnomada ijara haqi, muddat va tomonlarning majburiyatlari yozilishi kerak.",
      updatedAt: now.subtract(const Duration(days: 1, hours: 2)),
    ),
    AiChat(
      id: 'ai-preview-aliment',
      title: 'Aliment miqdori qanday hisoblanadi?',
      lastMessage: "Bir farzand uchun ish haqi va boshqa daromadlarning to'rtdan bir qismi undiriladi.",
      updatedAt: now.subtract(const Duration(days: 3)),
    ),
    AiChat(
      id: 'ai-preview-traffic',
      title: "YTHdan keyin sug'urta qoplamasi",
      lastMessage: "Sug'urta kompaniyasi qoplashdan bosh tortsa, yozma rad javobini talab qiling.",
      updatedAt: now.subtract(const Duration(days: 12)),
    ),
  ];
}
