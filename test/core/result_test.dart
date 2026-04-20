import 'package:ask_me_today/core/result.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Result', () {
    test('Ok.value와 isOk', () {
      const Result<int, String> r = Ok(42);
      expect(r.isOk, true);
      expect(r.isErr, false);
      expect((r as Ok<int, String>).value, 42);
    });

    test('Err.error와 isErr', () {
      const Result<int, String> r = Err('nope');
      expect(r.isErr, true);
      expect((r as Err<int, String>).error, 'nope');
    });

    test('map은 Ok에만 적용되고 Err은 통과', () {
      const ok = Ok<int, String>(2);
      const err = Err<int, String>('x');
      expect((ok.map((v) => v * 10) as Ok<int, String>).value, 20);
      expect((err.map((v) => v * 10) as Err<int, String>).error, 'x');
    });

    test('when 분기', () {
      const ok = Ok<int, String>(1);
      const err = Err<int, String>('e');
      expect(ok.when(ok: (v) => 'v=$v', err: (e) => 'e=$e'), 'v=1');
      expect(err.when(ok: (v) => 'v=$v', err: (e) => 'e=$e'), 'e=e');
    });
  });
}
