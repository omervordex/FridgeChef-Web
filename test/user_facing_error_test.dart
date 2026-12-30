import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:proje1/l10n/app_strings.dart';
import 'package:proje1/providers/locale_provider.dart';
import 'package:proje1/services/gemini_service.dart';
import 'package:proje1/services/user_facing_error.dart';

void main() {
  test('maps recipe API failures without exposing status text', () {
    const error = 'Exception: TheMealDB error: 500';
    expect(
      UserFacingError.message(error, turkish: false),
      'The recipe service is unavailable right now. Please try again.',
    );
    expect(
      UserFacingError.message(error, turkish: true),
      'Tarif servisine şu anda ulaşılamıyor. Lütfen tekrar dene.',
    );
    expect(
      UserFacingError.message(error, turkish: false),
      isNot(contains('TheMealDB')),
    );
  });

  test('maps Gemini failures to a safe assistant message', () {
    expect(
      UserFacingError.message(
        GeminiConfigException('Firebase App Check is required before AI requests.'),
        turkish: false,
      ),
      'AI assistant is temporarily unavailable.',
    );
    expect(
      UserFacingError.message(
        GeminiQuotaException(original: 'quota exceeded for key AQ.secret'),
        turkish: true,
      ),
      'AI asistan şu anda meşgul. Biraz sonra tekrar dene.',
    );
    expect(
      UserFacingError.message(
        GeminiRequestException(
          original: 'https://generativelanguage.googleapis.com failed',
        ),
        turkish: false,
      ),
      isNot(contains('googleapis.com')),
    );
  });

  test('maps network failures in English and Turkish', () {
    final error = http.ClientException('XMLHttpRequest error');
    expect(
      UserFacingError.message(error, turkish: false),
      'Unable to connect. Check your internet connection.',
    );
    expect(
      UserFacingError.message(TimeoutException('timed out'), turkish: true),
      'Bağlantı kurulamadı. İnternet bağlantını kontrol et.',
    );
  });

  test('maps missing and invalid recipe responses', () {
    expect(
      UserFacingError.message('not_found', turkish: false),
      "We couldn't find this recipe.",
    );
    expect(
      UserFacingError.message(
        const FormatException('Unexpected character'),
        turkish: true,
      ),
      'Tarif bilgisi okunamadı. Lütfen tekrar dene.',
    );
  });

  test('maps authentication failures without leaking Firebase codes', () {
    final error = FirebaseAuthException(code: 'invalid-credential');
    expect(
      UserFacingError.auth(error, turkish: false),
      'Wrong email or password.',
    );
    expect(
      UserFacingError.auth(error, turkish: true),
      'E-posta veya şifre hatalı.',
    );
    expect(
      UserFacingError.auth(
        FirebaseAuthException(code: 'email-already-in-use'),
        turkish: false,
      ),
      'This email is already registered.',
    );
    expect(
      UserFacingError.message(error, turkish: false),
      isNot(contains('invalid-credential')),
    );
  });

  test('AppStrings uses the active language for mapped errors', () {
    final english = AppStrings(AppLanguage.en);
    final turkish = AppStrings(AppLanguage.tr);

    expect(
      english.userFacingError('Exception: TheMealDB error: 503'),
      'The recipe service is unavailable right now. Please try again.',
    );
    expect(
      turkish.geminiError(GeminiConfigException('missing key')),
      'AI asistan geçici olarak kullanılamıyor.',
    );
    expect(
      english.errorMessage('SocketException: Failed host lookup'),
      'Unable to connect. Check your internet connection.',
    );
  });

  test('fallback message stays generic and hides raw details', () {
    const raw = 'Bad state: token abc123 at https://internal.example/debug';
    final message = UserFacingError.message(raw, turkish: false);
    expect(message, 'Something went wrong. Please try again.');
    expect(message, isNot(contains('token')));
    expect(message, isNot(contains('https://')));
  });
}
