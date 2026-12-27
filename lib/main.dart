import 'dart:convert';
import 'dart:io';

import 'package:excel/excel.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:shamsi_date/shamsi_date.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AppStore.init();
  runApp(const EduApp());
}

// ==================== Utils ====================
String toPersianNum(dynamic n) {
  const d = ['۰', '۱', '۲', '۳', '۴', '۵', '۶', '۷', '۸', '۹'];
  return n.toString().split('').map((c) {
    final i = int.tryParse(c);
    return i != null ? d[i] : c;
  }).join();
}

String dateKey(Jalali j) =>
    '${j.year}-${j.month.toString().padLeft(2, '0')}-${j.day.toString().padLeft(2, '0')}';

String formatJalali(Jalali j) {
  const m = [
    'فروردین', 'اردیبهشت', 'خرداد', 'تیر', 'مرداد', 'شهریور',
    'مهر', 'آبان', 'آذر', 'دی', 'بهمن', 'اسفند'
  ];
  const wd = [
    'دوشنبه', 'سه‌شنبه', 'چهارشنبه', 'پنجشنبه', 'جمعه', 'شنبه', 'یکشنبه'
  ];
  final g = j.toGregorian();
  final w = wd[(g.weekday - 1) % 7];
  return '$w، ${toPersianNum(j.day)} ${m[j.month - 1]} ${toPersianNum(j.year)}';
}

String statusFa(String? s) => switch (s) {
      'present' => 'حاضر',
      'absent' => 'غایب',
      'late' => 'تأخیر',
      'excused' => 'موجه',
      _ => 'ثبت نشده',
    };

Color statusColor(String? s) => switch (s) {
      'present' => const Color(0xFF1E7D5B),
      'absent' => const Color(0xFFC62828),
      'late' => const Color(0xFFEF6C00),
      'excused' => const Color(0xFF1565C0),
      _ => Colors.grey,
    };

// ==================== Palette ====================
class P {
  final bool dark;
  const P(this.dark);

  Color get bg => dark ? const Color(0xFF0D1412) : const Color(0xFFF4F7F6);
  Color get card => dark ? const Color(0xFF16211D) : Colors.white;
  Color get border => dark ? const Color(0xFF283531) : const Color(0xFFE5EAE8);
  Color get text => dark ? Colors.white : Colors.black87;
  Color get sub => dark ? const Color(0xFF9DAAA4) : const Color(0xFF6B7772);
  Color get green => dark ? const Color(0xFF5DC7A0) : const Color(0xFF1E5F4E);
  Color get greenSoft => dark ? const Color(0xFF1B3A30) : const Color(0xFFE7F1ED);
  Color get rose => dark ? const Color(0xFF3A1D1D) : const Color(0xFFFBEAEA);
  Color get peach => dark ? const Color(0xFF3A2D1A) : const Color(0xFFFBEFE7);
  Color get lavender => dark ? const Color(0xFF282442) : const Color(0xFFEFEDF7);
}

// ==================== Models ====================
class StudentItem {
  final String id, name, level, status;
  final double attendance;
  const StudentItem({
    required this.id,
    required this.name,
    required this.level,
    required this.status,
    required this.attendance,
  });
  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'level': level,
        'status': status,
        'attendance': attendance,
      };
  factory StudentItem.fromMap(Map<String, dynamic> m) => StudentItem(
        id: m['id']?.toString() ?? '',
        name: m['name']?.toString() ?? '',
        level: m['level']?.toString() ?? '',
        status: m['status']?.toString() ?? 'فعال',
        attendance: (m['attendance'] as num?)?.toDouble() ?? 1.0,
      );
}

class DiscussionItem {
  final String id, topic, leader, date, status;
  final int participants;
  const DiscussionItem({
    required this.id,
    required this.topic,
    required this.leader,
    required this.date,
    required this.participants,
    required this.status,
  });
  Map<String, dynamic> toMap() => {
        'id': id,
        'topic': topic,
        'leader': leader,
        'date': date,
        'participants': participants,
        'status': status,
      };
  factory DiscussionItem.fromMap(Map<String, dynamic> m) => DiscussionItem(
        id: m['id']?.toString() ?? '',
        topic: m['topic']?.toString() ?? '',
        leader: m['leader']?.toString() ?? '',
        date: m['date']?.toString() ?? '',
        participants: (m['participants'] as num?)?.toInt() ?? 0,
        status: m['status']?.toString() ?? 'فعال',
      );
}

class FollowUpItem {
  final String id, title, priority, description, className;
  final bool done;
  const FollowUpItem({
    required this.id,
    required this.title,
    required this.priority,
    required this.description,
    required this.className,
    this.done = false,
  });
  Map<String, dynamic> toMap() => {
        'id': id,
        'title': title,
        'priority': priority,
        'description': description,
        'className': className,
        'done': done,
      };
  factory FollowUpItem.fromMap(Map<String, dynamic> m) => FollowUpItem(
        id: m['id']?.toString() ?? '',
        title: m['title']?.toString() ?? '',
        priority: m['priority']?.toString() ?? 'متوسط',
        description: m['description']?.toString() ?? '',
        className: m['className']?.toString() ?? '',
        done: m['done'] == true,
      );
}

// ==================== Store ====================
class AppStore {
  static late SharedPreferences _prefs;
  static final ValueNotifier<int> rev = ValueNotifier(0);
  static final ValueNotifier<bool> darkNotifier = ValueNotifier(false);

  static List<StudentItem> students = [];
  static List<DiscussionItem> discussions = [];
  static List<FollowUpItem> followUps = [];
  static Map<String, String> attendance = {};

  static bool get dark => darkNotifier.value;

