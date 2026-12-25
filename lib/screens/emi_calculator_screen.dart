import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../models/finance_models.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/charts.dart';
import '../widgets/finance_widgets.dart';

class EmiCalculatorScreen extends StatefulWidget {
  const EmiCalculatorScreen({super.key, required this.state});

  final AppStateController state;

  @override
  State<EmiCalculatorScreen> createState() => _EmiCalculatorScreenState();
}

class _EmiCalculatorScreenState extends State<EmiCalculatorScreen> {
  double _principal = 1000000;
  double _rate = 10.5;
  double _tenureValue = 5;
  bool _inYears = true;
  double _processingFeePercent = 0.5;
  LoanInterestType _interestType = LoanInterestType.reducing;
  DateTime _startDate = DateTime(DateTime.now().year, DateTime.now().month, 1);
  bool _showYearly = false;

  int get _tenureMonths =>
      (_inYears ? (_tenureValue * 12).round() : _tenureValue.round())
          .clamp(1, 360);

  LoanCalculationResult get _result => FinanceCalculator.calculateLoan(
        principal: _principal,
        annualRate: _rate,
        tenureMonths: _tenureMonths,
        interestType: _interestType,
        processingFeePercent: _processingFeePercent,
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

  void _copySummary(LoanCalculationResult calc) {
    final s = widget.state;
    final buf = StringBuffer()
      ..writeln('FinTrack — Loan EMI Summary')
      ..writeln('Loan Amount: ${s.money(calc.principal)}')
      ..writeln('Interest Rate: ${Formatters.formatPercent(calc.annualRate)} p.a. (${calc.interestType.label})')
      ..writeln('Tenure: ${Formatters.formatTenure(calc.tenureMonths)} (${calc.tenureMonths} months)')
      ..writeln('Monthly EMI: ${s.money(calc.monthlyEmi)}')
      ..writeln('Total Interest: ${s.money(calc.totalInterest)}')
      ..writeln('Total Payment: ${s.money(calc.totalPayment)}');
    if (calc.processingFeeAmount > 0) {
      buf.writeln('Processing Fee: ${s.money(calc.processingFeeAmount)}');
    }
    Clipboard.setData(ClipboardData(text: buf.toString()));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('EMI summary copied to clipboard')),
    );
  }

  Future<void> _saveAsLoanDialog() async {
    final titleCtrl = TextEditingController(text: 'New Loan');
    final lenderCtrl = TextEditingController();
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
              'Save Loan to Tracker',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            Text(
              '${widget.state.money(_principal)} • ${Formatters.formatPercent(_rate)} • ${Formatters.formatTenure(_tenureMonths)}',
              style: TextStyle(
                fontSize: 12.5,
                color: Theme.of(ctx).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: titleCtrl,
              decoration: const InputDecoration(
                labelText: 'Loan Title',
                hintText: 'e.g. Home Loan, Car Loan',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: lenderCtrl,
              decoration: const InputDecoration(
                labelText: 'Bank / Lender (optional)',
                hintText: 'e.g. Nabil Bank, Global IME',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: notesCtrl,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Notes (optional)',
                hintText: 'Due date, prepayment terms...',
              ),
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () => Navigator.of(ctx).pop(true),
                icon: const Icon(Icons.bookmark_add_rounded),
                label: const Text('Save Loan'),
              ),
            ),
          ],
        ),
      ),
    );

    if (saved == true) {
      final loan = SavedLoan(
        id: 'loan_${DateTime.now().microsecondsSinceEpoch}',
        title: titleCtrl.text.trim().isEmpty ? 'Saved Loan' : titleCtrl.text.trim(),
        lender: lenderCtrl.text.trim(),
        principal: _principal,
        annualRate: _rate,
        tenureMonths: _tenureMonths,
        interestType: _interestType,
        processingFeePercent: _processingFeePercent,
        startDate: _startDate,
        paidMonths: {},
        notes: notesCtrl.text.trim(),
      );
      widget.state.addLoan(loan);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Saved "${loan.title}" to Loans')),
        );
      }
    }
    titleCtrl.dispose();
    lenderCtrl.dispose();
    notesCtrl.dispose();
  }

  List<_YearlyLoanRow> _groupYearly(List<LoanScheduleRow> rows) {
    final map = <int, List<LoanScheduleRow>>{};
    for (final row in rows) {
      map.putIfAbsent(row.date.year, () => []).add(row);
    }
    return map.entries.map((entry) {
      final list = entry.value;
      return _YearlyLoanRow(
        year: entry.key,
        months: list.length,
        principal: list.fold(0.0, (s, r) => s + r.principalComponent),
        interest: list.fold(0.0, (s, r) => s + r.interestComponent),
        endingBalance: list.last.closingBalance,
      );
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.state;
    final calc = _result;
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final yearlyRows = _showYearly ? _groupYearly(calc.schedule) : const <_YearlyLoanRow>[];

    return Scaffold(
      appBar: AppBar(
        title: const Text('EMI Calculator'),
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
          // Interest Type Switch
          SegmentedButton<LoanInterestType>(
            segments: const [
              ButtonSegment(
                value: LoanInterestType.reducing,
                label: Text('Reducing Balance'),
                icon: Icon(Icons.trending_down_rounded, size: 18),
              ),
              ButtonSegment(
                value: LoanInterestType.flat,
                label: Text('Flat Rate'),
                icon: Icon(Icons.horizontal_rule_rounded, size: 18),
              ),
            ],
            selected: {_interestType},
            onSelectionChanged: (set) {
              setState(() => _interestType = set.first);
            },
          ),
          const SizedBox(height: 14),

          // Hero EMI Result Card
          Container(
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF1D4ED8), Color(0xFF0F3A8A)],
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
                      'Monthly EMI',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.8),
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
                        '${calc.tenureMonths} EMIs',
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
                    s.money(calc.monthlyEmi),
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
                      child: _ResultPill(
                        label: 'Total Interest',
                        value: s.money(calc.totalInterest),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _ResultPill(
                        label: 'Total Payable',
                        value: s.money(calc.totalPayment),
                      ),
                    ),
                  ],
                ),
                if (calc.processingFeeAmount > 0) ...[
                  const SizedBox(height: 8),
                  Text(
                    'Processing fee (${Formatters.formatPercent(_processingFeePercent)}): ${s.money(calc.processingFeeAmount)}',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.78),
                      fontSize: 11.5,
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: _saveAsLoanDialog,
                    style: FilledButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: const Color(0xFF1D4ED8),
                    ),
                    icon: const Icon(Icons.bookmark_add_rounded, size: 18),
                    label: const Text('Save to My Loans'),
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
                  SliderNumberInput(
                    label: 'Loan Amount',
                    value: _principal,
                    min: 10000,
                    max: 20000000,
                    step: 10000,
                    prefixText: '${s.currency.symbol} ',
                    activeColor: AppColors.loanBlue,
                    onChanged: (v) => setState(() => _principal = v),
                  ),
                  const Divider(height: 18),
                  SliderNumberInput(
                    label: 'Annual Interest Rate',
                    value: _rate,
                    min: 1,
                    max: 30,
                    step: 0.25,
                    decimalDigits: 2,
                    suffixText: ' %',
                    activeColor: AppColors.loanBlue,
                    onChanged: (v) => setState(() => _rate = v),
                  ),
                  const Divider(height: 18),
                  Row(
                    children: [
                      const Text(
                        'Tenure Unit',
                        style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
                      ),
                      const Spacer(),
                      ChoiceChip(
                        label: const Text('Years'),
                        selected: _inYears,
                        onSelected: (selected) {
                          if (!selected || _inYears) return;
                          setState(() {
                            _inYears = true;
                            _tenureValue = (_tenureValue / 12).clamp(1, 30).roundToDouble();
                          });
                        },
                      ),
                      const SizedBox(width: 8),
                      ChoiceChip(
                        label: const Text('Months'),
                        selected: !_inYears,
                        onSelected: (selected) {
                          if (!selected || !_inYears) return;
                          setState(() {
                            _inYears = false;
                            _tenureValue = (_tenureValue * 12).clamp(1, 360).roundToDouble();
                          });
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  SliderNumberInput(
                    label: _inYears ? 'Loan Tenure (Years)' : 'Loan Tenure (Months)',
                    value: _tenureValue,
                    min: 1,
                    max: _inYears ? 30 : 360,
                    step: 1,
                    suffixText: _inYears ? ' yrs' : ' mo',
                    helperText: '${Formatters.formatTenure(_tenureMonths)} total',
                    activeColor: AppColors.loanBlue,
                    onChanged: (v) => setState(() => _tenureValue = v),
                  ),
                  const Divider(height: 18),
                  SliderNumberInput(
                    label: 'Processing Fee',
                    value: _processingFeePercent,
                    min: 0,
                    max: 5,
                    step: 0.25,
                    decimalDigits: 2,
                    suffixText: ' %',
                    activeColor: AppColors.accent,
                    onChanged: (v) => setState(() => _processingFeePercent = v),
                  ),
                  const SizedBox(height: 6),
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

          // Donut Breakdown Card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  BreakdownDonutChart(
                    primaryRatio: calc.principalRatio,
                    primaryColor: AppColors.loanBlue,
                    secondaryColor: AppColors.accent,
                    centerTitle: 'Principal',
                    centerValue: '${(calc.principalRatio * 100).toStringAsFixed(0)}%',
                  ),
                  const SizedBox(width: 18),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Payment Breakdown',
                          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 12),
                        LegendDot(
                          color: AppColors.loanBlue,
                          label: 'Principal Amount',
                          value: s.money(calc.principal),
                          subValue: '${(calc.principalRatio * 100).toStringAsFixed(1)}% of total',
                        ),
                        const SizedBox(height: 10),
                        LegendDot(
                          color: AppColors.accent,
                          label: 'Total Interest',
                          value: s.money(calc.totalInterest),
                          subValue: '${(calc.interestRatio * 100).toStringAsFixed(1)}% of total',
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 18),

          // Schedule Header
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Repayment Schedule',
                  style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w700),
                ),
              ),
              ChoiceChip(
                label: const Text('Monthly'),
                selected: !_showYearly,
                onSelected: (_) => setState(() => _showYearly = false),
              ),
              const SizedBox(width: 6),
              ChoiceChip(
                label: const Text('Yearly'),
                selected: _showYearly,
                onSelected: (_) => setState(() => _showYearly = true),
              ),
            ],
          ),
          const SizedBox(height: 10),

          Card(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: _showYearly
                  ? _YearlyLoanTable(rows: yearlyRows, state: s)
                  : _MonthlyLoanTable(rows: calc.schedule, state: s),
            ),
          ),
        ],
      ),
    );
  }
}

