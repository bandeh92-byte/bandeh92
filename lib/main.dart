import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:shamsi_date/shamsi_date.dart';

void main() => runApp(const EduApp());

class EduApp extends StatelessWidget {
  const EduApp({super.key});
  @override
  Widget build(BuildContext context) {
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
        scaffoldBackgroundColor: const Color(0xFFF4F7F6),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF1E5F4E),
          primary: const Color(0xFF1E5F4E),
        ),
      ),
      builder: (context, child) => Directionality(
        textDirection: TextDirection.rtl,
        child: child!,
      ),
      home: const HomeShell(),
    );
  }
}

const kGreen = Color(0xFF1E5F4E);
const kGreenSoft = Color(0xFFE7F1ED);
const kBg = Color(0xFFF4F7F6);
const kBorder = Color(0xFFE5EAE8);
const kTextSub = Color(0xFF6B7772);

String toPersianNum(dynamic n) {
  const d = ['۰', '۱', '۲', '۳', '۴', '۵', '۶', '۷', '۸', '۹'];
  return n.toString().split('').map((c) {
    final i = int.tryParse(c);
    return i != null ? d[i] : c;
  }).join();
}

String formatJalali(Jalali j) {
  const m = ['فروردین', 'اردیبهشت', 'خرداد', 'تیر', 'مرداد', 'شهریور',
             'مهر', 'آبان', 'آذر', 'دی', 'بهمن', 'اسفند'];
  const w = ['شنبه', 'یکشنبه', 'دوشنبه', 'سه‌شنبه', 'چهارشنبه', 'پنجشنبه', 'جمعه'];
  return '${w[j.weekDay - 1]}، ${toPersianNum(j.day)} ${m[j.month - 1]} ${toPersianNum(j.year)}';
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
    return Scaffold(
      backgroundColor: kBg,
      body: SafeArea(
        child: Column(
          children: [
            Container(
              color: Colors.white,
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
              child: Column(
                children: [
                  Row(
                    children: [
                      Container(
                        width: 48, height: 48,
                        decoration: BoxDecoration(
                          color: kGreen,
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
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('حسن خدابنده لو',
                                style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16)),
                            SizedBox(height: 4),
                            Text('مدرسه ی قدیم • پروفایل',
                                style: TextStyle(
                                    fontSize: 12, color: kTextSub)),
                          ],
                        ),
                      ),
                      TextButton(
                        onPressed: () {},
                        child: const Text('وضعیت',
                            style: TextStyle(color: Colors.black)),
                      ),
                      TextButton(
                        onPressed: () {},
                        child: const Text('بستن',
                            style: TextStyle(color: Colors.black)),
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
                            margin: const EdgeInsets.symmetric(horizontal: 3),
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            decoration: BoxDecoration(
                              color: sel ? kGreen : const Color(0xFFF1F4F3),
                              borderRadius: BorderRadius.circular(24),
                            ),
                            alignment: Alignment.center,
                            child: Text(roles[i],
                                style: TextStyle(
                                  color: sel ? Colors.white : Colors.black87,
                                  fontWeight: sel
                                      ? FontWeight.bold
                                      : FontWeight.normal,
                                  fontSize: 13,
                                )),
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
  }
}

// ============ Teacher ============
class TeacherScreen extends StatelessWidget {
  const TeacherScreen({super.key});
  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(formatJalali(Jalali.now()),
              style: const TextStyle(fontSize: 12, color: kTextSub),
              textAlign: TextAlign.right),
          const SizedBox(height: 4),
          const Text('سلام حسن خدابنده لو',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
              textAlign: TextAlign.right),
          const SizedBox(height: 8),
          const Text('روز تدریس را انتخاب کن.',
              style: TextStyle(color: kTextSub, height: 1.6),
              textAlign: TextAlign.right),
          const SizedBox(height: 16),
          _Card(child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('روز تدریس',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                  textAlign: TextAlign.right),
              const SizedBox(height: 12),
              Text(formatJalali(Jalali.now()),
                  style: const TextStyle(
                      fontWeight: FontWeight.bold, fontSize: 18),
                  textAlign: TextAlign.right),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(child: _OutlineBtn(label: 'روز قبل', onTap: () {})),
                  const SizedBox(width: 8),
                  Expanded(child: _PrimaryBtn(label: 'انتخاب تاریخ', onTap: () {})),
                  const SizedBox(width: 8),
                  Expanded(child: _OutlineBtn(label: 'روز بعد', onTap: () {})),
                ],
              ),
            ],
          )),
          const SizedBox(height: 12),
          const Row(
            children: [
              Expanded(child: _StatCard(label: 'کلاس این روز', value: '۳')),
              SizedBox(width: 10),
              Expanded(child: _StatCard(label: 'نیازمند اقدام', value: '۱')),
              SizedBox(width: 10),
              Expanded(child: _StatCard(label: 'تکمیل شده', value: '۲')),
            ],
          ),
          const SizedBox(height: 24),
          const Text('وضعیت کل کلاس‌های من',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              textAlign: TextAlign.right),
          const SizedBox(height: 12),
          ...['فقه ۷', 'اصول ۵', 'منطق ۳'].map((name) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _Card(child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(name,
                              style: const TextStyle(
                                  fontWeight: FontWeight.bold, fontSize: 16)),
                          const SizedBox(height: 4),
                          const Text('استاد حسن خدابنده لو',
                              style: TextStyle(color: kTextSub, fontSize: 12)),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: kGreenSoft,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text('امتیاز ۹۸',
                              style: TextStyle(
                                  fontWeight: FontWeight.bold, color: kGreen)),
                          SizedBox(height: 4),
                          Text('از ۱۰۰ • عالی',
                              style: TextStyle(fontSize: 11, color: kTextSub)),
                        ],
                      ),
                    ),
                  ],
                )),
              )),
        ],
      ),
    );
  }
}

