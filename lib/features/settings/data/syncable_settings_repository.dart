import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../calendar/domain/holidays.dart';
import '../../contacts/domain/contact_sort_by.dart';
import '../../launcher/domain/launcher_prefs.dart';
import '../../notes/query/saved_search.dart';
import '../domain/gas_log_settings.dart';
import '../domain/sync_settings.dart';
import '../domain/syncable_settings.dart';

/// Reads + writes the [SyncableSettings] bundle against the same
/// SharedPreferences keys the per-feature notifiers already own:
///
///   - `gas_log_settings`     → `GasLogSettings` JSON blob
///   - `sync.network_policy`  → `SyncNetworkPolicy` enum name
///   - `app_locale`           → language code string ('en', 'zh', …)
///   - `contacts.sort_by`     → `ContactSortBy` enum name
///   - `calendar.show_lunar`  → bool
///   - `ai.engines` / `ai.default` / `ai.routes` → AI engine config (strings)
///   - `home.hiddenTiles`     → string list of hidden home-tile ids
///   - `settings.last_modified` → ISO8601 UTC, bumped by every setter
///
/// The cloud sync layer goes through THIS repo to get a coherent
/// snapshot (and to apply a pulled snapshot back into the per-feature
/// keys atomically). The per-feature notifiers also bump
/// `settings.last_modified` whenever they mutate their slice — that's
/// how the conflict-resolution stamp stays accurate without us having
/// to introspect every notifier from the orchestrator.
///
/// Pure Dart (no Riverpod inside) so it composes cleanly with the
/// orchestrator's plain-class style + is easy to unit-test.
class SyncableSettingsRepository {
  static const _gasLogKey = 'gas_log_settings';
  static const _localeKey = 'app_locale';
  static const _networkPolicyKey = 'sync.network_policy';
  static const _lastModifiedKey = 'settings.last_modified';
  static const _launcherKey = 'launcher_prefs';

  /// Public: `ContactSortByNotifier` owns the same key.
  static const contactSortKey = 'contacts.sort_by';

  /// Public: `SavedSearchesNotifier` owns the same key (a JSON string).
  static const notesSavedSearchesKey = 'notes.saved_searches';

  /// Public: `HomeHiddenTilesNotifier` owns the same key (a string list).
  static const homeHiddenTilesKey = 'home.hiddenTiles';

  /// Public: `ShowLunarNotifier` owns the same key (a bool).
  static const calendarShowLunarKey = 'calendar.show_lunar';

  /// Public: `LlmEngineSettingsNotifier` owns these keys (strings).
  static const aiEnginesKey = 'ai.engines';
  static const docScanProfilesKey = 'docScan.profiles';
  static const docScanKeepReceiptKey = 'docScan.keepReceipt';
  static const aiDefaultKey = 'ai.default';
  static const aiRoutesKey = 'ai.routes';

  /// Public: the glucose notifiers own these keys. The range keys are written
  /// together (low/high as doubles, unit as `mg/dL`/`mmol/L`). A cleared range
  /// is stored as an empty unit with no low/high, so the clear syncs.
  static const glucoseRangeLowKey = 'glucose.rangeLow';
  static const glucoseRangeHighKey = 'glucose.rangeHigh';
  static const glucoseRangeUnitKey = 'glucose.rangeUnit';
  static const glucoseDisplayUnitKey = 'glucose.displayUnit';

  /// Public: `HolidayRegionsNotifier` owns the same key (a JSON list).
  static const calendarHolidayRegionsKey = 'calendar.holiday_regions';

  /// Public: `MyHolidaysNotifier` owns the same key (a JSON object).
  static const calendarMyHolidaysKey = 'calendar.my_holidays';