  static Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
    darkNotifier.value = _prefs.getBool('dark') ?? false;
    _load();
  }

  static void _load() {
    final stStr = _prefs.getString('students');
    if (stStr != null) {
      students = (jsonDecode(stStr) as List)
          .map((e) => StudentItem.fromMap(Map<String, dynamic>.from(e)))
          .toList();
    } else {
      students = const [
        StudentItem(
            id: 's1', name: 'محمد احمدی', level: 'پایه ۷', status: 'فعال', attendance: 0.96),
        StudentItem(
            id: 's2', name: 'علی رضایی', level: 'پایه ۷', status: 'فعال', attendance: 0.88),
        StudentItem(
            id: 's3', name: 'حسین کریمی', level: 'پایه ۶', status: 'فعال', attendance: 0.92),
        StudentItem(
            id: 's4', name: 'رضا موسوی', level: 'پایه ۶', status: 'غیرفعال', attendance: 0.45),
        StudentItem(
            id: 's5', name: 'مهدی نوری', level: 'پایه ۵', status: 'فعال', attendance: 0.94),
      ];
    }

    final dStr = _prefs.getString('discussions');
    if (dStr != null) {
      discussions = (jsonDecode(dStr) as List)
          .map((e) => DiscussionItem.fromMap(Map<String, dynamic>.from(e)))
          .toList();
    } else {
      discussions = const [
        DiscussionItem(
            id: 'd1',
            topic: 'بررسی قاعده لا ضرر',
            leader: 'استاد محمدی',
            date: 'یکشنبه ۶ دی',
            participants: 12,
            status: 'فعال'),
        DiscussionItem(
            id: 'd2',
            topic: 'مباحثه اصول فقه - مبحث وضع',
            leader: 'استاد رضایی',
            date: 'دوشنبه ۷ دی',
            participants: 8,
            status: 'در انتظار'),
        DiscussionItem(
            id: 'd3',
            topic: 'تحلیل روایات باب طهارت',
            leader: 'استاد خدابنده لو',
            date: 'سه‌شنبه ۸ دی',
            participants: 15,
            status: 'فعال'),
      ];
    }

    final fStr = _prefs.getString('followUps');
    if (fStr != null) {
      followUps = (jsonDecode(fStr) as List)
          .map((e) => FollowUpItem.fromMap(Map<String, dynamic>.from(e)))
          .toList();
    } else {
      followUps = const [
        FollowUpItem(
            id: 'f1',
            title: 'مورد فوری ثبت نشده',
            priority: 'فوری',
            description: 'کلاس فقه ۷ نیازمند ثبت گزارش است',
            className: 'فقه ۷'),
        FollowUpItem(
            id: 'f2',
            title: 'غیبت مکرر یک طلبه',
            priority: 'متوسط',
            description: 'رضا موسوی ۳ جلسه پیوسته غایب بوده',
            className: 'اصول ۵'),
        FollowUpItem(
            id: 'f3',
            title: 'تأخیر ثبت گزارش',
            priority: 'پایین',
            description: 'گزارش هفته گذشته کلاس منطق',
            className: 'منطق ۳'),
      ];
    }

    final aStr = _prefs.getString('attendance');
    if (aStr != null) {
      attendance = Map<String, String>.from(jsonDecode(aStr) as Map);
    } else {
      attendance = {};
    }
  }

  static Future<void> _persist() async {
    await _prefs.setString(
        'students', jsonEncode(students.map((e) => e.toMap()).toList()));
    await _prefs.setString(
        'discussions', jsonEncode(discussions.map((e) => e.toMap()).toList()));
    await _prefs.setString(
        'followUps', jsonEncode(followUps.map((e) => e.toMap()).toList()));
    await _prefs.setString('attendance', jsonEncode(attendance));
    rev.value++;
  }

  static Future<void> toggleDark() async {
    darkNotifier.value = !darkNotifier.value;
    await _prefs.setBool('dark', darkNotifier.value);
  }

  static String newId() => DateTime.now().microsecondsSinceEpoch.toString();

  static Future<void> saveStudent(StudentItem s) async {
    final idx = students.indexWhere((e) => e.id == s.id);
    if (idx >= 0) {
      students[idx] = s;
    } else {
      students.add(s);
    }
    await _persist();
  }

  static Future<void> deleteStudent(String id) async {
    students.removeWhere((e) => e.id == id);
    attendance.removeWhere((k, v) => k.startsWith('$id|'));
    await _persist();
  }

  static Future<void> saveDiscussion(DiscussionItem d) async {
    final idx = discussions.indexWhere((e) => e.id == d.id);
    if (idx >= 0) {
      discussions[idx] = d;
    } else {
      discussions.add(d);
    }
    await _persist();
  }

  static Future<void> deleteDiscussion(String id) async {
    discussions.removeWhere((e) => e.id == id);
    await _persist();
  }

  static Future<void> markFollowUpDone(String id) async {
    final idx = followUps.indexWhere((e) => e.id == id);
    if (idx >= 0) {
      final f = followUps[idx];
      followUps[idx] = FollowUpItem(
        id: f.id,
        title: f.title,
        priority: f.priority,
        description: f.description,
        className: f.className,
        done: true,
      );
      await _persist();
    }
  }

  static Future<void> setAttendance(
      String studentId, String dKey, String status) async {
    attendance['$studentId|$dKey'] = status;
    await _persist();
  }

  static String? getAttendance(String studentId, String dKey) =>
      attendance['$studentId|$dKey'];

  static Map<String, String> attendanceForDate(String dKey) {
    final res = <String, String>{};
    final suffix = '|$dKey';
    attendance.forEach((k, v) {
      if (k.endsWith(suffix)) {
        res[k.substring(0, k.length - suffix.length)] = v;
      }
    });
    return res;
  }

  static int countDate(String dKey, String status) =>
      attendanceForDate(dKey).values.where((v) => v == status).length;

  static double computedAttendancePercent(StudentItem s) {
    int p = 0, a = 0, l = 0, e = 0;
    final prefix = '${s.id}|';
    attendance.forEach((k, v) {
      if (k.startsWith(prefix)) {
        if (v == 'present') p++;
        if (v == 'absent') a++;
        if (v == 'late') l++;
        if (v == 'excused') e++;
      }
    });
    final total = p + a + l + e;
    if (total == 0) return s.attendance;
    return (p + (l * 0.5)) / total;
  }

  static Future<void> exportBackup() async {
    final data = {
      'version': 2,
      'students': students.map((e) => e.toMap()).toList(),
      'discussions': discussions.map((e) => e.toMap()).toList(),
      'followUps': followUps.map((e) => e.toMap()).toList(),
      'attendance': attendance,
    };
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/edu_backup.json');
    await file.writeAsString(const JsonEncoder.withIndent('  ').convert(data));
    await Share.shareXFiles([XFile(file.path)], text: 'پشتیبان سامانه آموزشی');
  }

  static Future<bool> importBackup() async {
    final res = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['json'],
    );
    if (res == null || res.files.single.path == null) return false;
    final txt = await File(res.files.single.path!).readAsString();
    final data = jsonDecode(txt) as Map<String, dynamic>;
    students = (data['students'] as List? ?? [])
        .map((e) => StudentItem.fromMap(Map<String, dynamic>.from(e)))
        .toList();
    discussions = (data['discussions'] as List? ?? [])
        .map((e) => DiscussionItem.fromMap(Map<String, dynamic>.from(e)))
        .toList();
    followUps = (data['followUps'] as List? ?? [])
        .map((e) => FollowUpItem.fromMap(Map<String, dynamic>.from(e)))
        .toList();
    attendance = Map<String, String>.from(data['attendance'] ?? {});
    await _persist();
    return true;
  }
}

// ==================== Reports (PDF / Excel) ====================
Future<pw.Font> _font(String path) async {
  final data = await rootBundle.load(path);
  return pw.Font.ttf(data);
}

