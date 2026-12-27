// AIWajh 4.0 - نسخة بتشتغل على pubspec بتاعك زي ما هو
// dependencies: flutter + shared_preferences بس.
// انسخ الملف ده كله في lib/main.dart
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

const kGreen = Color(0xFF00C853);
const kGreenSoft = Color(0xFF00E676);
const kGold = Color(0xFFFFC107);
const kNavy = Color(0xFF0A1633);
const kCard = Color(0xFF12244D);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Store.i.load();
  runApp(const AIWajhApp());
}

String dateKey(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-'
    '${d.month.toString().padLeft(2, '0')}-'
    '${d.day.toString().padLeft(2, '0')}';

DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

const kMonths = [
  'يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو',
  'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر',
];

// ======================= الموديل =======================

class Worker {
  int id;
  String name;
  String phone;

  /// سعر اليوم بالقروش. 350 جنيه = 35000
  int rate;

  Worker({
    required this.id,
    required this.name,
    required this.rate,
    this.phone = '',
  });

  Map<String, dynamic> toMap() =>
      {'id': id, 'name': name, 'phone': phone, 'rate': rate};

  factory Worker.fromMap(Map<String, dynamic> m) => Worker(
        id: (m['id'] as num).toInt(),
        name: (m['name'] as String?) ?? '',
        phone: (m['phone'] as String?) ?? '',
        rate: (m['rate'] as num?)?.toInt() ?? 0,
      );
}

// ======================= التخزين =======================

/// كل حاجة محفوظة في shared_preferences كـ JSON.
class Store {
  Store._();
  static final Store i = Store._();

  SharedPreferences? _p;
  List<Worker> workers = [];

  /// workerId -> (تاريخ -> عدد الأيام)
  Map<int, Map<String, double>> attendance = {};

  String currency = 'ج.م';

  Future<void> load() async {
    _p = await SharedPreferences.getInstance();
    currency = _p!.getString('currency') ?? 'ج.م';

    final rawW = _p!.getString('workers');
    if (rawW != null && rawW.isNotEmpty) {
      try {
        final list = jsonDecode(rawW) as List;
        workers = list
            .map((e) => Worker.fromMap(Map<String, dynamic>.from(e as Map)))
            .toList();
      } catch (_) {
        workers = [];
      }
    }

    final rawA = _p!.getString('attendance');
    if (rawA != null && rawA.isNotEmpty) {
      try {
        final m = jsonDecode(rawA) as Map;
        attendance = {};
        m.forEach((k, v) {
          final inner = <String, double>{};
          (v as Map).forEach((dk, uv) {
            inner[dk.toString()] = (uv as num).toDouble();
          });
          attendance[int.parse(k.toString())] = inner;
        });
      } catch (_) {
        attendance = {};
      }
    }
  }

  Future<void> _saveWorkers() async {
    await _p!.setString(
        'workers', jsonEncode(workers.map((w) => w.toMap()).toList()));
  }

  Future<void> _saveAttendance() async {
    // مفاتيح الـ Map في Dart أرقام، و JSON محتاج مفاتيح نصية.
    final out = <String, dynamic>{};
    attendance.forEach((id, days) => out['$id'] = days);
    await _p!.setString('attendance', jsonEncode(out));
  }

  int _nextId() {
    var max = 0;
    for (final w in workers) {
      if (w.id > max) max = w.id;
    }
    return max + 1;
  }

  Future<void> addWorker(String name, String phone, int rate) async {
    workers.add(Worker(id: _nextId(), name: name, phone: phone, rate: rate));
    await _saveWorkers();
  }

  Future<void> updateWorker(Worker w) async {
    final i = workers.indexWhere((e) => e.id == w.id);
    if (i >= 0) workers[i] = w;
    await _saveWorkers();
  }

  Future<void> deleteWorker(int id) async {
    workers.removeWhere((w) => w.id == id);
    attendance.remove(id);
    await _saveWorkers();
    await _saveAttendance();
  }

  double unitsOn(int workerId, String key) => attendance[workerId]?[key] ?? 0;

  Future<void> setUnits(int workerId, String key, double units) async {
    final inner = attendance.putIfAbsent(workerId, () => <String, double>{});
    if (units <= 0) {
      inner.remove(key);
      if (inner.isEmpty) attendance.remove(workerId);
    } else {
      inner[key] = units;
    }
    await _saveAttendance();
  }

  /// مجموع أيام عامل في شهر معين
  double monthUnits(int workerId, int year, int month) {
    final inner = attendance[workerId];
    if (inner == null) return 0;
    final prefix = '${year.toString().padLeft(4, '0')}-'
        '${month.toString().padLeft(2, '0')}-';
    var total = 0.0;
    inner.forEach((k, v) {
      if (k.startsWith(prefix)) total += v;
    });
    return total;
  }

  int monthAmount(int workerId, int year, int month) {
    final w = workers.firstWhere((e) => e.id == workerId,
        orElse: () => Worker(id: workerId, name: '', rate: 0));
    return (w.rate * monthUnits(workerId, year, month)).round();
  }

  int get monthGrand {
    final now = DateTime.now();
    var total = 0;
    for (final w in workers) {
      total += monthAmount(w.id, now.year, now.month);
    }
    return total;
  }

  Future<void> setCurrency(String value) async {
    currency = value;
    await _p!.setString('currency', value);
  }

  Future<void> clearAll() async {
    workers = [];
    attendance = {};
    await _saveWorkers();
    await _saveAttendance();
  }

  /// 210050 قرش -> "2,100.50 ج.م"
  String money(int piastres) {
    final negative = piastres < 0;
    final abs = piastres.abs();
    final whole = (abs ~/ 100).toString();
    final cents = (abs % 100).toString().padLeft(2, '0');
    final grouped = whole.replaceAllMapped(
        RegExp(r'(\d)(?=(\d{3})+$)'), (m) => '${m[1]},');
    return '${negative ? '-' : ''}$grouped.$cents $currency';
  }

  String units(double u) =>
      u == u.roundToDouble() ? u.toStringAsFixed(0) : u.toStringAsFixed(1);
}

// ======================= التطبيق =======================

class AIWajhApp extends StatelessWidget {
  const AIWajhApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'AIWajh',
      theme: ThemeData(
        brightness: Brightness.dark,
        useMaterial3: true,
        scaffoldBackgroundColor: kNavy,
        colorScheme: ColorScheme.fromSeed(
          seedColor: kGreen,
          brightness: Brightness.dark,
        ),
      ),
      home: const LoginScreen(),
    );
  }
}