  /// Reads the current local snapshot. Missing keys fall back to
  /// defaults — same behaviour as the per-feature notifiers' first-
  /// boot path.
  Future<SyncableSettings> read() async {
    final prefs = await SharedPreferences.getInstance();

    GasLogSettings gasLog;
    final gasLogRaw = prefs.getString(_gasLogKey);
    if (gasLogRaw != null) {
      try {
        gasLog = GasLogSettings.fromJsonString(gasLogRaw);
      } catch (_) {
        gasLog = const GasLogSettings();
      }
    } else {
      gasLog = const GasLogSettings();
    }

    final policyRaw = prefs.getString(_networkPolicyKey);
    final syncSettings = SyncSettings(
      networkPolicy: switch (policyRaw) {
        'anyNetwork' => SyncNetworkPolicy.anyNetwork,
        _ => SyncNetworkPolicy.wifiOnly,
      },
    );

    final localeCode = prefs.getString(_localeKey);

    final lastModifiedRaw = prefs.getString(_lastModifiedKey);
    final lastModified = () {
      if (lastModifiedRaw == null) return SyncableSettings.epochZero;
      return DateTime.tryParse(lastModifiedRaw)?.toUtc() ??
          SyncableSettings.epochZero;
    }();

    final launcherRaw = prefs.getString(_launcherKey);
    LauncherPrefs launcher;
    if (launcherRaw != null) {
      try {
        launcher = LauncherPrefs.fromJsonString(launcherRaw);
      } catch (_) {
        launcher = LauncherPrefs.empty;
      }
    } else {
      launcher = LauncherPrefs.empty;
    }

    var savedSearches = <SavedSearch>[];
    final savedRaw = prefs.getString(notesSavedSearchesKey);
    if (savedRaw != null) {
      try {
        savedSearches = parseSavedSearches(jsonDecode(savedRaw));
      } catch (e) {
        debugPrint('SyncableSettings: saved searches unreadable (${e.runtimeType})');
      }
    }

    List<HolidayRegion>? holidayRegions;
    final regionsRaw = prefs.getString(calendarHolidayRegionsKey);
    if (regionsRaw != null) {
      try {
        final decoded = jsonDecode(regionsRaw);
        if (decoded is List) {
          holidayRegions = [
            for (final r in decoded) ?HolidayRegion.fromJson(r),
          ];
        }
      } catch (e) {
        debugPrint('SyncableSettings: holiday regions unreadable (${e.runtimeType})');
      }
    }

    MyHolidaysData? myHolidays;
    final myRaw = prefs.getString(calendarMyHolidaysKey);
    if (myRaw != null) {
      try {
        final decoded = jsonDecode(myRaw);
        if (decoded is Map) myHolidays = MyHolidaysData.fromJson(decoded);
      } catch (e) {
        debugPrint('SyncableSettings: my holidays unreadable (${e.runtimeType})');
      }
    }

    return SyncableSettings(
      gasLog: gasLog,
      syncSettings: syncSettings,
      localeCode: (localeCode == null || localeCode.isEmpty) ? null : localeCode,
      lastModified: lastModified,
      launcher: launcher,
      contactSortBy: ContactSortBy.fromName(prefs.getString(contactSortKey)),
      notesSavedSearches: savedSearches,
      calendarShowLunar: prefs.getBool(calendarShowLunarKey),
      aiEngines: prefs.getString(aiEnginesKey),
      aiDefault: prefs.getString(aiDefaultKey),
      aiRoutes: prefs.getString(aiRoutesKey),
      docScanProfiles: prefs.getString(docScanProfilesKey),
      docScanKeepReceipt: prefs.getBool(docScanKeepReceiptKey),
      calendarHolidayRegions: holidayRegions,
      calendarMyHolidays: myHolidays,
      glucoseRangeLow: prefs.getDouble(glucoseRangeLowKey),
      glucoseRangeHigh: prefs.getDouble(glucoseRangeHighKey),
      glucoseRangeUnit: prefs.getString(glucoseRangeUnitKey),
      glucoseDisplayUnit: prefs.getString(glucoseDisplayUnitKey),
      homeHiddenTiles: prefs.getStringList(homeHiddenTilesKey),
    );
  }

