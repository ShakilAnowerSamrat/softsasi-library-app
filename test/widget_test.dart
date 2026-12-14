import 'package:flutter_test/flutter_test.dart';
import 'package:softsasi_library_app/main.dart';
import 'package:softsasi_library_app/services/api_client.dart';

void main() {
  testWidgets('Softsasi Library app renders bottom navigation bar', (WidgetTester tester) async {
    await tester.pumpWidget(SoftsasiLibraryApp(api: LibraryApiClient()));
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Catalog'), findsOneWidget);
    expect(find.text('Sign In'), findsWidgets);
  });
}