// ============ Supervisor ============
class SupervisorScreen extends StatefulWidget {
  const SupervisorScreen({super.key});
  @override
  State<SupervisorScreen> createState() => _SupervisorScreenState();
}

class _SupervisorScreenState extends State<SupervisorScreen> {
  int tab = 0;
  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: _SegmentTab(
                    label: 'روزانه',
                    selected: tab == 0,
                    onTap: () => setState(() => tab = 0)),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _SegmentTab(
                    label: 'گزارش کلی',
                    selected: tab == 1,
                    onTap: () => setState(() => tab = 1)),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (tab == 0) ...[
            const Text('گزارش روزانه ناظر',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                textAlign: TextAlign.right),
            const SizedBox(height: 8),
            const Text('برای دیدن جزئیات هر شاخص، کارت را لمس کنید.',
                style: TextStyle(color: kTextSub, fontSize: 13),
                textAlign: TextAlign.right),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: kGreenSoft,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                children: [
                  const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('انتخاب تاریخ',
                          style: TextStyle(fontWeight: FontWeight.bold)),
                      SizedBox(height: 4),
                      Text('←', style: TextStyle(fontSize: 18)),
                    ],
                  ),
                  const Spacer(),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      const Text('امروز',
                          style: TextStyle(fontSize: 12, color: kTextSub)),
                      const SizedBox(height: 4),
                      Text(formatJalali(Jalali.now()),
                          style: const TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 15)),
                      const SizedBox(height: 4),
                      const Text('داخل بازه نیمسال',
                          style: TextStyle(fontSize: 11, color: kTextSub)),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            _Card(child: Column(
              children: [
                const Row(
                  children: [
                    Expanded(child: _StatCard(label: 'کلاس این روز', value: '۳')),
                    SizedBox(width: 10),
                    Expanded(child: _StatCard(label: 'برگزارشده', value: '۲')),
                    SizedBox(width: 10),
                    Expanded(child: _StatCard(label: 'ثبت‌نشده', value: '۱')),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    const Expanded(
                      child: _TintedStat(
                          value: '۰',
                          label: 'غیبت',
                          bg: Color(0xFFFBEAEA)),
                    ),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: _TintedStat(
                          value: '۱',
                          label: 'تأخیر',
                          bg: Color(0xFFFBEFE7)),
                    ),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: _TintedStat(
                          value: '۰',
                          label: 'محدوده ناقص',
                          bg: Color(0xFFEFEDF7)),
                    ),
                  ],
                ),
              ],
            )),
            const SizedBox(height: 24),
            const Text('موارد نیازمند توجه',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                textAlign: TextAlign.right),
            const SizedBox(height: 12),
            _Card(child: Row(
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: kGreenSoft,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text('پیگیری',
                      style: TextStyle(
                          color: kGreen,
                          fontWeight: FontWeight.bold,
                          fontSize: 12)),
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text('مورد فوری ثبت نشده',
                      style: TextStyle(fontWeight: FontWeight.bold),
                      textAlign: TextAlign.right),
                ),
                const Icon(Icons.circle,
                    color: Color(0xFF2E7D5B), size: 10),
              ],
            )),
          ] else ...[
            const Text('گزارش کلی نیمسال',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                textAlign: TextAlign.right),
            const SizedBox(height: 12),
            const Text('خلاصه عملکرد کلاس‌ها در بازه نیمسال جاری',
                style: TextStyle(color: kTextSub, fontSize: 13),
                textAlign: TextAlign.right),
          ],
        ],
      ),
    );
  }
}

