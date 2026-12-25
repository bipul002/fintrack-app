import 'dart:convert';
import 'dart:math' as math;

enum CurrencyOption {
  npr('NPR', 'Rs.', true),
  inr('INR', '₹', true),
  usd('USD', '\$', false),
  eur('EUR', '€', false),
  gbp('GBP', '£', false);

  const CurrencyOption(this.code, this.symbol, this.defaultSouthAsianGrouping);
  final String code;
  final String symbol;
  final bool defaultSouthAsianGrouping;

  static CurrencyOption fromCode(String? code) {
    return CurrencyOption.values.firstWhere(
      (c) => c.code == code,
      orElse: () => CurrencyOption.npr,
    );
  }
}

enum AppThemeChoice {
  system('System'),
  light('Light'),
  dark('Dark');

  const AppThemeChoice(this.label);
  final String label;

  static AppThemeChoice fromName(String? name) {
    return AppThemeChoice.values.firstWhere(
      (t) => t.name == name,
      orElse: () => AppThemeChoice.light,
    );
  }
}

enum LoanInterestType {
  reducing('Reducing Balance'),
  flat('Flat Rate');

  const LoanInterestType(this.label);
  final String label;

  static LoanInterestType fromName(String? name) {
    return LoanInterestType.values.firstWhere(
      (t) => t.name == name,
      orElse: () => LoanInterestType.reducing,
    );
  }
}

enum DepositType {
  recurring('Recurring Deposit (RD)'),
  fixed('Fixed Deposit (FD)');

  const DepositType(this.label);
  final String label;

  String get shortLabel => this == DepositType.recurring ? 'RD' : 'FD';

  static DepositType fromName(String? name) {
    return DepositType.values.firstWhere(
      (t) => t.name == name,
      orElse: () => DepositType.recurring,
    );
  }
}

enum CompoundingFrequency {
  monthly('Monthly', 12),
  quarterly('Quarterly', 4),
  halfYearly('Half-Yearly', 2),
  yearly('Yearly', 1),
  simple('Simple Interest', 0);

  const CompoundingFrequency(this.label, this.periodsPerYear);
  final String label;
  final int periodsPerYear;

  static CompoundingFrequency fromName(String? name) {
    return CompoundingFrequency.values.firstWhere(
      (f) => f.name == name,
      orElse: () => CompoundingFrequency.quarterly,
    );
  }
}

class LoanScheduleRow {
  const LoanScheduleRow({
    required this.monthNumber,
    required this.date,
    required this.openingBalance,
    required this.emi,
    required this.principalComponent,
    required this.interestComponent,
    required this.closingBalance,
    required this.cumulativeInterest,
    required this.cumulativePrincipal,
  });

  final int monthNumber;
  final DateTime date;
  final double openingBalance;
  final double emi;
  final double principalComponent;
  final double interestComponent;
  final double closingBalance;
  final double cumulativeInterest;
  final double cumulativePrincipal;
}

class LoanCalculationResult {
  const LoanCalculationResult({
    required this.principal,
    required this.annualRate,
    required this.tenureMonths,
    required this.interestType,
    required this.monthlyEmi,
    required this.totalInterest,
    required this.totalPayment,
    required this.processingFeeAmount,
    required this.schedule,
  });

  final double principal;
  final double annualRate;
  final int tenureMonths;
  final LoanInterestType interestType;
  final double monthlyEmi;
  final double totalInterest;
  final double totalPayment;
  final double processingFeeAmount;
  final List<LoanScheduleRow> schedule;

  double get principalRatio =>
      totalPayment <= 0 ? 1.0 : (principal / totalPayment).clamp(0.0, 1.0);
  double get interestRatio =>
      totalPayment <= 0 ? 0.0 : (totalInterest / totalPayment).clamp(0.0, 1.0);
}

class DepositScheduleRow {
  const DepositScheduleRow({
    required this.monthNumber,
    required this.date,
    required this.openingBalance,
    required this.depositAmount,
    required this.interestEarned,
    required this.cumulativeDeposited,
    required this.cumulativeInterest,
    required this.closingBalance,
  });

