import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'bs_date_converter.dart';

enum AppLanguage { en, ne }

class UiPreferencesState {
  const UiPreferencesState({
    this.language = AppLanguage.en,
    this.calendarMode = CalendarMode.dual,
  });

  final AppLanguage language;
  final CalendarMode calendarMode;

  bool get isNepali => language == AppLanguage.ne;

  UiPreferencesState copyWith({
    AppLanguage? language,
    CalendarMode? calendarMode,
  }) {
    return UiPreferencesState(
      language: language ?? this.language,
      calendarMode: calendarMode ?? this.calendarMode,
    );
  }
}

class UiPreferencesNotifier extends Notifier<UiPreferencesState> {
  static const String _kLang = 'ui_lang';
  static const String _kCal = 'ui_calendar_mode';

  @override
  UiPreferencesState build() {
    _load();
    return const UiPreferencesState();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final calRaw = prefs.getString(_kCal);
    state = UiPreferencesState(
      language: AppLanguage.en,
      calendarMode: switch (calRaw) {
        'ad' => CalendarMode.ad,
        'bs' => CalendarMode.bs,
        _ => CalendarMode.dual,
      },
    );
  }

  Future<void> toggleLanguage() async {
    state = state.copyWith(language: AppLanguage.en);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kLang, 'en');
  }

  Future<void> cycleCalendarMode() async {
    final next = switch (state.calendarMode) {
      CalendarMode.dual => CalendarMode.bs,
      CalendarMode.bs => CalendarMode.ad,
      CalendarMode.ad => CalendarMode.dual,
    };
    state = state.copyWith(calendarMode: next);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kCal, next.name);
  }
}

final uiPreferencesProvider =
    NotifierProvider<UiPreferencesNotifier, UiPreferencesState>(
  UiPreferencesNotifier.new,
);

/// Bilingual English / Nepali strings for core Karobar + Invoice Maker UI.
class AppStrings {
  const AppStrings._();

  static String t(AppLanguage lang, String en, String ne) => en;

  static String dashboard(AppLanguage l) => t(l, 'Dashboard', 'ड्यासबोर्ड');
  static String parties(AppLanguage l) => t(l, 'Parties', 'पार्टी / खाता');
  static String invoices(AppLanguage l) => t(l, 'Invoices', 'बिल / इनभ्वाइस');
  static String inventory(AppLanguage l) => t(l, 'Inventory', 'स्टक / सामान');
  static String reports(AppLanguage l) => t(l, 'Reports', 'रिपोर्ट');
  static String settings(AppLanguage l) => t(l, 'Settings', 'सेटिङ');
  static String quickAdd(AppLanguage l) => t(l, 'Quick add', 'नयाँ थप्नुहोस्');

  static String toReceive(AppLanguage l) =>
      t(l, 'Total receivable', 'लिनु पर्ने');
  static String toPay(AppLanguage l) => t(l, 'Total payable', 'तिर्नु पर्ने');
  static String cashBank(AppLanguage l) =>
      t(l, 'Cash & bank balance', 'नगद तथा बैंक');
  static String monthlySales(AppLanguage l) =>
      t(l, 'Monthly sales', 'मासिक बिक्री');

  static String customers(AppLanguage l) => t(l, 'Customers', 'ग्राहकहरू');
  static String suppliers(AppLanguage l) => t(l, 'Suppliers', 'सप्लायरहरू');
  static String createInvoice(AppLanguage l) =>
      t(l, 'Create invoice', 'बिल बनाउनुहोस्');
  static String recordPaymentIn(AppLanguage l) =>
      t(l, 'Payment in', 'भुक्तानी प्राप्त');
  static String recordPaymentOut(AppLanguage l) =>
      t(l, 'Payment out', 'भुक्तानी दिनुहोस्');
  static String addExpense(AppLanguage l) =>
      t(l, 'Add expense', 'खर्च थप्नुहोस्');
  static String addParty(AppLanguage l) =>
      t(l, 'Add party', 'पार्टी थप्नुहोस्');
  static String sendReminder(AppLanguage l) =>
      t(l, 'Send reminder', 'ताकेता पठाउनुहोस्');
}
