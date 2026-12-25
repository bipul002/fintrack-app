import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../models/finance_models.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/charts.dart';
import '../widgets/finance_widgets.dart';

class DepositCalculatorScreen extends StatefulWidget {
  const DepositCalculatorScreen({super.key, required this.state});

  final AppStateController state;

  @override
  State<DepositCalculatorScreen> createState() =>
      _DepositCalculatorScreenState();
}

class _DepositCalculatorScreenState extends State<DepositCalculatorScreen> {
  DepositType _depositType = DepositType.recurring;
  double _monthlyAmount = 10000;
  double _fixedAmount = 250000;
  double _rate = 8.0;
  double _tenureMonths = 24;
  CompoundingFrequency _compounding = CompoundingFrequency.quarterly;
  DateTime _startDate = DateTime(DateTime.now().year, DateTime.now().month, 1);

  double get _activeAmount =>
      _depositType == DepositType.recurring ? _monthlyAmount : _fixedAmount;

  DepositCalculationResult get _result => FinanceCalculator.calculateDeposit(
        type: _depositType,
        amount: _activeAmount,
        annualRate: _rate,
        tenureMonths: _tenureMonths.round(),
        compounding: _compounding,
        startDate: _startDate,
      );

  Future<void> _pickStartDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _startDate,
      firstDate: DateTime(2015),
      lastDate: DateTime(2050),
    );
    if (picked != null) {
      setState(() => _startDate = picked);
    }
  }

  void _copySummary(DepositCalculationResult calc) {
    final s = widget.state;
    final buf = StringBuffer()
      ..writeln('FinTrack — ${calc.type.label} Summary')
      ..writeln(calc.type == DepositType.recurring
          ? 'Monthly Deposit: ${s.money(calc.amount)}'
          : 'Deposit Principal: ${s.money(calc.amount)}')
      ..writeln('Interest Rate: ${Formatters.formatPercent(calc.annualRate)} p.a.')
      ..writeln('Compounding: ${calc.compounding.label}')
      ..writeln('Tenure: ${Formatters.formatTenure(calc.tenureMonths)} (${calc.tenureMonths} months)')
      ..writeln('Total Deposited: ${s.money(calc.totalDeposited)}')
      ..writeln('Total Interest Earned: ${s.money(calc.totalInterest)}')
      ..writeln('Maturity Amount: ${s.money(calc.maturityAmount)}');
    Clipboard.setData(ClipboardData(text: buf.toString()));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Deposit summary copied to clipboard')),
    );
  }

  Future<void> _saveDepositDialog() async {
    final titleCtrl = TextEditingController(
      text: _depositType == DepositType.recurring
          ? 'Monthly Savings Plan'
          : 'Fixed Deposit Plan',
    );
    final bankCtrl = TextEditingController();
    final notesCtrl = TextEditingController();

    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          4,
          20,
          MediaQuery.of(ctx).viewInsets.bottom + 24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Save Deposit to Tracker',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            Text(
              '${_depositType.shortLabel} • ${widget.state.money(_activeAmount)}${_depositType == DepositType.recurring ? '/mo' : ''} • ${Formatters.formatPercent(_rate)} • ${Formatters.formatTenure(_tenureMonths.round())}',
              style: TextStyle(
                fontSize: 12.5,
                color: Theme.of(ctx).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: titleCtrl,
              decoration: const InputDecoration(
                labelText: 'Deposit Title',
                hintText: 'e.g. Emergency Fund, Child Education FD',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: bankCtrl,
              decoration: const InputDecoration(
                labelText: 'Bank / Cooperative (optional)',
                hintText: 'e.g. Nabil Bank, NIC Asia',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: notesCtrl,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Notes (optional)',
                hintText: 'Auto-debit date, renewal instructions...',
              ),
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () => Navigator.of(ctx).pop(true),
                icon: const Icon(Icons.bookmark_add_rounded),
                label: const Text('Save Deposit'),
              ),
            ),
          ],
        ),
      ),
    );

    if (saved == true) {
      final dep = SavedDeposit(
        id: 'dep_${DateTime.now().microsecondsSinceEpoch}',
        title: titleCtrl.text.trim().isEmpty ? 'Saved Deposit' : titleCtrl.text.trim(),
        institution: bankCtrl.text.trim(),
        type: _depositType,
        amount: _activeAmount,
        annualRate: _rate,
        tenureMonths: _tenureMonths.round(),
        compounding: _compounding,
        startDate: _startDate,
        paidMonths: _depositType == DepositType.fixed ? {1} : {},
        notes: notesCtrl.text.trim(),
      );
      widget.state.addDeposit(dep);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Saved "${dep.title}" to Deposits')),
        );
      }
    }
    titleCtrl.dispose();
    bankCtrl.dispose();
    notesCtrl.dispose();
  }

  List<GrowthBarData> _buildChartBars(DepositCalculationResult calc) {
    final rows = calc.schedule;
    if (rows.isEmpty) return const [];
    final sampleCount = math.min(6, rows.length);
    final bars = <GrowthBarData>[];
    for (int i = 0; i < sampleCount; i++) {
      final idx = sampleCount == 1
          ? 0
          : ((rows.length - 1) * i / (sampleCount - 1)).round();
      final row = rows[idx];
      bars.add(
        GrowthBarData(
          label: 'M${row.monthNumber}',
          baseValue: row.cumulativeDeposited,
          interestValue: row.cumulativeInterest,
        ),
      );
    }
    return bars;
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.state;
    final calc = _result;
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    final bars = _buildChartBars(calc);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Deposit Calculator'),
        actions: [
          IconButton(
            tooltip: 'Copy summary',
            onPressed: () => _copySummary(calc),
            icon: const Icon(Icons.copy_rounded),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 30),
        children: [
          // RD / FD Switch
          SegmentedButton<DepositType>(
            segments: const [
              ButtonSegment(
                value: DepositType.recurring,
                label: Text('Monthly (RD)'),
                icon: Icon(Icons.calendar_month_rounded, size: 18),
              ),
              ButtonSegment(
                value: DepositType.fixed,
                label: Text('Fixed (FD)'),
                icon: Icon(Icons.lock_clock_rounded, size: 18),
              ),
            ],
            selected: {_depositType},
            onSelectionChanged: (set) {
              setState(() => _depositType = set.first);
            },
          ),
          const SizedBox(height: 14),

          // Hero Result Card
          Container(
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppColors.primary, Color(0xFF0A4E3B)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(20),
            ),
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      'Estimated Maturity Value',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.82),
                        fontSize: 13,
                      ),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        Formatters.formatMonthYear(
                          FinanceCalculator.addMonths(_startDate, calc.tenureMonths),
                        ),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    s.money(calc.maturityAmount),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 32,
                      fontWeight: FontWeight.w800,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: _DepPill(
                        label: 'Total Deposited',
                        value: s.money(calc.totalDeposited),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _DepPill(
                        label: 'Interest Earned',
                        value: '+${s.money(calc.totalInterest)}',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: _saveDepositDialog,
                    style: FilledButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: AppColors.primary,
                    ),
                    icon: const Icon(Icons.bookmark_add_rounded, size: 18),
                    label: const Text('Save to My Deposits'),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),

          // Inputs Card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (_depositType == DepositType.recurring)
                    SliderNumberInput(
                      label: 'Monthly Deposit Amount',
                      value: _monthlyAmount,
                      min: 500,
                      max: 500000,
                      step: 500,
                      prefixText: '${s.currency.symbol} ',
                      helperText: 'Deposited every month',
                      onChanged: (v) => setState(() => _monthlyAmount = v),
                    )
                  else
                    SliderNumberInput(
                      label: 'Fixed Deposit Principal',
                      value: _fixedAmount,
                      min: 5000,
                      max: 20000000,
                      step: 5000,
                      prefixText: '${s.currency.symbol} ',
                      helperText: 'One-time lump sum deposit',
                      onChanged: (v) => setState(() => _fixedAmount = v),
                    ),
                  const Divider(height: 18),
                  SliderNumberInput(
                    label: 'Annual Interest Rate',
                    value: _rate,
                    min: 1,
                    max: 20,
                    step: 0.25,
                    decimalDigits: 2,
                    suffixText: ' %',
                    onChanged: (v) => setState(() => _rate = v),
                  ),
                  const Divider(height: 18),
                  SliderNumberInput(
                    label: 'Deposit Tenure (Months)',
                    value: _tenureMonths,
                    min: 3,
                    max: 120,
                    step: 1,
                    suffixText: ' mo',
                    helperText: '${Formatters.formatTenure(_tenureMonths.round())} total',
                    onChanged: (v) => setState(() => _tenureMonths = v),
                  ),
                  const Divider(height: 18),
                  const Text(
                    'Interest Compounding',
                    style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: CompoundingFrequency.values.map((freq) {
                      return ChoiceChip(
                        label: Text(freq.label, style: const TextStyle(fontSize: 12)),
                        selected: _compounding == freq,
                        onSelected: (selected) {
                          if (selected) setState(() => _compounding = freq);
                        },
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Text(
                        'Start Date',
                        style: TextStyle(fontSize: 13.5, color: muted),
                      ),
                      const Spacer(),
                      TextButton.icon(
                        onPressed: _pickStartDate,
                        icon: const Icon(Icons.calendar_today_rounded, size: 16),
                        label: Text(Formatters.formatShortDate(_startDate)),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 14),

          // Growth Chart Card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Deposit Growth Over Time',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 12),
                  StackedGrowthChart(
                    bars: bars,
                    baseColor: AppColors.primary,
                    interestColor: AppColors.accent,
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: LegendDot(
                          color: AppColors.primary,
                          label: 'Deposited',
                          value: s.money(calc.totalDeposited),
                          subValue: '${(calc.depositRatio * 100).toStringAsFixed(1)}%',
                        ),
                      ),
                      Expanded(
                        child: LegendDot(
                          color: AppColors.accent,
                          label: 'Interest Earned',
                          value: s.money(calc.totalInterest),
                          subValue: '${(calc.interestRatio * 100).toStringAsFixed(1)}%',
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 18),

          // Month-by-Month Schedule
          Text(
            'Month-by-Month Deposit Details (${calc.tenureMonths})',
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 10),
          Card(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: MonthlyDepositTable(rows: calc.schedule, state: s),
            ),
          ),
        ],
      ),
    );
  }
}

