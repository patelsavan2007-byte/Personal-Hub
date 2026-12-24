import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';

enum AppThemeSetting {
  dark,
  light,
  system;

  static AppThemeSetting fromString(String? value) {
    return switch (value) {
      'light' => AppThemeSetting.light,
      'system' => AppThemeSetting.system,
      _ => AppThemeSetting.dark,
    };
  }

  ThemeMode toFlutterThemeMode() {
    return switch (this) {
      AppThemeSetting.dark => ThemeMode.dark,
      AppThemeSetting.light => ThemeMode.light,
      AppThemeSetting.system => ThemeMode.system,
    };
  }
}

enum HomeSection {
  habits('Habits'),
  money('Money'),
  todos('To-do'),
  friends('Friends'),
  reminders('Reminders'),
  notes('Notes');

  const HomeSection(this.label);
  final String label;

  static List<HomeSection> parseOrder(Object? raw) {
    // Upgrade the previous four-tile layout to the new six-row default.
    if (raw is List && !raw.contains('friends') && !raw.contains('todos')) {
      return values;
    }
    final known = values.asNameMap();
    return List.unmodifiable({
      if (raw is List)
        for (final name in raw)
          if (known.containsKey(name)) known[name]!,
      ...values,
    });
  }
}

/// User preferences stored inside users/{uid}.settings.
class UserSettings {
  const UserSettings({
    this.currency = 'INR',
    this.themeMode = AppThemeSetting.dark,
    this.weekStartsOn = DateTime.monday,
    this.defaultAccountId,
    this.homeOrder = HomeSection.values,
    this.hideHomeDetails = false,
  });

  final String currency;
  final AppThemeSetting themeMode;
  final int weekStartsOn;
  final String? defaultAccountId;
  final List<HomeSection> homeOrder;
  final bool hideHomeDetails;

  factory UserSettings.fromMap(Map<String, dynamic>? map) {
    if (map == null) return const UserSettings();
    final rawWeekStart = (map['weekStartsOn'] as num?)?.toInt();
    return UserSettings(
      currency: (map['currency'] as String?) ?? 'INR',
      themeMode: AppThemeSetting.fromString(map['themeMode'] as String?),
      weekStartsOn: (rawWeekStart == DateTime.sunday)
          ? DateTime.sunday
          : DateTime.monday,
      homeOrder: HomeSection.parseOrder(map['homeOrder']),
      hideHomeDetails: map['hideHomeDetails'] == true,
      defaultAccountId: map['defaultAccountId'] as String?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'homeOrder': homeOrder.map((section) => section.name).toList(),
      'hideHomeDetails': hideHomeDetails,
      'currency': currency,
      'themeMode': themeMode.name,
      'weekStartsOn': weekStartsOn,
      'defaultAccountId': defaultAccountId,
    };
  }

  UserSettings copyWith({
    String? currency,
    AppThemeSetting? themeMode,
    int? weekStartsOn,
    String? defaultAccountId,
    List<HomeSection>? homeOrder,
    bool? hideHomeDetails,
  }) {
    return UserSettings(
      homeOrder: homeOrder ?? this.homeOrder,
      hideHomeDetails: hideHomeDetails ?? this.hideHomeDetails,
      currency: currency ?? this.currency,
      themeMode: themeMode ?? this.themeMode,
      weekStartsOn: weekStartsOn ?? this.weekStartsOn,
      defaultAccountId: defaultAccountId ?? this.defaultAccountId,
    );
  }
}

/// Profile document stored at users/{uid}.
class UserProfile {
  const UserProfile({
    required this.uid,
    required this.displayName,
    required this.email,
    this.photoUrl,
    this.openingBalancePaise = 0,
    this.monthlyBudgetPaise,
    this.schemaVersion = 1,
    this.createdAt,
    this.lastLoginAt,
    this.settings = const UserSettings(),
  });

  final String uid;
  final String displayName;
  final String email;
  final String? photoUrl;
  final int openingBalancePaise;
  final int? monthlyBudgetPaise;
  final int schemaVersion;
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
      monthlyBudgetPaise: (map['monthlyBudgetPaise'] as num?)?.toInt(),
      schemaVersion: (map['schemaVersion'] as num?)?.toInt() ?? 1,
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
      'monthlyBudgetPaise': monthlyBudgetPaise,
      'schemaVersion': schemaVersion,
      'settings': settings.toMap(),
    };
  }

  UserProfile copyWith({
    String? displayName,
    String? email,
    String? photoUrl,
    int? openingBalancePaise,
    int? monthlyBudgetPaise,
    bool clearMonthlyBudget = false,
    int? schemaVersion,
    UserSettings? settings,
  }) {
    return UserProfile(
      uid: uid,
      displayName: displayName ?? this.displayName,
      email: email ?? this.email,
      photoUrl: photoUrl ?? this.photoUrl,
      openingBalancePaise: openingBalancePaise ?? this.openingBalancePaise,
      monthlyBudgetPaise: clearMonthlyBudget
          ? null
          : (monthlyBudgetPaise ?? this.monthlyBudgetPaise),
      schemaVersion: schemaVersion ?? this.schemaVersion,
      createdAt: createdAt,
      lastLoginAt: lastLoginAt,
      settings: settings ?? this.settings,
    );
  }

  static DateTime? _parseTimestamp(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return null;
  }
}