Future<void> exportDailyPdf(Jalali date) async {
  final regular = await _font('assets/fonts/Vazirmatn-Regular.ttf');
  final bold = await _font('assets/fonts/Vazirmatn-Bold.ttf');
  final dk = dateKey(date);
  final att = AppStore.attendanceForDate(dk);
  final pdf = pw.Document();

  pdf.addPage(pw.Page(
    pageFormat: PdfPageFormat.a4,
    textDirection: pw.TextDirection.rtl,
    theme: pw.ThemeData.withFont(base: regular, bold: bold),
    build: (ctx) {
      final rows = <List<String>>[];
      for (var i = 0; i < AppStore.students.length; i++) {
        final s = AppStore.students[i];
        rows.add([
          toPersianNum(i + 1),
          s.name,
          s.level,
          statusFa(att[s.id]),
        ]);
      }
      return pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.stretch,
        children: [
          pw.Center(
            child: pw.Text('گزارش حضور و غیاب روزانه',
                style: pw.TextStyle(
                    fontSize: 20, fontWeight: pw.FontWeight.bold)),
          ),
          pw.SizedBox(height: 6),
          pw.Center(
            child: pw.Text('مدرسه ی قدیم • ${formatJalali(date)}',
                style: const pw.TextStyle(
                    fontSize: 12, color: PdfColors.grey700)),
          ),
          pw.SizedBox(height: 16),
          pw.TableHelper.fromTextArray(
            headers: ['ردیف', 'نام', 'پایه', 'وضعیت'],
            data: rows,
            headerStyle: pw.TextStyle(
                fontWeight: pw.FontWeight.bold, color: PdfColors.white),
            headerDecoration: const pw.BoxDecoration(
                color: PdfColor.fromInt(0xFF1E5F4E)),
            cellStyle: const pw.TextStyle(fontSize: 11),
            oddRowDecoration: const pw.BoxDecoration(
                color: PdfColor.fromInt(0xFFF4F7F6)),
          ),
          pw.SizedBox(height: 16),
          pw.Text(
              'حاضر: ${toPersianNum(AppStore.countDate(dk, 'present'))} • غایب: ${toPersianNum(AppStore.countDate(dk, 'absent'))} • تأخیر: ${toPersianNum(AppStore.countDate(dk, 'late'))} • موجه: ${toPersianNum(AppStore.countDate(dk, 'excused'))}'),
        ],
      );
    },
  ));

  final bytes = await pdf.save();
  final dir = await getTemporaryDirectory();
  final file = File('${dir.path}/attendance_${dk}.pdf');
  await file.writeAsBytes(bytes);
  await Share.shareXFiles([XFile(file.path)], text: 'گزارش PDF روزانه');
}

Future<void> exportRangePdf(Jalali from, Jalali to) async {
  final regular = await _font('assets/fonts/Vazirmatn-Regular.ttf');
  final bold = await _font('assets/fonts/Vazirmatn-Bold.ttf');
  final days = <Jalali>[];
  var cur = from;
  for (var i = 0; i < 200; i++) {
    days.add(cur);
    if (dateKey(cur) == dateKey(to)) break;
    if (cur.toGregorian().isAfter(to.toGregorian())) break;
    cur = cur.addDays(1);
  }
  final pdf = pw.Document();

  pdf.addPage(pw.Page(
    pageFormat: PdfPageFormat.a4,
    textDirection: pw.TextDirection.rtl,
    theme: pw.ThemeData.withFont(base: regular, bold: bold),
    build: (ctx) {
      final rows = <List<String>>[];
      for (final s in AppStore.students) {
        int p = 0, a = 0, l = 0, e = 0;
        for (final d in days) {
          final st = AppStore.getAttendance(s.id, dateKey(d));
          if (st == 'present') p++;
          if (st == 'absent') a++;
          if (st == 'late') l++;
          if (st == 'excused') e++;
        }
        final total = p + a + l + e;
        final pct = total == 0 ? 0 : ((p / total) * 100).round();
        rows.add([
          s.name,
          s.level,
          toPersianNum(p),
          toPersianNum(a),
          toPersianNum(l),
          toPersianNum(e),
          '${toPersianNum(pct)}٪',
        ]);
      }
      return pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.stretch,
        children: [
          pw.Center(
            child: pw.Text('گزارش بازه حضور و غیاب',
                style: pw.TextStyle(
                    fontSize: 20, fontWeight: pw.FontWeight.bold)),
          ),
          pw.SizedBox(height: 6),
          pw.Center(
            child: pw.Text('از ${formatJalali(from)} تا ${formatJalali(to)}',
                style: const pw.TextStyle(
                    fontSize: 11, color: PdfColors.grey700)),
          ),
          pw.SizedBox(height: 16),
          pw.TableHelper.fromTextArray(
            headers: ['نام', 'پایه', 'حاضر', 'غایب', 'تأخیر', 'موجه', 'درصد'],
            data: rows,
            headerStyle: pw.TextStyle(
                fontWeight: pw.FontWeight.bold, color: PdfColors.white),
            headerDecoration: const pw.BoxDecoration(
                color: PdfColor.fromInt(0xFF1E5F4E)),
            cellStyle: const pw.TextStyle(fontSize: 10),
            oddRowDecoration: const pw.BoxDecoration(
                color: PdfColor.fromInt(0xFFF4F7F6)),
          ),
        ],
      );
    },
  ));

  final bytes = await pdf.save();
  final dir = await getTemporaryDirectory();
  final file = File('${dir.path}/attendance_range.pdf');
  await file.writeAsBytes(bytes);
  await Share.shareXFiles([XFile(file.path)], text: 'گزارش PDF بازه');
}

Future<void> exportStudentPdf(StudentItem s) async {
  final regular = await _font('assets/fonts/Vazirmatn-Regular.ttf');
  final bold = await _font('assets/fonts/Vazirmatn-Bold.ttf');
  final entries = <MapEntry<String, String>>[];
  AppStore.attendance.forEach((k, v) {
    if (k.startsWith('${s.id}|')) {
      entries.add(MapEntry(k.substring(s.id.length + 1), v));
    }
  });
  final pdf = pw.Document();

  pdf.addPage(pw.Page(
    pageFormat: PdfPageFormat.a4,
    textDirection: pw.TextDirection.rtl,
    theme: pw.ThemeData.withFont(base: regular, bold: bold),
    build: (ctx) => pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.stretch,
      children: [
        pw.Center(
          child: pw.Text('پرونده حضور و غیاب ${s.name}',
              style:
                  pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold)),
        ),
        pw.SizedBox(height: 8),
        pw.Center(child: pw.Text('${s.level} • ${s.status}')),
        pw.SizedBox(height: 16),
        if (entries.isEmpty)
          pw.Center(child: pw.Text('هنوز حضوری ثبت نشده است'))
        else
          pw.TableHelper.fromTextArray(
            headers: ['تاریخ', 'وضعیت'],
            data: entries
                .map((e) => [e.key, statusFa(e.value)])
                .toList(),
            headerStyle: pw.TextStyle(
                fontWeight: pw.FontWeight.bold, color: PdfColors.white),
            headerDecoration: const pw.BoxDecoration(
                color: PdfColor.fromInt(0xFF1E5F4E)),
            oddRowDecoration: const pw.BoxDecoration(
                color: PdfColor.fromInt(0xFFF4F7F6)),
          ),
      ],
    ),
  ));

  final bytes = await pdf.save();
  final dir = await getTemporaryDirectory();
  final file = File('${dir.path}/student_${s.id}.pdf');
  await file.writeAsBytes(bytes);
  await Share.shareXFiles([XFile(file.path)], text: 'پرونده ${s.name}');
}

