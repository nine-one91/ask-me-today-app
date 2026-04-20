# ask_me_today

하루를 마무리하며 AI와 1~3분 음성 "통화"로 회고하고, 대화가 끝나면 자동으로 요약되는 모바일 앱. MVP는 Flutter 단독·백엔드 없음.

## 하네스: 모바일 앱 개발 파이프라인

**목표:** 와이어프레임부터 배포까지 한 흐름으로, 디자인·프론트엔드(Flutter/Kotlin/Swift)·백엔드·QA·코드 리뷰어를 조율하여 모바일 앱을 생성·수정·유지한다.

**트리거:** 앱 개발 관련 작업 요청 시 `app-pipeline-orchestrator` 스킬을 사용하라. 여기에는 신규 빌드, 기능 추가, 디자인/API 수정, 특정 화면/엔드포인트 재구현, QA/리뷰 재실행, 배포 점검, 이전 결과 업데이트·보완 등 **모든 후속 작업**이 포함된다. 단순 질문이나 파이프라인과 무관한 일반 작업은 직접 응답 가능.

# 프로젝트: ask_me_today

핵심 기획·구조·UI는 `docs/PRD.md`, `docs/ARCHITECTURE.md`, `docs/UI_GUIDE.md`, `docs/ADR.md`에 있다. **작업 전 관련 문서를 먼저 확인할 것.**

- 요구·엣지 케이스 정책 → `docs/PRD.md` (§10)
- 구현 방식·상태머신·에러 매핑 → `docs/ARCHITECTURE.md` (§7, §8, §14)
- 결정 근거 → `docs/ADR.md`
- UI 토큰·컴포넌트·상태 디자인 → `docs/UI_GUIDE.md`

## 기술 스택
- **Flutter 3.x / Dart 3** (iOS 14+, Android 8+ / API 26+)
- **상태 관리**: Riverpod (`flutter_riverpod`)
- **로컬 저장**: Hive (`hive`, `hive_flutter`)
- **음성**: `speech_to_text` (STT), `flutter_tts` (TTS)
- **LLM**: OpenAI `gpt-4o-mini` 직접 호출 (`http` + `flutter_dotenv`)
- **연결성**: `connectivity_plus`
- **권한**: `permission_handler`
- **아이콘/폰트**: `phosphor_flutter`, Pretendard (한국어 전용)
- **기타**: `uuid`, `intl`

## 아키텍처 규칙
- CRITICAL: **MVP에는 백엔드 서버를 두지 않는다.** 필요한 외부 호출(LLM)은 `lib/services/llm_service.dart`에서만. 공식 배포 전에는 서버 프록시로 교체(ADR-005).
- CRITICAL: **Hive 접근은 `RetrospectRepository`에서만.** 위젯·컨트롤러는 박스를 직접 열지 않는다.
- CRITICAL: **통화 상태의 단일 진실 원천은 `CallController`(`StateNotifier`).** 화면은 상태를 구독해 렌더만 하고, 전이는 컨트롤러 메서드로만 일으킨다. 전이표는 `ARCHITECTURE.md §7.2` 기준.
- CRITICAL: **OpenAI 키·개인정보는 절대 커밋 금지.** `.env`는 `.gitignore`. 로그에 사용자 발화 원문·LLM 응답 원문 출력 금지 (debug 빌드 포함).
- CRITICAL: **TTS 재생 중엔 STT를 켜지 않는다** (echo 방지). `ttsComplete` 이벤트로만 Listening 전이.
- CRITICAL: **서비스 공개 메서드는 예외 throw 대신 `Result<T, E>` 반환** (ADR-019). 예측 불가 버그성만 throw.
- CRITICAL: **시간 관련 상수는 `lib/features/call/timings.dart`에만** (ADR-030). 하드코딩된 `Duration` 금지.
- CRITICAL: **연속 기록(streak)·감점·"N일 만이야" 같은 강박 유발 문구 금지** (ADR-026). 되돌아오기는 따뜻한 톤만.
- CRITICAL: **AI 발화는 반말·1~2문장·공감+꼬리질문. 판단·조언·격려 금지** (ADR-024). 프롬프트 수정 시 이 규칙 우선.
- Feature-first 디렉토리: `lib/features/<name>/`. 공통 서비스는 `lib/services/`, 공통 데이터는 `lib/data/`.
- 외부 SDK(STT/TTS/LLM/Connectivity/AudioSession)는 Service 클래스로 감싸고 Riverpod Provider로 주입. 위젯이 SDK를 직접 사용하지 않는다.
- AI 슬롭 금지(glass morphism, gradient text, 네온 글로우, 보라 브랜드 등) — `docs/UI_GUIDE.md` §2 참고.
- 세로 화면 고정(`portraitUp`), 다크모드 고정 (라이트 모드 미지원).

