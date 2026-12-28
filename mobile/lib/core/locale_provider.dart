import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Global locale notifier — persists English ('en'), Hindi ('hi'), and Marathi ('mr').
final ValueNotifier<Locale> appLocale = ValueNotifier(const Locale('en'));

Future<void> initAppLocale() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString('app_locale_code');
    if (saved == 'en' || saved == 'hi' || saved == 'mr') {
      appLocale.value = Locale(saved!);
    }
  } catch (_) {}
}

Future<void> setAppLocale(Locale locale) async {
  appLocale.value = locale;
  try {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('app_locale_code', locale.languageCode);
  } catch (_) {}
}
