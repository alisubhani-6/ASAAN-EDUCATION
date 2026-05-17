import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../utils/app_strings.dart';

class LanguageService extends ChangeNotifier {
  bool _isUrdu = false;

  bool get isUrdu => _isUrdu;

  LanguageService() {
    _loadLanguage();
  }

  Future<void> _loadLanguage() async {
    final prefs = await SharedPreferences.getInstance();
    _isUrdu = prefs.getBool('is_urdu') ?? false;
    AppStrings.isUrdu = _isUrdu;
    notifyListeners();
  }

  Future<void> toggleLanguage() async {
    _isUrdu = !_isUrdu;
    AppStrings.isUrdu = _isUrdu;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('is_urdu', _isUrdu);
    notifyListeners();
  }

  Locale get locale => _isUrdu
      ? const Locale('ur', 'PK')
      : const Locale('en', 'US');

  TextDirection get textDirection =>
      _isUrdu ? TextDirection.rtl : TextDirection.ltr;
}