class _ResultPill extends StatelessWidget {
  const _ResultPill({required this.label, required this.value});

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

class _MonthlyLoanTable extends StatelessWidget {
  const _MonthlyLoanTable({required this.rows, required this.state});

  final List<LoanScheduleRow> rows;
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
              Expanded(flex: 25, child: Text('Principal', textAlign: TextAlign.end, style: _hStyle)),
              Expanded(flex: 24, child: Text('Interest', textAlign: TextAlign.end, style: _hStyle)),
              Expanded(flex: 28, child: Text('Balance', textAlign: TextAlign.end, style: _hStyle)),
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
                    flex: 25,
                    child: Text(
                      Formatters.formatNumber(
                        row.principalComponent,
                        southAsianGrouping: state.southAsianGrouping,
                      ),
                      textAlign: TextAlign.end,
                      style: _vStyle,
                    ),
                  ),
                  Expanded(
                    flex: 24,
                    child: Text(
                      Formatters.formatNumber(
                        row.interestComponent,
                        southAsianGrouping: state.southAsianGrouping,
                      ),
                      textAlign: TextAlign.end,
                      style: _vStyle.copyWith(color: AppColors.accent),
                    ),
                  ),
                  Expanded(
                    flex: 28,
                    child: Text(
                      Formatters.formatNumber(
                        row.closingBalance,
                        southAsianGrouping: state.southAsianGrouping,
                      ),
                      textAlign: TextAlign.end,
                      style: _vStyle.copyWith(fontWeight: FontWeight.w600),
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

class _YearlyLoanRow {
  const _YearlyLoanRow({
    required this.year,
    required this.months,
    required this.principal,
    required this.interest,
    required this.endingBalance,
  });

  final int year;
  final int months;
  final double principal;
  final double interest;
  final double endingBalance;
}

class _YearlyLoanTable extends StatelessWidget {
  const _YearlyLoanTable({required this.rows, required this.state});

  final List<_YearlyLoanRow> rows;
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
              Expanded(flex: 22, child: Text('Year', style: _hStyle)),
              Expanded(flex: 25, child: Text('Principal', textAlign: TextAlign.end, style: _hStyle)),
              Expanded(flex: 25, child: Text('Interest', textAlign: TextAlign.end, style: _hStyle)),
              Expanded(flex: 28, child: Text('End Bal.', textAlign: TextAlign.end, style: _hStyle)),
            ],
          ),
        ),
        const Divider(height: 1),
        ...rows.map(
          (row) => Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                child: Row(
                  children: [
                    Expanded(
                      flex: 22,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${row.year}',
                            style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                          ),
                          Text(
                            '${row.months} mo',
                            style: TextStyle(
                              fontSize: 10.5,
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      flex: 25,
                      child: Text(
                        Formatters.formatNumber(
                          row.principal,
                          southAsianGrouping: state.southAsianGrouping,
                        ),
                        textAlign: TextAlign.end,
                        style: _vStyle,
                      ),
                    ),
                    Expanded(
                      flex: 25,
                      child: Text(
                        Formatters.formatNumber(
                          row.interest,
                          southAsianGrouping: state.southAsianGrouping,
                        ),
                        textAlign: TextAlign.end,
                        style: _vStyle.copyWith(color: AppColors.accent),
                      ),
                    ),
                    Expanded(
                      flex: 28,
                      child: Text(
                        Formatters.formatNumber(
                          row.endingBalance,
                          southAsianGrouping: state.southAsianGrouping,
                        ),
                        textAlign: TextAlign.end,
                        style: _vStyle.copyWith(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
            ],
          ),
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
