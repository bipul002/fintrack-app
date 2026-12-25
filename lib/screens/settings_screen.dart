import 'package:material_ui/material_ui.dart';

import '../models/finance_models.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key, required this.state});

  final AppStateController state;

  Future<void> _confirmAction(
    BuildContext context, {
    required String title,
    required String message,
    required String confirmLabel,
    required VoidCallback onConfirm,
    bool destructive = false,
  }) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: destructive
                ? FilledButton.styleFrom(backgroundColor: AppColors.danger)
                : null,
            child: Text(confirmLabel),
          ),
        ],
      ),
    );
    if (ok == true) onConfirm();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        final muted = Theme.of(context).colorScheme.onSurfaceVariant;
        return Scaffold(
          appBar: AppBar(title: const Text('Settings')),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
            children: [
              const Text(
                'Display & Currency',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              Card(
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Currency',
                            style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: CurrencyOption.values.map((c) {
                              return ChoiceChip(
                                label: Text('${c.code} (${c.symbol})'),
                                selected: state.currency == c,
                                onSelected: (selected) {
                                  if (selected) state.setCurrency(c);
                                },
                              );
                            }).toList(),
                          ),
                        ],
                      ),
                    ),
                    const Divider(height: 1),
                    SwitchListTile(
                      title: const Text('South Asian Number Grouping'),
                      subtitle: Text(
                        state.southAsianGrouping
                            ? 'Using Lakh/Crore style (1,00,000)'
                            : 'Using International style (100,000)',
                        style: TextStyle(fontSize: 12, color: muted),
                      ),
                      value: state.southAsianGrouping,
                      onChanged: state.setSouthAsianGrouping,
                    ),
                    const Divider(height: 1),
                    Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Appearance',
                            style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(height: 10),
                          SizedBox(
                            width: double.infinity,
                            child: SegmentedButton<AppThemeChoice>(
                              segments: AppThemeChoice.values
                                  .map(
                                    (t) => ButtonSegment(
                                      value: t,
                                      label: Text(t.label),
                                    ),
                                  )
                                  .toList(),
                              selected: {state.themeChoice},
                              onSelectionChanged: (set) {
                                state.setThemeChoice(set.first);
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'Data Management (Offline Local Storage)',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              Card(
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.restore_rounded, color: AppColors.primary),
                      title: const Text('Load Sample Data'),
                      subtitle: const Text('Replace current items with example deposits & loans'),
                      onTap: () => _confirmAction(
                        context,
                        title: 'Load Sample Data?',
                        message:
                            'This will replace your saved loans and deposits with example records.',
                        confirmLabel: 'Load Sample',
                        onConfirm: () {
                          state.loadSampleData();
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Sample data restored')),
                          );
                        },
                      ),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.delete_sweep_outlined, color: AppColors.danger),
                      title: const Text('Clear All Saved Records'),
                      subtitle: const Text('Remove all loans and deposits from this device'),
                      onTap: () => _confirmAction(
                        context,
                        title: 'Clear All Data?',
                        message:
                            'All saved loans and deposits will be permanently removed from this device.',
                        confirmLabel: 'Clear All',
                        destructive: true,
                        onConfirm: () {
                          state.clearAllData();
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('All records cleared')),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'FinTrack v1.0.0',
                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'All calculations and saved records stay privately on your Android device — works 100% offline.',
                        style: TextStyle(fontSize: 12.5, color: muted),
                      ),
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
}
