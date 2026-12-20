/// Pure calculator for dashboard financial totals.
///
/// Formula:
/// Closing Balance = Opening Balance + Total Income - Total Successful Expenses
///
/// Pending and failed transactions are strictly excluded from expense totals.
class DashboardSummary {
  const DashboardSummary({
    required this.openingBalance,
    required this.totalIncome,
    required this.totalExpenses,
  });

  final double openingBalance;
  final double totalIncome;
  final double totalExpenses;

  double get closingBalance => openingBalance + totalIncome - totalExpenses;
}