  final int monthNumber;
  final DateTime date;
  final double openingBalance;
  final double depositAmount;
  final double interestEarned;
  final double cumulativeDeposited;
  final double cumulativeInterest;
  final double closingBalance;
}

class DepositCalculationResult {
  const DepositCalculationResult({
    required this.type,
    required this.amount,
    required this.annualRate,
    required this.tenureMonths,
    required this.compounding,
    required this.totalDeposited,
    required this.totalInterest,
    required this.maturityAmount,
    required this.schedule,
  });

  final DepositType type;
  final double amount;
  final double annualRate;
  final int tenureMonths;
  final CompoundingFrequency compounding;
  final double totalDeposited;
  final double totalInterest;
  final double maturityAmount;
  final List<DepositScheduleRow> schedule;

  double get depositRatio =>
      maturityAmount <= 0 ? 1.0 : (totalDeposited / maturityAmount).clamp(0.0, 1.0);
  double get interestRatio =>
      maturityAmount <= 0 ? 0.0 : (totalInterest / maturityAmount).clamp(0.0, 1.0);
}

class SavedLoan {
  SavedLoan({
    required this.id,
    required this.title,
    required this.lender,
    required this.principal,
    required this.annualRate,
    required this.tenureMonths,
    required this.interestType,
    required this.processingFeePercent,
    required this.startDate,
    required this.paidMonths,
    this.notes = '',
  });

  final String id;
  final String title;
  final String lender;
  final double principal;
  final double annualRate;
  final int tenureMonths;
  final LoanInterestType interestType;
  final double processingFeePercent;
  final DateTime startDate;
  final Set<int> paidMonths;
  final String notes;

  LoanCalculationResult get calculation => FinanceCalculator.calculateLoan(
        principal: principal,
        annualRate: annualRate,
        tenureMonths: tenureMonths,
        interestType: interestType,
        processingFeePercent: processingFeePercent,
        startDate: startDate,
      );

  int get paidCount => paidMonths.where((m) => m >= 1 && m <= tenureMonths).length;

  double get progress =>
      tenureMonths <= 0 ? 0 : (paidCount / tenureMonths).clamp(0.0, 1.0);

  double get remainingBalance {
    final rows = calculation.schedule;
    if (paidCount == 0) return principal;
    if (paidCount >= tenureMonths) return 0;
    double principalPaid = 0;
    for (final row in rows) {
      if (paidMonths.contains(row.monthNumber)) {
        principalPaid += row.principalComponent;
      }
    }
    return math.max(0, principal - principalPaid);
  }

  double get totalPaidAmount {
    final rows = calculation.schedule;
    double total = 0;
    for (final row in rows) {
      if (paidMonths.contains(row.monthNumber)) {
        total += row.emi;
      }
    }
    return total;
  }

