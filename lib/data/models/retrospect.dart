// 회고 1건. 통화 종료 후 요약·키워드·기분이 비어있을 수도 있다(LLM 실패 시).

import 'package:hive/hive.dart';

import '../hive_boxes.dart';
import 'turn.dart';

part 'retrospect.g.dart';

@HiveType(typeId: HiveTypeIds.retrospect)
class Retrospect {
  Retrospect({
    required this.id,
    required this.createdAt,
    required this.durationSec,
    required this.turns,
    required this.summary,
    required this.keywords,
    required this.mood,
    this.schemaVersion = HiveBoxes.currentSchemaVersion,
  });

  @HiveField(0)
  final String id;

  @HiveField(1)
  final DateTime createdAt;

  @HiveField(2)
  final int durationSec;

  @HiveField(3)
  final List<Turn> turns;

  @HiveField(4)
  final String summary;

  @HiveField(5)
  final List<String> keywords;

  @HiveField(6)
  final String mood;

  @HiveField(7)
  final int schemaVersion;
}
