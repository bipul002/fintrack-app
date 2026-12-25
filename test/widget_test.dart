import 'package:flutter_test/flutter_test.dart';

import 'package:fintrack_apk/main.dart';
import 'package:fintrack_apk/models/finance_models.dart';
import 'package:fintrack_apk/state/app_state.dart';
import 'package:fintrack_apk/utils/formatters.dart';

void main() {
  group('FinanceCalculator', () {
    test('reducing balance EMI matches standard formula', () {
      final result = FinanceCalculator.calculateLoan(
        principal: 1000000,
        annualRate: 12,
        tenureMonths: 12,
        interestType: LoanInterestType.reducing,
      );

      // Standard formula for 1,000,000 at 12% p.a. for 12 mo is ~88,848.79
      expect(result.monthlyEmi, closeTo(88848.79, 0.5));
      expect(result.schedule.length, 12);
      expect(result.schedule.last.closingBalance, closeTo(0, 0.01));
      expect(result.totalPayment, closeTo(result.principal + result.totalInterest, 0.01));
    });

    test('zero interest loan divides principal evenly', () {
      final result = FinanceCalculator.calculateLoan(
        principal: 120000,
        annualRate: 0,
        tenureMonths: 12,
      );

      expect(result.monthlyEmi, closeTo(10000, 0.01));
      expect(result.totalInterest, closeTo(0, 0.01));
      expect(result.schedule.last.closingBalance, closeTo(0, 0.01));
    });

    test('flat rate loan calculates expected total interest', () {
      final result = FinanceCalculator.calculateLoan(
        principal: 100000,
        annualRate: 10,
        tenureMonths: 24,
        interestType: LoanInterestType.flat,
      );

      expect(result.totalInterest, closeTo(20000, 0.01));
      expect(result.monthlyEmi, closeTo(5000, 0.01));
      expect(result.schedule.length, 24);
      expect(result.schedule.last.closingBalance, closeTo(0, 0.01));
    });

    test('fixed deposit compounds quarterly correctly', () {
      final result = FinanceCalculator.calculateDeposit(
        type: DepositType.fixed,
        amount: 100000,
        annualRate: 8,
        tenureMonths: 12,
        compounding: CompoundingFrequency.quarterly,
      );

      // 100000 * (1 + 0.08/4)^4 = 108243.22
      expect(result.totalDeposited, closeTo(100000, 0.01));
      expect(result.maturityAmount, closeTo(108243.22, 1.0));
      expect(result.schedule.length, 12);
    });

    test('recurring deposit tracks monthly deposits and interest', () {
      final result = FinanceCalculator.calculateDeposit(
        type: DepositType.recurring,
        amount: 10000,
        annualRate: 8,
        tenureMonths: 12,
        compounding: CompoundingFrequency.monthly,
      );

      expect(result.totalDeposited, closeTo(120000, 0.01));
      expect(result.totalInterest, greaterThan(5000));
      expect(result.maturityAmount, closeTo(result.totalDeposited + result.totalInterest, 0.5));
      expect(result.schedule.length, 12);
    });
  });

  group('Formatters', () {
    test('formats South Asian grouping correctly', () {
      expect(
        Formatters.formatCurrency(
          1234567,
          CurrencyOption.npr,
          southAsianGrouping: true,
        ),
        'Rs. 12,34,567',
      );
      expect(
        Formatters.formatCurrency(
          1234567,
          CurrencyOption.usd,
          southAsianGrouping: false,
        ),
        '\$1,234,567',
      );
    });
  });

  group('AppDataState serialization', () {
    test('round-trips sample data cleanly', () {
      final sample = AppDataState.sample();
      final encoded = sample.encode();
      final decoded = AppDataState.decode(encoded);
      expect(decoded, isNotNull);
      expect(decoded!.loans.length, sample.loans.length);
      expect(decoded.deposits.length, sample.deposits.length);
      expect(decoded.currency, sample.currency);
    });
  });

  testWidgets('FinTrack navigates between main tabs', (tester) async {
    final controller = AppStateController();
    await tester.pumpWidget(FinTrackApp(controller: controller));
    await tester.pumpAndSettle();

    expect(find.text('Net Position'), findsOneWidget);

    await tester.tap(find.text('EMI'));
    await tester.pumpAndSettle();
    expect(find.text('EMI Calculator'), findsOneWidget);

    await tester.tap(find.text('Deposit'));
    await tester.pumpAndSettle();
    expect(find.text('Deposit Calculator'), findsOneWidget);

    await tester.tap(find.text('Records'));
    await tester.pumpAndSettle();
    expect(find.text('Saved Records'), findsOneWidget);
  });
}
