import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart'; // پکیج زبان
import 'package:usb_serial/usb_serial.dart';
import 'sdk/transport.dart';
import 'sdk/client.dart';
import 'home_page.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'ریدر RFID',
      // --- تنظیمات زبان فارسی و راست‌چین ---
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [
        Locale('fa', 'IR'), // زبان فارسی
      ],
      locale: const Locale('fa', 'IR'),
      // -------------------------------------
      theme: ThemeData(
        primarySwatch: Colors.indigo,
        fontFamily: 'Tahoma', // یا هر فونت فارسی که اضافه کردید
        useMaterial3: true,
      ),
      home: const ConnectionScreen(),
    );
  }
}

class ConnectionScreen extends StatefulWidget {
  const ConnectionScreen({super.key});

  @override
  State<ConnectionScreen> createState() => _ConnectionScreenState();
}

class _ConnectionScreenState extends State<ConnectionScreen> {
  bool _isLoading = false;
  String _statusMessage = "برای شروع دکمه زیر را بزنید";

  Future<void> _handleConnection() async {
    setState(() {
      _isLoading = true;
      _statusMessage = "در حال جستجوی دستگاه...";
    });

    try {
      List<UsbDevice> devices = await UsbSerial.listDevices();

      if (devices.isEmpty) {
        throw Exception("هیچ دستگاه USB متصل نیست.");
      }

      UsbDevice device = devices.first;
      setState(
        () => _statusMessage = "دستگاه شناسایی شد: ${device.deviceName}",
      );

      UsbPort? port = await device.create();
      if (port == null) {
        throw Exception("خطا در باز کردن پورت دستگاه.");
      }

      CdcTransport transport = CdcTransport();
      await transport.connect(port);
      BusSdkClient sdk = BusSdkClient(transport);

      setState(() => _statusMessage = "در حال تست ارتباط (Ping)...");

      bool pingResult = await sdk.ping();

      if (pingResult) {
        // <--- فقط خود متغیر را چک کنید
        if (mounted) {
          // رفتن به صفحه اصلی
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(
              builder: (context) =>
                  HomePage(sdkClient: sdk, deviceName: device.deviceName),
            ),
          );
        }
      } else {
        throw Exception("پاسخی از دستگاه دریافت نشد (Ping Failed).");
      }
    } catch (e) {
      if (mounted) {
        // نمایش ارور فارسی و تمیز
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              "خطا: ${e.toString().replaceAll('Exception:', '')}",
              style: const TextStyle(fontFamily: 'Tahoma'),
            ),
            backgroundColor: Colors.red.shade700,
            behavior: SnackBarBehavior.floating,
          ),
        );
        setState(() {
          _statusMessage = "اتصال ناموفق بود. مجدد تلاش کنید.";
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topRight,
            end: Alignment.bottomLeft,
            colors: [Colors.blueGrey.shade900, Colors.blueGrey.shade700],
          ),
        ),
        child: Center(
          child: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Card(
                elevation: 12,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Container(
                  width: double.infinity,
                  constraints: const BoxConstraints(maxWidth: 380),
                  padding: const EdgeInsets.symmetric(
                    vertical: 40,
                    horizontal: 24,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // --- محل لوگوی شرکت ---
                      Container(
                        height: 110,
                        width: 110,
                        padding: const EdgeInsets.all(15),
                        decoration: BoxDecoration(
                          color: Colors.grey.shade100,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black12,
                              blurRadius: 10,
                              spreadRadius: 2,
                            ),
                          ],
                        ),
                        // نکته: فایل عکس را در پوشه assets بسازید
                        child: Image.asset(
                          'assets/logo.png',
                          fit: BoxFit.contain,
                          errorBuilder: (context, error, stackTrace) {
                            return const Icon(
                              Icons.broken_image,
                              size: 40,
                              color: Colors.grey,
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: 30),

                      const Text(
                        "تنظیمات ریدر ساروین",
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        _statusMessage,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.grey.shade600,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 40),

                      // --- دکمه اتصال ---
                      SizedBox(
                        width: double.infinity,
                        height: 52,
                        child: ElevatedButton(
                          onPressed: _isLoading ? null : _handleConnection,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.indigo,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                            elevation: 4,
                          ),
                          child: _isLoading
                              ? const SizedBox(
                                  height: 24,
                                  width: 24,
                                  child: CircularProgressIndicator(
                                    color: Colors.white,
                                    strokeWidth: 2.5,
                                  ),
                                )
                              : Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: const [
                                    Icon(Icons.cable, size: 20),
                                    SizedBox(width: 10),
                                    Text(
                                      "بررسی اتصال و ورود",
                                      style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
