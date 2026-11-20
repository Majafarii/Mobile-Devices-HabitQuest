import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/quote.dart';
import 'fallback_quotes.dart';

// Fetches a motivational quote from DummyJSON.
// This should never throw. If anything goes wrong we hand back a local  quote instead, so the home screen doesn't work without internet.
class QuoteService {
  static final Uri _randomQuoteUrl = Uri.parse(
    'https://dummyjson.com/quotes/random',
  );

  Future<QuoteResult>? _cachedQuote;

  /// Reuses the first request for this app session, including its fallback.
  Future<QuoteResult> fetchRandomQuote() => _cachedQuote ??= _loadRandomQuote();

  Future<QuoteResult> _loadRandomQuote() async {
    try {
      final response = await http
          .get(_randomQuoteUrl)
          .timeout(const Duration(seconds: 5));

      if (response.statusCode != 200) {
        return QuoteResult(randomFallbackQuote(), isFallback: true);
      }

      final data = jsonDecode(response.body) as Map<String, dynamic>;
      final quote = Quote.fromJson(data);

      // an empty quote would just look like a broken banner
      if (quote.text.isEmpty) {
        return QuoteResult(randomFallbackQuote(), isFallback: true);
      }
      return QuoteResult(quote, isFallback: false);
    } catch (_) {
      // timeout, no connection, bad json - all handled the same way
      return QuoteResult(randomFallbackQuote(), isFallback: true);
    }
  }
}

/// Identifies whether the quote came from the API or local offline content.
class QuoteResult {
  const QuoteResult(this.quote, {required this.isFallback});

  final Quote quote;
  final bool isFallback;
}
