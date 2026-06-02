import 'transport.dart'; // فرض بر این است که فایل transport قبلی را دارید
import 'encode.dart';
import 'protocol.dart';

class BusSdkClient {
  final CdcTransport transport;

  BusSdkClient(this.transport);

  /// PING
  Future<bool> ping() async {
    try {
      transport.send(Frame.encode(Protocol.CMD_PING, [0x00, 0x00]));
      var data = await transport.receive();
      var frame = Frame.decode(data);
      return frame["status"] == "ok";
    } catch (e) {
      return false;
    }
  }

  /// Start Inventory
  Future<Map<String, dynamic>> startInventory() async {
    transport.send(Frame.encode(Protocol.CMD_START_INVENTORY, [0x00, 0x00]));
    var data = await transport.receive();
    var frame = Frame.decode(data);
    return {"success": frame["status"] == "ok", "frame": frame};
  }

  /// Stop Inventory
  Future<Map<String, dynamic>> stopInventory() async {
    transport.send(Frame.encode(Protocol.CMD_STOP_INVENTORY, [0x00, 0x00]));
    var data = await transport.receive();
    var frame = Frame.decode(data);
    return {"success": frame["status"] == "ok", "frame": frame};
  }

  /// Get Version
  Future<String> getVersion() async {
    if (await ping()) {
      transport.send(Frame.encode(Protocol.CMD_GET_VERSION, [0x00, 0x00]));
      var data = await transport.receive();
      var frame = Frame.decode(data);
      return frame["Frameware_Version"];
    } else {
      return "Device is not connected.";
    }
  }

  /// Get Power Antenna
  Future<dynamic> getPowerAntenna() async {
    if (await ping()) {
      transport.send(
        Frame.encode(Protocol.CMD_GET_POWER_ANTENNA, [0x00, 0x00]),
      );
      var data = await transport.receive();
      var frame = Frame.decode(data);
      return frame["power"]; // عدد برمی‌گرداند
    } else {
      return "Device is not connected.";
    }
  }

  /// Set Power Antenna (5 to 20 dBm)
  Future<String> setPowerAntenna(int power) async {
    if (await ping()) {
      // شرط پایتون: power < 21 and power > 4
      if (power > 4 && power < 21) {
        transport.send(
          Frame.encode(Protocol.CMD_SET_POWER_ANTENNA, [0x00, power]),
        );
        var data = await transport.receive();
        var frame = Frame.decode(data);
        return frame["status"] ?? "ok";
      } else {
        return "please check the power parameter (must be integer and beetween 5 and 20(dBm).)";
      }
    } else {
      return "Device is not connected.";
    }
  }

  /// Get EPC (لیست تگ‌ها را برمی‌گرداند)
  Future<List<String>?> getEPC() async {
    try {
      // در پایتون فقط receive صدا زده می‌شود
      // تایم‌اوت را کمتر می‌کنیم چون در لوپ هستیم
      var data = await transport.receive(timeout: Duration(milliseconds: 500));
      if (data.length > 12) {
        // دیکدر ما لیست استرینگ برمی‌گرداند
        return Frame.decode(data) as List<String>;
      }
    } catch (e) {
      // اگر تایم‌اوت شد یا دیتایی نبود، نال برگردان
      return null;
    }
    return null;
  }

  /// Get Filter Time
  Future<dynamic> getFilter() async {
    if (await ping()) {
      transport.send(Frame.encode(Protocol.CMD_GET_FILTER_TIME, [0x00, 0x00]));
      var data = await transport.receive();
      return Frame.decode(data);
    } else {
      return "Device is not connected.";
    }
  }

  /// Set Filter Time (0 to 5)
  Future<String> setFilter(int time) async {
    if (await ping()) {
      if (time < 6 && time >= 0) {
        transport.send(
          Frame.encode(Protocol.CMD_SET_FILTER_TIME, [0x00, time]),
        );
        var data = await transport.receive();
        var frame = Frame.decode(data);
        return frame["status"] ?? "Ok";
      } else {
        return "please check the time parameter (must be integer and beetween 0 and 5(s).)";
      }
    } else {
      return "Device is not connected.";
    }
  }

  /// Set Buzzer (0 or 1)
  Future<String> setBuzzer(int status) async {
    if (await ping()) {
      if (status == 0 || status == 1) {
        transport.send(Frame.encode(Protocol.CMD_SET_BUZZER, [0x00, status]));
        var data = await transport.receive();
        var frame = Frame.decode(data);
        return frame["status"] ?? "Ok";
      } else {
        return "status must be 0 , 1 (integer)";
      }
    } else {
      return "Device is not connected.";
    }
  }

  /// Get Buzzer
  Future<String> getBuzzer() async {
    if (await ping()) {
      transport.send(Frame.encode(Protocol.CMD_GET_BUZZER, [0x00, 0x00]));
      var data = await transport.receive();
      var frame = Frame.decode(data);
      return frame["status"];
    } else {
      return "Device is not connected.";
    }
  }
}
