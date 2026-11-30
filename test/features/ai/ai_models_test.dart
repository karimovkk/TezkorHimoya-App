import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/features/ai/data/models/ai_chat.dart';
import 'package:tezkor_himoya_app/features/ai/data/models/ai_contract.dart';
import 'package:tezkor_himoya_app/features/ai/data/models/ai_limit_status.dart';
import 'package:tezkor_himoya_app/features/ai/data/models/ai_message.dart';
import 'package:tezkor_himoya_app/features/ai/data/models/ai_reply.dart';
import 'package:tezkor_himoya_app/features/ai/data/models/ai_source.dart';
import 'package:tezkor_himoya_app/features/ai/data/models/ai_thread.dart';

// Javoblar web normalizatorlari (`law/lib/api.ts`) va
// docs/web_contract_report.md (AI bo'limi) bo'yicha.
const _answer =
    "**Qisqa javob:** Ish beruvchi sizni ogohlantirmasdan bo'shata olmaydi.\n\n"
    "1. Mehnat kodeksining [161-moddasi](https://lex.uz/docs/6257288#6260021) bo'yicha:\n"
    "> «Mehnat shartnomasi ish beruvchining tashabbusi bilan bekor qilinadi...»\n\n"
    '**Aniqroq javob uchun:**\n'
    '- Shartnoma muddatli edimi?\n'
    '- Ogohlantirish yozma berilganmi?\n\n'
    '_Manba: lex.uz_';