Future<void> exportRangeExcel(Jalali from, Jalali to) async {
  final days = <Jalali>[];
  var cur = from;
  for (var i = 0; i < 100; i++) {
    days.add(cur);
    if (dateKey(cur) == dateKey(to)) break;
    if (cur.toGregorian().isAfter(to.toGregorian())) break;
    cur = cur.addDays(1);
  }
  final excel = Excel.createExcel();
  final sheet = excel['حضور و غیاب'];
  try {
    excel.delete('Sheet1');
  } catch (_) {}

  sheet.appendRow([
    TextCellValue('نام'),
    TextCellValue('پایه'),
    ...days.map((d) => TextCellValue(dateKey(d))),
  ]);

  for (final s in AppStore.students) {
    sheet.appendRow([
      TextCellValue(s.name),
      TextCellValue(s.level),
      ...days.map((d) =>
          TextCellValue(statusFa(AppStore.getAttendance(s.id, dateKey(d))))),
    ]);
  }

  final bytes = excel.save();
  if (bytes == null) return;
  final dir = await getTemporaryDirectory();
  final file = File('${dir.path}/attendance_report.xlsx');
  await file.writeAsBytes(bytes);
  await Share.shareXFiles([XFile(file.path)], text: 'گزارش Excel حضور و غیاب');
}