// ======================= الدخول =======================

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _nameCtrl = TextEditingController();

  void _go() {
    final name = _nameCtrl.text.trim();
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => HomeScreen(userName: name.isEmpty ? 'صاحب العمل' : name),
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
              const SizedBox(height: 32),
              const Text('👷‍♂️', textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 64)),
              const Text('AIWajh',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      fontSize: 40,
                      fontWeight: FontWeight.bold,
                      color: kGold)),
              const Text('الوجه الذكي', textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 20)),
              const SizedBox(height: 6),
              const Text('حاسبة أجور العمال بالحضور اليومي',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white54)),
              const SizedBox(height: 32),
              TextField(
                controller: _nameCtrl,
                textInputAction: TextInputAction.done,
                decoration: const InputDecoration(
                  labelText: 'اسمك',
                  prefixIcon: Icon(Icons.person),
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: kGreen,
                  foregroundColor: Colors.black,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                onPressed: _go,
                icon: const Icon(Icons.login),
                label: const Text('دخول'),
              ),
              const SizedBox(height: 24),
              const Text(
                'بياناتك محفوظة على الجهاز بس.',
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

// ======================= الرئيسية =======================

class HomeScreen extends StatefulWidget {
  final String userName;
  const HomeScreen({super.key, required this.userName});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _index = 0;
  int _version = 0;

  void _bump() => setState(() => _version++);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: kCard,
        title: const Text('👷‍♂️ AIWajh'),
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
          SettingsTab(userName: widget.userName, onChanged: _bump),
        ],
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _index,
        onTap: (i) => setState(() => _index = i),
        backgroundColor: kCard,
        selectedItemColor: kGold,
        unselectedItemColor: Colors.grey,
        type: BottomNavigationBarType.fixed,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.people), label: 'العمال'),
          BottomNavigationBarItem(
              icon: Icon(Icons.event_available), label: 'الحضور'),
          BottomNavigationBarItem(
              icon: Icon(Icons.calculate), label: 'الحساب'),
          BottomNavigationBarItem(
              icon: Icon(Icons.settings), label: 'إعدادات'),
        ],
      ),
    );
  }
}

// ======================= تاب العمال =======================

class WorkersTab extends StatefulWidget {
  final int version;
  final VoidCallback onChanged;
  const WorkersTab({super.key, required this.version, required this.onChanged});

  @override
  State<WorkersTab> createState() => _WorkersTabState();
}

class _WorkersTabState extends State<WorkersTab> {
  final _search = TextEditingController();

