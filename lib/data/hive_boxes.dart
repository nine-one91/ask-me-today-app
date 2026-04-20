// Hive 박스 이름과 스키마 버전의 단일 진실 원천.

class HiveBoxes {
  HiveBoxes._();
  static const retrospects = 'retrospects_v1';
  static const appMeta = 'app_meta';
  static const currentSchemaVersion = 1;
}

class HiveTypeIds {
  HiveTypeIds._();
  static const retrospect = 0;
  static const turn = 1;
}
