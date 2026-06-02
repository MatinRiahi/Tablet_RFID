class Protocol {
  static const int STX = 0xAA;
  static const int ETX = 0xBB;

  // دستورات طبق protocol.py
  static const int CMD_START_INVENTORY = 0x01;
  static const int CMD_STOP_INVENTORY = 0x02;
  static const int CMD_GET_EPC = 0x03;

  // طبق کد پایتون جدید: 0x10 برای SET و 0x11 برای GET
  static const int CMD_SET_POWER_ANTENNA = 0x10;
  static const int CMD_GET_POWER_ANTENNA = 0x11;

  static const int CMD_SET_FILTER_TIME = 0x20;
  static const int CMD_GET_FILTER_TIME = 0x21;

  static const int CMD_SET_BUZZER = 0x80;
  static const int CMD_GET_BUZZER = 0x81;

  static const int CMD_GET_STATUS = 0x90;
  static const int CMD_GET_VERSION = 0x98;
  static const int CMD_PING = 0x99;

  static const String SDK_NAME = "Saarvin_Tablet_RFID_SKD";
  static const String SDK_VERSION = "1.0.0";
}
