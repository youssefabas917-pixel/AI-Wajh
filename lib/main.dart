// AIWajh 3.0.0 - نسخة ملف واحد
// انسخ الملف ده في lib/main.dart

import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/material.dart';
import 'package:local_auth/local_auth.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

// ===== models.dart =====
/// نماذج البيانات. كل الفلوس محفوظة بالقروش (int) عشان مفيش أخطاء تقريب.

class Worker {
  final int? id;
  final String name;
  final String phone;

  /// سعر اليوم بالقروش. 350 جنيه = 35000
  final int dailyRatePiastres;
  final bool active;

  const Worker({
    this.id,
    required this.name,
    required this.dailyRatePiastres,
    this.phone = '',
    this.active = true,
  });

  double get dailyRate => dailyRatePiastres / 100;

  Worker copyWith({
    int? id,
    String? name,
    String? phone,
    int? dailyRatePiastres,
    bool? active,
  }) =>
      Worker(
        id: id ?? this.id,
        name: name ?? this.name,
        phone: phone ?? this.phone,
        dailyRatePiastres: dailyRatePiastres ?? this.dailyRatePiastres,
        active: active ?? this.active,
      );

  Map<String, Object?> toMap() => {
        'name': name,
        'phone': phone,
        'daily_rate': dailyRatePiastres,
        'active': active ? 1 : 0,
      };

  factory Worker.fromMap(Map<String, Object?> m) => Worker(
        id: m['id'] as int?,
        name: (m['name'] as String?) ?? '',
        phone: (m['phone'] as String?) ?? '',
        dailyRatePiastres: (m['daily_rate'] as int?) ?? 0,
        active: ((m['active'] as int?) ?? 1) == 1,
      );
}

class AttendanceRecord {
  final int? id;
  final int workerId;
  final DateTime day;

  /// 1 = يوم كامل، 0.5 = نص يوم، 0 = غايب (بيتمسح من الجدول)
  final double units;
  final String note;

  const AttendanceRecord({
    this.id,
    required this.workerId,
    required this.day,
    this.units = 1,
    this.note = '',
  });

  /// مفتاح التاريخ في الداتابيز: YYYY-MM-DD
  static String dateKey(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

  static DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);
}

/// إجمالي عامل في شهر
class WorkerMonth {
  final Worker worker;
  final double units;

  const WorkerMonth(this.worker, this.units);

  int get amountPiastres => (worker.dailyRatePiastres * units).round();
}

// ===== db.dart =====
/// كل التعامل مع الداتابيز هنا. مفيش بيانات في الذاكرة.
class AppDb {
  AppDb._();
  static final AppDb instance = AppDb._();

  Database? _db;

  Future<Database> get database async => _db ??= await _open();

