import 'package:material_ui/material_ui.dart';

import '../models/finance_models.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import 'account_detail_screen.dart';
import 'dashboard_screen.dart';

class RecordsScreen extends StatefulWidget {
  const RecordsScreen({
    super.key,
    required this.state,
    required this.onOpenCalculator,
  });

  final AppStateController state;
  final ValueChanged<int> onOpenCalculator;

  @override
  State<RecordsScreen> createState() => _RecordsScreenState();
}

class _RecordsScreenState extends State<RecordsScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.state;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Saved Records'),
        bottom: TabBar(
          controller: _tabController,
          tabs: [
            Tab(text: 'Deposits (${s.deposits.length})'),
            Tab(text: 'Loans (${s.loans.length})'),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          final isDeposits = _tabController.index == 0;
          widget.onOpenCalculator(isDeposits ? 2 : 1);
        },
        icon: const Icon(Icons.add_rounded),
        label: AnimatedBuilder(
          animation: _tabController,
          builder: (_, _) => Text(
            _tabController.index == 0 ? 'New Deposit' : 'New Loan',
          ),
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _DepositsListTab(state: s, onAdd: () => widget.onOpenCalculator(2)),
          _LoansListTab(state: s, onAdd: () => widget.onOpenCalculator(1)),
        ],
      ),
    );
  }
}

class _DepositsListTab extends StatelessWidget {
  const _DepositsListTab({required this.state, required this.onAdd});

  final AppStateController state;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    if (state.deposits.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.savings_outlined, size: 48, color: muted),
              const SizedBox(height: 12),
              const Text(
                'No Deposit Plans Saved',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              Text(
                'Use the Deposit Calculator to build a monthly RD or fixed deposit plan and track every month.',
                textAlign: TextAlign.center,
                style: TextStyle(color: muted, fontSize: 13),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: onAdd,
                icon: const Icon(Icons.add_rounded),
                label: const Text('Create Deposit Plan'),
              ),
            ],
          ),
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 92),
      children: [
        Card(
          color: AppColors.primary.withValues(alpha: 0.08),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Current Balance', style: TextStyle(fontSize: 11.5, color: muted)),
                      Text(
                        state.money(state.totalDepositBalance),
                        style: const TextStyle(
                          fontSize: 16.5,
                          fontWeight: FontWeight.w800,
                          color: AppColors.primary,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text('Total Maturity', style: TextStyle(fontSize: 11.5, color: muted)),
                      Text(
                        state.money(state.totalDepositMaturity),
                        style: const TextStyle(
                          fontSize: 16.5,
                          fontWeight: FontWeight.w800,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        ...state.deposits.map(
          (SavedDeposit dep) => Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: DepositSummaryCard(
              deposit: dep,
              state: state,
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => DepositDetailScreen(
                    state: state,
                    depositId: dep.id,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _LoansListTab extends StatelessWidget {
  const _LoansListTab({required this.state, required this.onAdd});

  final AppStateController state;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    if (state.loans.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.account_balance_outlined, size: 48, color: muted),
              const SizedBox(height: 12),
              const Text(
                'No Loans Saved',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              Text(
                'Calculate your EMI in the EMI Calculator and save any loan to track paid months and balance.',
                textAlign: TextAlign.center,
                style: TextStyle(color: muted, fontSize: 13),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: onAdd,
                icon: const Icon(Icons.add_rounded),
                label: const Text('Add Loan Plan'),
              ),
            ],
          ),
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 92),
      children: [
        Card(
          color: AppColors.loanBlue.withValues(alpha: 0.08),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Remaining Balance', style: TextStyle(fontSize: 11.5, color: muted)),
                      Text(
                        state.money(state.totalLoanRemaining),
                        style: const TextStyle(
                          fontSize: 16.5,
                          fontWeight: FontWeight.w800,
                          color: AppColors.loanBlue,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text('Total Monthly EMI', style: TextStyle(fontSize: 11.5, color: muted)),
                      Text(
                        state.money(state.totalMonthlyEmi),
                        style: const TextStyle(
                          fontSize: 16.5,
                          fontWeight: FontWeight.w800,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        ...state.loans.map(
          (SavedLoan loan) => Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: LoanSummaryCard(
              loan: loan,
              state: state,
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => LoanDetailScreen(
                    state: state,
                    loanId: loan.id,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
