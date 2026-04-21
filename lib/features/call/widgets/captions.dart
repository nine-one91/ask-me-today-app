// 통화 화면 캡션 영역. 현재 발화 중인 텍스트를 한 줄로 표시한다.

import 'package:flutter/material.dart';

class Captions extends StatelessWidget {
  const Captions({super.key, required this.text});
  final String text;
  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 40,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Center(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: Color(0xFF52525B), fontSize: 13),
          ),
        ),
      ),
    );
  }
}