  @override
  void initState() {
    super.initState();
    _search.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _add() async {
    final w = await showDialog<Worker>(
      context: context,
      builder: (_) => const WorkerDialog(),
    );
    if (w == null) return;
    await Store.i.addWorker(w.name, w.phone, w.rate);
    widget.onChanged();
    setState(() {});
  }

  Future<void> _edit(Worker w) async {
    final result = await showDialog<Worker>(
      context: context,
      builder: (_) => WorkerDialog(existing: w),
    );
    if (result == null) return;
    await Store.i.updateWorker(result);
    widget.onChanged();
    setState(() {});
  }

  Future<void> _delete(Worker w) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('مسح العامل'),
        content: Text('هتمسح "${w.name}" وكل سجل حضوره. مش هينفع ترجع.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('إلغاء')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('امسح'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await Store.i.deleteWorker(w.id);
    widget.onChanged();
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final q = _search.text.trim();
    final list = Store.i.workers
        .where((w) => q.isEmpty || w.name.contains(q) || w.phone.contains(q))
        .toList();

    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: kGreen,
        foregroundColor: Colors.black,
        onPressed: _add,
        icon: const Icon(Icons.add),
        label: const Text('عامل جديد'),
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            color: kCard,
            padding: const EdgeInsets.all(14),
            child: Column(
              children: [
                const Text('إجمالي الشهر',
                    style: TextStyle(color: Colors.white54, fontSize: 13)),
                Text(
                  Store.i.money(Store.i.monthGrand),
                  style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: kGreenSoft),
                ),
                Text('${Store.i.workers.length} عامل',
                    style: const TextStyle(
                        color: Colors.white54, fontSize: 13)),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
            child: TextField(
              controller: _search,
              decoration: const InputDecoration(
                labelText: 'ابحث باسم العامل',
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(),
                isDense: true,
              ),
            ),
          ),
          Expanded(
            child: list.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(32),
                      child: Text(
                        Store.i.workers.isEmpty
                            ? 'لسه مفيش عمال.\nدوس "عامل جديد" وابدأ باسم العامل وسعر يومه.'
                            : 'مفيش عامل بالاسم ده.',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                            color: Colors.white54, height: 1.6),
                      ),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(12, 12, 12, 90),
                    itemCount: list.length,
                    itemBuilder: (_, i) {
                      final w = list[i];
                      return Card(
                        color: kCard,
                        margin: const EdgeInsets.only(bottom: 8),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: kGold,
                            child: Text(
                              w.name.isEmpty ? '؟' : w.name.substring(0, 1),
                              style: const TextStyle(
                                  color: Colors.black,
                                  fontWeight: FontWeight.bold),
                            ),
                          ),
                          title: Text(w.name),
                          subtitle: Text(
                            '${Store.i.money(w.rate)} / اليوم'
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
                                icon: const Icon(Icons.delete_outline,
                                    color: Colors.redAccent),
                                onPressed: () => _delete(w),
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
}

class WorkerDialog extends StatefulWidget {
  final Worker? existing;
  const WorkerDialog({super.key, this.existing});

  @override
  State<WorkerDialog> createState() => _WorkerDialogState();
}

class _WorkerDialogState extends State<WorkerDialog> {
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
        text: w == null
            ? ''
            : (w.rate / 100)
                .toStringAsFixed(2)
                .replaceAll(RegExp(r'\.00$'), ''));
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
    final base = widget.existing ??
        Worker(id: 0, name: name, rate: piastres);
    base.name = name;
    base.rate = piastres;
    base.phone = _phone.text.trim();
    Navigator.pop(context, base);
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
              decoration: const InputDecoration(
                labelText: 'اسم العامل',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _rate,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))
              ],
              decoration: const InputDecoration(
                labelText: 'سعر اليوم',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _phone,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                labelText: 'تليفون (اختياري)',
                border: OutlineInputBorder(),
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 10),
              Text(_error!, style: const TextStyle(color: Colors.redAccent)),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context), child: const Text('إلغاء')),
        FilledButton(onPressed: _save, child: const Text('حفظ')),
      ],
    );
  }
}

// ======================= تاب الحضور =======================

class AttendanceTab extends StatefulWidget {
  final int version;
  final VoidCallback onChanged;
  const AttendanceTab(
      {super.key, required this.version, required this.onChanged});

  @override
  State<AttendanceTab> createState() => _AttendanceTabState();
}

class _AttendanceTabState extends State<AttendanceTab> {
  DateTime _day = dateOnly(DateTime.now());

  Future<void> _set(Worker w, double units) async {
    await Store.i.setUnits(w.id, dateKey(_day), units);
    widget.onChanged();
    setState(() {});
  }

