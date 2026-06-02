class SdkError implements Exception {
  final String message;
  SdkError(this.message);
  @override
  String toString() => "SdkError: $message";
}

class FrameError extends SdkError {
  FrameError(super.message);
  @override
  String toString() => "FrameError: $message";
}

class TransportError extends SdkError {
  TransportError(super.message);
  @override
  String toString() => "TransportError: $message";
}
