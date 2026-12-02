import 'dart:convert';

import 'package:flutter/services.dart';

import '../models/config_models.dart';

class ConfigLoaderService {
  static Future<List<SystemConfig>> loadSystems() async {
    final raw = await rootBundle.loadString('assets/config/systems.json');
    return (jsonDecode(raw) as List)
        .map((e) => SystemConfig.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  static Future<List<EmulatorProfile>> loadEmulators() async {
    final raw = await rootBundle.loadString('assets/config/emulators.json');
    return (jsonDecode(raw) as List)
        .map((e) => EmulatorProfile.fromJson(e as Map<String, dynamic>))
        .toList();
  }
}
