import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hhmmobile/app/theme/app_theme.dart';
import 'package:hhmmobile/views/screens/home_screen.dart';
import 'package:hhmmobile/views/widgets/common/search_widget.dart';

void main() {
  group('HomeScreen & SearchWidget', () {
    testWidgets('renders SearchWidget and triggers onTap callback',
        (tester) async {
      var tapped = false;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark(),
          home: Scaffold(
            appBar: AppBar(
              title: SearchWidget(
                hintText: 'Tìm kiếm coin, xu thế...',
                icon: Icons.search_rounded,
                onTap: () => tapped = true,
              ),
            ),
          ),
        ),
      );

      expect(find.text('Tìm kiếm coin, xu thế...'), findsOneWidget);
      await tester.tap(find.byType(SearchWidget));
      await tester.pump();
      expect(tapped, isTrue);
    });

    testWidgets(
        'renders HomeScreen in Dark Neon and Light modes without overflow on narrow screens',
        (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 800);
      addTearDown(tester.view.reset);

      for (final mode in [ThemeMode.dark, ThemeMode.light]) {
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light(),
            darkTheme: AppTheme.dark(),
            themeMode: mode,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: const TextScaler.linear(1.3)),
              child: child!,
            ),
            home: const HomeScreen(),
          ),
        );
        await tester.pump();

        expect(tester.takeException(), isNull);
        expect(find.byType(SearchWidget), findsOneWidget);
        expect(find.text('Vốn hóa toàn cầu'), findsOneWidget);
        expect(find.text('Top 3 thịnh hành'), findsOneWidget);
        expect(find.text(r'$1.75T'), findsNothing);
        expect(find.text('+1.24%'), findsNothing);
        expect(find.text(r'$98.7B'), findsNothing);
        expect(find.text('54.2%'), findsNothing);
      }
    });
  });
}
