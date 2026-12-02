import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/constants/app_constants.dart';
import '../../domain/entities/entitlement_state.dart';

class EntitlementLocalDataSource {
  Future<EntitlementState> read() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(AppConstants.entitlementPrefsKey);
    if (raw == null || raw.isEmpty) {
      return const EntitlementState();
    }
    return EntitlementState.fromJson(
      jsonDecode(raw) as Map<String, dynamic>,
    );
  }

  Future<void> write(EntitlementState state) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      AppConstants.entitlementPrefsKey,
      jsonEncode(state.toJson()),
    );
  }

  Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(AppConstants.entitlementPrefsKey);
  }
}
