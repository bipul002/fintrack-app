import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../models/finance_models.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/charts.dart';
import '../widgets/finance_widgets.dart';

class DepositDetailScreen extends StatelessWidget {
  const DepositDetailScreen({
    super.key,
    required this.state,
    required this.depositId,
  });

  final AppStateController state;
  final String depositId;

  SavedDeposit? _find() {
    for (final d in state.deposits) {
      if (d.id == depositId) return d;
    }
    return null;
  }

  void _copySchedule(BuildContext context, SavedDeposit dep, DepositCalculationResult calc) {
    final buf = StringBuffer()
      ..writeln('${dep.title} (${dep.type.label})')
      ..writeln(dep.institution.isEmpty ? '' : 'Bank: ${dep.institution}')
      ..writeln('Rate: ${Formatters.formatPercent(dep.annualRate)} p.a. • ${dep.compounding.label}')
      ..writeln('Tenure: ${dep.tenureMonths} months')
      ..writeln('Deposited: ${state.money(calc.totalDeposited)} | Interest: ${state.money(calc.totalInterest)} | Maturity: ${state.money(calc.maturityAmount)}')
      ..writeln('---')
      ..writeln('Mo | Date | Deposit | Interest | Balance | Status');
    for (final r in calc.schedule) {
      final status = dep.paidMonths.contains(r.monthNumber) ? 'Done' : 'Pending';
      buf.writeln(
        '#${r.monthNumber} | ${Formatters.formatMonthYear(r.date)} | ${state.money(r.depositAmount)} | +${state.money(r.interestEarned)} | ${state.money(r.closingBalance)} | $status',
      );
    }
    Clipboard.setData(ClipboardData(text: buf.toString()));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Deposit monthly schedule copied')),
    );
  }

  Future<void> _confirmDelete(BuildContext context, SavedDeposit dep) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Deposit?'),
        content: Text('Remove "${dep.title}" and its monthly tracking history?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok == true && context.mounted) {
      state.deleteDeposit(dep.id);
      Navigator.of(context).pop();
    }
  }

  Future<void> _editMeta(BuildContext context, SavedDeposit dep) async {
    final titleCtrl = TextEditingController(text: dep.title);
    final bankCtrl = TextEditingController(text: dep.institution);
    final notesCtrl = TextEditingController(text: dep.notes);

    final save = await showModalBottomSheet<bool>(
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
              'Edit Deposit Details',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: titleCtrl,
              decoration: const InputDecoration(labelText: 'Title'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: bankCtrl,
              decoration: const InputDecoration(labelText: 'Bank / Institution'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: notesCtrl,
              maxLines: 2,
              decoration: const InputDecoration(labelText: 'Notes'),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () => Navigator.of(ctx).pop(true),
                child: const Text('Save Changes'),
              ),
            ),
          ],
        ),
      ),
    );

    if (save == true) {
      state.updateDeposit(
        dep.copyWith(
          title: titleCtrl.text.trim().isEmpty ? dep.title : titleCtrl.text.trim(),
          institution: bankCtrl.text.trim(),
          notes: notesCtrl.text.trim(),
        ),
      );
    }
    titleCtrl.dispose();
    bankCtrl.dispose();
    notesCtrl.dispose();
  }

  List<GrowthBarData> _chartBars(DepositCalculationResult calc) {
    final rows = calc.schedule;
    if (rows.isEmpty) return const [];
    final count = math.min(6, rows.length);
    return List.generate(count, (i) {
      final idx = count == 1 ? 0 : ((rows.length - 1) * i / (count - 1)).round();
      final r = rows[idx];
      return GrowthBarData(
        label: 'M${r.monthNumber}',
        baseValue: r.cumulativeDeposited,
        interestValue: r.cumulativeInterest,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        final dep = _find();
        if (dep == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Deposit Detail')),
            body: const Center(child: Text('Deposit not found')),
          );
        }
        final calc = dep.calculation;
        final muted = Theme.of(context).colorScheme.onSurfaceVariant;

        return Scaffold(
          appBar: AppBar(
            title: Text(dep.title, maxLines: 1, overflow: TextOverflow.ellipsis),
            actions: [
              IconButton(
                tooltip: 'Copy schedule',
                onPressed: () => _copySchedule(context, dep, calc),
                icon: const Icon(Icons.copy_rounded),
              ),
              IconButton(
                tooltip: 'Edit',
                onPressed: () => _editMeta(context, dep),
                icon: const Icon(Icons.edit_outlined),
              ),
              IconButton(
                tooltip: 'Delete',
                onPressed: () => _confirmDelete(context, dep),
                icon: const Icon(Icons.delete_outline_rounded),
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 30),
            children: [
              // Summary Hero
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
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            dep.type.label,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const Spacer(),
                        Text(
                          '${Formatters.formatPercent(dep.annualRate)} p.a.',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Current Tracked Balance',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.78),
                        fontSize: 12,
                      ),
                    ),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        state.money(dep.currentBalance),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 30,
                          fontWeight: FontWeight.w800,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: dep.progress,
                        minHeight: 7,
                        backgroundColor: Colors.white.withValues(alpha: 0.2),
                        valueColor: const AlwaysStoppedAnimation(Color(0xFF86EFAC)),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Text(
                          '${dep.completedMonths} of ${dep.tenureMonths} months completed',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.85),
                            fontSize: 12,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          '${(dep.progress * 100).round()}%',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 12),

              // Key Stats Grid
              Row(
                children: [
                  Expanded(
                    child: MetricTile(
                      label: 'Maturity Value',
                      value: state.compactMoney(calc.maturityAmount),
                      subtitle: Formatters.formatMonthYear(dep.maturityDate),
                      icon: Icons.flag_rounded,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: MetricTile(
                      label: 'Total Interest',
                      value: '+${state.compactMoney(calc.totalInterest)}',
                      subtitle: dep.compounding.label,
                      icon: Icons.trending_up_rounded,
                      color: AppColors.accent,
                    ),
                  ),
                ],
              ),

              if (dep.institution.isNotEmpty || dep.notes.isNotEmpty) ...[
                const SizedBox(height: 12),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (dep.institution.isNotEmpty)
                          Row(
                            children: [
                              Icon(Icons.account_balance_outlined, size: 16, color: muted),
                              const SizedBox(width: 6),
                              Text(
                                dep.institution,
                                style: const TextStyle(fontWeight: FontWeight.w600),
                              ),
                            ],
                          ),
                        if (dep.notes.isNotEmpty) ...[
                          if (dep.institution.isNotEmpty) const SizedBox(height: 6),
                          Text(
                            dep.notes,
                            style: TextStyle(fontSize: 12.5, color: muted),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],

              const SizedBox(height: 12),

              // Growth Chart
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Growth Projection',
                        style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 10),
                      StackedGrowthChart(
                        bars: _chartBars(calc),
                        baseColor: AppColors.primary,
                        interestColor: AppColors.accent,
                        height: 132,
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 18),

              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Month-by-Month Details',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                    ),
                  ),
                  Text(
                    'Tap to mark',
                    style: TextStyle(fontSize: 11.5, color: muted),
                  ),
                ],
              ),
              const SizedBox(height: 8),

              // Interactive Monthly List
              Card(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(18),
                  child: ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: calc.schedule.length,
                    separatorBuilder: (_, _) => const Divider(height: 1),
                    itemBuilder: (context, index) {
                      final row = calc.schedule[index];
                      final done = dep.paidMonths.contains(row.monthNumber);
                      return InkWell(
                        onTap: () => state.toggleDepositMonth(dep.id, row.monthNumber),
                        onLongPress: () =>
                            state.markDepositPaidThrough(dep.id, row.monthNumber),
                        child: Container(
                          color: done
                              ? AppColors.primary.withValues(alpha: 0.06)
                              : null,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 11,
                          ),
                          child: Row(
                            children: [
                              Checkbox(
                                value: done,
                                activeColor: AppColors.primary,
                                materialTapTargetSize:
                                    MaterialTapTargetSize.shrinkWrap,
                                visualDensity: VisualDensity.compact,
                                onChanged: (_) =>
                                    state.toggleDepositMonth(dep.id, row.monthNumber),
                              ),
                              const SizedBox(width: 4),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Month ${row.monthNumber} • ${Formatters.formatMonthYear(row.date)}',
                                      style: const TextStyle(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      'Deposit ${state.money(row.depositAmount)}  •  Interest +${state.money(row.interestEarned)}',
                                      style: TextStyle(fontSize: 11.5, color: muted),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    state.money(row.closingBalance),
                                    style: const TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w800,
                                      fontFeatures: [FontFeature.tabularFigures()],
                                    ),
                                  ),
                                  Text(
                                    done ? 'Completed' : 'Pending',
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w600,
                                      color: done ? AppColors.primary : muted,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Center(
                child: Text(
                  'Tip: Long-press any month to mark all previous months completed.',
                  style: TextStyle(fontSize: 11.5, color: muted),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class LoanDetailScreen extends StatelessWidget {
  const LoanDetailScreen({
    super.key,
    required this.state,
    required this.loanId,
  });

  final AppStateController state;
  final String loanId;

  SavedLoan? _find() {
    for (final l in state.loans) {
      if (l.id == loanId) return l;
    }
    return null;
  }

  void _copySchedule(BuildContext context, SavedLoan loan, LoanCalculationResult calc) {
    final buf = StringBuffer()
      ..writeln('${loan.title} (${loan.interestType.label})')
      ..writeln(loan.lender.isEmpty ? '' : 'Lender: ${loan.lender}')
      ..writeln('Principal: ${state.money(loan.principal)} • ${Formatters.formatPercent(loan.annualRate)} p.a. • ${loan.tenureMonths} mo')
      ..writeln('Monthly EMI: ${state.money(calc.monthlyEmi)} | Total Interest: ${state.money(calc.totalInterest)}')
      ..writeln('---')
      ..writeln('Mo | Date | EMI | Principal | Interest | Balance | Status');
    for (final r in calc.schedule) {
      final status = loan.paidMonths.contains(r.monthNumber) ? 'Paid' : 'Pending';
      buf.writeln(
        '#${r.monthNumber} | ${Formatters.formatMonthYear(r.date)} | ${state.money(r.emi)} | ${state.money(r.principalComponent)} | ${state.money(r.interestComponent)} | ${state.money(r.closingBalance)} | $status',
      );
    }
    Clipboard.setData(ClipboardData(text: buf.toString()));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Loan EMI schedule copied')),
    );
  }

  Future<void> _confirmDelete(BuildContext context, SavedLoan loan) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Loan?'),
        content: Text('Remove "${loan.title}" and its EMI tracking history?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok == true && context.mounted) {
      state.deleteLoan(loan.id);
      Navigator.of(context).pop();
    }
  }

  Future<void> _editMeta(BuildContext context, SavedLoan loan) async {
    final titleCtrl = TextEditingController(text: loan.title);
    final lenderCtrl = TextEditingController(text: loan.lender);
    final notesCtrl = TextEditingController(text: loan.notes);

    final save = await showModalBottomSheet<bool>(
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
              'Edit Loan Details',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: titleCtrl,
              decoration: const InputDecoration(labelText: 'Loan Title'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: lenderCtrl,
              decoration: const InputDecoration(labelText: 'Bank / Lender'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: notesCtrl,
              maxLines: 2,
              decoration: const InputDecoration(labelText: 'Notes'),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () => Navigator.of(ctx).pop(true),
                child: const Text('Save Changes'),
              ),
            ),
          ],
        ),
      ),
    );

    if (save == true) {
      state.updateLoan(
        loan.copyWith(
          title: titleCtrl.text.trim().isEmpty ? loan.title : titleCtrl.text.trim(),
          lender: lenderCtrl.text.trim(),
          notes: notesCtrl.text.trim(),
        ),
      );
    }
    titleCtrl.dispose();
    lenderCtrl.dispose();
    notesCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        final loan = _find();
        if (loan == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Loan Detail')),
            body: const Center(child: Text('Loan not found')),
          );
        }
        final calc = loan.calculation;
        final muted = Theme.of(context).colorScheme.onSurfaceVariant;

        return Scaffold(
          appBar: AppBar(
            title: Text(loan.title, maxLines: 1, overflow: TextOverflow.ellipsis),
            actions: [
              IconButton(
                tooltip: 'Copy schedule',
                onPressed: () => _copySchedule(context, loan, calc),
                icon: const Icon(Icons.copy_rounded),
              ),
              IconButton(
                tooltip: 'Edit',
                onPressed: () => _editMeta(context, loan),
                icon: const Icon(Icons.edit_outlined),
              ),
              IconButton(
                tooltip: 'Delete',
                onPressed: () => _confirmDelete(context, loan),
                icon: const Icon(Icons.delete_outline_rounded),
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 30),
            children: [
              // Summary Hero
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
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            loan.interestType.label,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const Spacer(),
                        Text(
                          '${Formatters.formatPercent(loan.annualRate)} p.a.',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Remaining Principal Balance',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.78),
                        fontSize: 12,
                      ),
                    ),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        state.money(loan.remainingBalance),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 30,
                          fontWeight: FontWeight.w800,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: loan.progress,
                        minHeight: 7,
                        backgroundColor: Colors.white.withValues(alpha: 0.2),
                        valueColor: const AlwaysStoppedAnimation(Color(0xFF93C5FD)),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Text(
                          '${loan.paidCount} of ${loan.tenureMonths} EMIs paid',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.85),
                            fontSize: 12,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          'EMI ${state.money(calc.monthlyEmi)}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 12),

              // Breakdown Donut Card
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      BreakdownDonutChart(
                        primaryRatio: calc.principalRatio,
                        primaryColor: AppColors.loanBlue,
                        secondaryColor: AppColors.accent,
                        centerTitle: 'Paid',
                        centerValue: '${(loan.progress * 100).round()}%',
                        size: 112,
                        strokeWidth: 13,
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            LegendDot(
                              color: AppColors.loanBlue,
                              label: 'Original Principal',
                              value: state.money(loan.principal),
                            ),
                            const SizedBox(height: 8),
                            LegendDot(
                              color: AppColors.accent,
                              label: 'Total Interest',
                              value: state.money(calc.totalInterest),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              if (loan.lender.isNotEmpty || loan.notes.isNotEmpty) ...[
                const SizedBox(height: 12),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (loan.lender.isNotEmpty)
                          Row(
                            children: [
                              Icon(Icons.account_balance_outlined, size: 16, color: muted),
                              const SizedBox(width: 6),
                              Text(
                                loan.lender,
                                style: const TextStyle(fontWeight: FontWeight.w600),
                              ),
                            ],
                          ),
                        if (loan.notes.isNotEmpty) ...[
                          if (loan.lender.isNotEmpty) const SizedBox(height: 6),
                          Text(
                            loan.notes,
                            style: TextStyle(fontSize: 12.5, color: muted),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],

              const SizedBox(height: 18),

              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Monthly EMI Schedule',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                    ),
                  ),
                  Text(
                    'Tap to mark paid',
                    style: TextStyle(fontSize: 11.5, color: muted),
                  ),
                ],
              ),
              const SizedBox(height: 8),

              Card(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(18),
                  child: ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: calc.schedule.length,
                    separatorBuilder: (_, _) => const Divider(height: 1),
                    itemBuilder: (context, index) {
                      final row = calc.schedule[index];
                      final paid = loan.paidMonths.contains(row.monthNumber);
                      return InkWell(
                        onTap: () => state.toggleLoanMonth(loan.id, row.monthNumber),
                        onLongPress: () =>
                            state.markLoanPaidThrough(loan.id, row.monthNumber),
                        child: Container(
                          color: paid
                              ? AppColors.loanBlue.withValues(alpha: 0.06)
                              : null,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 11,
                          ),
                          child: Row(
                            children: [
                              Checkbox(
                                value: paid,
                                activeColor: AppColors.loanBlue,
                                materialTapTargetSize:
                                    MaterialTapTargetSize.shrinkWrap,
                                visualDensity: VisualDensity.compact,
                                onChanged: (_) =>
                                    state.toggleLoanMonth(loan.id, row.monthNumber),
                              ),
                              const SizedBox(width: 4),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'EMI #${row.monthNumber} • ${Formatters.formatMonthYear(row.date)}',
                                      style: const TextStyle(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      'Prin ${state.money(row.principalComponent)}  •  Int ${state.money(row.interestComponent)}',
                                      style: TextStyle(fontSize: 11.5, color: muted),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    state.money(row.closingBalance),
                                    style: const TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w800,
                                      fontFeatures: [FontFeature.tabularFigures()],
                                    ),
                                  ),
                                  Text(
                                    paid ? 'Paid' : 'Due',
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w600,
                                      color: paid ? AppColors.loanBlue : muted,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Center(
                child: Text(
                  'Tip: Long-press any month to mark all previous EMIs paid.',
                  style: TextStyle(fontSize: 11.5, color: muted),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
