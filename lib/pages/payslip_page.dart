// ============================================================
// 薪跳 · 工资条页（扫描/手填，按月存档，分摊到每天）
// ============================================================
import 'package:flutter/material.dart';
import '../core/ocr_service.dart';
import '../core/store.dart';
import '../core/theme.dart';

class PayslipPage extends StatelessWidget {
  final AppStore store;
  const PayslipPage({super.key, required this.store});

  Future<void> _scan(BuildContext context) async {
    final lines = await OcrService.pickAndRecognize();
    if (!context.mounted) return;
    if (lines.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('未识别到文字，请换一张清晰的工资条')));
      return;
    }
    final parsed = OcrService.parsePayslip(lines);
    if (!context.mounted) return;
    final saved = await showModalBottomSheet<PayslipData>(
      context: context,
      isScrollControlled: true,
      backgroundColor: C.card(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => _PayslipSheet(parsed: parsed),
    );
    if (saved == null) return;
    store.update((st) {
      st.payslips.removeWhere((e) => e.month == saved.month);
      st.payslips.add(saved);
    });
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('已保存 ${saved.month} 工资条')));
    }
  }

  Future<void> _manual(BuildContext context) async {
    final saved = await showModalBottomSheet<PayslipData>(
      context: context,
      isScrollControlled: true,
      backgroundColor: C.card(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => const _PayslipSheet(parsed: {}),
    );
    if (saved == null) return;
    store.update((st) {
      st.payslips.removeWhere((e) => e.month == saved.month);
      st.payslips.add(saved);
    });
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('已保存 ${saved.month} 工资条')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final s = store.state;
        final accent = Theme.of(context).colorScheme.primary;
        final slips = List.of(s.payslips)
          ..sort((a, b) => b.month.compareTo(a.month));
        return Scaffold(
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            scrolledUnderElevation: 0,
            leading: IconButton(
              icon: Icon(Icons.chevron_left, color: accent, size: 30),
              onPressed: () => Navigator.pop(context),
            ),
            title: const Text('工资条',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 30),
            children: [
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: C.accentDim(context),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: accent.withAlpha(140)),
                ),
                child: Text(
                  '纸质工资条拍照、线上工资条截图都可以识别。保存后，该月工资按排班权重自动分摊到每一天（点日历可查每天实得）。',
                  style: TextStyle(
                      fontSize: 11, color: C.dim(context), height: 1.7),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                          backgroundColor: accent,
                          foregroundColor: const Color(0xFF06231A)),
                      onPressed: () => _scan(context),
                      icon: const Icon(Icons.document_scanner_outlined,
                          size: 18),
                      label: const Text('扫描工资条',
                          style: TextStyle(fontWeight: FontWeight.w800)),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _manual(context),
                      icon: const Icon(Icons.edit, size: 16),
                      label: const Text('手动添加'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text('已存工资条（${slips.length} 条）',
                  style: TextStyle(fontSize: 12, color: C.dim(context))),
              const SizedBox(height: 8),
              if (slips.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 30),
                  child: Center(
                    child: Text('还没有工资条记录\n点上方按钮开始',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            fontSize: 12, color: C.dim(context), height: 1.7)),
                  ),
                ),
              for (final p in slips)
                Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: C.card(context),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: C.line(context)),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${p.month.split('-')[0]} 年 ${p.month.split('-')[1]} 月',
                              style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w800),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '应发 ¥${p.gross.toStringAsFixed(2)} · 实发 ¥${p.net.toStringAsFixed(2)}'
                              '${p.bonus > 0 ? '\n绩效 ¥${p.bonus.toStringAsFixed(0)}' : ''}'
                              '${p.overtime > 0 ? ' · 加班费 ¥${p.overtime.toStringAsFixed(0)}' : ''}',
                              style: TextStyle(
                                  fontSize: 11,
                                  color: C.dim(context),
                                  height: 1.6),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: Icon(Icons.delete_outline,
                            color: C.red(context)),
                        onPressed: () => store.update((st) =>
                            st.payslips
                                .removeWhere((e) => e.month == p.month)),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

// ============================================================
// 工资条编辑弹层
// ============================================================
class _PayslipSheet extends StatefulWidget {
  final Map<String, double> parsed;
  const _PayslipSheet({required this.parsed});

  @override
  State<_PayslipSheet> createState() => _PayslipSheetState();
}

class _PayslipSheetState extends State<_PayslipSheet> {
  late final TextEditingController _gross;
  late final TextEditingController _net;
  late final TextEditingController _bonus;
  late final TextEditingController _ot;
  late final TextEditingController _note;
  late DateTime _month;

  @override
  void initState() {
    super.initState();
    final p = widget.parsed;
    _month = p['year'] != null && p['month'] != null
        ? DateTime(p['year']!.toInt(), p['month']!.toInt(), 1)
        : DateTime(DateTime.now().year, DateTime.now().month, 1);
    _gross = TextEditingController(text: _fmt(p['gross']));
    _net = TextEditingController(text: _fmt(p['net']));
    _bonus = TextEditingController(text: _fmt(p['bonus']));
    _ot = TextEditingController(text: _fmt(p['overtime']));
    _note = TextEditingController();
  }

  String _fmt(double? v) =>
      (v == null || v <= 0) ? '' : v.toStringAsFixed(2);

  @override
  void dispose() {
    _gross.dispose();
    _net.dispose();
    _bonus.dispose();
    _ot.dispose();
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    return Padding(
      padding: EdgeInsets.only(
          left: 20,
          right: 20,
          top: 12,
          bottom: MediaQuery.of(context).viewInsets.bottom + 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                  color: C.line(context), borderRadius: BorderRadius.circular(2)),
            ),
          ),
          const SizedBox(height: 12),
          const Text('工资条信息（识别结果可修改）',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: () async {
              final picked = await showDatePicker(
                context: context,
                initialDate: _month,
                firstDate: DateTime(2015, 1, 1),
                lastDate: DateTime(DateTime.now().year,
                    DateTime.now().month, 1),
                helpText: '选择工资所属月份',
              );
              if (picked != null) {
                setState(
                    () => _month = DateTime(picked.year, picked.month, 1));
              }
            },
            icon: Icon(Icons.event, size: 16, color: accent),
            label: Text(
              '${_month.year} 年 ${_month.month} 月',
              style: TextStyle(fontSize: 13, color: accent),
            ),
          ),
          const SizedBox(height: 10),
          _field('应发工资（元）', _gross),
          _field('实发工资（元）', _net),
          _field('绩效（元）', _bonus),
          _field('加班费（元）', _ot),
          _field('备注（可选）', _note),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              style: FilledButton.styleFrom(
                  backgroundColor: accent,
                  foregroundColor: const Color(0xFF06231A)),
              onPressed: () {
                final gross = double.tryParse(_gross.text.trim()) ?? 0;
                if (gross <= 0) return;
                Navigator.pop(
                  context,
                  PayslipData(
                    month: '${_month.year}-${_month.month}',
                    gross: gross,
                    net: double.tryParse(_net.text.trim()) ?? 0,
                    bonus: double.tryParse(_bonus.text.trim()) ?? 0,
                    overtime: double.tryParse(_ot.text.trim()) ?? 0,
                    note: _note.text.trim(),
                  ),
                );
              },
              child: const Text('保存工资条',
                  style: TextStyle(fontWeight: FontWeight.w800)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _field(String label, TextEditingController ctrl) {
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: TextField(
        controller: ctrl,
        keyboardType: TextInputType.number,
        decoration: InputDecoration(
          labelText: label,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
          isDense: true,
        ),
      ),
    );
  }
}
