// ============================================================
// 薪跳 · 数据模型与本地存储（shared_preferences 持久化 JSON）
// ============================================================
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'engine.dart';

/// 收入（可序列化）
class IncomeData {
  String name;
  double amountYuan;
  String period; // 'monthly' | 'weekly'
  bool followSchedule;
  bool participateMultiplier;
  bool enabled;
  DateTime startDay;
  Map<String, double> bonuses; // 月度绩效：'yyyy-MM' -> 金额
  String prevSnapshot; // 工资变更前的旧配置（锁定旧收入用）
  String configBaseline; // 当前配置基准（用于变更检测）
  String snapshotDate; // 工资变更锁定日 'yyyy-MM-dd'（空 = 未锁定）

  IncomeData({
    required this.name,
    required this.amountYuan,
    this.period = 'monthly',
    this.followSchedule = true,
    this.participateMultiplier = true,
    this.enabled = true,
    DateTime? startDay,
    Map<String, double>? bonuses,
    this.prevSnapshot = '',
    this.configBaseline = '',
    this.snapshotDate = '',
  })  : bonuses = bonuses ?? {},
        startDay = startDay ??
            DateTime(DateTime.now().year, DateTime.now().month, 1);

  /// 某月绩效金额（元）
  double bonusFor(int year, int month) {
    return bonuses['$year-$month'] ?? 0;
  }

  /// 用于变更检测的配置键（不含快照字段）
  String configKey() => jsonEncode({
        'name': name,
        'amount': amountYuan,
        'period': period,
        'follow': followSchedule,
        'participate': participateMultiplier,
        'enabled': enabled,
        'startDay': startDay.toIso8601String(),
        'bonuses': bonuses,
      });

  Income toEngine() => Income(
        name: name,
        amountYuan: amountYuan,
        period: period,
        followSchedule: followSchedule,
        participateMultiplier: participateMultiplier,
        startDay: startDay,
        bonuses: bonuses,
      );

  Map<String, dynamic> toJson() => {
        'name': name,
        'amount': amountYuan,
        'period': period,
        'follow': followSchedule,
        'participate': participateMultiplier,
        'enabled': enabled,
        'startDay': startDay.toIso8601String(),
        'bonuses': bonuses,
        'prevSnapshot': prevSnapshot,
        'configBaseline': configBaseline,
        'snapshotDate': snapshotDate,
      };

  factory IncomeData.fromJson(Map<String, dynamic> j) => IncomeData(
        name: j['name'] as String,
        amountYuan: (j['amount'] as num).toDouble(),
        period: j['period'] as String? ?? 'monthly',
        followSchedule: j['follow'] as bool? ?? true,
        participateMultiplier: j['participate'] as bool? ?? true,
        enabled: j['enabled'] as bool? ?? true,
        startDay: DateTime.parse(j['startDay'] as String),
        bonuses: (j['bonuses'] as Map<String, dynamic>? ?? {})
            .map((k, v) => MapEntry(k, (v as num).toDouble())),
        prevSnapshot: j['prevSnapshot'] as String? ?? '',
        configBaseline: j['configBaseline'] as String? ?? '',
        snapshotDate: j['snapshotDate'] as String? ?? '',
      );
}

/// 工资条记录（扫描/手填）
class PayslipData {
  String month; // 'yyyy-MM'
  double gross; // 应发合计
  double net; // 实发合计
  double bonus; // 绩效
  double overtime; // 加班费
  String note; // 备注（如「纸质工资条 2026-07」）

  PayslipData({
    required this.month,
    required this.gross,
    this.net = 0,
    this.bonus = 0,
    this.overtime = 0,
    this.note = '',
  });

  Map<String, dynamic> toJson() => {
        'month': month,
        'gross': gross,
        'net': net,
        'bonus': bonus,
        'overtime': overtime,
        'note': note,
      };

  factory PayslipData.fromJson(Map<String, dynamic> j) => PayslipData(
        month: j['month'] as String,
        gross: (j['gross'] as num).toDouble(),
        net: (j['net'] as num?)?.toDouble() ?? 0,
        bonus: (j['bonus'] as num?)?.toDouble() ?? 0,
        overtime: (j['overtime'] as num?)?.toDouble() ?? 0,
        note: j['note'] as String? ?? '',
      );
}