## 개발 프로세스
- CRITICAL: 새 기능/서비스 구현 시 테스트를 먼저 작성하고 통과시키는 구현을 쓸 것 (TDD). **필수 테스트**: `CallController` 상태 전이, `LlmService` JSON 파싱·에러 매핑, `RetrospectRepository` CRUD 및 마이그레이션. (ADR-013)
- 커밋 메시지: conventional commits (`feat:`, `fix:`, `docs:`, `refactor:`, `test:`, `chore:`, `style:`).
- UI/프론트 변경 시 실기기(iOS·Android 중 최소 1종)에서 수동 확인 후 완료 보고. **통화 흐름은 시뮬레이터 마이크 제약으로 실기 필수.**
- 모든 사용자 대면 문자열은 `lib/l10n/strings_ko.arb` 경유 (ADR-018).

## 명령어
```bash
flutter pub get                                                 # 의존성
flutter pub run build_runner build --delete-conflicting-outputs # Hive 어댑터 생성
flutter run --dart-define=FLAVOR=dev                            # 개발 실행 (dev 플레이버)
flutter run --dart-define=FLAVOR=prod                           # 프로덕션 플레이버 실행
flutter test                                                    # 단위·위젯 테스트
flutter test integration_test                                   # 통합 테스트 (실기기 필요)
flutter analyze                                                 # 정적 분석
dart format --set-exit-if-changed .                             # 포맷 검사
flutter build apk --release --dart-define=FLAVOR=prod           # Android 릴리즈 빌드
flutter build ios --release --dart-define=FLAVOR=prod           # iOS 릴리즈 빌드
```

## 환경 변수
`.env` (gitignored):
```
OPENAI_API_KEY=sk-...
OPENAI_MODEL=gpt-4o-mini
```
`.env.example`만 커밋. CI에서는 secret 스토어에서 주입.

## 시뮬레이터/에뮬레이터 한계 (실기 필수 항목)
- **iOS 시뮬레이터**: 실제 음성 캡처 불가. STT 동작은 `dev` 플레이버에서 목업 플래그로 우회 가능. 실제 통화 플로우는 실기기.
- **Android 에뮬레이터**: Google TTS 한국어 음성 데이터가 기본 미설치인 이미지가 많음. 설정 → 언어 및 입력 → 텍스트 음성 변환에서 데이터 다운로드 필요. 인터럽션 시나리오는 에뮬레이터에선 재현 어려움.
- **오디오 포커스 / 인터럽션(전화·알람)**: 실기기 필수.
- **블루투스 이어폰 라우트 변경**: 실기기 필수.
- **권한 영구 거부(설정 딥링크)**: 실기기에서 확인 권장.

## 트러블슈팅

### Hive
- 스키마 변경 후 `TypeAdapter` 오류: `flutter pub run build_runner build --delete-conflicting-outputs` 재실행. `@HiveType(typeId:)`가 중복되지 않는지 확인.
- 박스 손상 메시지: `retrospects_v1` 수동 삭제 대신, `RetrospectRepository.migrateIfNeeded()` 복구 로직(ARCHITECTURE §13.3) 타는지 먼저 확인.
- 테스트에서 Hive 사용: `Hive.initFlutter()` 대신 `Hive.init(Directory.systemTemp.path)` + 각 테스트 후 박스 close/clean.

### STT / TTS
- iOS: `Info.plist`에 `NSMicrophoneUsageDescription`, `NSSpeechRecognitionUsageDescription` 한국어 문구 누락 시 런타임 크래시. 권한 요청 전 확인.
- Android: `AndroidManifest.xml`에 `RECORD_AUDIO`, 그리고 `<queries>` 블록에 음성 인식 인텐트 선언 필요 (Android 11+).
- `flutter_tts` 한국어 목소리 없음: `availableVoices()`로 확인 후 없으면 `setLanguage('ko-KR')`만 호출하고 기본 보이스 사용. 사용자에게 안내 문구 노출(엣지 E25).
- STT가 "not available": 권한·언어팩·Google 앱(Android) 설치 여부 순으로 확인.