  SavedLoan copyWith({
    String? id,
    String? title,
    String? lender,
    double? principal,
    double? annualRate,
    int? tenureMonths,
    LoanInterestType? interestType,
    double? processingFeePercent,
    DateTime? startDate,
    Set<int>? paidMonths,
    String? notes,
  }) {
    return SavedLoan(
      id: id ?? this.id,
      title: title ?? this.title,
      lender: lender ?? this.lender,
      principal: principal ?? this.principal,
      annualRate: annualRate ?? this.annualRate,
      tenureMonths: tenureMonths ?? this.tenureMonths,
      interestType: interestType ?? this.interestType,
      processingFeePercent: processingFeePercent ?? this.processingFeePercent,
      startDate: startDate ?? this.startDate,
      paidMonths: paidMonths ?? Set<int>.from(this.paidMonths),
      notes: notes ?? this.notes,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'lender': lender,
        'principal': principal,
        'annualRate': annualRate,
        'tenureMonths': tenureMonths,
        'interestType': interestType.name,
        'processingFeePercent': processingFeePercent,
        'startDate': startDate.toIso8601String(),
        'paidMonths': paidMonths.toList()..sort(),
        'notes': notes,
      };

  factory SavedLoan.fromJson(Map<String, dynamic> json) => SavedLoan(
        id: json['id'] as String,
        title: json['title'] as String? ?? 'Loan',
        lender: json['lender'] as String? ?? '',
        principal: (json['principal'] as num).toDouble(),
        annualRate: (json['annualRate'] as num).toDouble(),
        tenureMonths: (json['tenureMonths'] as num).toInt(),
        interestType: LoanInterestType.fromName(json['interestType'] as String?),
        processingFeePercent:
            (json['processingFeePercent'] as num?)?.toDouble() ?? 0,
        startDate: DateTime.tryParse(json['startDate'] as String? ?? '') ??
            DateTime.now(),
        paidMonths: ((json['paidMonths'] as List<dynamic>?) ?? [])
            .map((e) => (e as num).toInt())
            .toSet(),
        notes: json['notes'] as String? ?? '',
      );
}

class SavedDeposit {
  SavedDeposit({
    required this.id,
    required this.title,
    required this.institution,
    required this.type,
    required this.amount,
    required this.annualRate,
    required this.tenureMonths,
    required this.compounding,
    required this.startDate,
    required this.paidMonths,
    this.notes = '',
  });

  final String id;
  final String title;
  final String institution;
  final DepositType type;
  final double amount;
  final double annualRate;
  final int tenureMonths;
  final CompoundingFrequency compounding;
  final DateTime startDate;
  final Set<int> paidMonths;
  final String notes;

  DepositCalculationResult get calculation => FinanceCalculator.calculateDeposit(
        type: type,
        amount: amount,
        annualRate: annualRate,
        tenureMonths: tenureMonths,
        compounding: compounding,
        startDate: startDate,
      );

  int get completedMonths =>
      paidMonths.where((m) => m >= 1 && m <= tenureMonths).length;

  double get progress =>
      tenureMonths <= 0 ? 0 : (completedMonths / tenureMonths).clamp(0.0, 1.0);

  double get currentBalance {
    final rows = calculation.schedule;
    if (rows.isEmpty) return 0;
    if (type == DepositType.fixed) {
      if (completedMonths == 0) return amount;
      final idx = math.min(completedMonths, rows.length) - 1;
      return rows[idx].closingBalance;
    }
    if (completedMonths == 0) return 0;
    final idx = math.min(completedMonths, rows.length) - 1;
    return rows[idx].closingBalance;
  }

  double get interestEarnedSoFar {
    final rows = calculation.schedule;
    if (rows.isEmpty || completedMonths == 0) return 0;
    final idx = math.min(completedMonths, rows.length) - 1;
    return rows[idx].cumulativeInterest;
  }

  double get depositedSoFar {
    if (type == DepositType.fixed) return amount;
    return amount * completedMonths;
  }

  DateTime get maturityDate => FinanceCalculator.addMonths(startDate, tenureMonths);

  SavedDeposit copyWith({
    String? id,
    String? title,
    String? institution,
    DepositType? type,
    double? amount,
    double? annualRate,
    int? tenureMonths,
    CompoundingFrequency? compounding,
    DateTime? startDate,
    Set<int>? paidMonths,
    String? notes,
  }) {
    return SavedDeposit(
      id: id ?? this.id,
      title: title ?? this.title,
      institution: institution ?? this.institution,
      type: type ?? this.type,
      amount: amount ?? this.amount,
      annualRate: annualRate ?? this.annualRate,
      tenureMonths: tenureMonths ?? this.tenureMonths,
      compounding: compounding ?? this.compounding,
      startDate: startDate ?? this.startDate,
      paidMonths: paidMonths ?? Set<int>.from(this.paidMonths),
      notes: notes ?? this.notes,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'institution': institution,
        'type': type.name,
        'amount': amount,
        'annualRate': annualRate,
        'tenureMonths': tenureMonths,
        'compounding': compounding.name,
        'startDate': startDate.toIso8601String(),
        'paidMonths': paidMonths.toList()..sort(),
        'notes': notes,
      };

  factory SavedDeposit.fromJson(Map<String, dynamic> json) => SavedDeposit(
        id: json['id'] as String,
        title: json['title'] as String? ?? 'Deposit',
        institution: json['institution'] as String? ?? '',
        type: DepositType.fromName(json['type'] as String?),
        amount: (json['amount'] as num).toDouble(),
        annualRate: (json['annualRate'] as num).toDouble(),
        tenureMonths: (json['tenureMonths'] as num).toInt(),
        compounding: CompoundingFrequency.fromName(json['compounding'] as String?),
        startDate: DateTime.tryParse(json['startDate'] as String? ?? '') ??
            DateTime.now(),
        paidMonths: ((json['paidMonths'] as List<dynamic>?) ?? [])
            .map((e) => (e as num).toInt())
            .toSet(),
        notes: json['notes'] as String? ?? '',
      );
}

class AppDataState {
  AppDataState({
    required this.loans,
    required this.deposits,
    required this.currency,
    required this.southAsianGrouping,
    required this.themeChoice,
  });

