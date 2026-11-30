# Qurilma sinovi uchun fiksturalar: test/fixtures/voice/ dagi TTS yozuvlari
# (haqiqiy odam ovozi yo'q) → integration_test/fixtures/voice_fixtures.dart
# (base64; telefonda kompyuter fayllari yo'q).
#
#   python3 tool/voice_text/gen_device_fixtures.py
import base64, pathlib, textwrap

ROOT = pathlib.Path(__file__).resolve().parents[2]
SRC = ROOT / 'test' / 'fixtures' / 'voice'
DST = ROOT / 'integration_test' / 'fixtures' / 'voice_fixtures.dart'
FILES = [
    ('ruWebm', 'ru.webm', 'Ruscha, Chrome uslubidagi WebM (Opus) — CAF ga ko\'chiriladi.'),
    ('enOgg', 'en.ogg', 'Inglizcha, Firefox uslubidagi Ogg (Opus) — CAF ga ko\'chiriladi.'),
    ('enM4a', 'en.m4a', 'Inglizcha, Safari uslubidagi M4A (AAC) — o\'zgarishsiz.'),
    ('kkReadingUzM4a', 'kk_reading_uz.m4a', 'O\'zbekcha matn (qozoqcha TTS ovozi) — ruscha model bilan noaniq chiqishi kerak.'),
]
out = ['// AVTOMATIK YASALGAN — tool/voice_text/gen_device_fixtures.py. Qo\'lda o\'zgartirmang.',
       '// Ovozli xabar → matn qurilma sinovi uchun TTS yozuvlari (haqiqiy ovoz yo\'q).',
       'import \'dart:convert\';',
       'import \'dart:typed_data\';',
       '',
       'abstract final class VoiceFixtures {']
for name, file, doc in FILES:
    data = base64.b64encode((SRC / file).read_bytes()).decode()
    out.append(f'  /// {doc}')
    out.append(f'  static Uint8List get {name} => base64Decode(_{name});')
    out.append('')
for name, file, doc in FILES:
    data = base64.b64encode((SRC / file).read_bytes()).decode()
    chunks = textwrap.wrap(data, 110)
    out.append(f'  static const _{name} =')
    for i, c in enumerate(chunks):
        out.append(f"      '{c}'" + (';' if i == len(chunks) - 1 else ''))
    out.append('')
out[-1] = '}'
DST.write_text('\n'.join(out) + '\n')
print(DST, DST.stat().st_size)
