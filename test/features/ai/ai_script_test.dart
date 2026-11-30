import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/features/ai/data/models/ai_chat.dart';
import 'package:tezkor_himoya_app/features/ai/data/models/ai_contract.dart';
import 'package:tezkor_himoya_app/features/ai/data/models/ai_source.dart';
import 'package:tezkor_himoya_app/features/ai/ui/widgets/ai_answer_view.dart';
import 'package:tezkor_himoya_app/features/ai/ui/widgets/ai_chat_tile.dart';
import 'package:tezkor_himoya_app/features/ai/ui/widgets/ai_question_bubble.dart';

import '../../helpers/app_harness.dart';

const _cyrl = Locale.fromSubtags(languageCode: 'uz', scriptCode: 'Cyrl');
const _latn = Locale.fromSubtags(languageCode: 'uz', scriptCode: 'Latn');

const _answer =
    "**Qisqa javob:** Ish beruvchi sizni ogohlantirmasdan bo'shata olmaydi.\n"
    '\n'
    '1. [Mehnat kodeksi](https://lex.uz/docs/6257288) `161-modda` asosida.\n'
    '\n'
    '**Aniqroq javob uchun:**\n'
    '- Shartnoma muddatli edimi?\n';

/// AI javobi (2026-11-18): matn bo'laklari ilova yozuvida; belgilash, havola
/// manzili va `kod` o'zgarmaydi; foydalanuvchi savoli — yozganicha.
void main() {
  Future<List<String>> pump(WidgetTester tester, Locale locale) async {
    final asked = <String>[];
    await tester.pumpWidget(
      appHarness(
        Scaffold(
          body: SingleChildScrollView(
            child: Column(
              children: [
                const AiQuestionBubble(text: "Ishdan bo'shatishdi, nima qilay?"),
                AiAnswerView(
                  content: _answer,
                  sources: const [
                    AiSource(
                      title: "Mehnat kodeksi, 161-modda. Ishdan bo'shatish",
                      url: 'https://lex.uz/docs/6257288',
                      snippet: 'Mehnat shartnomasi bekor qilinadi.',
                    ),
                  ],
                  contracts: const <AiContract>[],
                  interactive: true,
                  onAsk: asked.add,
                  onRetry: () {},
                  loadContract: (_) async => throw UnimplementedError(),
                ),
              ],
            ),
          ),
        ),
        locale: locale,
      ),
    );
    await tester.pump();
    return asked;
  }

  String richText(WidgetTester tester, String needle) => tester
      .widgetList<RichText>(find.byType(RichText))
      .map((r) => r.text.toPlainText())
      .firstWhere((t) => t.contains(needle), orElse: () => '');

  testWidgets('Cyrillic answer, sources and follow-ups; the question and markup stay', (tester) async {
    final asked = await pump(tester, _cyrl);
    expect(find.text('ҚИСҚА ЖАВОБ'), findsOneWidget);
    expect(richText(tester, 'Иш берувчи'), 'Иш берувчи сизни огоҳлантирмасдан бўшата олмайди.');
    // Havola nomi o'giriladi, `kod` — yo'q.
    expect(richText(tester, 'асосида'), contains('Меҳнат кодекси'));
    expect(richText(tester, 'асосида'), contains('161-modda'));
    expect(find.text('Аниқроқ жавоб учун'), findsOneWidget);
    expect(find.text('Шартнома муддатли эдими?'), findsOneWidget);
    // Manba: hujjat, modda va iqtibos.
    expect(find.text('Меҳнат кодекси'), findsOneWidget);
    expect(find.text("161-модда · Ишдан бўшатиш"), findsOneWidget);
    expect(find.textContaining('Меҳнат шартномаси бекор қилинади.'), findsOneWidget);
    // Savol — foydalanuvchi matni.
    expect(find.text("Ishdan bo'shatishdi, nima qilay?"), findsOneWidget);
    // Qo'shimcha savol bosilsa — AI'ga asl matn ketadi.
    await tester.tap(find.text('Шартнома муддатли эдими?'));
    expect(asked, ['Shartnoma muddatli edimi?']);
  });

  testWidgets('new Latin alphabet', (tester) async {
    await pump(tester, _latn);
    expect(richText(tester, 'Iş beruvçi'), 'Iş beruvçi sizni ogohlantirmasdan böşata olmaydi.');
    expect(find.text('Şartnoma muddatli edimi?'), findsOneWidget);
  });

  testWidgets('chat titles in the history list follow the script', (tester) async {
    await tester.pumpWidget(
      appHarness(
        Scaffold(
          body: AiChatTile(
            chat: AiChat(id: 'c1', title: "Ishdan bo'shatish", lastMessage: '**Qisqa javob:** Mumkin emas.'),
            onTap: () {},
          ),
        ),
        locale: _cyrl,
      ),
    );
    expect(find.text('Ишдан бўшатиш'), findsOneWidget);
    expect(find.text('Қисқа жавоб: Мумкин эмас.'), findsOneWidget);
  });
}