  final List<SavedLoan> loans;
  final List<SavedDeposit> deposits;
  final CurrencyOption currency;
  final bool southAsianGrouping;
  final AppThemeChoice themeChoice;

  String encode() => jsonEncode({
        'loans': loans.map((l) => l.toJson()).toList(),
        'deposits': deposits.map((d) => d.toJson()).toList(),
        'currency': currency.code,
        'southAsianGrouping': southAsianGrouping,
        'themeChoice': themeChoice.name,
      });

  static AppDataState? decode(String raw) {
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      final currency = CurrencyOption.fromCode(map['currency'] as String?);
      return AppDataState(
        loans: ((map['loans'] as List<dynamic>?) ?? [])
            .map((e) => SavedLoan.fromJson(e as Map<String, dynamic>))
            .toList(),
        deposits: ((map['deposits'] as List<dynamic>?) ?? [])
            .map((e) => SavedDeposit.fromJson(e as Map<String, dynamic>))
            .toList(),
        currency: currency,
        southAsianGrouping: map['southAsianGrouping'] as bool? ??
            currency.defaultSouthAsianGrouping,
        themeChoice: AppThemeChoice.fromName(map['themeChoice'] as String?),
      );
    } catch (_) {
      return null;
    }
  }

  static AppDataState sample() {
    final now = DateTime.now();
    final sixMonthsAgo = FinanceCalculator.addMonths(
      DateTime(now.year, now.month, 1),
      -5,
    );
    final fourMonthsAgo = FinanceCalculator.addMonths(
      DateTime(now.year, now.month, 1),
      -3,
    );
    final threeMonthsAgo = FinanceCalculator.addMonths(
      DateTime(now.year, now.month, 1),
      -2,
    );

    return AppDataState(
      currency: CurrencyOption.npr,
      southAsianGrouping: true,
      themeChoice: AppThemeChoice.light,
      deposits: [
        SavedDeposit(
          id: 'dep_rd_1',
          title: 'Monthly Goal Savings',
          institution: 'Nabil Bank',
          type: DepositType.recurring,
          amount: 15000,
          annualRate: 8.5,
          tenureMonths: 24,
          compounding: CompoundingFrequency.quarterly,
          startDate: sixMonthsAgo,
          paidMonths: {1, 2, 3, 4, 5},
          notes: 'Auto-deposit on the 1st of every month for emergency fund.',
        ),
        SavedDeposit(
          id: 'dep_fd_1',
          title: '1-Year Fixed Deposit',
          institution: 'NIC Asia Bank',
          type: DepositType.fixed,
          amount: 250000,
          annualRate: 7.75,
          tenureMonths: 12,
          compounding: CompoundingFrequency.quarterly,
          startDate: fourMonthsAgo,
          paidMonths: {1, 2, 3},
          notes: 'Quarterly compounding certificate.',
        ),
      ],
      loans: [
        SavedLoan(
          id: 'loan_home_1',
          title: 'Home Improvement Loan',
          lender: 'Global IME Bank',
          principal: 800000,
          annualRate: 10.5,
          tenureMonths: 60,
          interestType: LoanInterestType.reducing,
          processingFeePercent: 0.75,
          startDate: fourMonthsAgo,
          paidMonths: {1, 2, 3},
          notes: 'EMI due on the 5th of each month.',
        ),
        SavedLoan(
          id: 'loan_bike_1',
          title: 'Scooter Loan',
          lender: 'Everest Bank',
          principal: 180000,
          annualRate: 11.25,
          tenureMonths: 24,
          interestType: LoanInterestType.reducing,
          processingFeePercent: 1.0,
          startDate: threeMonthsAgo,
          paidMonths: {1, 2},
          notes: 'Zero prepayment penalty after 12 months.',
        ),
      ],
    );
  }
}

class FinanceCalculator {
  FinanceCalculator._();

