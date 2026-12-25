import 'package:material_ui/material_ui.dart';

import '../models/finance_models.dart';
import '../services/storage_service.dart';
import '../utils/formatters.dart';

class AppStateController extends ChangeNotifier {
  AppStateController() {
    final sample = AppDataState.sample();
    _loans = sample.loans;
    _deposits = sample.deposits;
    _currency = sample.currency;
    _southAsianGrouping = sample.southAsianGrouping;
    _themeChoice = sample.themeChoice;
  }

  late List<SavedLoan> _loans;
  late List<SavedDeposit> _deposits;
  late CurrencyOption _currency;
  late bool _southAsianGrouping;
  late AppThemeChoice _themeChoice;
  bool _initialized = false;

  List<SavedLoan> get loans => List.unmodifiable(_loans);
  List<SavedDeposit> get deposits => List.unmodifiable(_deposits);
  CurrencyOption get currency => _currency;
  bool get southAsianGrouping => _southAsianGrouping;
  AppThemeChoice get themeChoice => _themeChoice;
  bool get initialized => _initialized;

  ThemeMode get themeMode => switch (_themeChoice) {
        AppThemeChoice.system => ThemeMode.system,
        AppThemeChoice.light => ThemeMode.light,
        AppThemeChoice.dark => ThemeMode.dark,
      };

  double get totalDepositBalance =>
      _deposits.fold(0.0, (sum, d) => sum + d.currentBalance);

  double get totalDepositInterestEarned =>
      _deposits.fold(0.0, (sum, d) => sum + d.interestEarnedSoFar);

  double get totalDepositMaturity =>
      _deposits.fold(0.0, (sum, d) => sum + d.calculation.maturityAmount);

  double get totalMonthlyDepositCommitment => _deposits
      .where((d) =>
          d.type == DepositType.recurring && d.completedMonths < d.tenureMonths)
      .fold(0.0, (sum, d) => sum + d.amount);

  double get totalLoanRemaining =>
      _loans.fold(0.0, (sum, l) => sum + l.remainingBalance);

  double get totalLoanPrincipal =>
      _loans.fold(0.0, (sum, l) => sum + l.principal);

  double get totalMonthlyEmi => _loans
      .where((l) => l.paidCount < l.tenureMonths)
      .fold(0.0, (sum, l) => sum + l.calculation.monthlyEmi);

  double get netPosition => totalDepositBalance - totalLoanRemaining;

  String money(double value, {int decimals = 0}) => Formatters.formatCurrency(
        value,
        _currency,
        southAsianGrouping: _southAsianGrouping,
        decimals: decimals,
      );

  String compactMoney(double value) => Formatters.formatCompact(
        value,
        _currency,
        southAsianGrouping: _southAsianGrouping,
      );

  Future<void> init() async {
    final raw = await StorageService.loadState();
    if (raw != null) {
      final decoded = AppDataState.decode(raw);
      if (decoded != null) {
        _loans = decoded.loans;
        _deposits = decoded.deposits;
        _currency = decoded.currency;
        _southAsianGrouping = decoded.southAsianGrouping;
        _themeChoice = decoded.themeChoice;
      }
    }
    _initialized = true;
    notifyListeners();
  }

  Future<void> _persist() async {
    final state = AppDataState(
      loans: _loans,
      deposits: _deposits,
      currency: _currency,
      southAsianGrouping: _southAsianGrouping,
      themeChoice: _themeChoice,
    );
    await StorageService.saveState(state.encode());
  }

  void setCurrency(CurrencyOption value) {
    _currency = value;
    _southAsianGrouping = value.defaultSouthAsianGrouping;
    notifyListeners();
    _persist();
  }

  void setSouthAsianGrouping(bool value) {
    _southAsianGrouping = value;
    notifyListeners();
    _persist();
  }

  void setThemeChoice(AppThemeChoice choice) {
    _themeChoice = choice;
    notifyListeners();
    _persist();
  }

  void addLoan(SavedLoan loan) {
    _loans = [loan, ..._loans];
    notifyListeners();
    _persist();
  }

  void updateLoan(SavedLoan loan) {
    final idx = _loans.indexWhere((l) => l.id == loan.id);
    if (idx == -1) return;
    final updated = List<SavedLoan>.from(_loans);
    updated[idx] = loan;
    _loans = updated;
    notifyListeners();
    _persist();
  }

  void deleteLoan(String id) {
    _loans = _loans.where((l) => l.id != id).toList();
    notifyListeners();
    _persist();
  }

  void toggleLoanMonth(String loanId, int monthNumber) {
    final idx = _loans.indexWhere((l) => l.id == loanId);
    if (idx == -1) return;
    final loan = _loans[idx];
    final nextPaid = Set<int>.from(loan.paidMonths);
    if (nextPaid.contains(monthNumber)) {
      nextPaid.remove(monthNumber);
    } else {
      nextPaid.add(monthNumber);
    }
    updateLoan(loan.copyWith(paidMonths: nextPaid));
  }

  void markLoanPaidThrough(String loanId, int monthNumber) {
    final idx = _loans.indexWhere((l) => l.id == loanId);
    if (idx == -1) return;
    final loan = _loans[idx];
    final clamped = monthNumber.clamp(0, loan.tenureMonths);
    final nextPaid = {for (int m = 1; m <= clamped; m++) m};
    updateLoan(loan.copyWith(paidMonths: nextPaid));
  }

  void addDeposit(SavedDeposit deposit) {
    _deposits = [deposit, ..._deposits];
    notifyListeners();
    _persist();
  }

  void updateDeposit(SavedDeposit deposit) {
    final idx = _deposits.indexWhere((d) => d.id == deposit.id);
    if (idx == -1) return;
    final updated = List<SavedDeposit>.from(_deposits);
    updated[idx] = deposit;
    _deposits = updated;
    notifyListeners();
    _persist();
  }

  void deleteDeposit(String id) {
    _deposits = _deposits.where((d) => d.id != id).toList();
    notifyListeners();
    _persist();
  }

  void toggleDepositMonth(String depositId, int monthNumber) {
    final idx = _deposits.indexWhere((d) => d.id == depositId);
    if (idx == -1) return;
    final deposit = _deposits[idx];
    final nextPaid = Set<int>.from(deposit.paidMonths);
    if (nextPaid.contains(monthNumber)) {
      nextPaid.remove(monthNumber);
    } else {
      nextPaid.add(monthNumber);
    }
    updateDeposit(deposit.copyWith(paidMonths: nextPaid));
  }

  void markDepositPaidThrough(String depositId, int monthNumber) {
    final idx = _deposits.indexWhere((d) => d.id == depositId);
    if (idx == -1) return;
    final deposit = _deposits[idx];
    final clamped = monthNumber.clamp(0, deposit.tenureMonths);
    final nextPaid = {for (int m = 1; m <= clamped; m++) m};
    updateDeposit(deposit.copyWith(paidMonths: nextPaid));
  }

  void loadSampleData() {
    final sample = AppDataState.sample();
    _loans = sample.loans;
    _deposits = sample.deposits;
    notifyListeners();
    _persist();
  }

  void clearAllData() {
    _loans = [];
    _deposits = [];
    notifyListeners();
    _persist();
  }
}
