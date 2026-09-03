import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum HistoryType { embed, extract }

enum HistoryStatus { success, failed }

class HistoryEntry {
  final String id;
  final HistoryType type;
  final HistoryStatus status;
  final String filename;
  final DateTime timestamp;

  const HistoryEntry({
    required this.id,
    required this.type,
    required this.status,
    required this.filename,
    required this.timestamp,
  });

  String get typeLabel => type == HistoryType.embed ? 'Embed' : 'Extract';

  Map<String, dynamic> toJson() => {
        'id': id,
        'type': type.name,
        'status': status.name,
        'filename': filename,
        'timestamp': timestamp.toIso8601String(),
      };

  factory HistoryEntry.fromJson(Map<String, dynamic> json) => HistoryEntry(
        id: json['id'] as String,
        type: HistoryType.values.firstWhere(
          (t) => t.name == json['type'],
          orElse: () => HistoryType.embed,
        ),
        status: HistoryStatus.values.firstWhere(
          (s) => s.name == json['status'],
          orElse: () => HistoryStatus.success,
        ),
        filename: json['filename'] as String? ?? 'image',
        timestamp: DateTime.tryParse(json['timestamp'] as String? ?? '') ??
            DateTime.now(),
      );
}

class HistoryProvider extends ChangeNotifier {
  static const _prefsKey = 'stego_history';
  static const _maxEntries = 100;

  final List<HistoryEntry> _entries = [];
  bool _loaded = false;

  List<HistoryEntry> get entries => List.unmodifiable(_entries);
  bool get loaded => _loaded;

  Future<void> load() async {
    if (_loaded) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_prefsKey);
      if (raw != null && raw.isNotEmpty) {
        final list = jsonDecode(raw) as List;
        _entries
          ..clear()
          ..addAll(list.map((e) => HistoryEntry.fromJson(e as Map<String, dynamic>)));
      }
    } catch (_) {
      _entries.clear();
    }
    _loaded = true;
    notifyListeners();
  }

  Future<void> add(HistoryEntry entry) async {
    _entries.insert(0, entry);
    if (_entries.length > _maxEntries) {
      _entries.removeRange(_maxEntries, _entries.length);
    }
    notifyListeners();
    await _persist();
  }

  Future<void> clear() async {
    _entries.clear();
    notifyListeners();
    await _persist();
  }

  Future<void> _persist() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _prefsKey,
        jsonEncode(_entries.map((e) => e.toJson()).toList()),
      );
    } catch (_) {}
  }
}