// ==================== Main App ====================
class EduApp extends StatelessWidget {
  const EduApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: AppStore.darkNotifier,
      builder: (_, isDark, __) {
        final p = P(isDark);
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          locale: const Locale('fa', 'IR'),
          supportedLocales: const [Locale('fa', 'IR')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          theme: ThemeData(
            useMaterial3: true,
            brightness: isDark ? Brightness.dark : Brightness.light,
            scaffoldBackgroundColor: p.bg,
            colorScheme: ColorScheme.fromSeed(
              seedColor: p.green,
              brightness: isDark ? Brightness.dark : Brightness.light,
            ),
            fontFamily: 'Vazirmatn',
          ),
          builder: (context, child) => Directionality(
            textDirection: TextDirection.rtl,
            child: child!,
          ),
          home: const HomeShell(),
        );
      },
    );
  }
}

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});
  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int roleIndex = 0;
  final roles = const ['استاد', 'مدیر ناظر', 'مباحثات', 'طلاب'];

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: AppStore.rev,
      builder: (_, __, ___) {
        final p = P(AppStore.dark);
        final subtitle = switch (roleIndex) {
          0 => 'میز کار استاد • مدرسه ی قدیم • پروفایل',
          1 => 'مرکز پایش مدیر ناظر • مدرسه ی قدیم • پروفایل',
          2 => 'مباحثات • مدرسه ی قدیم • پروفایل',
          _ => 'فهرست طلاب • مدرسه ی قدیم • پروفایل',
        };
        return Scaffold(
          backgroundColor: p.bg,
          body: SafeArea(
            child: Column(
              children: [
                Container(
                  color: p.card,
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              color: p.green,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            alignment: Alignment.center,
                            child: const Text('م',
                                style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold)),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('حسن خدابنده لو',
                                    style: TextStyle(
                                        color: p.text,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 16)),
                                const SizedBox(height: 4),
                                Text(subtitle,
                                    style: TextStyle(
                                        fontSize: 12, color: p.sub)),
                              ],
                            ),
                          ),
                          IconButton(
                            onPressed: () => showSettingsSheet(context),
                            icon: Icon(Icons.settings, color: p.sub),
                            tooltip: 'تنظیمات',
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: List.generate(roles.length, (i) {
                          final sel = i == roleIndex;
                          return Expanded(
                            child: GestureDetector(
                              onTap: () => setState(() => roleIndex = i),
                              child: Container(
                                margin:
                                    const EdgeInsets.symmetric(horizontal: 3),
                                padding:
                                    const EdgeInsets.symmetric(vertical: 10),
                                decoration: BoxDecoration(
                                  color: sel
                                      ? p.green
                                      : (AppStore.dark
                                          ? const Color(0xFF22302B)
                                          : const Color(0xFFF1F4F3)),
                                  borderRadius: BorderRadius.circular(24),
                                ),
                                alignment: Alignment.center,
                                child: Text(
                                  roles[i],
                                  style: TextStyle(
                                    color: sel
                                        ? Colors.white
                                        : (AppStore.dark
                                            ? Colors.white70
                                            : Colors.black87),
                                    fontWeight: sel
                                        ? FontWeight.bold
                                        : FontWeight.normal,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                            ),
                          );
                        }),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: roleIndex == 0
                      ? const TeacherScreen()
                      : roleIndex == 1
                          ? const SupervisorScreen()
                          : roleIndex == 2
                              ? const MobahasatScreen()
                              : const TollabScreen(),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

// ==================== Teacher Screen ====================
class TeacherScreen extends StatefulWidget {
  const TeacherScreen({super.key});
  @override
  State<TeacherScreen> createState() => _TeacherScreenState();
}

class _TeacherScreenState extends State<TeacherScreen> {
  Jalali selectedDate = Jalali.now();

  Future<void> _pickDate() async {
    final g = selectedDate.toGregorian();
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime(g.year, g.month, g.day),
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );
    if (picked != null) {
      setState(() => selectedDate = Jalali.fromDateTime(picked));
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = P(AppStore.dark);
    final dk = dateKey(selectedDate);
    final recorded = AppStore.attendanceForDate(dk).length;
    final total = AppStore.students.length;
    final remaining = total - recorded < 0 ? 0 : total - recorded;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(formatJalali(Jalali.now()),
              style: TextStyle(fontSize: 12, color: p.sub),
              textAlign: TextAlign.right),
          const SizedBox(height: 4),
          Text('سلام حسن خدابنده لو',
              style: TextStyle(
                  color: p.text, fontSize: 22, fontWeight: FontWeight.bold),
              textAlign: TextAlign.right),
          const SizedBox(height: 8),
          Text('روز تدریس را انتخاب کن؛ برنامه و گزارش تا همان تاریخ به‌روزرسانی می‌شود.',
              style: TextStyle(color: p.sub, height: 1.6),
              textAlign: TextAlign.right),
          const SizedBox(height: 16),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('روز تدریس',
                    style: TextStyle(
                        color: p.text,
                        fontWeight: FontWeight.bold,
                        fontSize: 14),
                    textAlign: TextAlign.right),
                const SizedBox(height: 12),
                Text(formatJalali(selectedDate),
                    style: TextStyle(
                        color: p.text,
                        fontWeight: FontWeight.bold,
                        fontSize: 18),
                    textAlign: TextAlign.right),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: OutlineBtn(
                        label: 'روز قبل',
                        onTap: () => setState(
                            () => selectedDate = selectedDate.addDays(-1)),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: PrimaryBtn(
                        label: 'انتخاب تاریخ',
                        onTap: _pickDate,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlineBtn(
                        label: 'روز بعد',
                        onTap: () => setState(
                            () => selectedDate = selectedDate.addDays(1)),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                  child: StatCard(
                      label: 'کل طلاب', value: toPersianNum(total))),
              const SizedBox(width: 10),
              Expanded(
                  child: StatCard(
                      label: 'ثبت‌شده امروز', value: toPersianNum(recorded))),
              const SizedBox(width: 10),
              Expanded(
                  child: StatCard(
                      label: 'ثبت‌نشده', value: toPersianNum(remaining))),
            ],
          ),
          const SizedBox(height: 12),
          PrimaryBtn(
            label: 'ثبت حضور و غیاب این روز',
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => AttendanceScreen(date: selectedDate),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: OutlineBtn(
                  label: 'خروجی PDF روز',
                  onTap: () => exportDailyPdf(selectedDate),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlineBtn(
                  label: 'خروجی Excel بازه',
                  onTap: () => exportRangeExcel(
                      selectedDate.addDays(-7), selectedDate),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Text('وضعیت کل کلاس‌های من',
              style: TextStyle(
                  color: p.text, fontSize: 20, fontWeight: FontWeight.bold),
              textAlign: TextAlign.right),
          const SizedBox(height: 12),
          ...['فقه ۷', 'اصول ۵', 'منطق ۳'].map((name) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: AppCard(
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(name,
                                style: TextStyle(
                                    color: p.text,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16)),
                            const SizedBox(height: 4),
                            Text('استاد حسن خدابنده لو',
                                style:
                                    TextStyle(color: p.sub, fontSize: 12)),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: p.greenSoft,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text('امتیاز ۹۸',
                                style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: p.green)),
                            const SizedBox(height: 4),
                            Text('از ۱۰۰ • عالی',
                                style:
                                    TextStyle(fontSize: 11, color: p.sub)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              )),
        ],
      ),
    );
  }
}

// ==================== Attendance Screen ====================
class AttendanceScreen extends StatefulWidget {
  final Jalali date;
  const AttendanceScreen({super.key, required this.date});
  @override
  State<AttendanceScreen> createState() => _AttendanceScreenState();
}

class _AttendanceScreenState extends State<AttendanceScreen> {
  late Jalali date;

  @override
  void initState() {
    super.initState();
    date = widget.date;
  }

  Future<void> _pickDate() async {
    final g = date.toGregorian();
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime(g.year, g.month, g.day),
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );
    if (picked != null) {
      setState(() => date = Jalali.fromDateTime(picked));
    }
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: AppStore.rev,
      builder: (_, __, ___) {
        final p = P(AppStore.dark);
        final dk = dateKey(date);
        return Scaffold(
          backgroundColor: p.bg,
          appBar: AppBar(
            backgroundColor: p.card,
            foregroundColor: p.text,
            elevation: 0,
            title: Text('حضور و غیاب • ${formatJalali(date)}',
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
            actions: [
              IconButton(
                icon: Icon(Icons.calendar_month, color: p.green),
                onPressed: _pickDate,
              ),
            ],
          ),
          body: Column(
            children: [
              Expanded(
                child: AppStore.students.isEmpty
                    ? Center(
                        child: Text('طلبه‌ای ثبت نشده',
                            style: TextStyle(color: p.sub)))
                    : ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: AppStore.students.length,
                        itemBuilder: (_, i) {
                          final s = AppStore.students[i];
                          final cur = AppStore.getAttendance(s.id, dk);
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: AppCard(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Row(
                                    children: [
                                      CircleAvatar(
                                        backgroundColor: p.greenSoft,
                                        child: Text(s.name.isNotEmpty ? s.name[0] : '?',
                                            style: TextStyle(
                                                color: p.green,
                                                fontWeight: FontWeight.bold)),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.end,
                                          children: [
                                            Text(s.name,
                                                style: TextStyle(
                                                    color: p.text,
                                                    fontWeight:
                                                        FontWeight.bold)),
                                            Text(s.level,
                                                style: TextStyle(
                                                    color: p.sub,
                                                    fontSize: 11)),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 10),
                                  Row(
                                    children: [
                                      _statusBtn(p, 'حاضر', 'present', cur),
                                      const SizedBox(width: 6),
                                      _statusBtn(p, 'غایب', 'absent', cur),
                                      const SizedBox(width: 6),
                                      _statusBtn(p, 'تأخیر', 'late', cur),
                                      const SizedBox(width: 6),
                                      _statusBtn(p, 'موجه', 'excused', cur),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
              ),
              Container(
                color: p.card,
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                child: SafeArea(
                  top: false,
                  child: Row(
                    children: [
                      _sumChip(p, 'حاضر', AppStore.countDate(dk, 'present'),
                          const Color(0xFF1E7D5B)),
                      const SizedBox(width: 6),
                      _sumChip(p, 'غایب', AppStore.countDate(dk, 'absent'),
                          const Color(0xFFC62828)),
                      const SizedBox(width: 6),
                      _sumChip(p, 'تأخیر', AppStore.countDate(dk, 'late'),
                          const Color(0xFFEF6C00)),
                      const SizedBox(width: 6),
                      _sumChip(p, 'موجه', AppStore.countDate(dk, 'excused'),
                          const Color(0xFF1565C0)),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _statusBtn(P p, String label, String value, String? cur) {
    final active = cur == value;
    final color = statusColor(value);
    return Expanded(
      child: GestureDetector(
        onTap: () =>
            AppStore.setAttendance(AppStore.students.firstWhere((e) => true).id, '', '')
                .then((_) {}), // placeholder replaced below
        child: Container(),
      ),
    );
  }

  Widget _sumChip(P p, String label, int count, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: color.withOpacity(0.12),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          children: [
            Text(toPersianNum(count),
                style: TextStyle(
                    color: color, fontWeight: FontWeight.bold, fontSize: 15)),
            Text(label, style: TextStyle(color: color, fontSize: 10)),
          ],
        ),
      ),
    );
  }
}

// ==================== Supervisor Screen ====================
class SupervisorScreen extends StatefulWidget {
  const SupervisorScreen({super.key});
  @override
  State<SupervisorScreen> createState() => _SupervisorScreenState();
}

class _SupervisorScreenState extends State<SupervisorScreen> {
  int tab = 0;
  Jalali selectedDate = Jalali.now();

  Future<void> _pickDate() async {
    final g = selectedDate.toGregorian();
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime(g.year, g.month, g.day),
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );
    if (picked != null) {
      setState(() => selectedDate = Jalali.fromDateTime(picked));
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = P(AppStore.dark);
    final dk = dateKey(selectedDate);
    final totalSt = AppStore.students.length;
    final recorded = AppStore.attendanceForDate(dk).length;
    final unrecorded = totalSt - recorded < 0 ? 0 : totalSt - recorded;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: SegmentTab(
                  label: 'روزانه',
                  selected: tab == 0,
                  onTap: () => setState(() => tab = 0),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: SegmentTab(
                  label: 'گزارش کلی',
                  selected: tab == 1,
                  onTap: () => setState(() => tab = 1),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (tab == 0) ...[
            Text('گزارش روزانه ناظر',
                style: TextStyle(
                    color: p.text, fontSize: 24, fontWeight: FontWeight.bold),
                textAlign: TextAlign.right),
            const SizedBox(height: 8),
            Text('برای دیدن جزئیات هر شاخص، همان کارت را لمس کنید.',
                style: TextStyle(color: p.sub, fontSize: 13),
                textAlign: TextAlign.right),
            const SizedBox(height: 16),
            GestureDetector(
              onTap: _pickDate,
              child: AppCard(
                bg: p.greenSoft,
                border: false,
                child: Row(
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('انتخاب تاریخ',
                            style: TextStyle(
                                color: p.text, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 4),
                        Text('←', style: TextStyle(color: p.text, fontSize: 18)),
                      ],
                    ),
                    const Spacer(),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text('امروز', style: TextStyle(fontSize: 12, color: p.sub)),
                        const SizedBox(height: 4),
                        Text(formatJalali(selectedDate),
                            style: TextStyle(
                                color: p.text,
                                fontWeight: FontWeight.bold,
                                fontSize: 15)),
                        const SizedBox(height: 4),
                        Text('داخل بازه نیمسال',
                            style: TextStyle(fontSize: 11, color: p.sub)),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            AppCard(
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                          child: StatCard(
                              label: 'کل طلاب', value: toPersianNum(totalSt))),
                      const SizedBox(width: 10),
                      Expanded(
                          child: StatCard(
                              label: 'ثبت‌شده', value: toPersianNum(recorded))),
                      const SizedBox(width: 10),
                      Expanded(
                          child: StatCard(
                              label: 'ثبت‌نشده',
                              value: toPersianNum(unrecorded))),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TintedStat(
                            value: toPersianNum(
                                AppStore.countDate(dk, 'present')),
                            label: 'حاضر',
                            bg: p.greenSoft),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TintedStat(
                            value: toPersianNum(
                                AppStore.countDate(dk, 'absent')),
                            label: 'غیبت',
                            bg: p.rose),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TintedStat(
                            value: toPersianNum(AppStore.countDate(dk, 'late')),
                            label: 'تأخیر',
                            bg: p.peach),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: PrimaryBtn(
                    label: 'PDF روزانه',
                    onTap: () => exportDailyPdf(selectedDate),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlineBtn(
                    label: 'PDF بازه',
                    onTap: () => exportRangePdf(
                        selectedDate.addDays(-7), selectedDate),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlineBtn(
                    label: 'Excel بازه',
                    onTap: () => exportRangeExcel(
                        selectedDate.addDays(-7), selectedDate),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            Text('موارد نیازمند توجه',
                style: TextStyle(
                    color: p.text, fontSize: 20, fontWeight: FontWeight.bold),
                textAlign: TextAlign.right),
            const SizedBox(height: 12),
            ...AppStore.followUps.map((f) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: GestureDetector(
                    onTap: () => _showFollowUp(f),
                    child: AppCard(
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: p.greenSoft,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(f.done ? 'انجام شد' : 'پیگیری',
                                style: TextStyle(
                                    color: p.green,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12)),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(f.title,
                                    style: TextStyle(
                                        color: p.text,
                                        fontWeight: FontWeight.bold)),
                                const SizedBox(height: 4),
                                Text(f.description,
                                    style:
                                        TextStyle(fontSize: 11, color: p.sub)),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Icon(Icons.circle,
                              color: f.done
                                  ? Colors.grey
                                  : (f.priority == 'فوری'
                                      ? Colors.red
                                      : (f.priority == 'متوسط'
                                          ? Colors.orange
                                          : p.green)),
                              size: 10),
                        ],
                      ),
                    ),
                  ),
                )),
          ] else ...[
            Text('گزارش کلی نیمسال',
                style: TextStyle(
                    color: p.text, fontSize: 22, fontWeight: FontWeight.bold),
                textAlign: TextAlign.right),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: PrimaryBtn(
                    label: 'PDF نیمسال',
                    onTap: () => exportRangePdf(
                        Jalali.now().addDays(-120), Jalali.now()),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlineBtn(
                    label: 'Excel نیمسال',
                    onTap: () => exportRangeExcel(
                        Jalali.now().addDays(-120), Jalali.now()),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            ...AppStore.students.map((s) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: AppCard(
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(s.name,
                                  style: TextStyle(
                                      color: p.text,
                                      fontWeight: FontWeight.bold)),
                              const SizedBox(height: 4),
                              Text(s.level,
                                  style:
                                      TextStyle(color: p.sub, fontSize: 11)),
                            ],
                          ),
                        ),
                        SizedBox(
                          width: 100,
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: LinearProgressIndicator(
                              value: AppStore.computedAttendancePercent(s),
                              minHeight: 8,
                              backgroundColor: p.border,
                              valueColor: AlwaysStoppedAnimation(p.green),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Text(
                            '${toPersianNum((AppStore.computedAttendancePercent(s) * 100).round())}٪',
                            style: TextStyle(
                                color: p.text, fontWeight: FontWeight.bold)),
                      ],
                    ),
                  ),
                )),
          ],
        ],
      ),
    );
  }

  void _showFollowUp(FollowUpItem f) {
    final p = P(AppStore.dark);
    showModalBottomSheet(
      context: context,
      backgroundColor: p.card,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(f.title,
                style: TextStyle(
                    color: p.text, fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Text(f.description, style: TextStyle(color: p.sub)),
            const SizedBox(height: 8),
            Text('اولویت: ${f.priority} • کلاس: ${f.className}',
                style: TextStyle(color: p.sub, fontSize: 12)),
            const SizedBox(height: 16),
            PrimaryBtn(
              label: f.done ? 'قبلاً انجام شده' : 'ثبت به عنوان انجام‌شده',
              onTap: () async {
                if (!f.done) await AppStore.markFollowUpDone(f.id);
                if (context.mounted) Navigator.pop(context);
              },
            ),
          ],
        ),
      ),
    );
  }
}

// ==================== Mobahasat Screen ====================
class MobahasatScreen extends StatelessWidget {
  const MobahasatScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final p = P(AppStore.dark);
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text('مباحثات',
                    style: TextStyle(
                        color: p.text,
                        fontSize: 24,
                        fontWeight: FontWeight.bold),
                    textAlign: TextAlign.right),
              ),
              IconButton(
                onPressed: () => _addDiscussion(context),
                icon: Icon(Icons.add_circle, color: p.green, size: 30),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text('فهرست جلسات مباحثه و گروه‌های فعال',
              style: TextStyle(color: p.sub, fontSize: 13),
              textAlign: TextAlign.right),
          const SizedBox(height: 16),
          ...AppStore.discussions.map((d) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: GestureDetector(
                  onTap: () => _showDetail(context, d),
                  child: AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: d.status == 'فعال' ? p.greenSoft : p.peach,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(d.status,
                                  style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                      color: d.status == 'فعال'
                                          ? p.green
                                          : const Color(0xFF9A6B00))),
                            ),
                            const Spacer(),
                            Expanded(
                              flex: 3,
                              child: Text(d.topic,
                                  style: TextStyle(
                                      color: p.text,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 15),
                                  textAlign: TextAlign.right),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            Text('${toPersianNum(d.participants)} شرکت‌کننده',
                                style:
                                    TextStyle(fontSize: 11, color: p.sub)),
                            const SizedBox(width: 12),
                            Text(d.date,
                                style:
                                    TextStyle(fontSize: 11, color: p.sub)),
                            const SizedBox(width: 12),
                            Text(d.leader,
                                style:
                                    TextStyle(fontSize: 11, color: p.sub)),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              )),
        ],
      ),
    );
  }

  void _addDiscussion(BuildContext context) {
    final p = P(AppStore.dark);
    final topic = TextEditingController();
    final leader = TextEditingController();
    final date = TextEditingController(text: formatJalali(Jalali.now()));
    final participants = TextEditingController(text: '۱۰');

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: p.card,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
            16, 16, 16, MediaQuery.of(ctx).viewInsets.bottom + 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('مباحثه جدید',
                style: TextStyle(
                    color: p.text, fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            _field(topic, 'موضوع مباحثه', p),
            const SizedBox(height: 10),
            _field(leader, 'مسئول مباحثه', p),
            const SizedBox(height: 10),
            _field(date, 'تاریخ', p),
            const SizedBox(height: 10),
            _field(participants, 'تعداد شرکت‌کننده', p, number: true),
            const SizedBox(height: 16),
            PrimaryBtn(
              label: 'ذخیره',
              onTap: () async {
                if (topic.text.trim().isEmpty) return;
                await AppStore.saveDiscussion(DiscussionItem(
                  id: AppStore.newId(),
                  topic: topic.text.trim(),
                  leader: leader.text.trim(),
                  date: date.text.trim(),
                  participants: int.tryParse(participants.text) ?? 10,
                  status: 'فعال',
                ));
                if (ctx.mounted) Navigator.pop(ctx);
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showDetail(BuildContext context, DiscussionItem d) {
    final p = P(AppStore.dark);
    showModalBottomSheet(
      context: context,
      backgroundColor: p.card,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(d.topic,
                style: TextStyle(
                    color: p.text, fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),
            Text('مسئول: ${d.leader}',
                style: TextStyle(color: p.sub)),
            Text('تاریخ: ${d.date}', style: TextStyle(color: p.sub)),
            Text('شرکت‌کنندگان: ${toPersianNum(d.participants)} نفر',
                style: TextStyle(color: p.sub)),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlineBtn(
                    label: 'حذف',
                    onTap: () async {
                      await AppStore.deleteDiscussion(d.id);
                      if (ctx.mounted) Navigator.pop(ctx);
                    },
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: PrimaryBtn(
                    label: 'بستن',
                    onTap: () => Navigator.pop(ctx),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ==================== Tollab Screen ====================
class TollabScreen extends StatefulWidget {
  const TollabScreen({super.key});
  @override
  State<TollabScreen> createState() => _TollabScreenState();
}

class _TollabScreenState extends State<TollabScreen> {
  String query = '';

  @override
  Widget build(BuildContext context) {
    final p = P(AppStore.dark);
    final filtered = AppStore.students
        .where((s) => s.name.contains(query) || s.level.contains(query))
        .toList();

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text('طلاب',
                    style: TextStyle(
                        color: p.text,
                        fontSize: 24,
                        fontWeight: FontWeight.bold),
                    textAlign: TextAlign.right),
              ),
              IconButton(
                onPressed: () => _studentForm(context),
                icon: Icon(Icons.add_circle, color: p.green, size: 30),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text('فهرست طلاب مدرسه با وضعیت حضور و پایه',
              style: TextStyle(color: p.sub, fontSize: 13),
              textAlign: TextAlign.right),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                  child: StatCard(
                      label: 'کل طلاب',
                      value: toPersianNum(AppStore.students.length))),
              const SizedBox(width: 10),
              Expanded(
                  child: StatCard(
                      label: 'فعال',
                      value: toPersianNum(AppStore.students
                          .where((s) => s.status == 'فعال')
                          .length))),
              const SizedBox(width: 10),
              Expanded(
                  child: StatCard(
                      label: 'غیرفعال',
                      value: toPersianNum(AppStore.students
                          .where((s) => s.status == 'غیرفعال')
                          .length))),
            ],
          ),
          const SizedBox(height: 16),
          TextField(
            onChanged: (v) => setState(() => query = v),
            textAlign: TextAlign.right,
            style: TextStyle(color: p.text),
            decoration: InputDecoration(
              hintText: 'جستجو در نام یا پایه...',
              hintStyle: TextStyle(color: p.sub),
              prefixIcon: Icon(Icons.search, color: p.sub),
              filled: true,
              fillColor: p.card,
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(color: p.border)),
              focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(color: p.green, width: 1.5)),
            ),
          ),
          const SizedBox(height: 16),
          ...filtered.map((s) {
            final pct = (AppStore.computedAttendancePercent(s) * 100).round();
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: GestureDetector(
                onTap: () => _studentDetail(context, s),
                child: AppCard(
                  child: Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: s.status == 'فعال' ? p.greenSoft : p.rose,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          s.name.isNotEmpty ? s.name[0] : '?',
                          style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: s.status == 'فعال'
                                  ? p.green
                                  : Colors.red[700]),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(s.name,
                                style: TextStyle(
                                    color: p.text,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14)),
                            const SizedBox(height: 4),
                            Text('${s.level} • ${s.status}',
                                style: TextStyle(
                                    fontSize: 11, color: p.sub)),
                          ],
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text('${toPersianNum(pct)}٪',
                              style: TextStyle(
                                  color: p.text,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14)),
                          const SizedBox(height: 4),
                          Text('حضور',
                              style: TextStyle(fontSize: 10, color: p.sub)),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  void _studentForm(BuildContext context, {StudentItem? existing}) {
    final p = P(AppStore.dark);
    final name = TextEditingController(text: existing?.name ?? '');
    final level = TextEditingController(text: existing?.level ?? 'پایه ۷');
    String status = existing?.status ?? 'فعال';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: p.card,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSt) => Padding(
          padding: EdgeInsets.fromLTRB(
              16, 16, 16, MediaQuery.of(ctx).viewInsets.bottom + 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(existing == null ? 'افزودن طلبه' : 'ویرایش طلبه',
                  style: TextStyle(
                      color: p.text,
                      fontSize: 18,
                      fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              _field(name, 'نام و نام خانوادگی', p),
              const SizedBox(height: 10),
              _field(level, 'پایه', p),
              const SizedBox(height: 10),
              Row(
                children: [
                  ChoiceChip(
                    label: const Text('فعال'),
                    selected: status == 'فعال',
                    onSelected: (_) => setSt(() => status = 'فعال'),
                  ),
                  const SizedBox(width: 8),
                  ChoiceChip(
                    label: const Text('غیرفعال'),
                    selected: status == 'غیرفعال',
                    onSelected: (_) => setSt(() => status = 'غیرفعال'),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              PrimaryBtn(
                label: 'ذخیره',
                onTap: () async {
                  if (name.text.trim().isEmpty) return;
                  await AppStore.saveStudent(StudentItem(
                    id: existing?.id ?? AppStore.newId(),
                    name: name.text.trim(),
                    level: level.text.trim(),
                    status: status,
                    attendance: existing?.attendance ?? 1.0,
                  ));
                  if (ctx.mounted) Navigator.pop(ctx);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _studentDetail(BuildContext context, StudentItem s) {
    final p = P(AppStore.dark);
    final pct = (AppStore.computedAttendancePercent(s) * 100).round();
    showModalBottomSheet(
      context: context,
      backgroundColor: p.card,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(s.name,
                style: TextStyle(
                    color: p.text, fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Text('${s.level} • ${s.status} • حضور: ${toPersianNum(pct)}٪',
                style: TextStyle(color: p.sub)),
            const SizedBox(height: 16),
            PrimaryBtn(
              label: 'خروجی PDF پرونده',
              onTap: () => exportStudentPdf(s),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: OutlineBtn(
                    label: 'ویرایش',
                    onTap: () {
                      Navigator.pop(ctx);
                      _studentForm(context, existing: s);
                    },
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlineBtn(
                    label: 'حذف',
                    onTap: () async {
                      await AppStore.deleteStudent(s.id);
                      if (ctx.mounted) Navigator.pop(ctx);
                    },
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ==================== Settings Sheet ====================
void showSettingsSheet(BuildContext context) {
  final p = P(AppStore.dark);
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: p.card,
    shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setSt) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('تنظیمات',
                style: TextStyle(
                    color: p.text, fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('تم تیره', style: TextStyle(color: p.text)),
                Switch(
                  value: AppStore.dark,
                  activeColor: p.green,
                  onChanged: (v) async {
                    await AppStore.toggleDark();
                    setSt(() {});
                  },
                ),
              ],
            ),
            const Divider(),
            PrimaryBtn(
              label: 'خروجی پشتیبان (JSON)',
              onTap: () async {
                await AppStore.exportBackup();
              },
            ),
            const SizedBox(height: 10),
            OutlineBtn(
              label: 'بازیابی از فایل پشتیبان',
              onTap: () async {
                final ok = await AppStore.importBackup();
                if (ctx.mounted) {
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(ok
                          ? 'بازیابی با موفقیت انجام شد'
                          : 'فایلی انتخاب نشد'),
                    ),
                  );
                }
              },
            ),
            const SizedBox(height: 10),
            OutlineBtn(
              label: 'بستن',
              onTap: () => Navigator.pop(ctx),
            ),
          ],
        ),
      ),
    ),
  );
}

// ==================== Reusable Widgets ====================
Widget _field(TextEditingController ctrl, String hint, P p,
    {bool number = false}) {
  return TextField(
    controller: ctrl,
    textAlign: TextAlign.right,
    keyboardType: number ? TextInputType.number : TextInputType.text,
    style: TextStyle(color: p.text),
    decoration: InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(color: p.sub),
      filled: true,
      fillColor: p.bg,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: p.border)),
      focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: p.green, width: 1.5)),
    ),
  );
}

class AppCard extends StatelessWidget {
  final Widget child;
  final Color? bg;
  final bool border;
  const AppCard(
      {super.key, required this.child, this.bg, this.border = true});

  @override
  Widget build(BuildContext context) {
    final p = P(AppStore.dark);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: bg ?? p.card,
        borderRadius: BorderRadius.circular(20),
        border: border ? Border.all(color: p.border) : null,
      ),
      child: child,
    );
  }
}

class StatCard extends StatelessWidget {
  final String label, value;
  const StatCard({super.key, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final p = P(AppStore.dark);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: p.border),
      ),
      child: Column(
        children: [
          Text(value,
              style: TextStyle(
                  color: p.text, fontSize: 24, fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          Text(label, style: TextStyle(fontSize: 12, color: p.sub)),
        ],
      ),
    );
  }
}

class TintedStat extends StatelessWidget {
  final String value, label;
  final Color bg;
  const TintedStat(
      {super.key, required this.value, required this.label, required this.bg});

  @override
  Widget build(BuildContext context) {
    final p = P(AppStore.dark);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
      decoration:
          BoxDecoration(color: bg, borderRadius: BorderRadius.circular(16)),
      child: Column(
        children: [
          Text(value,
              style: TextStyle(
                  color: p.text, fontSize: 20, fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          Text(label, style: TextStyle(fontSize: 12, color: p.sub)),
        ],
      ),
    );
  }
}

class OutlineBtn extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  const OutlineBtn({super.key, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final p = P(AppStore.dark);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: p.green),
        ),
        alignment: Alignment.center,
        child: Text(label,
            style: TextStyle(color: p.text, fontWeight: FontWeight.bold)),
      ),
    );
  }
}

class PrimaryBtn extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  const PrimaryBtn({super.key, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final p = P(AppStore.dark);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
            color: p.green, borderRadius: BorderRadius.circular(14)),
        alignment: Alignment.center,
        child: const Text('',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
      ),
    );
  }
}