  Future<Database> _open() async {
    final dir = await getDatabasesPath();
    return openDatabase(
      p.join(dir, 'aiwajh.db'),
      version: 1,
      onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE workers (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL,
            phone TEXT NOT NULL DEFAULT '',
            daily_rate INTEGER NOT NULL,
            active INTEGER NOT NULL DEFAULT 1
          )
        ''');
        await db.execute('''
          CREATE TABLE attendance (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            worker_id INTEGER NOT NULL,
            day TEXT NOT NULL,
            units REAL NOT NULL DEFAULT 1,
            note TEXT NOT NULL DEFAULT '',
            FOREIGN KEY (worker_id) REFERENCES workers (id) ON DELETE CASCADE,
            UNIQUE (worker_id, day)
          )
        ''');
        await db.execute('CREATE INDEX idx_attendance_day ON attendance (day)');
      },
    );
  }

  Future<List<Worker>> workers() async {
    final db = await database;
    final rows =
        await db.query('workers', where: 'active = 1', orderBy: 'name COLLATE NOCASE');
    return rows.map(Worker.fromMap).toList();
  }

  Future<int> saveWorker(Worker w) async {
    final db = await database;
    if (w.id == null) return db.insert('workers', w.toMap());
    await db.update('workers', w.toMap(), where: 'id = ?', whereArgs: [w.id]);
    return w.id!;
  }

  Future<void> deleteWorker(int id) async {
    final db = await database;
    await db.delete('workers', where: 'id = ?', whereArgs: [id]);
  }

  /// حضور يوم واحد: workerId -> عدد الأيام
  Future<Map<int, double>> attendanceOn(DateTime day) async {
    final db = await database;
    final rows = await db.query('attendance',
        where: 'day = ?', whereArgs: [AttendanceRecord.dateKey(day)]);
    return {
      for (final r in rows) r['worker_id'] as int: (r['units'] as num).toDouble(),
    };
  }

  Future<void> setAttendance(int workerId, DateTime day, double units) async {
    final db = await database;
    final key = AttendanceRecord.dateKey(day);
    if (units <= 0) {
      await db.delete('attendance',
          where: 'worker_id = ? AND day = ?', whereArgs: [workerId, key]);
      return;
    }
    await db.insert(
      'attendance',
      {'worker_id': workerId, 'day': key, 'units': units},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// إجمالي الشهر لكل عامل
  Future<List<WorkerMonth>> monthTotals(int year, int month) async {
    final db = await database;
    final from = AttendanceRecord.dateKey(DateTime(year, month, 1));
    final to = AttendanceRecord.dateKey(DateTime(year, month + 1, 1));
    final rows = await db.rawQuery('''
      SELECT w.id, w.name, w.phone, w.daily_rate, w.active,
             COALESCE(SUM(a.units), 0) AS units
      FROM workers w
      LEFT JOIN attendance a
        ON a.worker_id = w.id AND a.day >= ? AND a.day < ?
      WHERE w.active = 1
      GROUP BY w.id
      ORDER BY w.name COLLATE NOCASE
    ''', [from, to]);
    return rows
        .map((r) => WorkerMonth(Worker.fromMap(r), (r['units'] as num).toDouble()))
        .toList();
  }

  Future<void> clearAll() async {
    final db = await database;
    await db.delete('attendance');
    await db.delete('workers');
  }
}

// ===== settings.dart =====
/// إعدادات بسيطة محفوظة على الجهاز (العملة).
class Settings extends ChangeNotifier {
  Settings._();
  static final Settings instance = Settings._();

  static const currencies = <String>['ج.م', 'ر.س', 'د.إ', 'د.ك', r'$'];

  String _currency = 'ج.م';
  String get currency => _currency;

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    _currency = prefs.getString('currency') ?? 'ج.م';
    notifyListeners();
  }

  Future<void> setCurrency(String value) async {
    if (_currency == value) return;
    _currency = value;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('currency', value);
  }

  /// 210050 قرش -> "2,100.50 ج.م"
  String money(int piastres) {
    final negative = piastres < 0;
    final abs = piastres.abs();
    final whole = (abs ~/ 100).toString();
    final cents = (abs % 100).toString().padLeft(2, '0');
    final grouped =
        whole.replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+$)'), (m) => '${m[1]},');
    return '${negative ? '-' : ''}$grouped.$cents $_currency';
  }
}

// ===== screens/login_screen.dart =====
/// الدخول بقى ببصمة الموبايل الحقيقية (Face ID / بصمة الإصبع)
/// بدل الزرار الوهمي اللي كان بيقلب bool وخلاص.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _nameCtrl = TextEditingController();
  final _auth = LocalAuthentication();

  bool _busy = false;
  bool _biometrics = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _checkBiometrics();
  }

  Future<void> _checkBiometrics() async {
    var ok = false;
    try {
      ok = await _auth.isDeviceSupported() && await _auth.canCheckBiometrics;
    } catch (_) {
      ok = false;
    }
    if (mounted) setState(() => _biometrics = ok);
  }

  Future<void> _enterWithBiometrics() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final ok = await _auth.authenticate(
        localizedReason: 'افتح AIWajh ببصمة الموبايل',
        options: const AuthenticationOptions(
          biometricOnly: true,
          stickyAuth: true,
        ),
      );
      if (!mounted) return;
      if (ok) {
        _go();
      } else {
        setState(() => _error = 'البصمة ماتطابقتش. جرب تاني.');
      }
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'مش قادر أستخدم بصمة الجهاز. استخدم الدخول كضيف.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _go() {
    final name = _nameCtrl.text.trim();
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => HomeScreen(
          userName: name.isEmpty ? 'صاحب العمل' : name,
          method: _biometrics ? 'بصمة الموبايل' : 'ضيف',
        ),
      ),
    );
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 24),
              const Text('AIWajh',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 42, fontWeight: FontWeight.bold, color: kGold)),
              const Text('الوجه الذكي',
                  textAlign: TextAlign.center, style: TextStyle(fontSize: 20)),
              const SizedBox(height: 4),
              const Text('حاسبة أجور العمال بالحضور اليومي',
                  textAlign: TextAlign.center, style: TextStyle(color: Colors.white54)),
              const SizedBox(height: 28),
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: kCard,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: kGold),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Icon(Icons.fingerprint, size: 72, color: kGreen),
                    const SizedBox(height: 8),
                    Text(
                      _biometrics
                          ? 'الجهاز بيدعم البصمة. دوس تحت وهيسألك عن بصمتك.'
                          : 'الجهاز مش بيدعم البصمة، تقدر تدخل كضيف.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.white70),
                    ),
                    const SizedBox(height: 14),
                    FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: kGreen,
                        foregroundColor: Colors.black,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      onPressed: _busy || !_biometrics ? null : _enterWithBiometrics,
                      icon: _busy
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.lock_open),
                      label: Text(_busy ? 'بيتحقق...' : 'دخول ببصمة الموبايل'),
                    ),
                  ],
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 10),
                Text(_error!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.redAccent)),
              ],
              const SizedBox(height: 20),
              TextField(
                controller: _nameCtrl,
                textInputAction: TextInputAction.done,
                decoration: const InputDecoration(
                  labelText: 'اسمك',
                  prefixIcon: Icon(Icons.person),
                ),
              ),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: _go,
                child: const Text('الدخول كضيف'),
              ),
              const SizedBox(height: 24),
              const Text(
                'الدخول بجوجل وفيسبوك اتشال مؤقتاً لحد ما يتربطوا بـ Firebase Auth حقيقي.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white38, fontSize: 12),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ===== screens/home_screen.dart =====
class HomeScreen extends StatefulWidget {
  final String userName;
  final String method;

  const HomeScreen({super.key, required this.userName, required this.method});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _index = 0;

  /// بيتزود مع أي تعديل، والتابات بتعيد التحميل لما يتغير
  int _version = 0;

  void _bump() => setState(() => _version++);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: kCard,
        title: const Text('AIWajh'),
        actions: [
          IconButton(
            tooltip: 'خروج',
            icon: const Icon(Icons.logout),
            onPressed: () => Navigator.of(context).pushReplacement(
              MaterialPageRoute(builder: (_) => const LoginScreen()),
            ),
          ),
        ],
      ),
      body: IndexedStack(
        index: _index,
        children: [
          WorkersTab(version: _version, onChanged: _bump),
          AttendanceTab(version: _version, onChanged: _bump),
          SummaryTab(version: _version),
          SettingsTab(userName: widget.userName, method: widget.method, onChanged: _bump),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        backgroundColor: kCard,
        indicatorColor: kGold.withOpacity(0.2),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.people), label: 'العمال'),
          NavigationDestination(icon: Icon(Icons.event_available), label: 'الحضور'),
          NavigationDestination(icon: Icon(Icons.calculate), label: 'الحساب'),
          NavigationDestination(icon: Icon(Icons.settings), label: 'إعدادات'),
        ],
      ),
    );
  }
}

// ===== screens/workers_tab.dart =====
class WorkersTab extends StatefulWidget {
  final int version;
  final VoidCallback onChanged;

  const WorkersTab({super.key, required this.version, required this.onChanged});

  @override
  State<WorkersTab> createState() => _WorkersTabState();
}

class _WorkersTabState extends State<WorkersTab> {
  List<Worker> _workers = const [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant WorkersTab old) {
    super.didUpdateWidget(old);
    if (old.version != widget.version) _load();
  }

  Future<void> _load() async {
    final list = await AppDb.instance.workers();
    if (!mounted) return;
    setState(() {
      _workers = list;
      _loading = false;
    });
  }

  Future<void> _edit([Worker? existing]) async {
    final result = await showDialog<Worker>(
      context: context,
      builder: (_) => _WorkerDialog(existing: existing),
    );
    if (result == null) return;
    await AppDb.instance.saveWorker(result);
    widget.onChanged();
    await _load();
  }

  Future<void> _delete(Worker w) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('مسح العامل'),
        content: Text('هتمسح "${w.name}" وكل سجل حضوره. مش هينفع ترجع.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('إلغاء')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('امسح'),
          ),
        ],
      ),
    );
    if (ok != true || w.id == null) return;
    await AppDb.instance.deleteWorker(w.id!);
    widget.onChanged();
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());

    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: kGreen,
        foregroundColor: Colors.black,
        onPressed: () => _edit(),
        icon: const Icon(Icons.add),
        label: const Text('عامل جديد'),
      ),
      body: _workers.isEmpty
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(32),
                child: Text(
                  'لسه مفيش عمال.\nدوس "عامل جديد" وابدأ باسم العامل وسعر يومه.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white54, height: 1.6),
                ),
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 90),
              itemCount: _workers.length,
              itemBuilder: (_, i) {
                final w = _workers[i];
                return Card(
                  color: kCard,
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: kGold,
                      child: Text(
                        w.name.isEmpty ? '؟' : w.name.substring(0, 1),
                        style: const TextStyle(
                            color: Colors.black, fontWeight: FontWeight.bold),
                      ),
                    ),
                    title: Text(w.name),
                    subtitle: Text(
                      '${Settings.instance.money(w.dailyRatePiastres)} / اليوم'
                      '${w.phone.isEmpty ? '' : '\n${w.phone}'}',
                    ),
                    isThreeLine: w.phone.isNotEmpty,
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          tooltip: 'تعديل',
                          icon: const Icon(Icons.edit, color: kGold),
                          onPressed: () => _edit(w),
                        ),
                        IconButton(
                          tooltip: 'مسح',
                          icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
                          onPressed: () => _delete(w),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}

class _WorkerDialog extends StatefulWidget {
  final Worker? existing;
  const _WorkerDialog({this.existing});

  @override
  State<_WorkerDialog> createState() => _WorkerDialogState();
}

class _WorkerDialogState extends State<_WorkerDialog> {
  late final TextEditingController _name;
  late final TextEditingController _rate;
  late final TextEditingController _phone;
  String? _error;

  @override
  void initState() {
    super.initState();
    final w = widget.existing;
    _name = TextEditingController(text: w?.name ?? '');
    _rate = TextEditingController(
        text: w == null ? '' : w.dailyRate.toStringAsFixed(2).replaceAll(RegExp(r'\.00$'), ''));
    _phone = TextEditingController(text: w?.phone ?? '');
  }

  @override
  void dispose() {
    _name.dispose();
    _rate.dispose();
    _phone.dispose();
    super.dispose();
  }

  void _save() {
    final name = _name.text.trim();
    final rate = double.tryParse(_rate.text.trim().replaceAll(',', '.'));
    if (name.isEmpty) {
      setState(() => _error = 'اكتب اسم العامل');
      return;
    }
    if (rate == null || rate <= 0) {
      setState(() => _error = 'سعر اليوم لازم يكون رقم أكبر من صفر');
      return;
    }
    if (rate > 100000) {
      setState(() => _error = 'السعر ده كبير أوي، راجع الرقم');
      return;
    }
    final piastres = (rate * 100).round();
    Navigator.pop(
      context,
      (widget.existing ??
              Worker(name: name, dailyRatePiastres: piastres))
          .copyWith(name: name, dailyRatePiastres: piastres, phone: _phone.text.trim()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.existing == null ? 'عامل جديد' : 'تعديل العامل'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _name,
              autofocus: true,
              decoration: const InputDecoration(labelText: 'اسم العامل'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _rate,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))],
              decoration: const InputDecoration(labelText: 'سعر اليوم'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _phone,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(labelText: 'تليفون (اختياري)'),
            ),
            if (_error != null) ...[
              const SizedBox(height: 10),
              Text(_error!, style: const TextStyle(color: Colors.redAccent)),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('إلغاء')),
        FilledButton(onPressed: _save, child: const Text('حفظ')),
      ],
    );
  }
}

// ===== screens/attendance_tab.dart =====
/// تسجيل حضور يوم بيوم. ده قلب التطبيق.
class AttendanceTab extends StatefulWidget {
  final int version;
  final VoidCallback onChanged;

  const AttendanceTab({super.key, required this.version, required this.onChanged});

  @override
  State<AttendanceTab> createState() => _AttendanceTabState();
}

class _AttendanceTabState extends State<AttendanceTab> {
  static const _months = [
    'يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو',
    'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر',
  ];

  DateTime _day = AttendanceRecord.dateOnly(DateTime.now());
  List<Worker> _workers = const [];
  Map<int, double> _marks = const {};
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant AttendanceTab old) {
    super.didUpdateWidget(old);
    if (old.version != widget.version) _load();
  }

  Future<void> _load() async {
    final workers = await AppDb.instance.workers();
    final marks = await AppDb.instance.attendanceOn(_day);
    if (!mounted) return;
    setState(() {
      _workers = workers;
      _marks = marks;
      _loading = false;
    });
  }

  Future<void> _set(Worker w, double units) async {
    if (w.id == null) return;
    await AppDb.instance.setAttendance(w.id!, _day, units);
    widget.onChanged();
    await _load();
  }

  void _shiftDay(int delta) {
    setState(() {
      _day = _day.add(Duration(days: delta));
      _loading = true;
    });
    _load();
  }

  Future<void> _pickDay() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _day,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked == null) return;
    setState(() {
      _day = AttendanceRecord.dateOnly(picked);
      _loading = true;
    });
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final totalUnits = _marks.values.fold<double>(0, (a, b) => a + b);
    final totalPiastres = _workers.fold<int>(
      0,
      (sum, w) => sum + (w.dailyRatePiastres * (_marks[w.id] ?? 0)).round(),
    );

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Column(
        children: [
          Container(
            color: kCard,
            padding: const EdgeInsets.fromLTRB(8, 8, 8, 12),
            child: Column(
              children: [
                Row(
                  children: [
                    IconButton(
                      onPressed: () => _shiftDay(-1),
                      icon: const Icon(Icons.chevron_right),
                      tooltip: 'اليوم اللي فات',
                    ),
                    Expanded(
                      child: InkWell(
                        onTap: _pickDay,
                        child: Column(
                          children: [
                            Text(
                              '${_day.day} ${_months[_day.month - 1]} ${_day.year}',
                              style: const TextStyle(
                                  fontSize: 17, fontWeight: FontWeight.bold),
                            ),
                            Text(
                              _isToday(_day) ? 'النهاردة' : 'دوس تختار تاريخ',
                              style: const TextStyle(fontSize: 12, color: Colors.white54),
                            ),
                          ],
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => _shiftDay(1),
                      icon: const Icon(Icons.chevron_left),
                      tooltip: 'اليوم اللي بعده',
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'حاضر: ${_fmtUnits(totalUnits)} يوم  •  ${Settings.instance.money(totalPiastres)}',
                  style: const TextStyle(color: kGreenSoft, fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _workers.isEmpty
                    ? const Center(
                        child: Padding(
                          padding: EdgeInsets.all(32),
                          child: Text('ضيف عمال الأول من تاب "العمال".',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: Colors.white54)),
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.all(12),
                        itemCount: _workers.length,
                        itemBuilder: (_, i) {
                          final w = _workers[i];
                          final units = _marks[w.id] ?? 0;
                          return Card(
                            color: kCard,
                            margin: const EdgeInsets.only(bottom: 8),
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(w.name,
                                            style: const TextStyle(
                                                fontSize: 16, fontWeight: FontWeight.bold)),
                                      ),
                                      Text(
                                        Settings.instance.money(
                                            (w.dailyRatePiastres * units).round()),
                                        style: const TextStyle(color: kGreenSoft),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  SegmentedButton<double>(
                                    showSelectedIcon: false,
                                    style: SegmentedButton.styleFrom(
                                      visualDensity: VisualDensity.compact,
                                    ),
                                    segments: const [
                                      ButtonSegment(value: 0, label: Text('غايب')),
                                      ButtonSegment(value: 0.5, label: Text('نص يوم')),
                                      ButtonSegment(value: 1, label: Text('يوم كامل')),
                                    ],
                                    selected: {units},
                                    emptySelectionAllowed: false,
                                    onSelectionChanged: (s) => _set(w, s.first),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }

  static bool _isToday(DateTime d) {
    final n = DateTime.now();
    return d.year == n.year && d.month == n.month && d.day == n.day;
  }

  static String _fmtUnits(double u) =>
      u == u.roundToDouble() ? u.toStringAsFixed(0) : u.toStringAsFixed(1);
}

// ===== screens/summary_tab.dart =====
/// حساب الشهر: أيام كل عامل والمستحق له.
class SummaryTab extends StatefulWidget {
  final int version;
  const SummaryTab({super.key, required this.version});

  @override
  State<SummaryTab> createState() => _SummaryTabState();
}

class _SummaryTabState extends State<SummaryTab> {
  static const _months = [
    'يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو',
    'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر',
  ];

  late DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);
  List<WorkerMonth> _rows = const [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant SummaryTab old) {
    super.didUpdateWidget(old);
    if (old.version != widget.version) _load();
  }

  Future<void> _load() async {
    final rows = await AppDb.instance.monthTotals(_month.year, _month.month);
    if (!mounted) return;
    setState(() {
      _rows = rows;
      _loading = false;
    });
  }

  void _shiftMonth(int delta) {
    setState(() {
      _month = DateTime(_month.year, _month.month + delta);
      _loading = true;
    });
    _load();
  }

  int get _grand => _rows.fold<int>(0, (a, r) => a + r.amountPiastres);
  double get _totalUnits => _rows.fold<double>(0, (a, r) => a + r.units);

  Future<void> _share() async {
    final buffer = StringBuffer()
      ..writeln('كشف أجور ${_months[_month.month - 1]} ${_month.year}')
      ..writeln('------------------------------');
    for (final r in _rows) {
      buffer.writeln(
          '${r.worker.name}: ${_fmtUnits(r.units)} يوم × '
          '${Settings.instance.money(r.worker.dailyRatePiastres)} = '
          '${Settings.instance.money(r.amountPiastres)}');
    }
    buffer
      ..writeln('------------------------------')
      ..writeln('إجمالي الأيام: ${_fmtUnits(_totalUnits)}')
      ..writeln('الإجمالي المستحق: ${Settings.instance.money(_grand)}');
    await Share.share(buffer.toString(), subject: 'كشف أجور');
  }

  static String _fmtUnits(double u) =>
      u == u.roundToDouble() ? u.toStringAsFixed(0) : u.toStringAsFixed(1);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: _rows.isEmpty
          ? null
          : FloatingActionButton.extended(
              backgroundColor: kGold,
              foregroundColor: Colors.black,
              onPressed: _share,
              icon: const Icon(Icons.ios_share),
              label: const Text('شير الكشف'),
            ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            color: kCard,
            padding: const EdgeInsets.fromLTRB(8, 8, 8, 16),
            child: Column(
              children: [
                Row(
                  children: [
                    IconButton(
                      onPressed: () => _shiftMonth(-1),
                      icon: const Icon(Icons.chevron_right),
                    ),
                    Expanded(
                      child: Text(
                        '${_months[_month.month - 1]} ${_month.year}',
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                      ),
                    ),
                    IconButton(
                      onPressed: () => _shiftMonth(1),
                      icon: const Icon(Icons.chevron_left),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                const Text('الإجمالي المستحق',
                    style: TextStyle(color: Colors.white54, fontSize: 13)),
                Text(
                  Settings.instance.money(_grand),
                  style: const TextStyle(
                      fontSize: 32, fontWeight: FontWeight.bold, color: kGreenSoft),
                ),
                Text(
                  '${_rows.where((r) => r.units > 0).length} عامل  •  '
                  '${_fmtUnits(_totalUnits)} يوم',
                  style: const TextStyle(color: Colors.white54, fontSize: 13),
                ),
              ],
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _rows.isEmpty
                    ? const Center(
                        child: Text('مفيش عمال لسه.',
                            style: TextStyle(color: Colors.white54)),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(12, 12, 12, 90),
                        itemCount: _rows.length,
                        itemBuilder: (_, i) {
                          final r = _rows[i];
                          final active = r.units > 0;
                          return Card(
                            color: kCard,
                            margin: const EdgeInsets.only(bottom: 8),
                            child: ListTile(
                              leading: CircleAvatar(
                                backgroundColor:
                                    active ? kGold : Colors.white12,
                                child: Text(
                                  r.worker.name.isEmpty
                                      ? '؟'
                                      : r.worker.name.substring(0, 1),
                                  style: TextStyle(
                                    color: active ? Colors.black : Colors.white54,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              title: Text(r.worker.name),
                              subtitle: Text(
                                  '${_fmtUnits(r.units)} يوم × ${Settings.instance.money(r.worker.dailyRatePiastres)}'),
                              trailing: Text(
                                Settings.instance.money(r.amountPiastres),
                                style: TextStyle(
                                  color: active ? kGreenSoft : Colors.white38,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}

// ===== screens/settings_tab.dart =====
class SettingsTab extends StatelessWidget {
  final String userName;
  final String method;
  final VoidCallback onChanged;

  const SettingsTab({
    super.key,
    required this.userName,
    required this.method,
    required this.onChanged,
  });

  Future<void> _clear(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('مسح كل البيانات'),
        content: const Text(
            'هتمسح كل العمال وكل سجلات الحضور. الخطوة دي مش بترجع. متأكد؟'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('إلغاء')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('امسح الكل'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await AppDb.instance.clearAll();
    onChanged();
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('اتمسح كله')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text('الإعدادات',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
        const SizedBox(height: 12),
        Card(
          color: kCard,
          child: Column(
            children: [
              ListTile(
                leading: const Icon(Icons.person, color: kGold),
                title: const Text('المستخدم'),
                subtitle: Text('$userName - $method'),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.payments, color: kGold),
                title: const Text('العملة'),
                trailing: DropdownButton<String>(
                  value: Settings.instance.currency,
                  dropdownColor: kCard,
                  items: [
                    for (final c in Settings.currencies)
                      DropdownMenuItem(value: c, child: Text(c)),
                  ],
                  onChanged: (v) {
                    if (v != null) Settings.instance.setCurrency(v);
                  },
                ),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.info_outline, color: kGold),
                title: const Text('الإصدار'),
                subtitle: const Text('AIWajh 3.0.0'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        FilledButton.icon(
          style: FilledButton.styleFrom(
            backgroundColor: Colors.red,
            padding: const EdgeInsets.symmetric(vertical: 14),
          ),
          onPressed: () => _clear(context),
          icon: const Icon(Icons.delete_forever),
          label: const Text('مسح كل البيانات'),
        ),
        const SizedBox(height: 24),
        const Text(
          'البيانات محفوظة على الجهاز في قاعدة بيانات SQLite. '
          'مفيش حاجة بتتبعت لأي سيرفر.',
          style: TextStyle(color: Colors.white38, fontSize: 12, height: 1.6),
        ),
      ],
    );
  }
}

// ===== main.dart =====
const kGreen = Color(0xFF00C853);
const kGreenSoft = Color(0xFF00E676);
const kGold = Color(0xFFFFC107);
const kNavy = Color(0xFF0A1633);
const kCard = Color(0xFF12244D);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Settings.instance.load();
  runApp(const AIWajhApp());
}

class AIWajhApp extends StatelessWidget {
  const AIWajhApp({super.key});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Settings.instance,
      builder: (context, _) => MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'AIWajh',
        locale: const Locale('ar'),
        supportedLocales: const [Locale('ar'), Locale('en')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        theme: ThemeData(
          brightness: Brightness.dark,
          useMaterial3: true,
          scaffoldBackgroundColor: kNavy,
          colorScheme: ColorScheme.fromSeed(
            seedColor: kGreen,
            brightness: Brightness.dark,
          ),
          inputDecorationTheme: const InputDecorationTheme(
            border: OutlineInputBorder(),
            filled: true,
          ),
        ),
        home: const LoginScreen(),
      ),
    );
  }
}