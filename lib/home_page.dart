import 'dart:async'; // برای استفاده از تایمر
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'sdk/client.dart';

class HomePage extends StatefulWidget {
  final BusSdkClient sdkClient;
  final String deviceName;

  const HomePage({Key? key, required this.sdkClient, required this.deviceName})
    : super(key: key);

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  // --- متغیرهای موجود (مربوط به ورژن و تنظیمات) ---
  String _versionText = "در حال دریافت...";
  final TextEditingController _powerController = TextEditingController();
  bool _isWorking = false;

  // --- متغیرهای جدید (مربوط به اسکن تگ) ---
  bool _isScanning = false; // وضعیت اسکن
  List<String> _scannedTags = []; // لیست تگ‌های پیدا شده
  Timer? _inventoryTimer; // تایمر برای دریافت مداوم تگ‌ها
  final ScrollController _listScrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _getVersion();
    // خواندن اولیه توان آنتن با کمی تاخیر
    Future.delayed(const Duration(milliseconds: 500), _handleGetPower);
  }

  Future<void> _getVersion() async {
    try {
      var result = await widget.sdkClient.getVersion();
      if (mounted) {
        setState(() {
          _versionText =
              "ورژن سخت افزاری ریدر : $result"; // اصلاح شد: result خودش استرینگ است طبق متد getVersion
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _versionText = "خطا در دریافت نسخه";
        });
      }
    }
  }

  // ---------------------------------------------------------------------------
  // --- بخش لاجیک اینونتوری (Start / Stop / Get EPC) ---
  // ---------------------------------------------------------------------------

  void _toggleInventory() {
    if (_isScanning) {
      _stopInventory();
    } else {
      _startInventory();
    }
  }

  Future<void> _startInventory() async {
    setState(() => _isScanning = true);

    // 1. ارسال دستور شروع به دستگاه
    var result = await widget.sdkClient.startInventory();

    if (result['success'] == true) {
      _showSnackBar("عملیات اسکن شروع شد", Colors.green);

      // 2. شروع تایمر: هر 200 میلی‌ثانیه تگ‌ها را چک کن
      _inventoryTimer = Timer.periodic(const Duration(milliseconds: 200), (
        timer,
      ) async {
        try {
          // فراخوانی getEPC از SDK
          List<String>? newTags = await widget.sdkClient.getEPC();

          if (newTags != null && newTags.isNotEmpty) {
            if (mounted) {
              setState(() {
                // اضافه کردن تگ‌های جدید به لیست
                for (var tag in newTags) {
                  // اگر تگ تکراری نبود اضافه کن (یا اگر تکراری مهم است شرط را بردارید)
                  if (!_scannedTags.contains(tag)) {
                    _scannedTags.insert(0, tag); // جدیدترین بالا باشد
                  }
                }
              });
            }
          }
        } catch (e) {
          // خطاهای احتمالی در حین خواندن نادیده گرفته شود تا لوپ قطع نشود
        }
      });
    } else {
      setState(() => _isScanning = false);
      _showSnackBar("خطا در شروع اسکن", Colors.red);
    }
  }

  Future<void> _stopInventory() async {
    // 1. متوقف کردن تایمر خواندن تگ
    _inventoryTimer?.cancel();

    // 2. ارسال دستور توقف به دستگاه
    await widget.sdkClient.stopInventory();

    if (mounted) {
      setState(() => _isScanning = false);
      _showSnackBar("عملیات متوقف شد", Colors.orange);
    }
  }

  void _clearTags() {
    setState(() {
      _scannedTags.clear();
    });
  }

  // ---------------------------------------------------------------------------
  // --- بخش لاجیک تنظیمات (Set / Get Power) ---
  // ---------------------------------------------------------------------------

  Future<void> _handleSetPower() async {
    if (_powerController.text.isEmpty) return;

    setState(() => _isWorking = true);
    try {
      int powerVal = int.parse(_powerController.text);

      // طبق متد جدید SDK که رشته برمی‌گرداند
      String result = await widget.sdkClient.setPowerAntenna(powerVal);

      if (mounted) {
        if (result == "ok") {
          _showSnackBar("تنظیمات ست شد", Colors.green);
        } else {
          _showSnackBar(result, Colors.orange); // نمایش پیام خطای SDK
        }
      }
    } catch (e) {
      if (mounted) _showSnackBar("خطا: $e", Colors.red);
    } finally {
      if (mounted) setState(() => _isWorking = false);
    }
  }

  Future<void> _handleGetPower() async {
    setState(() => _isWorking = true);
    try {
      var result = await widget.sdkClient.getPowerAntenna();
      // بررسی اینکه آیا نتیجه عدد است یا پیام خطا
      if (result is int) {
        if (mounted) {
          setState(() {
            _powerController.text = result.toString();
          });
          _showSnackBar("تنظیمات آنتن گرفته شد", Colors.blue.shade700);
        }
      } else {
        if (mounted) _showSnackBar("خطا: $result", Colors.red);
      }
    } catch (e) {
      if (mounted) _showSnackBar("خطا در خواندن توان: $e", Colors.red);
    } finally {
      if (mounted) setState(() => _isWorking = false);
    }
  }

  void _showSnackBar(String message, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: const TextStyle(fontFamily: 'Tahoma')),
        backgroundColor: color,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 1),
      ),
    );
  }

  @override
  void dispose() {
    _inventoryTimer?.cancel(); // حتما تایمر را کنسل کنیم
    // جهت اطمینان هنگام خروج استاپ می‌زنیم
    widget.sdkClient.stopInventory();
    widget.sdkClient.transport.close();
    _powerController.dispose();
    _listScrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      body: SafeArea(
        child: Stack(
          children: [
            Column(
              children: [
                _buildHeader(), // هدر ثابت بالا
                // بدنه اصلی تقسیم شده
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // --- سمت راست (60 درصد): بخش اسکن تگ ---
                        Expanded(
                          flex: 6,
                          child: _buildInventorySection(), // تابعی که ساختیم
                        ),

                        const SizedBox(width: 16), // فاصله بین دو ستون
                        // --- سمت چپ (40 درصد): تنظیمات ---
                        Expanded(
                          flex: 4,
                          child: Column(
                            children: [
                              // کارت تنظیمات آنتن
                              _buildAntennaCard(),

                              // فضای خالی برای آیتم‌های بعدی
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),

            // --- نمایش ورژن در پایین سمت چپ ---
            Align(
              alignment: Alignment.bottomLeft,
              child: Container(
                margin: const EdgeInsets.all(20),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(30),
                  border: Border.all(color: Colors.indigo.shade100),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.indigo.withOpacity(0.08),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  textDirection: TextDirection.ltr,
                  children: [
                    Icon(
                      Icons.info_outline,
                      size: 16,
                      color: Colors.indigo.shade400,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      _versionText,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: Colors.indigo.shade800,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // --- ویجت جدید: بخش اسکن (سمت راست) ---
  Widget _buildInventorySection() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: Colors.grey.shade200),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          // هدر لیست
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.indigo.shade50,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(16),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    const Icon(Icons.qr_code_scanner, color: Colors.indigo),
                    const SizedBox(width: 8),
                    Text(
                      "تگ‌های شناسایی شده (${_scannedTags.length})",
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.indigo,
                      ),
                    ),
                  ],
                ),
                IconButton(
                  onPressed: _scannedTags.isEmpty ? null : _clearTags,
                  icon: const Icon(Icons.delete_outline),
                  color: Colors.red,
                  tooltip: "پاک کردن لیست",
                ),
              ],
            ),
          ),

          // لیست تگ‌ها
          Expanded(
            child: _scannedTags.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.nfc, size: 60, color: Colors.grey.shade300),
                        const SizedBox(height: 10),
                        Text(
                          "برای شروع دکمه Start را بزنید",
                          style: TextStyle(color: Colors.grey.shade400),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    controller: _listScrollController,
                    padding: const EdgeInsets.all(8),
                    itemCount: _scannedTags.length,
                    itemBuilder: (context, index) {
                      return Card(
                        elevation: 0,
                        color: Colors.grey.shade50,
                        margin: const EdgeInsets.symmetric(vertical: 4),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                          side: BorderSide(color: Colors.grey.shade200),
                        ),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: Colors.indigo.shade100,
                            radius: 14,
                            child: Text(
                              "${_scannedTags.length - index}",
                              style: TextStyle(
                                fontSize: 10,
                                color: Colors.indigo.shade900,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          title: Text(
                            _scannedTags[index],
                            style: const TextStyle(
                              fontFamily:
                                  'Courier', // فونت مناسب برای کدهای هگز
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                              letterSpacing: 1.0,
                            ),
                          ),
                          trailing: const Icon(
                            Icons.check_circle,
                            size: 16,
                            color: Colors.green,
                          ),
                        ),
                      );
                    },
                  ),
          ),

          // دکمه Start / Stop
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton.icon(
                onPressed: _toggleInventory,
                style: ElevatedButton.styleFrom(
                  backgroundColor: _isScanning
                      ? Colors.redAccent
                      : Colors.green,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  elevation: 2,
                ),
                icon: Icon(
                  _isScanning ? Icons.stop_circle : Icons.play_circle_filled,
                ),
                label: Text(
                  _isScanning
                      ? "توقف عملیات (Stop)"
                      : "شروع اسکن (Start Inventory)",
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ویجت کارت تنظیمات آنتن (سمت چپ) - همان کد قبلی شما
  Widget _buildAntennaCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: const [
              Icon(Icons.wifi_tethering, color: Colors.orange, size: 20),
              SizedBox(width: 8),
              Text(
                "قدرت آنتن",
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ],
          ),
          const SizedBox(height: 20),
          TextField(
            controller: _powerController,
            keyboardType: TextInputType.number,
            textAlign: TextAlign.center,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: InputDecoration(
              labelText: 'توان (dBm)',
              contentPadding: const EdgeInsets.symmetric(
                vertical: 10,
                horizontal: 10,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
              ),
              prefixIcon: const Icon(Icons.bolt, size: 18),
            ),
          ),
          const SizedBox(height: 15),
          Row(
            children: [
              Expanded(
                child: ElevatedButton(
                  onPressed: _isWorking ? null : _handleSetPower,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.indigo,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: const Text("ثبت (Set)"),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton(
                  onPressed: _isWorking ? null : _handleGetPower,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.indigo,
                    side: const BorderSide(color: Colors.indigo),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: const Text("دریافت (Get)"),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ویجت هدر (بدون تغییر عمده)
  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Text(
            "SAARVIN READER SETTING",
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
          TextButton.icon(
            onPressed: () {
              // هنگام خروج حتما اسکن متوقف شود
              widget.sdkClient.stopInventory();
              widget.sdkClient.transport.close();
              Navigator.of(
                context,
              ).pushNamedAndRemoveUntil('/', (route) => false);
            },
            style: TextButton.styleFrom(
              foregroundColor: Colors.redAccent,
              backgroundColor: Colors.red.shade50,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            icon: const Icon(Icons.logout, size: 18),
            label: const Text(
              "خروج",
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
            ),
          ),
        ],
      ),
    );
  }
}
