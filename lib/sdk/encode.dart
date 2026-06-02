import 'dart:typed_data';
import 'protocol.dart';
import 'errors.dart';

class Frame {
  // محاسبه BCC طبق پایتون: XOR کردن همه بایت‌ها
  static int calculateBCC(List<int> data) {
    int bcc = 0;
    for (var byte in data) {
      bcc ^= byte;
    }
    return bcc;
  }

  // انکود کردن دستور طبق پایتون
  static Uint8List encode(int cmd, [List<int>? payload]) {
    payload ??= [];

    // پایتون: calculate_BCC(bytes([STX,cmd]) + payload)
    List<int> contentToCheck = [Protocol.STX, cmd, ...payload];
    int bcc = calculateBCC(contentToCheck);

    // پایتون: bytes([STX,cmd]) + payload + bytes([BCC,ETX])
    return Uint8List.fromList([...contentToCheck, bcc, Protocol.ETX]);
  }

  // دیکد کردن پاسخ‌ها
  static dynamic decode(Uint8List data) {
    if (data.length < 5) {
      throw FrameError("Frame too short");
    }

    // --- بخش مخصوص خواندن EPC (طبق پایتون) ---
    // پایتون: if data[1]== CMD_GET_EPC:
    if (data.length > 1 && data[1] == Protocol.CMD_GET_EPC) {
      List<String> epcList = [];
      int num = 0;
      // پایتون: while num < len(data):
      // این حلقه نشان می‌دهد که چندین تگ پشت سر هم می‌آیند با فاصله 16 بایت
      while (num + 15 <= data.length) {
        // پایتون: data[2+num:15+num] -> یعنی 13 بایت EPC
        List<int> epcBytes = data.sublist(2 + num, 15 + num);

        // تبدیل بایت‌ها به رشته هگز برای نمایش راحت‌تر
        String epcHex = epcBytes
            .map((b) => b.toRadixString(16).padLeft(2, '0').toUpperCase())
            .join();
        epcList.add(epcHex);

        num += 16;
      }
      return epcList; // خروجی: لیست کدهای EPC
    }
    // -------------------------------------------

    // بررسی BCC (طبق پایتون: data[:4])
    int receivedBCC = data[4];
    int calculatedBCC = calculateBCC(data.sublist(0, 4));

    if (calculatedBCC != receivedBCC) {
      throw FrameError("Invalid BCC check");
    }

    if (data[0] != Protocol.STX || data[data.length - 1] != Protocol.ETX) {
      throw FrameError("Invalid STX/ETX");
    }

    int cmd = data[1];
    // پایتون: payload = data[2:4] (2 بایت)
    List<int> payload = data.sublist(2, 4);

    if (cmd == Protocol.CMD_PING) {
      return {
        "cmd": _hex(Protocol.CMD_PING),
        "status": payload[1] == 0x01 ? "ok" : "Not ok",
      };
    } else if (cmd == Protocol.CMD_START_INVENTORY) {
      return {
        "cmd": _hex(Protocol.CMD_START_INVENTORY),
        "status": payload[1] == 0x01 ? "ok" : "Not ok",
      };
    } else if (cmd == Protocol.CMD_STOP_INVENTORY) {
      return {
        "cmd": _hex(Protocol.CMD_STOP_INVENTORY),
        "status": payload[1] == 0x01 ? "ok" : "Not ok",
      };
    } else if (cmd == Protocol.CMD_GET_VERSION) {
      String version = "V${payload[0]}.${payload[1]}";
      return {
        "cmd": _hex(Protocol.CMD_GET_VERSION),
        "Frameware_Version": version, // نام کلید طبق پایتون
      };
    } else if (cmd == Protocol.CMD_GET_POWER_ANTENNA) {
      return {"cmd": _hex(Protocol.CMD_GET_POWER_ANTENNA), "power": payload[1]};
    } else if (cmd == Protocol.CMD_SET_POWER_ANTENNA) {
      return {"cmd": _hex(Protocol.CMD_SET_POWER_ANTENNA), "status": "ok"};
    } else if (cmd == Protocol.CMD_GET_FILTER_TIME) {
      return {
        "status": payload[1] == 0x00 ? "Disable" : "Enable",
        "time": payload[1] == 0x00 ? "0" : payload[1].toString(),
      };
    } else if (cmd == Protocol.CMD_SET_FILTER_TIME) {
      return {
        "cmd": _hex(Protocol.CMD_SET_FILTER_TIME),
        "status": payload[1] == 0x00 ? "Error" : "Ok",
      };
    } else if (cmd == Protocol.CMD_GET_BUZZER) {
      return {
        "cmd": _hex(Protocol.CMD_GET_BUZZER),
        "status": payload[1] == 0x00 ? "Disable" : "Enable",
      };
    } else if (cmd == Protocol.CMD_SET_BUZZER) {
      return {
        "cmd": _hex(
          Protocol.CMD_GET_BUZZER,
        ), // نکته: در پایتون شما اینجا GET برگردانده شده، من هم همان را گذاشتم
        "status": payload[1] == 0x00 ? "Not ok" : "Ok",
      };
    } else {
      throw FrameError("command_not_found");
    }
  }

  static String _hex(int val) => "0x${val.toRadixString(16).toUpperCase()}";
}