void main() {
  group('AiSource.fromJson', () {
    test('string is the title', () {
      final s = AiSource.fromJson("Mehnat kodeksi, 161-modda. Ishdan bo'shatish");
      expect(s.title, "Mehnat kodeksi, 161-modda. Ishdan bo'shatish");
      expect(s.url, isNull);
    });

    test('title fallbacks: name, document, source', () {
      expect(AiSource.fromJson({'name': 'A'}).title, 'A');
      expect(AiSource.fromJson({'document': 'B'}).title, 'B');
      expect(AiSource.fromJson({'source': 'C', 'url': 'https://lex.uz/docs/1', 'snippet': 'q'}).title, 'C');
      final s = AiSource.fromJson({'title': 'T', 'url': 42, 'snippet': null});
      expect(s.url, isNull);
      expect(s.snippet, isNull);
    });

    test('listFrom: non-list is empty', () {
      expect(AiSource.listFrom(null), isEmpty);
      expect(
        AiSource.listFrom([
          'x',
          {'title': 'y'},
        ]).map((s) => s.title),
        ['x', 'y'],
      );
    });
  });

  // Web normalizatorlari `a ?? b` ishlatadi: faqat null keyingi kalitga o'tadi,
  // bo'sh matn — qiymat.
  group('JS ?? fallback semantics', () {
    test('an empty first key wins over a later key', () {
      expect(AiSource.fromJson({'title': '', 'name': 'N'}).title, '');
      expect(AiSource.fromJson({'title': null, 'name': 'N'}).title, 'N');
      expect(AiMessage.fromJson({'content': '', 'text': 'T'}).content, '');
      expect(AiMessage.fromJson({'text': 'T'}).content, 'T');
      expect(AiChat.fromJson({'id': '', 'chat_id': 'c'}).id, '');
      expect(AiChat.fromJson({'id': null, 'chat_id': 'c'}).id, 'c');
    });

    test('contract: empty snake_case value does not fall back to camelCase', () {
      final c = AiContract.fromJson({
        'id': 'c1',
        'file_name': '',
        'fileName': 'other.pdf',
        'mime_type': '',
        'download_url': '/contracts/c1/file',
        'downloadUrl': '/ignored',
      });
      expect(c.fileName, isNull);
      expect(c.downloadUrl, '/contracts/c1/file');
      // Bo'sh mime_type — fayl nomidan (bu yerda nom yo'q) taxmin.
      expect(c.mimeType, 'application/octet-stream');
      expect(c.extension, 'pdf');
      expect(c.displayFileName, 'contract.pdf');
    });
  });

  group('AiContract.fromJson', () {
    test('snake_case keys, DOCX mime', () {
      final c = AiContract.fromJson({
        'id': 'c1',
        'contract_type': 'Ijara shartnomasi',
        'status': 'generated',
        'file_name': 'ijara.docx',
        'mime_type': 'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
        'download_url': '/contracts/c1/file',
        'inline_url': '/contracts/c1/file?inline=1',
      });
      expect(c.id, 'c1');
      expect(c.contractType, 'Ijara shartnomasi');
      expect(c.extension, 'docx');
      expect(c.displayFileName, 'ijara.docx');
      expect(c.hasFile, isTrue);
      expect(c.fileBase64, isNull);
    });

    test('camelCase fallbacks and mime guessed from the file name', () {
      final c = AiContract.fromJson({
        'id': 7,
        'contractType': 'nda',
        'downloadUrl': '/contracts/7/file',
        'fileName': 'nda.pdf',
        'fileBase64': 'JVBERi0=',
      });
      expect(c.id, '7');
      expect(c.mimeType, 'application/pdf');
      expect(c.fileBase64, 'JVBERi0=');
    });

    test('no name and unknown mime → contract.pdf; type gives the name', () {
      expect(AiContract.fromJson({'id': 'x'}).displayFileName, 'contract.pdf');
      expect(AiContract.fromJson({'id': 'x', 'contract_type': 'lease'}).displayFileName, 'lease.pdf');
    });

    test('listFrom drops entries with neither id nor download_url', () {
      final list = AiContract.listFrom([
        {'status': 'x'},
        {'download_url': '/contracts/9/file'},
        {'id': 'c2'},
      ]);
      expect(list, hasLength(2));
    });
  });

  group('AiMessage.fromJson', () {
    test('user / assistant roles, text fallback, created_at', () {
      final u = AiMessage.fromJson({'id': 1, 'role': 'user', 'text': 'Savol', 'created_at': '2026-11-13T10:00:00Z'});
      expect(u.isUser, isTrue);
      expect(u.id, '1');
      expect(u.content, 'Savol');
      expect(u.createdAt, DateTime.utc(2026, 11, 13, 10));
      final a = AiMessage.fromJson({
        'role': 'ai',
        'content': _answer,
        'sources': ['S'],
        'contracts': [
          {'id': 'c'},
        ],
      });
      expect(a.role, AiRole.assistant);
      expect(a.sources.single.title, 'S');
      expect(a.contracts.single.id, 'c');
      expect(a.id, isNull);
    });
  });

  group('AiChat.fromJson', () {
    test('id / chat_id, last_message string or {content}', () {
      final a = AiChat.fromJson({
        'id': 'ch1',
        'title': 'Ijara',
        'last_message': 'Javob',
        'updated_at': '2026-11-13T09:00:00Z',
      });
      expect(a.id, 'ch1');
      expect(a.lastMessage, 'Javob');
      expect(a.updatedAt, isNotNull);
      final b = AiChat.fromJson({
        'chat_id': 5,
        'title': '',
        'lastMessage': {'content': 'X'},
      });
      expect(b.id, '5');
      expect(b.title, '');
      expect(b.lastMessage, 'X');
      expect(AiChat.fromJson({'id': 'c'}).lastMessage, isNull);
    });

    test('list under chats / items / data or a bare list', () {
      expect(
        AiChat.listFromBody([
          {'id': 'a'},
        ]),
        hasLength(1),
      );
      expect(
        AiChat.listFromBody({
          'chats': [
            {'id': 'a'},
            {'id': 'b'},
          ],
        }),
        hasLength(2),
      );
      expect(
        AiChat.listFromBody({
          'data': [
            {'id': 'a'},
          ],
        }),
        hasLength(1),
      );
      expect(AiChat.listFromBody({'detail': 'x'}), isEmpty);
    });
  });

  group('AiLimitStatus.fromJson', () {
    test('guest counters and register_offer', () {
      final s = AiLimitStatus.fromJson({
        'guest_daily_limit': 2,
        'guest_total_limit': 5,
        'used_today': 2,
        'used_total': 2,
        'remaining_today': 0,
        'remaining_total': 3,
        'register_offer': true,
      })!;
      expect(s.guestDailyLimit, 2);
      expect(s.remainingTotal, 3);
      expect(s.registerOffer, isTrue);
      expect(AiLimitStatus.fromJson(null), isNull);
      expect(AiLimitStatus.fromJson({'register_offer': 'yes'})!.registerOffer, isFalse);
    });
  });

  group('AiReply.fromJson', () {
    test('assistant_message + top-level sources, contracts and limit_status', () {
      final r = AiReply.fromJson({
        'assistant_message': {'id': 'm2', 'role': 'assistant', 'content': _answer, 'sources': []},
        'sources': [
          {
            'title': "Mehnat kodeksi, 161-modda. Ishdan bo'shatish",
            'url': 'https://lex.uz/docs/6257288#6260021',
            'snippet': '«Mehnat shartnomasi ...»',
          },
          'Fuqarolik kodeksi, 8-modda',
        ],
        'contracts': [
          {'id': 'c1', 'file_name': 'ijara.pdf', 'download_url': '/contracts/c1/file'},
        ],
        'limit_status': {'register_offer': true, 'remaining_today': 0},
      });
      expect(r.assistant.content, _answer);
      expect(r.sources, hasLength(2));
      expect(r.assistant.sources, hasLength(2));
      expect(r.contracts.single.id, 'c1');
      expect(r.limitStatus!.registerOffer, isTrue);
    });

    test('fallback to top-level content; own sources win; message contracts used when top-level empty', () {
      final r = AiReply.fromJson({
        'content': 'Salom!',
        'sources': ['A'],
      });
      expect(r.assistant.content, 'Salom!');
      expect(r.assistant.role, AiRole.assistant);
      expect(r.sources.single.title, 'A');
      expect(r.limitStatus, isNull);

      final own = AiReply.fromJson({
        'assistant_message': {
          'content': 'x',
          'sources': ['own'],
          'contracts': [
            {'id': 'm'},
          ],
        },
        'sources': ['top'],
      });
      expect(own.sources.single.title, 'own');
      expect(own.contracts.single.id, 'm');
    });
  });

  group('AiThread.fromJson', () {
    test('messages list; top-level contracts go to the last assistant message without contracts', () {
      final t = AiThread.fromJson({
        'messages': [
          {'role': 'user', 'content': 'Ijara shartnomasi kerak'},
          {'role': 'assistant', 'content': 'Mana shartnoma'},
          {'role': 'user', 'content': 'Rahmat'},
        ],
        'contracts': [
          {'id': 'c9', 'download_url': '/contracts/c9/file'},
        ],
      });
      expect(t.messages, hasLength(3));
      expect(t.messages[1].contracts.single.id, 'c9');
      expect(t.messages[2].contracts, isEmpty);
    });

    test('bare list / items; existing contracts are kept', () {
      expect(
        AiThread.fromJson([
          {'role': 'user', 'content': 'a'},
        ]).messages,
        hasLength(1),
      );
      final t = AiThread.fromJson({
        'items': [
          {
            'role': 'assistant',
            'content': 'a',
            'contracts': [
              {'id': 'own'},
            ],
          },
        ],
        'contracts': [
          {'id': 'top'},
        ],
      });
      expect(t.messages.single.contracts.single.id, 'own');
    });
  });
}
