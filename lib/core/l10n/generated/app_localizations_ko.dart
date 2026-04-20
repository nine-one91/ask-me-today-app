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
  String get homeEmptyTitle => '아직 기록이 없어';

  @override
  String get homeEmptyCta => '오늘 통화하기';

  @override
  String get permissionMicTitle => '마이크가 필요해';

  @override
  String get permissionMicBody => '음성 회고를 위해 마이크 접근이 필요해. 기기 안에만 저장돼.';

  @override
  String get permissionOpenSettings => '설정 열기';
}
