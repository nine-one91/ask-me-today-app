// LLM 히스토리의 한 메시지. Hive에는 저장하지 않고 런타임에서만 쓴다.

class Message {
  const Message({required this.role, required this.content});
  final String role; // 'system' | 'user' | 'assistant'
  final String content;

  Map<String, dynamic> toJson() => {'role': role, 'content': content};
}