### LLM / 네트워크
- 401: 키 누락/만료. `.env` 재로드와 CI secret 확인. 로컬에선 `OPENAI_API_KEY` 환경 변수가 dart-define보다 우선인지 체크.
- 429: `Retry-After` 헤더 반영. `LlmRateLimited(retryAfter)`에 값 담아서 컨트롤러에서 대기.
- 응답 JSON 파싱 실패: `LlmBadResponse.raw`를 로그(마스킹 후)에 남기고 요약 재시도 1회. 그래도 실패 시 원문만 저장.
- 시뮬레이터 네트워크 플래키: macOS 방화벽/VPN 영향 가능, 실기기에서 재현 확인.

### 상태 머신
- 전이가 이상할 땐 `CallController`의 모든 `on*` 메서드에 `logger.info(currentState, event)` 박고 재현. 전이표(ARCHITECTURE §7.2)와 대조.
- `autoDispose`로 컨트롤러가 너무 일찍 날아가면, 화면이 pop되기 전 종료 처리(`Summarizing → Done`)가 끝났는지 확인. 필요 시 `KeepAliveLink`.

### 빌드
- iOS Pod 설치 실패: `cd ios && pod repo update && pod install --repo-update`.
- Gradle JDK 불일치: Flutter 권장 JDK 17. `flutter doctor --verbose` 확인.
- 빌드 크기 비대: Pretendard 4개 weight만 포함, TTF 대신 OTF 사용 검토.

## 커밋 전 체크리스트
- [ ] `.env`·키·서명 파일이 stage에 없는가 (`git diff --cached --name-only | grep -E '\\.env|\\.p12|keystore'` 수동 확인)
- [ ] `flutter analyze` 통과
- [ ] `flutter test` 통과 (변경 범위 관련)
- [ ] 사용자 대면 문자열이 하드코딩돼 있지 않은가 (ARB 경유)
- [ ] 로그에 PII가 출력되지 않는가
- [ ] UI 변경이면 다크모드·세로모드 한정 스펙 준수했는가
- [ ] 시간 관련 `Duration` 값이 `timings.dart`를 경유했는가
- [ ] 사용자 대면 문구가 동사로 시작하는가, 해결책 우선인가
- [ ] AI 프롬프트 변경이면 판단·조언·격려 금지 규칙 유지됐는가
- [ ] 연속 기록·감점·강박 유도 문구가 추가되지 않았는가

## 릴리즈 체크리스트 (PRD §13 DoD 요약)
- [ ] ADR-005에 따라 서버 프록시 전환 완료 (공식 스토어 배포 기준)
- [ ] ADR-016 Hive 암호화 적용
- [ ] OpenAI 키 회전·폐기 정책 문서화
- [ ] 앱 아이콘·스플래시·앱 이름·버전 코드 확정
- [ ] iOS Info.plist 권한 설명 문구(한국어) 확인
- [ ] Android manifest 권한·쿼리 확인
- [ ] `flutter analyze` 경고 0, `flutter test` 전 통과, 통합 테스트 1건 통과
- [ ] 실기기 iOS 1대 / Android 1대에서 골든 패스 3회씩 성공
- [ ] 엣지 시나리오 E01–E28 각각 수동 검증 로그
- [ ] VoiceOver / TalkBack으로 홈 → 통화 → 요약 → 저장 완주
- [ ] 다이나믹 타입 +30%에서 UI 깨짐 없음
- [ ] TestFlight / Play 내부 테스트 트랙 업로드

## 디버그 팁
- 개발 중 `core/logger.dart`의 레벨을 `debug`로. 단, **발화 원문은 로깅 금지** — `text.maskedPreview()` 같은 확장자로 앞 6글자만.
- Flutter DevTools Timeline으로 통화 화면 프레임 드롭 확인 (오브 펄스 애니메이션 60fps 유지).
- `flutter run --enable-software-rendering`으로 GPU 문제 분리.
- 네트워크 지연 시뮬레이션: macOS 네트워크 링크 컨디셔너, Android 에뮬레이터 설정 → Cellular.

## 파일 규약
- 한 파일에 public 클래스 1개 원칙. 예외는 명시적 사유.
- 파일 상단 도큐먼트 주석: "이 파일이 하는 일 한 줄" + (필요 시) "하지 않는 일 한 줄".
- 긴 위젯은 `build()` 내부에 helper 메서드보다 작은 위젯으로 분리.
