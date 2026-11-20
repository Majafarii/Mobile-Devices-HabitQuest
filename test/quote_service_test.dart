import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:habitquest/screens/home_screen.dart';
import 'package:habitquest/services/fallback_quotes.dart';
import 'package:habitquest/services/quote_service.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  testWidgets('quote card shows loading state and then API quote and author', (
    tester,
  ) async {
    final response = Completer<http.Response>();
    await http.runWithClient(() async {
      final service = QuoteService();

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: MotivationalQuoteCard(quoteService: service)),
        ),
      );

      expect(find.byType(LinearProgressIndicator), findsOneWidget);
      expect(
        find.byWidgetPredicate(
          (widget) =>
              widget is Semantics &&
              widget.properties.label == 'Loading motivational quote',
        ),
        findsOneWidget,
      );

      response.complete(
        http.Response(
          jsonEncode({'quote': 'Keep moving forward.', 'author': 'A. Example'}),
          200,
        ),
      );
      await tester.pump();
      await tester.pump();

      expect(find.text('Keep moving forward.'), findsOneWidget);
      expect(find.text('A. Example'), findsOneWidget);
      expect(find.textContaining('Offline content'), findsNothing);
    }, () => MockClient((_) => response.future));
  });

  testWidgets('quote card shows local fallback when the API is unavailable', (
    tester,
  ) async {
    await http.runWithClient(() async {
      final service = QuoteService();

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: MotivationalQuoteCard(quoteService: service)),
        ),
      );
      await tester.pump();
      await tester.pump();

      final quoteFinder = find.textContaining('Offline content -');
      expect(quoteFinder, findsOneWidget);
      final quoteTextFinder = find.byWidgetPredicate(
        (widget) =>
            widget is Text &&
            fallbackQuotes.any((quote) => quote.text == widget.data),
      );
      expect(quoteTextFinder, findsOneWidget);
      final shownQuote = tester.widget<Text>(quoteTextFinder).data;
      expect(fallbackQuotes.any((quote) => quote.text == shownQuote), isTrue);
    }, () => MockClient((_) async => http.Response('', 503)));
  });

  test('quote service reuses its first fetch', () async {
    var requestCount = 0;
    await http.runWithClient(
      () async {
        final service = QuoteService();
        final first = await service.fetchRandomQuote();
        final second = await service.fetchRandomQuote();

        expect(requestCount, 1);
        expect(identical(first, second), isTrue);
        expect(first.isFallback, isFalse);
      },
      () => MockClient((_) async {
        requestCount++;
        return http.Response(
          jsonEncode({'quote': 'One request.', 'author': 'Tester'}),
          200,
        );
      }),
    );
  });
}
