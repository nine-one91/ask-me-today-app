// 한국어 위기 키워드 감지(ARCHITECTURE §24.6). MVP는 단순 패턴 매칭이며
// false positive 가능성이 높다. 감지 시 크라이시스 모드로 진입하되
// 사용자 대면 안내는 고정 TTS 한 문장뿐이다.

final _patterns = <RegExp>[
  RegExp(r'죽고\s*싶'),
  RegExp(r'자살'),
  RegExp(r'살고\s*싶지\s*않'),
  RegExp(r'자해'),
  RegExp(r'해치고\s*싶'),
  RegExp(r'때렸|폭행|맞았'),
];

bool detectCrisis(String text) {
  final trimmed = text.trim();
  if (trimmed.isEmpty) return false;
  // 공백·구두점은 패턴 매칭 전에 제거해 "죽  고 싶어..." 같은 변형도 잡는다.
  final normalized = trimmed.replaceAll(RegExp(r'[\s\p{P}]+', unicode: true), '');
  return _patterns.any((p) => p.hasMatch(normalized));
}

const crisisAnnouncement =
    '지금 많이 힘든 것 같아. 전문 상담이 필요할 수도 있어. 혼자 해결하지 말자.';