// ============ Mobahasat ============
class MobahasatScreen extends StatelessWidget {
  const MobahasatScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final items = [
      ['بررسی قاعده لا ضرر', 'استاد محمدی', 'یکشنبه ۶ دی', '۱۲', 'فعال'],
      ['مباحثه اصول فقه', 'استاد رضایی', 'دوشنبه ۷ دی', '۸', 'در انتظار'],
      ['تحلیل روایات طهارت', 'استاد خدابنده لو', 'سه‌شنبه ۸ دی', '۱۵', 'فعال'],
    ];
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('مباحثات',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
              textAlign: TextAlign.right),
          const SizedBox(height: 8),
          const Text('فهرست جلسات مباحثه و گروه‌های فعال',
              style: TextStyle(color: kTextSub, fontSize: 13),
              textAlign: TextAlign.right),
          const SizedBox(height: 16),
          const Row(
            children: [
              Expanded(
                  child: _StatCard(label: 'گروه‌های فعال', value: '۲')),
              SizedBox(width: 10),
              Expanded(child: _StatCard(label: 'در انتظار', value: '۱')),
              SizedBox(width: 10),
              Expanded(child: _StatCard(label: 'کل گروه‌ها', value: '۳')),
            ],
          ),
          const SizedBox(height: 16),
          ...items.map((it) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _Card(child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: it[4] == 'فعال'
                                ? kGreenSoft
                                : const Color(0xFFFBEFE7),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(it[4],
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: it[4] == 'فعال'
                                    ? kGreen
                                    : const Color(0xFF9A6B00),
                              )),
                        ),
                        const Spacer(),
                        Expanded(
                          flex: 3,
                          child: Text(it[0],
                              style: const TextStyle(
                                  fontWeight: FontWeight.bold, fontSize: 15),
                              textAlign: TextAlign.right),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Text('${it[3]} شرکت‌کننده',
                            style: const TextStyle(
                                fontSize: 11, color: kTextSub)),
                        const SizedBox(width: 12),
                        Text(it[2],
                            style: const TextStyle(
                                fontSize: 11, color: kTextSub)),
                        const SizedBox(width: 12),
                        Text(it[1],
                            style: const TextStyle(
                                fontSize: 11, color: kTextSub)),
                      ],
                    ),
                  ],
                )),
              )),
        ],
      ),
    );
  }
}

