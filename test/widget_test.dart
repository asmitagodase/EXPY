import 'package:expy/app.dart';
import 'package:expy/firebase_bootstrap.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Shows clean Firebase setup screen when Firebase is not configured',
      (tester) async {
    await tester.pumpWidget(
      const ExpyApp(
        firebaseResult: FirebaseBootstrapResult(
          isInitialized: false,
          errorMessage: 'Missing google-services.json',
        ),
      ),
    );

    expect(find.text('Firebase Setup Required'), findsOneWidget);
    expect(find.textContaining('com.expy.expy'), findsOneWidget);
  });
}
