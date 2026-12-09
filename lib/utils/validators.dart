import 'gst_states.dart';

class Validators {
  Validators._();

  static const _gstChars = '0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ';
  static final _gstinRegex =
      RegExp(r'^[0-9]{2}[A-Z]{5}[0-9]{4}[A-Z][1-9A-Z]Z[0-9A-Z]$');
  static final _panRegex = RegExp(r'^[A-Z]{5}[0-9]{4}[A-Z]$');
  static final _phoneRegex = RegExp(r'^[6-9][0-9]{9}$');
  static final _emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
  static final _pinRegex = RegExp(r'^[1-9][0-9]{5}$');
  static final _ifscRegex = RegExp(r'^[A-Z]{4}0[A-Z0-9]{6}$');

  static String? required(String? v, [String label = 'This field']) =>
      (v == null || v.trim().isEmpty) ? '$label is required' : null;

  /// Validates structure, state code and the GSTIN check digit.
  static bool isValidGstin(String gstin) {
    final g = gstin.trim().toUpperCase();
    if (!_gstinRegex.hasMatch(g)) return false;
    if (!gstStates.containsKey(g.substring(0, 2))) return false;
    return _gstinCheckChar(g.substring(0, 14)) == g[14];
  }

  static String _gstinCheckChar(String first14) {
    var sum = 0;
    for (var i = 0; i < first14.length; i++) {
      final value = _gstChars.indexOf(first14[i]);
      final factor = (i % 2 == 0) ? 1 : 2;
      final product = value * factor;
      sum += (product ~/ 36) + (product % 36);
    }
    final check = (36 - (sum % 36)) % 36;
    return _gstChars[check];
  }

  static String? gstin(String? v, {bool requiredField = true}) {
    if (v == null || v.trim().isEmpty) {
      return requiredField ? 'GSTIN is required' : null;
    }
    return isValidGstin(v) ? null : 'Enter a valid 15-character GSTIN';
  }

  static String? pan(String? v, {bool requiredField = false}) {
    if (v == null || v.trim().isEmpty) {
      return requiredField ? 'PAN is required' : null;
    }
    return _panRegex.hasMatch(v.trim().toUpperCase())
        ? null
        : 'Enter a valid PAN (e.g. ABCDE1234F)';
  }

  static String? phone(String? v, {bool requiredField = true}) {
    if (v == null || v.trim().isEmpty) {
      return requiredField ? 'Phone number is required' : null;
    }
    return _phoneRegex.hasMatch(v.trim())
        ? null
        : 'Enter a valid 10-digit mobile number';
  }

  static String? email(String? v) {
    if (v == null || v.trim().isEmpty) return null;
    return _emailRegex.hasMatch(v.trim()) ? null : 'Enter a valid email';
  }

  static String? pincode(String? v, {bool requiredField = true}) {
    if (v == null || v.trim().isEmpty) {
      return requiredField ? 'PIN code is required' : null;
    }
    return _pinRegex.hasMatch(v.trim()) ? null : 'Enter a valid 6-digit PIN';
  }

  static String? ifsc(String? v) {
    if (v == null || v.trim().isEmpty) return null;
    return _ifscRegex.hasMatch(v.trim().toUpperCase())
        ? null
        : 'Enter a valid IFSC code';
  }

  static String? positiveNumber(String? v, {bool allowZero = false}) {
    if (v == null || v.trim().isEmpty) return 'Required';
    final n = double.tryParse(v.trim());
    if (n == null) return 'Invalid number';
    if (n < 0 || (!allowZero && n == 0)) return 'Must be > 0';
    return null;
  }

  static String? optionalNumber(String? v) {
    if (v == null || v.trim().isEmpty) return null;
    final n = double.tryParse(v.trim());
    if (n == null || n < 0) return 'Invalid number';
    return null;
  }
}
