// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Korean (`ko`).
class AppLocalizationsKo extends AppLocalizations {
  AppLocalizationsKo([String locale = 'ko']) : super(locale);

  @override
  String get appTitle => '하루 회고';

  @override
  String get homeEmptyTitle => '아직 회고가 없어요';

  @override
  String get homeEmptySubtitle => '오늘을 시작해볼까?';

  @override
  String get homeCtaPrimary => '오늘 통화하기';

  @override
  String get homeCtaHint => '조용한 곳에서 편하게 말해봐';

  @override
  String get homePastSection => '지난 기록';

  @override
  String get homeError => '잠깐 문제가 있어요.';

  @override
  String get homeRawOnlyPlaceholder => '원문만 저장됨';

  @override
  String get homeOfflineBanner => '오프라인이야. 연결되면 다시 시작할 수 있어.';

  @override
  String get homeFirstSavedBannerTitle => '첫 회고가 저장됐어.';

  @override
  String get homeFirstSavedBannerBody => '언제든 다시 볼 수 있어.';

  @override
  String get homeHeaderMorning => '좋은 아침.';

  @override
  String get homeSubMorning => '오늘 시작은 어때?';

  @override
  String get homeHeaderDay => '중간 점검.';

  @override
  String get homeSubDay => '오늘 지금까지 어땠어?';

  @override
  String get homeHeaderEvening => '저녁이야.';

  @override
  String get homeSubEvening => '오늘 어땠어?';

  @override
  String get homeHeaderNight => '오늘도 수고했어.';

  @override
  String get homeSubNight => '1분만 말해봐, 하루가 정리돼.';

  @override
  String get homeHeaderReturn3d => '오랜만이야.';

  @override
  String get homeSubReturn3d => '오늘은 어땠어? 짧게 1분도 괜찮아.';

  @override
  String get homeHeaderReturn7d => '다시 찾아줘서 고마워.';

  @override
  String get homeSubReturn7d => '오늘은 어땠어?';

  @override
  String get homeCoachmark => '여기를 눌러 1분만 말해봐';

  @override
  String get permissionTitle => '마이크와 음성 인식 권한이 필요해요';

  @override
  String get permissionBody => '음성 회고를 위해서야. 기기 안에만 저장돼.';

  @override
  String get permissionAllow => '허용하기';

  @override
  String get permissionRevisitBody => '권한을 허용하면 대화를 시작할 수 있어요.';

  @override
  String get permissionOpenSettings => '설정 열기';

  @override
  String get callStatusStarting => '곧 시작할게';

  @override
  String get callStatusAiSpeaking => '말하는 중';

  @override
  String get callStatusListeningFirst => '편하게 말해';

  @override
  String get callStatusListening => '듣고 있어';

  @override
  String get callStatusListening4s => '편하게 말해, 기다릴게';

  @override
  String get callStatusListening8s => '준비되면 얘기해줘';

  @override
  String get callStatusThinking => '생각 중';

  @override
  String get callStatusThinkingLong => '잠깐만…';

  @override
  String get callStatusPausedInterruption => '일시정지';

  @override
  String get callStatusPausedBackground => '돌아오면 이어가자';

  @override
  String get callStatusPausedCrisis => '지금은 듣고 있을게';

  @override
  String get callStatusClosing => '마무리 중';

  @override
  String get callStatusSummarizing => '오늘을 정리하는 중';

  @override
  String get callCountdownCaption => '잠깐만, 시작할 준비 중이야';

  @override
  String get callCountdownCancel => '취소';

  @override
  String get callWeakConnection => '약한 연결';

  @override
  String get callCoachmark => 'AI가 말을 끝내면 네 차례야';

  @override
  String get callEndA11y => '통화 종료';

  @override
  String get endConfirmTitle => '벌써 끝낼래?';

  @override
  String get endConfirmBody => '지금 끝내면 기록으로 남지 않아.';

  @override
  String get endConfirmContinue => '계속 말하기';

  @override
  String get endConfirmStop => '그만하기';

  @override
  String get silenceEndTitle => '오늘은 이쯤 할까?';

  @override
  String get silenceEndBody => '지금까지 한 얘기는 저장할게.';

  @override
  String get silenceEndContinue => '더 얘기하기';

  @override
  String get silenceEndStop => '여기까지';

  @override
  String get interruptionTitle => '잠깐 멈췄었어.';

  @override
  String get interruptionBody => '어떻게 할까?';

  @override
  String get interruptionResume => '이어가기';

  @override
  String get interruptionSaveSoFar => '지금까지 저장';

  @override
  String get interruptionDiscard => '버리기';

  @override
  String get summaryTitle => '오늘의 회고';

  @override
  String get summarySave => '저장';

  @override
  String get summaryDiscard => '버리기';

  @override
  String get summaryFailedTitle => '요약을 만들지 못했어요.';

  @override
  String get summaryFailedBody => '원문만 저장할 수 있어요.';

  @override
  String get summarySaveRawOnly => '원문만 저장';

  @override
  String get summaryLoadingP1 => '오늘을 정리하고 있어…';

  @override
  String get summaryLoadingP2 => '키워드를 고르는 중…';

  @override
  String get summaryLoadingP3 => '거의 다 됐어…';

  @override
  String get rewardDefault => '잘 들었어요.';

  @override
  String get rewardDay2 => '오늘도 고마워.';

  @override
  String get rewardDay3 => '3일째 같이 있네. 고마워.';

  @override
  String get rewardReturning => '다시 와줘서 반가워.';

  @override
  String get detailRawToggleShow => '대화 원문 보기';

  @override
  String get detailRawToggleHide => '원문 접기';

  @override
  String get detailDeleteMenu => '삭제';

  @override
  String get detailDeleteDialogTitle => '이 회고를 삭제할까요?';

  @override
  String get detailDeleteDialogBody => '되돌릴 수 없어요.';

  @override
  String get detailDeleteCancel => '취소';

  @override
  String get detailDeleteConfirm => '삭제하기';

  @override
  String get detailDeletedToast => '삭제했어';

  @override
  String get toastNetworkUnstable => '연결이 불안정해요. 다시 시도할게요.';

  @override
  String get toastSaveFailed => '저장 공간이 부족해요.';

  @override
  String get toastRetry => '다시 시도';

  @override
  String get toastSaved => '저장됐어요.';

  @override
  String get a11yAnnounceStarting => '3초 뒤 시작해요';

  @override
  String get a11yAnnounceAiSpeaking => 'AI가 말하고 있어요';

  @override
  String get a11yAnnounceListening => '말할 차례예요';

  @override
  String get a11yAnnounceThinking => '생각 중이에요';

  @override
  String get a11yAnnouncePaused => '일시정지됐어요';

  @override
  String get a11yAnnounceConfirmingEnd => '종료할지 묻고 있어요';

  @override
  String get a11yAnnounceSummarizing => '오늘을 정리 중이에요';
}
