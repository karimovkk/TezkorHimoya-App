import 'package:tezkor_himoya_app/features/lawyer_ai/data/models/lawyer_ai_context.dart';

/// Backendga ketadigan matnlar (interfeysda ko'rinmaydi) — backend tilida
/// (`uz` / `ru` / `en`; kirill va yangi lotin — `uz`). Web matnlari
/// (`messages/*.json`: `copilot.surface.*`, `portal.assistant.inst.*`).

/// Sahifa nomi (`current_page.title`, kontekst nomi bo'lmasa).
String lawyerAiSurfaceTitle(String locale, LawyerAiSurface s) =>
    (_surfaceTitles[locale] ?? _surfaceTitles['uz']!)[s] ?? _surfaceTitles['uz']![s]!;

const _surfaceTitles = <String, Map<LawyerAiSurface, String>>{
  'uz': {
    LawyerAiSurface.dashboard: 'Yurist paneli',
    LawyerAiSurface.workDetail: 'Buyurtma tafsilotlari',
    LawyerAiSurface.caseDetail: 'Ish tafsilotlari',
    LawyerAiSurface.chat: 'Mijoz bilan chat',
    LawyerAiSurface.documentRequest: "Hujjat so'rovi",
    LawyerAiSurface.editor: 'Hujjat muharriri',
    LawyerAiSurface.meeting: 'Uchrashuv',
    LawyerAiSurface.checklist: "Nazorat ro'yxati",
    LawyerAiSurface.workQueue: 'Ishlar navbati',
  },
  'ru': {
    LawyerAiSurface.dashboard: 'Панель юриста',
    LawyerAiSurface.workDetail: 'Детали заказа',
    LawyerAiSurface.caseDetail: 'Детали дела',
    LawyerAiSurface.chat: 'Чат с клиентом',
    LawyerAiSurface.documentRequest: 'Запрос документа',
    LawyerAiSurface.editor: 'Редактор документа',
    LawyerAiSurface.meeting: 'Встреча',
    LawyerAiSurface.checklist: 'Чек-лист',
    LawyerAiSurface.workQueue: 'Очередь работ',
  },
  'en': {
    LawyerAiSurface.dashboard: 'Lawyer dashboard',
    LawyerAiSurface.workDetail: 'Work details',
    LawyerAiSurface.caseDetail: 'Case details',
    LawyerAiSurface.chat: 'Client chat',
    LawyerAiSurface.documentRequest: 'Document request',
    LawyerAiSurface.editor: 'Document editor',
    LawyerAiSurface.meeting: 'Meeting',
    LawyerAiSurface.checklist: 'Checklist',
    LawyerAiSurface.workQueue: 'Work queue',
  },
};

/// "Matn bo'yicha" tahlil vositalari (web `portal/AiAssistant.tsx` `TOOLS`):
/// joylangan ish materiali ustida bajariladi.
enum LawyerAiTextTool { summarize, chronology, compare, contradictions, missing, deadlines, questions, draft }

/// Vosita topshirig'i (`prompt`) — backend tilida; matnning o'zi `context.text` da.
String lawyerAiTextInstruction(String locale, LawyerAiTextTool t) =>
    (_instructions[locale] ?? _instructions['uz']!)[t] ?? _instructions['uz']![t]!;

const _instructions = <String, Map<LawyerAiTextTool, String>>{
  'uz': {
    LawyerAiTextTool.summarize:
        "Quyidagi ish bo'yicha qisqa va aniq xulosa ber: asosiy faktlar, tomonlar va hozirgi holat.",
    LawyerAiTextTool.chronology: "Ish materiallaridan voqealar xronologiyasini sana bo'yicha ketma-ket tuzib ber.",
    LawyerAiTextTool.compare: "Ishdagi hujjatlarni taqqosla va tafovutlar hamda mos kelmaydigan joylarni ko'rsat.",
    LawyerAiTextTool.contradictions: "Ma'lumotlardagi qarama-qarshilik va ziddiyatlarni aniqlab ro'yxat qil.",
    LawyerAiTextTool.missing: "Ish uchun yetishmayotgan yoki mijozdan so'ralishi kerak bo'lgan hujjatlarni sanab ber.",
    LawyerAiTextTool.deadlines:
        "Ish bo'yicha muhim muddat va sanalarni (apellyatsiya, topshirish va h.k.) ajratib ko'rsat.",
    LawyerAiTextTool.questions: "Mijoz yoki guvohlarga beriladigan aniqlovchi savollar ro'yxatini tayyorla.",
    LawyerAiTextTool.draft: "Ish bo'yicha rasmiy javob yoki ariza loyihasini tuzib ber.",
  },
  'ru': {
    LawyerAiTextTool.summarize: 'Дай краткое и точное резюме по делу: ключевые факты, стороны и текущее состояние.',
    LawyerAiTextTool.chronology: 'Построй хронологию событий по датам на основе материалов дела.',
    LawyerAiTextTool.compare: 'Сравни документы дела и укажи расхождения и несоответствия.',
    LawyerAiTextTool.contradictions: 'Выяви противоречия в данных и составь их список.',
    LawyerAiTextTool.missing: 'Перечисли документы, которых не хватает или которые нужно запросить у клиента.',
    LawyerAiTextTool.deadlines: 'Выдели важные сроки и даты по делу (апелляция, подача и т.д.).',
    LawyerAiTextTool.questions: 'Подготовь список уточняющих вопросов для клиента или свидетелей.',
    LawyerAiTextTool.draft: 'Составь черновик официального ответа или заявления по делу.',
  },
  'en': {
    LawyerAiTextTool.summarize: 'Give a short, precise summary of the case: key facts, parties and current status.',
    LawyerAiTextTool.chronology: 'Build a date-ordered chronology of events from the case materials.',
    LawyerAiTextTool.compare: 'Compare the case documents and point out differences and inconsistencies.',
    LawyerAiTextTool.contradictions: 'Identify contradictions in the information and list them.',
    LawyerAiTextTool.missing: 'List documents that are missing or should be requested from the client.',
    LawyerAiTextTool.deadlines: 'Extract important deadlines and dates for the case (appeal, filing, etc.).',
    LawyerAiTextTool.questions: 'Prepare a list of clarifying questions for the client or witnesses.',
    LawyerAiTextTool.draft: 'Draft an official reply or application for the case.',
  },
};
