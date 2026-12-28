import 'package:shared_preferences/shared_preferences.dart';

import '../models/business_profile_model.dart';

class BusinessProfileLocalDataSource {
  const BusinessProfileLocalDataSource();

  static const String _kBusinessName = 'bp_business_name';
  static const String _kEmail = 'bp_email';
  static const String _kPhone = 'bp_phone';
  static const String _kAddress = 'bp_address';
  static const String _kPanNumber = 'bp_pan_number';
  static const String _kCurrencySymbol = 'bp_currency_symbol_v2';
  static const String _kVatEnabled = 'bp_vat_enabled';
  static const String _kDefaultTaxRate = 'bp_default_tax_rate';
  static const String _kInvoicePrefix = 'bp_invoice_prefix';
  static const String _kDefaultNotes = 'bp_default_notes';
  static const String _kPaymentQr = 'bp_payment_qr';
  static const String _kLogoBase64 = 'bp_logo_base64';
  static const String _kSignatureBase64 = 'bp_signature_base64';
  static const String _kDefaultTemplate = 'bp_default_template';
  static const String _kOpeningCash = 'bp_opening_cash';

  Future<BusinessProfileModel> getProfile() async {
    final prefs = await SharedPreferences.getInstance();
    return BusinessProfileModel.fromMap({
      'business_name': prefs.getString(_kBusinessName),
      'email': prefs.getString(_kEmail),
      'phone': prefs.getString(_kPhone),
      'address': prefs.getString(_kAddress),
      'pan_number': prefs.getString(_kPanNumber),
      'currency_symbol': prefs.getString(_kCurrencySymbol),
      'vat_enabled_by_default': prefs.getBool(_kVatEnabled),
      'default_tax_rate': prefs.getDouble(_kDefaultTaxRate),
      'invoice_prefix': prefs.getString(_kInvoicePrefix),
      'default_notes': prefs.getString(_kDefaultNotes),
      'payment_qr_data': prefs.getString(_kPaymentQr),
      'logo_base64': prefs.getString(_kLogoBase64),
      'signature_base64': prefs.getString(_kSignatureBase64),
      'default_template': prefs.getString(_kDefaultTemplate),
      'opening_cash_balance': prefs.getDouble(_kOpeningCash),
    });
  }

  Future<void> saveProfile(BusinessProfileModel model) async {
    final prefs = await SharedPreferences.getInstance();
    final map = model.toMap();
    await prefs.setString(_kBusinessName, map['business_name']! as String);
    await prefs.setString(_kEmail, map['email']! as String);
    await prefs.setString(_kPhone, map['phone']! as String);
    await prefs.setString(_kAddress, map['address']! as String);
    await prefs.setString(_kPanNumber, map['pan_number']! as String);
    await prefs.setString(_kCurrencySymbol, map['currency_symbol']! as String);
    await prefs.setBool(
      _kVatEnabled,
      map['vat_enabled_by_default']! as bool,
    );
    await prefs.setDouble(_kDefaultTaxRate, map['default_tax_rate']! as double);
    await prefs.setString(_kInvoicePrefix, map['invoice_prefix']! as String);
    await prefs.setString(_kDefaultNotes, map['default_notes']! as String);
    await prefs.setString(_kPaymentQr, map['payment_qr_data']! as String);
    await prefs.setString(_kLogoBase64, map['logo_base64']! as String);
    await prefs.setString(
      _kSignatureBase64,
      map['signature_base64']! as String,
    );
    await prefs.setString(
      _kDefaultTemplate,
      map['default_template']! as String,
    );
    await prefs.setDouble(
      _kOpeningCash,
      map['opening_cash_balance']! as double,
    );
  }
}