  static DateTime addMonths(DateTime date, int monthsToAdd) {
    final totalMonths = (date.year * 12) + (date.month - 1) + monthsToAdd;
    final year = totalMonths ~/ 12;
    final month = (totalMonths % 12) + 1;
    final lastDay = DateTime(year, month + 1, 0).day;
    final day = math.min(date.day, lastDay);
    return DateTime(year, month, day);
  }

  static LoanCalculationResult calculateLoan({
    required double principal,
    required double annualRate,
    required int tenureMonths,
    LoanInterestType interestType = LoanInterestType.reducing,
    double processingFeePercent = 0,
    DateTime? startDate,
  }) {
    final safePrincipal = math.max(0.0, principal);
    final safeRate = math.max(0.0, annualRate);
    final safeMonths = math.max(1, tenureMonths);
    final safeStart = startDate ?? DateTime(DateTime.now().year, DateTime.now().month, 1);
    final feeAmount = safePrincipal * (math.max(0.0, processingFeePercent) / 100.0);

    final schedule = <LoanScheduleRow>[];
    double emi;
    double totalInterest = 0;

    if (interestType == LoanInterestType.flat) {
      totalInterest = safePrincipal * (safeRate / 100.0) * (safeMonths / 12.0);
      final monthlyPrincipal = safePrincipal / safeMonths;
      final monthlyInterest = totalInterest / safeMonths;
      emi = monthlyPrincipal + monthlyInterest;

      double opening = safePrincipal;
      double cumInterest = 0;
      double cumPrincipal = 0;

      for (int m = 1; m <= safeMonths; m++) {
        final isLast = m == safeMonths;
        final prinPaid = isLast ? opening : monthlyPrincipal;
        final intPaid = monthlyInterest;
        final rowEmi = prinPaid + intPaid;
        final closing = math.max(0.0, opening - prinPaid);
        cumInterest += intPaid;
        cumPrincipal += prinPaid;

        schedule.add(LoanScheduleRow(
          monthNumber: m,
          date: addMonths(safeStart, m - 1),
          openingBalance: opening,
          emi: rowEmi,
          principalComponent: prinPaid,
          interestComponent: intPaid,
          closingBalance: closing,
          cumulativeInterest: cumInterest,
          cumulativePrincipal: cumPrincipal,
        ));
        opening = closing;
      }

      return LoanCalculationResult(
        principal: safePrincipal,
        annualRate: safeRate,
        tenureMonths: safeMonths,
        interestType: interestType,
        monthlyEmi: emi,
        totalInterest: totalInterest,
        totalPayment: safePrincipal + totalInterest,
        processingFeeAmount: feeAmount,
        schedule: schedule,
      );
    }

    // Reducing balance EMI formula
    final monthlyRate = safeRate / 12.0 / 100.0;
    if (monthlyRate == 0) {
      emi = safePrincipal / safeMonths;
    } else {
      final factor = math.pow(1 + monthlyRate, safeMonths).toDouble();
      emi = safePrincipal * monthlyRate * factor / (factor - 1);
    }

    double opening = safePrincipal;
    double cumInterest = 0;
    double cumPrincipal = 0;

    for (int m = 1; m <= safeMonths; m++) {
      final intPaid = opening * monthlyRate;
      final isLast = m == safeMonths;
      final prinPaid = isLast ? opening : math.min(opening, emi - intPaid);
      final rowEmi = isLast ? (opening + intPaid) : emi;
      final closing = math.max(0.0, opening - prinPaid);
      cumInterest += intPaid;
      cumPrincipal += prinPaid;

      schedule.add(LoanScheduleRow(
        monthNumber: m,
        date: addMonths(safeStart, m - 1),
        openingBalance: opening,
        emi: rowEmi,
        principalComponent: prinPaid,
        interestComponent: intPaid,
        closingBalance: closing,
        cumulativeInterest: cumInterest,
        cumulativePrincipal: cumPrincipal,
      ));
      opening = closing;
    }

    return LoanCalculationResult(
      principal: safePrincipal,
      annualRate: safeRate,
      tenureMonths: safeMonths,
      interestType: interestType,
      monthlyEmi: emi,
      totalInterest: cumInterest,
      totalPayment: safePrincipal + cumInterest,
      processingFeeAmount: feeAmount,
      schedule: schedule,
    );
  }

