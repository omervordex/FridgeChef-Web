import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

import 'auth_service.dart';
import 'desktop_auth_service.dart';
import 'gemini_service.dart';

/// Maps technical failures to short, localized messages that are safe to show.
class UserFacingError {
  UserFacingError._();

  static String message(Object error, {required bool turkish}) {
    if (error is GeminiConfigException ||
        error is GeminiQuotaException ||
        error is GeminiRequestException) {
      return _gemini(error, turkish);
    }

    if (error is FirebaseAuthException ||
        error is DesktopAuthException ||
        error is InvalidNameException) {
      return auth(error, turkish: turkish);
    }

    final text = error.toString();
    final lower = text.toLowerCase();

    if (_isNotFound(lower)) {
      return turkish ? 'Bu tarifi bulamadık.' : "We couldn't find this recipe.";
    }
    if (_isNetwork(error, lower)) {
      return turkish
          ? 'Bağlantı kurulamadı. İnternet bağlantını kontrol et.'
          : 'Unable to connect. Check your internet connection.';
    }
    if (_isInvalidResponse(error, lower)) {
      return turkish
          ? 'Tarif bilgisi okunamadı. Lütfen tekrar dene.'
          : 'We could not read this recipe. Please try again.';
    }
    if (_isRecipeService(lower)) {
      return turkish
          ? 'Tarif servisine şu anda ulaşılamıyor. Lütfen tekrar dene.'
          : 'The recipe service is unavailable right now. Please try again.';
    }
    if (_isGemini(lower)) {
      return _gemini(error, turkish);
    }
    if (_isAuth(lower)) {
      return auth(error, turkish: turkish);
    }
    if (_isFirestore(lower)) {
      return turkish
          ? 'Mutfak verilerin yüklenemedi. Lütfen tekrar dene.'
          : 'We could not load your kitchen data. Please try again.';
    }
    if (_isCamera(lower)) {
      return turkish
          ? 'Kamera kullanılamıyor. Fotoğraf çekmeyi veya galeriyi dene.'
          : 'Camera unavailable. Try taking a photo or choosing one from the gallery.';
    }
    if (_is3d(lower)) {
      return turkish
          ? '3D görünüm şu anda kullanılamıyor.'
          : '3D view is unavailable right now.';
    }

    return turkish
        ? 'Bir şeyler ters gitti. Lütfen tekrar dene.'
        : 'Something went wrong. Please try again.';
  }

  static String auth(Object error, {required bool turkish}) {
    if (error is InvalidNameException) {
      return turkish ? 'Geçerli bir isim gir.' : 'Enter a valid name.';
    }

    final code = _authCode(error);
    switch (code) {
      case 'email-already-in-use':
      case 'email_exists':
        return turkish
            ? 'Bu e-posta zaten kayıtlı.'
            : 'This email is already registered.';
      case 'invalid-email':
      case 'invalid_email':
        return turkish ? 'Geçersiz e-posta adresi.' : 'Invalid email address.';
      case 'weak-password':
      case 'weak_password':
        return turkish
            ? 'Şifre en az 6 karakter olmalı.'
            : 'Password must be at least 6 characters.';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
      case 'invalid_login_credentials':
      case 'invalid_password':
      case 'email_not_found':
        return turkish
            ? 'E-posta veya şifre hatalı.'
            : 'Wrong email or password.';
      case 'too-many-requests':
      case 'too_many_attempts_try_later':
        return turkish
            ? 'Çok fazla deneme. Biraz sonra tekrar dene.'
            : 'Too many attempts. Try again later.';
      case 'network-request-failed':
        return turkish
            ? 'Bağlantı kurulamadı. İnternet bağlantını kontrol et.'
            : 'Unable to connect. Check your internet connection.';
      case 'operation-not-allowed':
        return turkish
            ? 'E-posta ile giriş şu anda kapalı.'
            : 'Email sign-in is currently unavailable.';
      case 'channel-error':
        return turkish
            ? 'Giriş başlatılamadı. Sayfayı yenileyip tekrar dene.'
            : 'Sign-in could not start. Refresh the page and try again.';
    }

    return turkish
        ? 'Giriş yapılamadı. Lütfen tekrar dene.'
        : 'Could not sign in. Please try again.';
  }

  static String _gemini(Object error, bool turkish) {
    if (error is GeminiQuotaException ||
        error.toString().toLowerCase().contains('quota') ||
        error.toString().toLowerCase().contains('rate limit')) {
      return turkish
          ? 'AI asistan şu anda meşgul. Biraz sonra tekrar dene.'
          : 'The AI assistant is busy. Please try again shortly.';
    }
    return turkish
        ? 'AI asistan geçici olarak kullanılamıyor.'
        : 'AI assistant is temporarily unavailable.';
  }

  static bool _isNotFound(String lower) {
    return lower.contains('not_found') ||
        lower.contains('recipe not found') ||
        lower.contains('tarif bulunamadı');
  }

  static bool _isNetwork(Object error, String lower) {
    if (error is TimeoutException || error is http.ClientException) {
      return true;
    }
    return lower.contains('socket') ||
        lower.contains('network') ||
        lower.contains('failed host lookup') ||
        lower.contains('connection refused') ||
        lower.contains('connection reset') ||
        lower.contains('timed out') ||
        lower.contains('timeout') ||
        lower.contains('xmlhttprequest') ||
        lower.contains('clientexception') ||
        lower.contains('network-request-failed');
  }

  static bool _isInvalidResponse(Object error, String lower) {
    return error is FormatException ||
        lower.contains('formatexception') ||
        lower.contains('unexpected character') ||
        lower.contains('invalid recipe');
  }

  static bool _isRecipeService(String lower) {
    return lower.contains('themealdb') ||
        lower.contains('recipe service') ||
        RegExp(r'\b(500|502|503|504)\b').hasMatch(lower);
  }

  static bool _isGemini(String lower) {
    return lower.contains('gemini') ||
        lower.contains('generativelanguage') ||
        lower.contains('firebaseai') ||
        lower.contains('firebase ai') ||
        lower.contains('app check') ||
        lower.contains('appcheck') ||
        lower.contains('api key');
  }

  static bool _isAuth(String lower) {
    return lower.contains('firebaseauth') ||
        lower.contains('invalid-credential') ||
        lower.contains('wrong-password') ||
        lower.contains('email-already-in-use') ||
        lower.contains('authentication failed');
  }

  static bool _isFirestore(String lower) {
    return lower.contains('firestore') ||
        lower.contains('permission-denied') ||
        lower.contains('cloud_firestore') ||
        lower.contains('not logged in');
  }

  static bool _isCamera(String lower) {
    return lower.contains('camera') ||
        lower.contains('missingpluginexception') ||
        lower.contains('availablecameras');
  }

  static bool _is3d(String lower) {
    return lower.contains('3d') ||
        lower.contains('webgl') ||
        lower.contains('model could not');
  }

  static String? _authCode(Object error) {
    if (error is FirebaseAuthException) {
      return error.code.toLowerCase();
    }
    if (error is DesktopAuthException) {
      return error.message.toLowerCase().split(':').first.trim();
    }
    if (error is PlatformException) {
      return error.code.toLowerCase();
    }
    final mapped = AuthService.messageFromError(error).toLowerCase();
    if (mapped.contains('already registered')) return 'email-already-in-use';
    if (mapped.contains('wrong email')) return 'invalid-credential';
    if (mapped.contains('network')) return 'network-request-failed';
    return null;
  }
}

class InvalidNameException implements Exception {
  const InvalidNameException();
}
