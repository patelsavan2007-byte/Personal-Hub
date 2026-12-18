import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';

enum AppThemeSetting {
  system,
  light,
  dark;

  static AppThemeSetting fromString(String? value) {
    return switch (value) {
      'light' => AppThemeSetting.light,
      'dark' => AppThemeSetting.dark,
      _ => AppThemeSetting.system,
    };
  }

  ThemeMode toFlutterThemeMode() {
    return switch (this) {
      AppThemeSetting.light => ThemeMode.light,
      AppThemeSetting.dark => ThemeMode.dark,
      AppThemeSetting.system => ThemeMode.system,
    };
  }
}

/// User preferences stored inside `users/{uid}.settings`.
class UserSettings {
  const UserSettings({
    this.currency = 'INR',
    this.themeMode = AppThemeSetting.system,
    this.weekStartsOn = DateTime.monday,
  });

  final String currency;
  final AppThemeSetting themeMode;
  final int weekStartsOn;

  factory UserSettings.fromMap(Map<String, dynamic>? map) {
    if (map == null) return const UserSettings();
    final rawWeekStart = (map['weekStartsOn'] as num?)?.toInt();
    return UserSettings(
      currency: (map['currency'] as String?) ?? 'INR',
      themeMode: AppThemeSetting.fromString(map['themeMode'] as String?),
      weekStartsOn: (rawWeekStart == DateTime.sunday)
          ? DateTime.sunday
          : DateTime.monday,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'currency': currency,
      'themeMode': themeMode.name,
      'weekStartsOn': weekStartsOn,
    };
  }

  UserSettings copyWith({
    String? currency,
    AppThemeSetting? themeMode,
    int? weekStartsOn,
  }) {
    return UserSettings(
      currency: currency ?? this.currency,
      themeMode: themeMode ?? this.themeMode,
      weekStartsOn: weekStartsOn ?? this.weekStartsOn,
    );
  }
}

/// Profile document stored at `users/{uid}`.
/// `openingBalancePaise` is always an integer in paise (Rs 1 = 100 paise).
class UserProfile {
  const UserProfile({
    required this.uid,
    required this.displayName,
    required this.email,
    this.photoUrl,
    this.openingBalancePaise = 0,
    this.createdAt,
    this.lastLoginAt,
    this.settings = const UserSettings(),
  });

  final String uid;
  final String displayName;
  final String email;
  final String? photoUrl;
  final int openingBalancePaise;
  final DateTime? createdAt;
  final DateTime? lastLoginAt;
  final UserSettings settings;

  String get firstName {
    final trimmed = displayName.trim();
    if (trimmed.isEmpty) return 'Guest';
    return trimmed.split(RegExp(r'\s+')).first;
  }

  factory UserProfile.fromMap(String uid, Map<String, dynamic>? map) {
    if (map == null) {
      return UserProfile(uid: uid, displayName: 'Guest', email: '');
    }
    return UserProfile(
      uid: uid,
      displayName: (map['displayName'] as String?) ?? 'Guest',
      email: (map['email'] as String?) ?? '',
      photoUrl: map['photoUrl'] as String?,
      openingBalancePaise: (map['openingBalancePaise'] as num?)?.toInt() ?? 0,
      createdAt: _parseTimestamp(map['createdAt']),
      lastLoginAt: _parseTimestamp(map['lastLoginAt']),
      settings: UserSettings.fromMap(
        map['settings'] is Map<String, dynamic>
            ? map['settings'] as Map<String, dynamic>
            : null,
      ),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'displayName': displayName,
      'email': email,
      'photoUrl': photoUrl,
      'openingBalancePaise': openingBalancePaise,
      'settings': settings.toMap(),
    };
  }

  UserProfile copyWith({
    String? displayName,
    String? email,
    String? photoUrl,
    int? openingBalancePaise,
    DateTime? createdAt,
    DateTime? lastLoginAt,
    UserSettings? settings,
  }) {
    return UserProfile(
      uid: uid,
      displayName: displayName ?? this.displayName,
      email: email ?? this.email,
      photoUrl: photoUrl ?? this.photoUrl,
      openingBalancePaise: openingBalancePaise ?? this.openingBalancePaise,
      createdAt: createdAt ?? this.createdAt,
      lastLoginAt: lastLoginAt ?? this.lastLoginAt,
      settings: settings ?? this.settings,
    );
  }

  static DateTime? _parseTimestamp(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return null;
  }
}