  static DepositCalculationResult calculateDeposit({
    required DepositType type,
    required double amount,
    required double annualRate,
    required int tenureMonths,
    CompoundingFrequency compounding = CompoundingFrequency.quarterly,
    DateTime? startDate,
  }) {
    final safeAmount = math.max(0.0, amount);
    final safeRate = math.max(0.0, annualRate) / 100.0;
    final safeMonths = math.max(1, tenureMonths);
    final safeStart = startDate ?? DateTime(DateTime.now().year, DateTime.now().month, 1);

    final schedule = <DepositScheduleRow>[];
    double balance = 0;
    double accruedUncompounded = 0;
    double totalDeposited = 0;
    double totalInterest = 0;

    final int intervalMonths = switch (compounding) {
      CompoundingFrequency.monthly => 1,
      CompoundingFrequency.quarterly => 3,
      CompoundingFrequency.halfYearly => 6,
      CompoundingFrequency.yearly => 12,
      CompoundingFrequency.simple => 0,
    };

    for (int m = 1; m <= safeMonths; m++) {
      final opening = balance;
      final double monthDeposit = (type == DepositType.recurring)
          ? safeAmount
          : (m == 1 ? safeAmount : 0.0);

      final principalForInterest =
          compounding == CompoundingFrequency.simple
              ? (totalDeposited + monthDeposit)
              : (balance + monthDeposit);

      final monthInterest = principalForInterest * (safeRate / 12.0);
      totalDeposited += monthDeposit;
      totalInterest += monthInterest;

      if (compounding == CompoundingFrequency.simple) {
        accruedUncompounded += monthInterest;
        balance = totalDeposited + accruedUncompounded;
      } else if (intervalMonths == 1) {
        balance = balance + monthDeposit + monthInterest;
      } else {
        // Track accrued interest and compound it at each compounding interval boundary
        // (and credit any remaining accrued interest at maturity).
        accruedUncompounded += monthInterest;
        balance = balance + monthDeposit;
        if (m % intervalMonths == 0 || m == safeMonths) {
          balance += accruedUncompounded;
          accruedUncompounded = 0;
        }
      }

      schedule.add(DepositScheduleRow(
        monthNumber: m,
        date: addMonths(safeStart, m - 1),
        openingBalance: opening,
        depositAmount: monthDeposit,
        interestEarned: monthInterest,
        cumulativeDeposited: totalDeposited,
        cumulativeInterest: totalInterest,
        closingBalance: balance,
      ));
    }

    return DepositCalculationResult(
      type: type,
      amount: safeAmount,
      annualRate: annualRate,
      tenureMonths: safeMonths,
      compounding: compounding,
      totalDeposited: totalDeposited,
      totalInterest: totalInterest,
      maturityAmount: balance,
      schedule: schedule,
    );
  }
}
