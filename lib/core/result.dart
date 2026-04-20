// 서비스 경계에서 사용하는 Result 타입. 예외 throw 대신 Ok/Err을 반환한다(ADR-019).
// 예측 불가한 버그성 예외는 여전히 throw 가능.

sealed class Result<T, E> {
  const Result();

  bool get isOk => this is Ok<T, E>;
  bool get isErr => this is Err<T, E>;

  Result<U, E> map<U>(U Function(T value) f) {
    final self = this;
    if (self is Ok<T, E>) return Ok<U, E>(f(self.value));
    return Err<U, E>((self as Err<T, E>).error);
  }

  R when<R>({
    required R Function(T value) ok,
    required R Function(E error) err,
  }) {
    final self = this;
    if (self is Ok<T, E>) return ok(self.value);
    return err((self as Err<T, E>).error);
  }
}

final class Ok<T, E> extends Result<T, E> {
  const Ok(this.value);
  final T value;
}

final class Err<T, E> extends Result<T, E> {
  const Err(this.error);
  final E error;
}