// ============ Tollab ============
class TollabScreen extends StatelessWidget {
  const TollabScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final students = [
      ['محمد احمدی', 'پایه ۷', 'فعال', '۹۶'],
      ['علی رضایی', 'پایه ۷', 'فعال', '۸۸'],
      ['حسین کریمی', 'پایه ۶', 'فعال', '۹۲'],
      ['رضا موسوی', 'پایه ۶', 'غیرفعال', '۴۵'],
      ['مهدی نوری', 'پایه ۵', 'فعال', '۹۴'],
    ];
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('طلاب',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
              textAlign: TextAlign.right),
          const SizedBox(height: 8),
          const Text('فهرست طلاب مدرسه با وضعیت حضور و پایه',
              style: TextStyle(color: kTextSub, fontSize: 13),
              textAlign: TextAlign.right),
          const SizedBox(height: 16),
          const Row(
            children: [
              Expanded(child: _StatCard(label: 'کل طلاب', value: '۵')),
              SizedBox(width: 10),
              Expanded(child: _StatCard(label: 'فعال', value: '۴')),
              SizedBox(width: 10),
              Expanded(child: _StatCard(label: 'غیرفعال', value: '۱')),
            ],
          ),
          const SizedBox(height: 16),
          ...students.map((s) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _Card(child: Row(
                  children: [
                    Container(
                      width: 44, height: 44,
                      decoration: BoxDecoration(
                        color: s[2] == 'فعال'
                            ? kGreenSoft
                            : const Color(0xFFFBEAEA),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      alignment: Alignment.center,
                      child: Text(s[0].substring(0, 1),
                          style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: s[2] == 'فعال'
                                  ? kGreen
                                  : Colors.red[700])),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(s[0],
                              style: const TextStyle(
                                  fontWeight: FontWeight.bold, fontSize: 14)),
                          const SizedBox(height: 4),
                          Text('${s[1]} • ${s[2]}',
                              style: const TextStyle(
                                  fontSize: 11, color: kTextSub)),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text('${s[3]}٪',
                            style: const TextStyle(
                                fontWeight: FontWeight.bold, fontSize: 14)),
                        const SizedBox(height: 4),
                        const Text('حضور',
                            style: TextStyle(fontSize: 10, color: kTextSub)),
                      ],
                    ),
                  ],
                )),
              )),
        ],
      ),
    );
  }
}

// ============ Reusable Widgets ============
class _Card extends StatelessWidget {
  final Widget child;
  const _Card({required this.child});
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: kBorder),
      ),
      child: child,
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  const _StatCard({required this.label, required this.value});
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: kBorder),
      ),
      child: Column(
        children: [
          Text(value,
              style: const TextStyle(
                  fontSize: 24, fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          Text(label, style: const TextStyle(fontSize: 12, color: kTextSub)),
        ],
      ),
    );
  }
}

class _TintedStat extends StatelessWidget {
  final String value;
  final String label;
  final Color bg;
  const _TintedStat(
      {required this.value, required this.label, required this.bg});
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
      decoration: BoxDecoration(
          color: bg, borderRadius: BorderRadius.circular(16)),
      child: Column(
        children: [
          Text(value,
              style: const TextStyle(
                  fontSize: 20, fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          Text(label, style: const TextStyle(fontSize: 12, color: kTextSub)),
        ],
      ),
    );
  }
}

class _OutlineBtn extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  const _OutlineBtn({required this.label, required this.onTap});
  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFF2C3E3A)),
        ),
        alignment: Alignment.center,
        child: Text(label, style: const TextStyle(fontWeight: FontWeight.bold)),
      ),
    );
  }
}

class _PrimaryBtn extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  const _PrimaryBtn({required this.label, required this.onTap});
  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
            color: kGreen, borderRadius: BorderRadius.circular(14)),
        alignment: Alignment.center,
        child: Text(label,
            style: const TextStyle(
                color: Colors.white, fontWeight: FontWeight.bold)),
      ),
    );
  }
}

class _SegmentTab extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _SegmentTab(
      {required this.label, required this.selected, required this.onTap});
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: selected ? kGreen : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: selected ? kGreen : kBorder),
        ),
        alignment: Alignment.center,
        child: Text(label,
            style: TextStyle(
                color: selected ? Colors.white : Colors.black87,
                fontWeight: FontWeight.bold)),
      ),
    );
  }
}
