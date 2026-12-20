/// Application-wide constants for EXPY.
class AppConstants {
  const AppConstants._();

  static const String appName = 'EXPY';
  static const String appTagline = 'Expense Tracker + UPI Payments';
  static const String currencySymbol = '₹';
  static const String currencyCode = 'INR';

  // Firestore collection names
  static const String usersCollection = 'users';
  static const String categoriesCollection = 'categories';
  static const String transactionsCollection = 'transactions';
  static const String incomeCollection = 'income';

  // MethodChannel for Android UPI app discovery & intent invocation
  static const String upiChannelName = 'com.expy.expy/upi';

  // SharedPreferences keys
  static const String prefLastSelectedUpiApp = 'last_selected_upi_app';
  static const String prefLastCategoryId = 'last_selected_category_id';

  // Maximum single payment sanity check (NPCI standard per-txn limit)
  static const double maxUpiAmount = 100000.0;
}