  void _shift(int delta) {
    setState(() => _day = _day.add(Duration(days: delta)));
  }

  Future<void> _pick() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _day,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked == null) return;
    setState(() => _day = dateOnly(picked));
  }

  bool get _isToday {
    final n = DateTime.now();
    return _day.year == n.year && _day.month == n.month && _day.day == n.day;
  }

  @override
  Widget build(BuildContext context) {
    final key = dateKey(_day);
    var totalUnits = 0.0;
    var totalPiastres = 0;
    for (final w in Store.i.workers) {
      final u = Store.i.unitsOn(w.id, key);
      totalUnits += u;
      totalPiastres += (w.rate * u).round();
    }

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Column(
        children: [
          Container(
            color: kCard,
            padding: const EdgeInsets.fromLTRB(8, 8, 8, 14),
            child: Column(
              children: [
                Row(
                  children: [
                    IconButton(
                      onPressed: () => _shift(-1),
                      icon: const Icon(Icons.chevron_right),
                      tooltip: 'اليوم اللي فات',
                    ),
                    Expanded(
                      child: InkWell(
                        onTap: _pick,
                        child: Column(
                          children: [
                            Text(
                              '${_day.day} ${kMonths[_day.month - 1]} ${_day.year}',
                              style: const TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.bold),
                            ),
                            Text(
                              _isToday ? 'النهاردة' : 'دوس تختار تاريخ',
                              style: const TextStyle(
                                  fontSize: 12, color: Colors.white54),
                            ),
                          ],
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => _shift(1),
                      icon: const Icon(Icons.chevron_left),
                      tooltip: 'اليوم اللي بعده',
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  'حاضر: ${Store.i.units(totalUnits)} يوم  •  ${Store.i.money(totalPiastres)}',
                  style: const TextStyle(
                      color: kGreenSoft, fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),
          Expanded(
            child: Store.i.workers.isEmpty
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
                    itemCount: Store.i.workers.length,
                    itemBuilder: (_, i) {
                      final w = Store.i.workers[i];
                      final units = Store.i.unitsOn(w.id, key);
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
                                            fontSize: 16,
                                            fontWeight: FontWeight.bold)),
                                  ),
                                  Text(
                                    Store.i.money((w.rate * units).round()),
                                    style: const TextStyle(color: kGreenSoft),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  _chip(w, units, 0, 'غايب'),
                                  const SizedBox(width: 8),
                                  _chip(w, units, 0.5, 'نص يوم'),
                                  const SizedBox(width: 8),
                                  _chip(w, units, 1, 'يوم كامل'),
                                ],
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

  Widget _chip(Worker w, double current, double value, String label) {
    final selected = current == value;
    return Expanded(
      child: GestureDetector(
        onTap: () => _set(w, value),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: selected ? kGreen : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
                color: selected ? kGreen : Colors.white24),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: selected ? Colors.black : Colors.white70,
              fontWeight: selected ? FontWeight.bold : FontWeight.normal,
              fontSize: 13,
            ),
          ),
        ),
      ),
    );
  }
}

// ======================= تاب الحساب =======================

class SummaryTab extends StatefulWidget {
  final int version;
  const SummaryTab({super.key, required this.version});

  @override
  State<SummaryTab> createState() => _SummaryTabState();
}

class _SummaryTabState extends State<SummaryTab> {
  late DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);

  void _shift(int delta) {
    setState(() => _month = DateTime(_month.year, _month.month + delta));
  }

  String _report() {
    final buffer = StringBuffer()
      ..writeln('كشف أجور ${kMonths[_month.month - 1]} ${_month.year}')
      ..writeln('------------------------------');
    var grand = 0;
    var totalUnits = 0.0;
    for (final w in Store.i.workers) {
      final u = Store.i.monthUnits(w.id, _month.year, _month.month);
      final amount = (w.rate * u).round();
      grand += amount;
      totalUnits += u;
      buffer.writeln('${w.name}: ${Store.i.units(u)} يوم × '
          '${Store.i.money(w.rate)} = ${Store.i.money(amount)}');
    }
    buffer
      ..writeln('------------------------------')
      ..writeln('إجمالي الأيام: ${Store.i.units(totalUnits)}')
      ..writeln('الإجمالي المستحق: ${Store.i.money(grand)}');
    return buffer.toString();
  }

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: _report()));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('الكشف اتنسخ، الصقه في واتساب')),
    );
  }

  @override
  Widget build(BuildContext context) {
    var grand = 0;
    var totalUnits = 0.0;
    for (final w in Store.i.workers) {
      totalUnits += Store.i.monthUnits(w.id, _month.year, _month.month);
      grand += (w.rate * Store.i.monthUnits(w.id, _month.year, _month.month))
          .round();
    }
    final hasAny = Store.i.workers.isNotEmpty;

    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: hasAny
          ? FloatingActionButton.extended(
              backgroundColor: kGold,
              foregroundColor: Colors.black,
              onPressed: _copy,
              icon: const Icon(Icons.copy),
              label: const Text('انسخ الكشف'),
            )
          : null,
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
                      onPressed: () => _shift(-1),
                      icon: const Icon(Icons.chevron_right),
                    ),
                    Expanded(
                      child: Text(
                        '${kMonths[_month.month - 1]} ${_month.year}',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                            fontSize: 17, fontWeight: FontWeight.bold),
                      ),
                    ),
                    IconButton(
                      onPressed: () => _shift(1),
                      icon: const Icon(Icons.chevron_left),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                const Text('الإجمالي المستحق',
                    style: TextStyle(color: Colors.white54, fontSize: 13)),
                Text(
                  Store.i.money(grand),
                  style: const TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                      color: kGreenSoft),
                ),
                Text('${Store.i.units(totalUnits)} يوم في الشهر',
                    style: const TextStyle(
                        color: Colors.white54, fontSize: 13)),
              ],
            ),
          ),
          Expanded(
            child: !hasAny
                ? const Center(
                    child: Text('مفيش عمال لسه.',
                        style: TextStyle(color: Colors.white54)),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(12, 12, 12, 90),
                    itemCount: Store.i.workers.length,
                    itemBuilder: (_, i) {
                      final w = Store.i.workers[i];
                      final u = Store.i.monthUnits(w.id, _month.year, _month.month);
                      final amount = (w.rate * u).round();
                      final active = u > 0;
                      return Card(
                        color: kCard,
                        margin: const EdgeInsets.only(bottom: 8),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor:
                                active ? kGold : Colors.white12,
                            child: Text(
                              w.name.isEmpty ? '؟' : w.name.substring(0, 1),
                              style: TextStyle(
                                color: active
                                    ? Colors.black
                                    : Colors.white54,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          title: Text(w.name),
                          subtitle: Text(
                              '${Store.i.units(u)} يوم × ${Store.i.money(w.rate)}'),
                          trailing: Text(
                            Store.i.money(amount),
                            style: TextStyle(
                              color:
                                  active ? kGreenSoft : Colors.white38,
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

// ======================= الإعدادات =======================

class SettingsTab extends StatefulWidget {
  final String userName;
  final VoidCallback onChanged;
  const SettingsTab(
      {super.key, required this.userName, required this.onChanged});

  @override
  State<SettingsTab> createState() => _SettingsTabState();
}

class _SettingsTabState extends State<SettingsTab> {
  static const _currencies = ['ج.م', 'ر.س', 'د.إ', 'د.ك', r'$'];

  Future<void> _clear() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('مسح كل البيانات'),
        content: const Text(
            'هتمسح كل العمال وكل سجلات الحضور. الخطوة دي مش بترجع. متأكد؟'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('إلغاء')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('امسح الكل'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await Store.i.clearAll();
    widget.onChanged();
    if (!mounted) return;
    setState(() {});
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('اتمسح كله')),
    );
  }

  Future<void> _setCurrency(String? v) async {
    if (v == null) return;
    await Store.i.setCurrency(v);
    widget.onChanged();
    if (!mounted) return;
    setState(() {});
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
                subtitle: Text(widget.userName),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.people, color: kGold),
                title: const Text('عدد العمال'),
                subtitle: Text('${Store.i.workers.length}'),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.payments, color: kGold),
                title: const Text('العملة'),
                trailing: DropdownButton<String>(
                  value: Store.i.currency,
                  dropdownColor: kCard,
                  items: [
                    for (final c in _currencies)
                      DropdownMenuItem(value: c, child: Text(c)),
                  ],
                  onChanged: _setCurrency,
                ),
              ),
              const Divider(height: 1),
              const ListTile(
                leading: Icon(Icons.info_outline, color: kGold),
                title: Text('الإصدار'),
                subtitle: Text('AIWajh 4.0.0'),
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
          onPressed: _clear,
          icon: const Icon(Icons.delete_forever),
          label: const Text('مسح كل البيانات'),
        ),
        const SizedBox(height: 24),
        const Text(
          'البيانات محفوظة على الجهاز في shared_preferences. '
          'مفيش حاجة بتتبعت لأي سيرفر.',
          style: TextStyle(color: Colors.white38, fontSize: 12, height: 1.6),
        ),
      ],
    );
  }
}