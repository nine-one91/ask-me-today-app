// 대화의 한 턴. speaker는 'user' | 'ai'.

import 'package:hive/hive.dart';

import '../hive_boxes.dart';

part 'turn.g.dart';

@HiveType(typeId: HiveTypeIds.turn)
class Turn {
  Turn({required this.speaker, required this.text, required this.at});

  @HiveField(0)
  final String speaker;

  @HiveField(1)
  final String text;

  @HiveField(2)
  final DateTime at;
}