/// 排班模式
class ScheduleData {
  final int mode; // 0 全天候 1 长白班 2 长夜班 3 两班倒 4 三班倒 5 自定义 6 自定义轮换
  final List<ShiftDef> rotationShifts;
  final int rotationAnchorYear;
  final int rotationAnchorMonth;
  final int rotationStartIdx;
  final Map<int, List<ShiftDef>> modeShifts; // 标准模式自定义班次时间

  const ScheduleData({
    this.mode = 1,
    this.rotationShifts = const [],
    this.rotationAnchorYear = 2026,
    this.rotationAnchorMonth = 1,
    this.rotationStartIdx = 0,
    this.modeShifts = const {},
  });

  static const modeNames = [
    '全天候',
    '长白班',
    '长夜班',
    '两班倒',
    '三班倒',
    '自定义',
    '自定义轮换',
  ];

  /// 默认轮换模板：白班休周六 / 中班休周五 / 夜班休周四（上六休一，按月轮换）
  static const defaultRotationShifts = [
    ShiftDef(
        name: '白班',
        startMin: 8 * 60,
        endMin: 17 * 60,
        breaks: [BreakRange(12 * 60, 13 * 60)],
        restWeekday: 5),
    ShiftDef(name: '中班', startMin: 16 * 60, endMin: 24 * 60, restWeekday: 4),
    ShiftDef(name: '夜班', startMin: 0, endMin: 8 * 60, restWeekday: 3),
  ];

  ScheduleMode get engineMode => ScheduleMode.values[mode];

  ScheduleCfg get cfg => ScheduleCfg(
        engineMode,
        rotationShifts: rotationShifts.isEmpty
            ? defaultRotationShifts
            : rotationShifts,
        rotationAnchorYear: rotationAnchorYear,
        rotationAnchorMonth: rotationAnchorMonth,
        rotationStartIdx: rotationStartIdx,
        modeShifts: modeShifts,
      );

  Map<String, dynamic> toJson() => {
        'mode': mode,
        'rotationShifts': rotationShifts.map((e) => e.toJson()).toList(),
        'rotationAnchorYear': rotationAnchorYear,
        'rotationAnchorMonth': rotationAnchorMonth,
        'rotationStartIdx': rotationStartIdx,
        'modeShifts': modeShifts.map(
            (k, v) => MapEntry('$k', v.map((e) => e.toJson()).toList())),
      };

  factory ScheduleData.fromJson(Map<String, dynamic> j) => ScheduleData(
        mode: j['mode'] as int? ?? 1,
        rotationShifts: (j['rotationShifts'] as List? ?? [])
            .map((e) => ShiftDef.fromJson(e as Map<String, dynamic>))
            .toList(),
        rotationAnchorYear: j['rotationAnchorYear'] as int? ?? 2026,
        rotationAnchorMonth: j['rotationAnchorMonth'] as int? ?? 1,
        rotationStartIdx: j['rotationStartIdx'] as int? ?? 0,
        modeShifts: (j['modeShifts'] as Map<String, dynamic>? ?? {}).map(
            (k, v) => MapEntry(int.parse(k),
                (v as List).map((e) => ShiftDef.fromJson(e as Map<String, dynamic>)).toList())),
      );
}

/// 特殊日（加班 / 请假 / 调休 / 排班覆盖 / 休息覆盖）
class SpecialDayData {
  String type; // 'overtime' | 'leave' | 'off' | 'shift' | 'rest'
  double mult;
  int shiftIdx; // 加班/覆盖的班次（presetShifts 索引）
  int leaveStart; // 分钟
  int leaveEnd;

  SpecialDayData({
    required this.type,
    this.mult = 1.0,
    this.shiftIdx = 0,
    this.leaveStart = 0,
    this.leaveEnd = 0,
  });

  static const presetShifts = [shiftBai, shiftYe, shiftZao, shiftZhong, shiftWan];

  SpecialDay toEngine() {
    switch (type) {
      case 'overtime':
        return SpecialDay.overtime(mult, shift: presetShifts[shiftIdx]);
      case 'leave':
        return SpecialDay.leave(leaveStart, leaveEnd);
      case 'shift':
        return SpecialDay.shiftOverride(presetShifts[shiftIdx]);
      case 'rest':
        return const SpecialDay.rest();
      default:
        return const SpecialDay.off();
    }
  }

