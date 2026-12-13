import 'package:shared_preferences/shared_preferences.dart';

import '../models/business_profile_model.dart';

class BusinessProfileLocalDataSource {
  const BusinessProfileLocalDataSource();

  static const String _kBusinessName = 'bp_business_name';
  static const String _kEmail = 'bp_email';
  static const String _kPhone = 'bp_phone';
  static const String _kAddress = 'bp_address';
  static const String _kCurrencySymbol = 'bp_currency_symbol';
  static const String _kDefaultTaxRate = 'bp_default_tax_rate';
  static const String _kInvoicePrefix = 'bp_invoice_prefix';
  static const String _kDefaultNotes = 'bp_default_notes';

  Future<BusinessProfileModel> getProfile() async {
    final prefs = await SharedPreferences.getInstance();
    return BusinessProfileModel.fromMap({
      'business_name': prefs.getString(_kBusinessName),
      'email': prefs.getString(_kEmail),
      'phone': prefs.getString(_kPhone),
      'address': prefs.getString(_kAddress),
      'currency_symbol': prefs.getString(_kCurrencySymbol),
      'default_tax_rate': prefs.getDouble(_kDefaultTaxRate),
      'invoice_prefix': prefs.getString(_kInvoicePrefix),
      'default_notes': prefs.getString(_kDefaultNotes),
    });
  }

  Future<void> saveProfile(BusinessProfileModel model) async {
    final prefs = await SharedPreferences.getInstance();
    final map = model.toMap();
    await prefs.setString(_kBusinessName, map['business_name']! as String);
    await prefs.setString(_kEmail, map['email']! as String);
    await prefs.setString(_kPhone, map['phone']! as String);
    await prefs.setString(_kAddress, map['address']! as String);
    await prefs.setString(_kCurrencySymbol, map['currency_symbol']! as String);
    await prefs.setDouble(_kDefaultTaxRate, map['default_tax_rate']! as double);
    await prefs.setString(_kInvoicePrefix, map['invoice_prefix']! as String);
    await prefs.setString(_kDefaultNotes, map['default_notes']! as String);
  }
}
