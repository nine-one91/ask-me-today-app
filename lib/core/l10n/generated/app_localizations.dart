import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ko.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
      : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
    delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
  ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[Locale('ko')];

  /// 앱 표시명
  ///
  /// In ko, this message translates to:
  /// **'하루 회고'**
  String get appTitle;

  /// No description provided for @homeEmptyTitle.
  ///
  /// In ko, this message translates to:
  /// **'아직 회고가 없어요'**
  String get homeEmptyTitle;

  /// No description provided for @homeEmptySubtitle.
  ///
  /// In ko, this message translates to:
  /// **'오늘을 시작해볼까?'**
  String get homeEmptySubtitle;

  /// No description provided for @homeCtaPrimary.
  ///
  /// In ko, this message translates to:
  /// **'오늘 통화하기'**
  String get homeCtaPrimary;

  /// No description provided for @homeCtaHint.
  ///
  /// In ko, this message translates to:
  /// **'조용한 곳에서 편하게 말해봐'**
  String get homeCtaHint;

  /// No description provided for @homePastSection.
  ///
  /// In ko, this message translates to:
  /// **'지난 기록'**
  String get homePastSection;

  /// No description provided for @homeError.
  ///
  /// In ko, this message translates to:
  /// **'잠깐 문제가 있어요.'**
  String get homeError;

  /// No description provided for @homeRawOnlyPlaceholder.
  ///
  /// In ko, this message translates to:
  /// **'원문만 저장됨'**
  String get homeRawOnlyPlaceholder;

  /// No description provided for @homeOfflineBanner.
  ///
  /// In ko, this message translates to:
  /// **'오프라인이야. 연결되면 다시 시작할 수 있어.'**
  String get homeOfflineBanner;

  /// No description provided for @homeFirstSavedBannerTitle.
  ///
  /// In ko, this message translates to:
  /// **'첫 회고가 저장됐어.'**
  String get homeFirstSavedBannerTitle;

  /// No description provided for @homeFirstSavedBannerBody.
  ///
  /// In ko, this message translates to:
  /// **'언제든 다시 볼 수 있어.'**
  String get homeFirstSavedBannerBody;

  /// No description provided for @homeHeaderMorning.
  ///
  /// In ko, this message translates to:
  /// **'좋은 아침.'**
  String get homeHeaderMorning;

  /// No description provided for @homeSubMorning.
  ///
  /// In ko, this message translates to:
  /// **'오늘 시작은 어때?'**
  String get homeSubMorning;

  /// No description provided for @homeHeaderDay.
  ///
  /// In ko, this message translates to:
  /// **'중간 점검.'**
  String get homeHeaderDay;

  /// No description provided for @homeSubDay.
  ///
  /// In ko, this message translates to:
  /// **'오늘 지금까지 어땠어?'**
  String get homeSubDay;

  /// No description provided for @homeHeaderEvening.
  ///
  /// In ko, this message translates to:
  /// **'저녁이야.'**
  String get homeHeaderEvening;

  /// No description provided for @homeSubEvening.
  ///
  /// In ko, this message translates to:
  /// **'오늘 어땠어?'**
  String get homeSubEvening;

  /// No description provided for @homeHeaderNight.
  ///
  /// In ko, this message translates to:
  /// **'오늘도 수고했어.'**
  String get homeHeaderNight;

  /// No description provided for @homeSubNight.
  ///
  /// In ko, this message translates to:
  /// **'1분만 말해봐, 하루가 정리돼.'**
  String get homeSubNight;

  /// No description provided for @homeHeaderReturn3d.
  ///
  /// In ko, this message translates to:
  /// **'오랜만이야.'**
  String get homeHeaderReturn3d;

  /// No description provided for @homeSubReturn3d.
  ///
  /// In ko, this message translates to:
  /// **'오늘은 어땠어? 짧게 1분도 괜찮아.'**
  String get homeSubReturn3d;

  /// No description provided for @homeHeaderReturn7d.
  ///
  /// In ko, this message translates to:
  /// **'다시 찾아줘서 고마워.'**
  String get homeHeaderReturn7d;

  /// No description provided for @homeSubReturn7d.
  ///
  /// In ko, this message translates to:
  /// **'오늘은 어땠어?'**
  String get homeSubReturn7d;

  /// No description provided for @homeCoachmark.
  ///
  /// In ko, this message translates to:
  /// **'여기를 눌러 1분만 말해봐'**
  String get homeCoachmark;

  /// No description provided for @permissionTitle.
  ///
  /// In ko, this message translates to:
  /// **'마이크와 음성 인식 권한이 필요해요'**
  String get permissionTitle;

  /// No description provided for @permissionBody.
  ///
  /// In ko, this message translates to:
  /// **'음성 회고를 위해서야. 기기 안에만 저장돼.'**
  String get permissionBody;

  /// No description provided for @permissionAllow.
  ///
  /// In ko, this message translates to:
  /// **'허용하기'**
  String get permissionAllow;

  /// No description provided for @permissionRevisitBody.
  ///
  /// In ko, this message translates to:
  /// **'권한을 허용하면 대화를 시작할 수 있어요.'**
  String get permissionRevisitBody;

  /// No description provided for @permissionOpenSettings.
  ///
  /// In ko, this message translates to:
  /// **'설정 열기'**
  String get permissionOpenSettings;

  /// No description provided for @callStatusStarting.
  ///
  /// In ko, this message translates to:
  /// **'곧 시작할게'**
  String get callStatusStarting;

  /// No description provided for @callStatusAiSpeaking.
  ///
  /// In ko, this message translates to:
  /// **'말하는 중'**
  String get callStatusAiSpeaking;

  /// No description provided for @callStatusListeningFirst.
  ///
  /// In ko, this message translates to:
  /// **'편하게 말해'**
  String get callStatusListeningFirst;

  /// No description provided for @callStatusListening.
  ///
  /// In ko, this message translates to:
  /// **'듣고 있어'**
  String get callStatusListening;

  /// No description provided for @callStatusListening4s.
  ///
  /// In ko, this message translates to:
  /// **'편하게 말해, 기다릴게'**
  String get callStatusListening4s;

  /// No description provided for @callStatusListening8s.
  ///
  /// In ko, this message translates to:
  /// **'준비되면 얘기해줘'**
  String get callStatusListening8s;

  /// No description provided for @callStatusThinking.
  ///
  /// In ko, this message translates to:
  /// **'생각 중'**
  String get callStatusThinking;

  /// No description provided for @callStatusThinkingLong.
  ///
  /// In ko, this message translates to:
  /// **'잠깐만…'**
  String get callStatusThinkingLong;

  /// No description provided for @callStatusPausedInterruption.
  ///
  /// In ko, this message translates to:
  /// **'일시정지'**
  String get callStatusPausedInterruption;

  /// No description provided for @callStatusPausedBackground.
  ///
  /// In ko, this message translates to:
  /// **'돌아오면 이어가자'**
  String get callStatusPausedBackground;

  /// No description provided for @callStatusPausedCrisis.
  ///
  /// In ko, this message translates to:
  /// **'지금은 듣고 있을게'**
  String get callStatusPausedCrisis;

  /// No description provided for @callStatusClosing.
  ///
  /// In ko, this message translates to:
  /// **'마무리 중'**
  String get callStatusClosing;

  /// No description provided for @callStatusSummarizing.
  ///
  /// In ko, this message translates to:
  /// **'오늘을 정리하는 중'**
  String get callStatusSummarizing;

  /// No description provided for @callCountdownCaption.
  ///
  /// In ko, this message translates to:
  /// **'잠깐만, 시작할 준비 중이야'**
  String get callCountdownCaption;

  /// No description provided for @callCountdownCancel.
  ///
  /// In ko, this message translates to:
  /// **'취소'**
  String get callCountdownCancel;

  /// No description provided for @callWeakConnection.
  ///
  /// In ko, this message translates to:
  /// **'약한 연결'**
  String get callWeakConnection;

  /// No description provided for @callCoachmark.
  ///
  /// In ko, this message translates to:
  /// **'AI가 말을 끝내면 네 차례야'**
  String get callCoachmark;

  /// No description provided for @callEndA11y.
  ///
  /// In ko, this message translates to:
  /// **'통화 종료'**
  String get callEndA11y;

  /// No description provided for @endConfirmTitle.
  ///
  /// In ko, this message translates to:
  /// **'벌써 끝낼래?'**
  String get endConfirmTitle;

  /// No description provided for @endConfirmBody.
  ///
  /// In ko, this message translates to:
  /// **'지금 끝내면 기록으로 남지 않아.'**
  String get endConfirmBody;

  /// No description provided for @endConfirmContinue.
  ///
  /// In ko, this message translates to:
  /// **'계속 말하기'**
  String get endConfirmContinue;

  /// No description provided for @endConfirmStop.
  ///
  /// In ko, this message translates to:
  /// **'그만하기'**
  String get endConfirmStop;

  /// No description provided for @silenceEndTitle.
  ///
  /// In ko, this message translates to:
  /// **'오늘은 이쯤 할까?'**
  String get silenceEndTitle;

  /// No description provided for @silenceEndBody.
  ///
  /// In ko, this message translates to:
  /// **'지금까지 한 얘기는 저장할게.'**
  String get silenceEndBody;

  /// No description provided for @silenceEndContinue.
  ///
  /// In ko, this message translates to:
  /// **'더 얘기하기'**
  String get silenceEndContinue;

  /// No description provided for @silenceEndStop.
  ///
  /// In ko, this message translates to:
  /// **'여기까지'**
  String get silenceEndStop;

  /// No description provided for @interruptionTitle.
  ///
  /// In ko, this message translates to:
  /// **'잠깐 멈췄었어.'**
  String get interruptionTitle;

  /// No description provided for @interruptionBody.
  ///
  /// In ko, this message translates to:
  /// **'어떻게 할까?'**
  String get interruptionBody;

  /// No description provided for @interruptionResume.
  ///
  /// In ko, this message translates to:
  /// **'이어가기'**
  String get interruptionResume;

  /// No description provided for @interruptionSaveSoFar.
  ///
  /// In ko, this message translates to:
  /// **'지금까지 저장'**
  String get interruptionSaveSoFar;

  /// No description provided for @interruptionDiscard.
  ///
  /// In ko, this message translates to:
  /// **'버리기'**
  String get interruptionDiscard;

  /// No description provided for @summaryTitle.
  ///
  /// In ko, this message translates to:
  /// **'오늘의 회고'**
  String get summaryTitle;

  /// No description provided for @summarySave.
  ///
  /// In ko, this message translates to:
  /// **'저장'**
  String get summarySave;

  /// No description provided for @summaryDiscard.
  ///
  /// In ko, this message translates to:
  /// **'버리기'**
  String get summaryDiscard;

  /// No description provided for @summaryFailedTitle.
  ///
  /// In ko, this message translates to:
  /// **'요약을 만들지 못했어요.'**
  String get summaryFailedTitle;

  /// No description provided for @summaryFailedBody.
  ///
  /// In ko, this message translates to:
  /// **'원문만 저장할 수 있어요.'**
  String get summaryFailedBody;

  /// No description provided for @summarySaveRawOnly.
  ///
  /// In ko, this message translates to:
  /// **'원문만 저장'**
  String get summarySaveRawOnly;

  /// No description provided for @summaryLoadingP1.
  ///
  /// In ko, this message translates to:
  /// **'오늘을 정리하고 있어…'**
  String get summaryLoadingP1;

  /// No description provided for @summaryLoadingP2.
  ///
  /// In ko, this message translates to:
  /// **'키워드를 고르는 중…'**
  String get summaryLoadingP2;

  /// No description provided for @summaryLoadingP3.
  ///
  /// In ko, this message translates to:
  /// **'거의 다 됐어…'**
  String get summaryLoadingP3;

  /// No description provided for @rewardDefault.
  ///
  /// In ko, this message translates to:
  /// **'잘 들었어요.'**
  String get rewardDefault;

  /// No description provided for @rewardDay2.
  ///
  /// In ko, this message translates to:
  /// **'오늘도 고마워.'**
  String get rewardDay2;

  /// No description provided for @rewardDay3.
  ///
  /// In ko, this message translates to:
  /// **'3일째 같이 있네. 고마워.'**
  String get rewardDay3;

  /// No description provided for @rewardReturning.
  ///
  /// In ko, this message translates to:
  /// **'다시 와줘서 반가워.'**
  String get rewardReturning;

  /// No description provided for @detailRawToggleShow.
  ///
  /// In ko, this message translates to:
  /// **'대화 원문 보기'**
  String get detailRawToggleShow;

  /// No description provided for @detailRawToggleHide.
  ///
  /// In ko, this message translates to:
  /// **'원문 접기'**
  String get detailRawToggleHide;

  /// No description provided for @detailDeleteMenu.
  ///
  /// In ko, this message translates to:
  /// **'삭제'**
  String get detailDeleteMenu;

  /// No description provided for @detailDeleteDialogTitle.
  ///
  /// In ko, this message translates to:
  /// **'이 회고를 삭제할까요?'**
  String get detailDeleteDialogTitle;

  /// No description provided for @detailDeleteDialogBody.
  ///
  /// In ko, this message translates to:
  /// **'되돌릴 수 없어요.'**
  String get detailDeleteDialogBody;

  /// No description provided for @detailDeleteCancel.
  ///
  /// In ko, this message translates to:
  /// **'취소'**
  String get detailDeleteCancel;

  /// No description provided for @detailDeleteConfirm.
  ///
  /// In ko, this message translates to:
  /// **'삭제하기'**
  String get detailDeleteConfirm;

  /// No description provided for @detailDeletedToast.
  ///
  /// In ko, this message translates to:
  /// **'삭제했어'**
  String get detailDeletedToast;

  /// No description provided for @toastNetworkUnstable.
  ///
  /// In ko, this message translates to:
  /// **'연결이 불안정해요. 다시 시도할게요.'**
  String get toastNetworkUnstable;

  /// No description provided for @toastSaveFailed.
  ///
  /// In ko, this message translates to:
  /// **'저장 공간이 부족해요.'**
  String get toastSaveFailed;

  /// No description provided for @toastRetry.
  ///
  /// In ko, this message translates to:
  /// **'다시 시도'**
  String get toastRetry;

  /// No description provided for @toastSaved.
  ///
  /// In ko, this message translates to:
  /// **'저장됐어요.'**
  String get toastSaved;

  /// No description provided for @a11yAnnounceStarting.
  ///
  /// In ko, this message translates to:
  /// **'3초 뒤 시작해요'**
  String get a11yAnnounceStarting;

  /// No description provided for @a11yAnnounceAiSpeaking.
  ///
  /// In ko, this message translates to:
  /// **'AI가 말하고 있어요'**
  String get a11yAnnounceAiSpeaking;

  /// No description provided for @a11yAnnounceListening.
  ///
  /// In ko, this message translates to:
  /// **'말할 차례예요'**
  String get a11yAnnounceListening;

  /// No description provided for @a11yAnnounceThinking.
  ///
  /// In ko, this message translates to:
  /// **'생각 중이에요'**
  String get a11yAnnounceThinking;

  /// No description provided for @a11yAnnouncePaused.
  ///
  /// In ko, this message translates to:
  /// **'일시정지됐어요'**
  String get a11yAnnouncePaused;

  /// No description provided for @a11yAnnounceConfirmingEnd.
  ///
  /// In ko, this message translates to:
  /// **'종료할지 묻고 있어요'**
  String get a11yAnnounceConfirmingEnd;

  /// No description provided for @a11yAnnounceSummarizing.
  ///
  /// In ko, this message translates to:
  /// **'오늘을 정리 중이에요'**
  String get a11yAnnounceSummarizing;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['ko'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ko':
      return AppLocalizationsKo();
  }

  throw FlutterError(
      'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
      'an issue with the localizations generation tool. Please file an issue '
      'on GitHub with a reproducible sample app and the gen-l10n configuration '
      'that was used.');
}