class _DepPill extends StatelessWidget {
  const _DepPill({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.78),
              fontSize: 11,
            ),
          ),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 14.5,
                fontWeight: FontWeight.w700,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class MonthlyDepositTable extends StatelessWidget {
  const MonthlyDepositTable({
    super.key,
    required this.rows,
    required this.state,
  });

  final List<DepositScheduleRow> rows;
  final AppStateController state;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final headerBg = theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.55);

    return Column(
      children: [
        Container(
          color: headerBg,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: const Row(
            children: [
              Expanded(flex: 23, child: Text('Month', style: _hStyle)),
              Expanded(flex: 24, child: Text('Deposit', textAlign: TextAlign.end, style: _hStyle)),
              Expanded(flex: 24, child: Text('Interest', textAlign: TextAlign.end, style: _hStyle)),
              Expanded(flex: 29, child: Text('Balance', textAlign: TextAlign.end, style: _hStyle)),
            ],
          ),
        ),
        const Divider(height: 1),
        ListView.separated(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: rows.length,
          separatorBuilder: (_, _) => const Divider(height: 1),
          itemBuilder: (context, index) {
            final row = rows[index];
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              child: Row(
                children: [
                  Expanded(
                    flex: 23,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '#${row.monthNumber}',
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                        ),
                        Text(
                          Formatters.formatMonthYear(row.date),
                          style: TextStyle(
                            fontSize: 10.5,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    flex: 24,
                    child: Text(
                      Formatters.formatNumber(
                        row.depositAmount,
                        southAsianGrouping: state.southAsianGrouping,
                      ),
                      textAlign: TextAlign.end,
                      style: _vStyle,
                    ),
                  ),
                  Expanded(
                    flex: 24,
                    child: Text(
                      '+${Formatters.formatNumber(row.interestEarned, southAsianGrouping: state.southAsianGrouping)}',
                      textAlign: TextAlign.end,
                      style: _vStyle.copyWith(color: AppColors.primary),
                    ),
                  ),
                  Expanded(
                    flex: 29,
                    child: Text(
                      Formatters.formatNumber(
                        row.closingBalance,
                        southAsianGrouping: state.southAsianGrouping,
                      ),
                      textAlign: TextAlign.end,
                      style: _vStyle.copyWith(fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ],
    );
  }
}

const TextStyle _hStyle = TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700);
const TextStyle _vStyle = TextStyle(
  fontSize: 12,
  fontFeatures: [FontFeature.tabularFigures()],
);