  Map<String, dynamic> toJson() => {
        'type': type,
        'mult': mult,
        'shiftIdx': shiftIdx,
        'leaveStart': leaveStart,
        'leaveEnd': leaveEnd,
      };

  factory SpecialDayData.fromJson(Map<String, dynamic> j) => SpecialDayData(
        type: j['type'] as String,
        mult: (j['mult'] as num?)?.toDouble() ?? 1.0,
        shiftIdx: j['shiftIdx'] as int? ?? 0,
        leaveStart: j['leaveStart'] as int? ?? 0,
        leaveEnd: j['leaveEnd'] as int? ?? 0,
      );
}

/// 全局状态
class AppState {
  List<IncomeData> incomes;
  ScheduleData schedule;
  Map<String, SpecialDayData> specials; // 'y-m-d'
  int minUnitIdx; // 0元 1角 2分 3厘 4毫
  bool autoPrecision; // 自动提升精度：所选单位下每秒跳不动时，自动用更细单位显示
  int accentIdx; // 0..7
  int themeMode; // 0 跟随系统 1 深色 2 浅色
  int payDay; // 发薪日（1..28）
  String payRule; // 'day' | 'lastWorkday'
  bool holidayMark;
  int frameRateMode; // 0 跟随系统 1 锁定60Hz
  Map<String, bool> widgetFlags; // 小组件显示项开关
  String widgetIncome; // 小组件目标收入：'all' 或收入名
  String scheduleSnapshot; // 排班配置快照（锁定日之前的旧排班）
  String lockedDate; // 排班变更锁定日 'yyyy-MM-dd'（空 = 未锁定）
  List<PayslipData> payslips; // 工资条档案

  AppState({
    List<IncomeData>? incomes,
    this.schedule = const ScheduleData(),
    Map<String, SpecialDayData>? specials,
    this.minUnitIdx = 3,
    this.autoPrecision = true,
    this.accentIdx = 0,
    this.themeMode = 0,
    this.payDay = 15,
    this.payRule = 'day',
    this.holidayMark = true,
    this.frameRateMode = 0,
    Map<String, bool>? widgetFlags,
    this.widgetIncome = 'all',
    this.scheduleSnapshot = '',
    this.lockedDate = '',
    List<PayslipData>? payslips,
  })  : payslips = payslips ?? [],
        incomes = incomes ?? [IncomeData(name: '主工资', amountYuan: 5000)],
        specials = specials ?? {},
        widgetFlags = widgetFlags ??
            {
              'rate': true,
              'today': true,
              'month': true,
              'payday': true,
              'status': true,
              'badge': true,
              'work': true,
              'list': true,
              'curve': false,
            };

  static const minUnitNames = ['元', '角', '分', '厘', '毫'];
  static const minUnitMillis = [10000, 1000, 100, 10, 1];

  /// 金额格式化：按最小单位取整，显示位数 = 最小单位的位数
  String formatMoney(int millis) => formatMoneyWithDigits(millis, minUnitIdx);

