import 'dart:async';
import 'dart:typed_data';
import 'package:usb_serial/usb_serial.dart';
import 'errors.dart';

class CdcTransport {
  UsbPort? _port;
  StreamSubscription<Uint8List>? _subscription;
  final List<int> _buffer = []; // بافر ورودی

  bool get isConnected => _port != null;

  Future<void> connect(UsbPort port) async {
    try {
      _port = port;
      if (!(await _port!.open())) {
        throw TransportError("Failed to open port");
      }

      await _port!.setDTR(true);
      await _port!.setRTS(true);

      await _port!.setPortParameters(
        115200,
        UsbPort.DATABITS_8,
        UsbPort.STOPBITS_1,
        UsbPort.PARITY_NONE,
      );

      _subscription = _port!.inputStream?.listen((Uint8List data) {
        _buffer.addAll(data);
      });
    } catch (e) {
      _port = null;
      throw TransportError("CDC connection failed: $e");
    }
  }

  Future<void> send(Uint8List data) async {
    if (!isConnected) {
      throw TransportError("CDC disconnected");
    }
    try {
      _buffer.clear(); // پاکسازی بافر قبل از ارسال دستور جدید
      await _port!.write(data);
    } catch (e) {
      _port = null;
      throw TransportError("CDC write failed");
    }
  }

  /// متد اصلاح شده: منتظر می‌ماند تا فریم کامل دریافت شود
  Future<Uint8List> receive({
    Duration timeout = const Duration(seconds: 2), // زمان کل برای انتظار
  }) async {
    if (!isConnected) {
      throw TransportError("CDC disconnected");
    }

    int startTime = DateTime.now().millisecondsSinceEpoch;

    // به جای یک بار صبر کردن، در یک حلقه چک می‌کنیم که آیا فریم کامل شده یا خیر
    while (DateTime.now().millisecondsSinceEpoch - startTime <
        timeout.inMilliseconds) {
      if (_buffer.length >= 5) {
        // پیدا کردن شروع فریم (STX = 0xAA)
        int stxIndex = _buffer.indexOf(0xAA);

        if (stxIndex != -1) {
          // اگر داده‌ای قبل از 0xAA هست، نویز است و حذف می‌کنیم
          if (stxIndex > 0) {
            _buffer.removeRange(0, stxIndex);
            stxIndex = 0;
          }

          // پیدا کردن پایان فریم (ETX = 0xBB)
          int etxIndex = _buffer.indexOf(0xBB);

          if (etxIndex != -1 && etxIndex > stxIndex) {
            // فریم کامل پیدا شد!
            List<int> frameData = _buffer.sublist(stxIndex, etxIndex + 1);

            // حذف فریم استخراج شده از بافر اصلی
            _buffer.removeRange(0, etxIndex + 1);

            return Uint8List.fromList(frameData);
          }
        }
      }

      // یک وقفه بسیار کوتاه برای پر شدن بافر توسط Stream
      await Future.delayed(const Duration(milliseconds: 20));
    }

    // اگر زمان تمام شد و فریم کامل نشد
    throw TransportError(
      "زمان انتظار برای پاسخ دستگاه به پایان رسید (Timeout)",
    );
  }

  Future<void> close() async {
    _subscription?.cancel();
    await _port?.close();
    _port = null;
  }
}