  /// Applies a [SyncableSettings] bundle to the underlying
  /// SharedPreferences keys. Used by the sync orchestrator when a
  /// pulled bundle is newer than local. Does NOT touch
  /// `settings.last_modified` separately — the bundle's stamp is
  /// written through verbatim so the next sync sees the SAME stamp on
  /// both ends.
  Future<void> apply(SyncableSettings settings) async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setString(_gasLogKey, settings.gasLog.toJsonString());
    await prefs.setString(
      _networkPolicyKey,
      settings.syncSettings.networkPolicy.name,
    );
    if (settings.localeCode == null) {
      await prefs.remove(_localeKey);
    } else {
      await prefs.setString(_localeKey, settings.localeCode!);
    }
    await prefs.setString(_launcherKey, settings.launcher.toJsonString());
    await prefs.setString(contactSortKey, settings.contactSortBy.name);
    // Null = the bundle predates this field: keep local saved searches.
    final saved = settings.notesSavedSearches;
    if (saved != null) {
      await prefs.setString(
        notesSavedSearchesKey,
        jsonEncode([for (final s in saved) s.toJson()]),
      );
    }
    // Null = the bundle predates this field: keep this device's value.
    final lunar = settings.calendarShowLunar;
    if (lunar != null) await prefs.setBool(calendarShowLunarKey, lunar);
    // Null = the bundle predates these fields: keep this device's values.
    final aiEngines = settings.aiEngines;
    if (aiEngines != null) await prefs.setString(aiEnginesKey, aiEngines);
    final aiDefault = settings.aiDefault;
    if (aiDefault != null) await prefs.setString(aiDefaultKey, aiDefault);
    final aiRoutes = settings.aiRoutes;
    if (aiRoutes != null) await prefs.setString(aiRoutesKey, aiRoutes);
    final docProfiles = settings.docScanProfiles;
    if (docProfiles != null) {
      await prefs.setString(docScanProfilesKey, docProfiles);
    }
    final keepReceipt = settings.docScanKeepReceipt;
    if (keepReceipt != null) {
      await prefs.setBool(docScanKeepReceiptKey, keepReceipt);
    }
    final regions = settings.calendarHolidayRegions;
    if (regions != null) {
      await prefs.setString(
        calendarHolidayRegionsKey,
        jsonEncode([for (final r in regions) r.toJson()]),
      );
    }
    final mine = settings.calendarMyHolidays;
    if (mine != null) {
      await prefs.setString(calendarMyHolidaysKey, jsonEncode(mine.toJson()));
    }
    // Null = the bundle predates these fields: keep this device's values.
    // The range is applied only when all three parts are present.
    final low = settings.glucoseRangeLow;
    final high = settings.glucoseRangeHigh;
    final rangeUnit = settings.glucoseRangeUnit;
    if (rangeUnit == '') {
      // Explicit clear marker: remove the range, keep the marker so it
      // propagates onward.
      await prefs.remove(glucoseRangeLowKey);
      await prefs.remove(glucoseRangeHighKey);
      await prefs.setString(glucoseRangeUnitKey, '');
    } else if (low != null && high != null && rangeUnit != null) {
      await prefs.setDouble(glucoseRangeLowKey, low.toDouble());
      await prefs.setDouble(glucoseRangeHighKey, high.toDouble());
      await prefs.setString(glucoseRangeUnitKey, rangeUnit);
    }
    final displayUnit = settings.glucoseDisplayUnit;
    if (displayUnit != null) {
      await prefs.setString(glucoseDisplayUnitKey, displayUnit);
    }
    // Null = the bundle predates this field: keep this device's value.
    final hiddenTiles = settings.homeHiddenTiles;
    if (hiddenTiles != null) {
      await prefs.setStringList(homeHiddenTilesKey, hiddenTiles);
    }
    await prefs.setString(
      _lastModifiedKey,
      settings.lastModified.toUtc().toIso8601String(),
    );
  }

  /// Bumps the bundle's stamp to "now". Called by every per-feature
  /// notifier setter; the orchestrator never calls this directly.
  Future<DateTime> bumpLastModified() async {
    final now = DateTime.now().toUtc();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_lastModifiedKey, now.toIso8601String());
    return now;
  }
}

final syncableSettingsRepositoryProvider =
    Provider<SyncableSettingsRepository>(
        (ref) => SyncableSettingsRepository());