  /// 按指定小数位格式化（自动精度模式下主页使用）
  String formatMoneyWithDigits(int millis, int digits) {
    final unit = minUnitMillis[minUnitIdx];
    final r = ((millis / unit).round()) * unit;
    if (r.abs() > 9007199254740991) return '0'; // 防御异常值
    final sign = r < 0 ? '-' : '';
    final abs = r.abs();
    final intPart = (abs ~/ 10000)
        .toString()
        .replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => ',');
    final d = digits.clamp(0, 4).toInt();
    if (d == 0) return '$sign$intPart';
    final frac = (abs % 10000).toString().padLeft(4, '0').substring(0, d);
    return '$sign$intPart.$frac';
  }

  Map<String, dynamic> toJson() => {
        'incomes': incomes.map((e) => e.toJson()).toList(),
        'schedule': schedule.toJson(),
        'specials': specials.map((k, v) => MapEntry(k, v.toJson())),
        'minUnit': minUnitIdx,
        'autoPrecision': autoPrecision,
        'accent': accentIdx,
        'themeMode': themeMode,
        'payDay': payDay,
        'payRule': payRule,
        'holidayMark': holidayMark,
        'frame': frameRateMode,
        'widgetFlags': widgetFlags,
        'widgetIncome': widgetIncome,
        'scheduleSnapshot': scheduleSnapshot,
        'lockedDate': lockedDate,
        'payslips': payslips.map((e) => e.toJson()).toList(),
      };

  factory AppState.fromJson(Map<String, dynamic> j) => AppState(
        incomes: (j['incomes'] as List? ?? [])
            .map((e) => IncomeData.fromJson(e as Map<String, dynamic>))
            .toList(),
        schedule: j['schedule'] == null
            ? ScheduleData()
            : ScheduleData.fromJson(j['schedule'] as Map<String, dynamic>),
        specials: (j['specials'] as Map? ?? {}).map((k, v) => MapEntry(
            k as String, SpecialDayData.fromJson(v as Map<String, dynamic>))),
        minUnitIdx: j['minUnit'] as int? ?? 3,
        autoPrecision: j['autoPrecision'] as bool? ?? true,
        accentIdx: j['accent'] as int? ?? 0,
        themeMode: j['themeMode'] as int? ?? 0,
        payDay: j['payDay'] as int? ?? 15,
        payRule: j['payRule'] as String? ?? 'day',
        holidayMark: j['holidayMark'] as bool? ?? true,
        frameRateMode: j['frame'] as int? ?? 0,
        widgetFlags: (j['widgetFlags'] as Map? ?? {})
            .map((k, v) => MapEntry(k as String, v as bool)),
        widgetIncome: j['widgetIncome'] as String? ?? 'all',
        scheduleSnapshot: j['scheduleSnapshot'] as String? ?? '',
        lockedDate: j['lockedDate'] as String? ?? '',
        payslips: (j['payslips'] as List? ?? [])
            .map((e) => PayslipData.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

/// 全局存储（ChangeNotifier）
class AppStore extends ChangeNotifier {
  AppState state;
  AppStore([AppState? s]) : state = s ?? AppState();

  static const _key = 'xintiao_state_v1';

  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_key);
      if (raw != null) {
        state = AppState.fromJson(jsonDecode(raw) as Map<String, dynamic>);
      }
    } catch (_) {}
    notifyListeners();
  }

  Future<void> save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, jsonEncode(state.toJson()));
  }

  void update(void Function(AppState s) fn) {
    // 记录变更前排班配置：用于检测排班变更并锁定旧收益
    final oldSnap = state.scheduleSnapshot.isEmpty
        ? jsonEncode(state.schedule.toJson())
        : state.scheduleSnapshot;
    fn(state);
    final newSnap = jsonEncode(state.schedule.toJson());
    if (newSnap != oldSnap) {
      // 排班变更：锁定到今天（此前收益按旧排班冻结，之后按新排班计算）
      final now = DateTime.now();
      state.scheduleSnapshot = oldSnap;
      state.lockedDate = '${now.year}-${now.month}-${now.day}';
    }
    // 收入/工资变更：锁定旧收入（换工作/调薪后，之前赚的不变）
    final now0 = DateTime.now();
    for (final inc in state.incomes) {
      final key = inc.configKey();
      if (inc.configBaseline.isEmpty) {
        inc.configBaseline = key; // 首次记录基准，不锁定
        continue;
      }
      if (inc.configBaseline != key) {
        inc.prevSnapshot = inc.configBaseline; // 旧配置冻结
        inc.configBaseline = key;
        inc.snapshotDate = '${now0.year}-${now0.month}-${now0.day}';
      }
    }
    save();
    notifyListeners();
  }

  /// 整体替换状态（导入备份时使用）
  void replaceState(AppState s) {
    state = s;
    save();
    notifyListeners();
  }

  ScheduleMode get engineMode => state.schedule.engineMode;

  ScheduleCfg get cfg => state.schedule.cfg;

  /// 锁定日之前的旧排班配置（无锁定返回 null）
  ScheduleCfg? get lockedCfg {
    if (state.lockedDate.isEmpty || state.scheduleSnapshot.isEmpty) {
      return null;
    }
    try {
      final sd = ScheduleData.fromJson(
          jsonDecode(state.scheduleSnapshot) as Map<String, dynamic>);
      return sd.cfg;
    } catch (_) {
      return null;
    }
  }

  /// 排班变更锁定日（无锁定返回 null）
  DateTime? get lockDate {
    if (state.lockedDate.isEmpty) return null;
    final p = state.lockedDate.split('-');
    if (p.length != 3) return null;
    final y = int.tryParse(p[0]);
    final m = int.tryParse(p[1]);
    final d = int.tryParse(p[2]);
    if (y == null || m == null || d == null) return null;
    return DateTime(y, m, d);
  }

  /// 某笔收入的旧配置（工资变更前的，用于锁定日之前）
  Income? oldIncomeOf(int idx) {
    if (idx < 0 || idx >= state.incomes.length) return null;
    final snap = state.incomes[idx].prevSnapshot;
    if (snap.isEmpty) return null;
    try {
      final old = IncomeData.fromJson(
          jsonDecode(snap) as Map<String, dynamic>);
      return old.toEngine();
    } catch (_) {
      return null;
    }
  }

  /// 某笔收入的工资变更锁定日
  DateTime? incLockOf(int idx) {
    if (idx < 0 || idx >= state.incomes.length) return null;
    final s = state.incomes[idx].snapshotDate;
    if (s.isEmpty) return null;
    final p = s.split('-');
    if (p.length != 3) return null;
    final y = int.tryParse(p[0]);
    final m = int.tryParse(p[1]);
    final d = int.tryParse(p[2]);
    if (y == null || m == null || d == null) return null;
    return DateTime(y, m, d);
  }

  /// 计算某笔收入的累计（含工资快照 + 排班快照 + 月度绩效）
  int accumulateIncome(int idx, DateTime start, DateTime now) {
    final inc = state.incomes[idx];
    return accumulateFull(
      start: start,
      now: now,
      specials: engineSpecials,
      income: inc.toEngine(),
      cfg: cfg,
      oldCfg: lockedCfg,
      schedLock: lockDate,
      oldIncome: oldIncomeOf(idx),
      incLock: incLockOf(idx),
    );
  }

  /// 某月的工资条（无则 null）
  PayslipData? payslipFor(int year, int month) {
    final k = '$year-$month';
    for (final p in state.payslips) {
      if (p.month == k) return p;
    }
    return null;
  }

  /// 工资条月：应发工资按排班权重分摊到每一天（毫/日）
  Map<int, int> distributePayslip(int year, int month) {
    final out = <int, int>{};
    final p = payslipFor(year, month);
    if (p == null) return out;
    final days = DateTime(year, month + 1, 0).day;
    final weights = <int, double>{};
    var totalW = 0.0;
    for (var d = 1; d <= days; d++) {
      final ivs = dayIntervals(
          DateTime(year, month, d), engineMode, engineSpecials, cfg);
      var w = 0.0;
      for (final iv in ivs) {
        w += (iv.endMinAbs - iv.startMinAbs) * 60 * iv.mult;
      }
      weights[d] = w;
      totalW += w;
    }
    if (totalW <= 0) return out;
    final grossMillis = (p.gross * 10000).round();
    for (final e in weights.entries) {
      if (e.value <= 0) {
        out[e.key] = 0;
        continue;
      }
      out[e.key] = (grossMillis * e.value / totalW).round();
    }
    return out;
  }

  /// 全量累计：过去的工资条月用真实应发替代估算，其余按引擎
  int accumulateIncomeWithPayslips(int idx, DateTime start, DateTime now) {
    final inc = state.incomes[idx];
    var total = 0;
    var cur = DateTime(start.year, start.month, 1);
    final lastMonth = DateTime(now.year, now.month, 1);
    while (!cur.isAfter(lastMonth)) {
      final isCurMonth =
          cur.year == now.year && cur.month == now.month;
      final p = payslipFor(cur.year, cur.month);
      if (p != null && !isCurMonth) {
        // 过去的工资条月：用真实应发
        total += (p.gross * 10000).round();
      } else {
        final mStart = DateTime(cur.year, cur.month, 1);
        final from =
            inc.startDay.isAfter(mStart) ? inc.startDay : mStart;
        final mEnd = isCurMonth
            ? now
            : DateTime(cur.year, cur.month + 1, 0, 23, 59);
        if (!from.isAfter(mEnd)) {
          total += accumulateIncome(idx, from, mEnd);
        }
      }
      cur = DateTime(cur.year, cur.month + 1, 1);
    }
    return total;
  }

  Map<String, SpecialDay> get engineSpecials =>
      state.specials.map((k, v) => MapEntry(k, v.toEngine()));

  List<Income> get engineIncomes => state.incomes
      .where((e) => e.enabled)
      .map((e) => e.toEngine())
      .toList();
}
