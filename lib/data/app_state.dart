// 앱 공통 상태: 공고 목록(달력 일정의 공고 정보 보강), 달력 필터, 즐겨찾기 필터, 관심 공고.
// 개인화 정보는 이 브라우저의 로컬 저장소(shared_preferences → localStorage)에만 둔다. 서버로 보내지 않는다.
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'filters.dart';
import 'key_aliases.dart';
import 'models.dart';
import 'repository.dart';

const _kFavorites = 'cj.favorites.v1';
const _kLastFavorite = 'cj.lastFavoriteId.v1';
const _kBookmarks = 'cj.bookmarks.v1';
const _kKeyAliasApplied = 'cj.keyAliasApplied.v1';

enum SaveResult { saved, duplicateSpec, duplicateName, emptyName }

class AppState extends ChangeNotifier {
  final CalendarRepository repo;
  final String today; // YYYY-MM-DD(기기 날짜)
  AppState(this.repo, DateTime now)
    : today =
          '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';

  SharedPreferences? _prefs;

  /// 공고 키 → 목록 항목(상세 보관 + 이력). 달력 월 파일에 없는 상태·접수일·복수 지역 표기를 보강한다.
  final entries = <String, ListEntry>{};
  bool entriesLoaded = false;
  String? entriesError;

  List<SavedFilter> favorites = [];
  List<Bookmark> bookmarks = [];

  FilterSpec calendarFilter = FilterSpec.all;
  String? activeFavoriteId;

  SavedFilter? get activeFavorite =>
      favorites.where((f) => f.id == activeFavoriteId).firstOrNull;

  /// 즐겨찾기를 적용한 뒤 조건을 바꿨는지
  bool get modified =>
      activeFavorite != null && activeFavorite!.spec != calendarFilter;
  bool get isAll => activeFavorite == null && calendarFilter == FilterSpec.all;

  String get filterTitle {
    final f = activeFavorite;
    if (f != null) return modified ? '${f.name} (수정됨)' : f.name;
    return isAll ? '전체 보기' : '직접 고른 조건';
  }

  /// 현재 조건과 같은 즐겨찾기(없으면 null)
  SavedFilter? sameAs(FilterSpec s) =>
      favorites.where((f) => f.spec == s).firstOrNull;

  Future<void> init() async {
    try {
      _prefs = await SharedPreferences.getInstance();
      favorites = _readList(_kFavorites, SavedFilter.fromJson);
      bookmarks = _readList(_kBookmarks, Bookmark.fromJson);
      final last = _prefs!.getString(_kLastFavorite);
      final f = favorites.where((f) => f.id == last).firstOrNull;
      if (f != null) {
        activeFavoriteId = f.id;
        calendarFilter = f.spec;
      }
      // 공고 키가 바뀐 관심 공고를 새 키로(대응표 버전당 한 번)
      final m = migrateBookmarkKeys(
        bookmarks,
        appliedVersion: _prefs!.getInt(_kKeyAliasApplied) ?? 0,
      );
      if (!m.skipped) {
        bookmarks = m.bookmarks;
        if (m.converted + m.merged > 0) await _write();
        await _prefs!.setInt(_kKeyAliasApplied, keyAliasVersion);
      }
    } catch (_) {
      // 저장소를 쓸 수 없는 환경(사생활 보호 모드 등): 전체 보기로 계속 동작
    }
    notifyListeners();
    await _loadEntries();
  }

  Future<void> _loadEntries() async {
    try {
      for (final name in ['active', 'history']) {
        for (final e in await repo.list(name)) {
          entries[e.key] = e;
        }
      }
      entriesLoaded = true;
    } catch (e) {
      entriesError = '$e';
    }
    notifyListeners();
  }

  List<T> _readList<T>(String k, T Function(Map<String, dynamic>) f) {
    final raw = _prefs?.getString(k);
    if (raw == null) return [];
    try {
      return [
        for (final m in (jsonDecode(raw) as List).cast<Map>())
          f(m.cast<String, dynamic>()),
      ];
    } catch (_) {
      return [];
    }
  }

  Future<void> _write() async {
    final p = _prefs;
    if (p == null) return;
    await p.setString(
      _kFavorites,
      jsonEncode([for (final f in favorites) f.toJson()]),
    );
    await p.setString(
      _kBookmarks,
      jsonEncode([for (final b in bookmarks) b.toJson()]),
    );
    if (activeFavoriteId == null) {
      await p.remove(_kLastFavorite);
    } else {
      await p.setString(_kLastFavorite, activeFavoriteId!);
    }
  }

  // ── 달력 필터 ──
  void setCalendarFilter(FilterSpec s) {
    calendarFilter = s;
    notifyListeners();
  }

  void showAll() {
    activeFavoriteId = null;
    calendarFilter = FilterSpec.all;
    notifyListeners();
    _write();
  }

  void applyFavorite(String id) {
    final i = favorites.indexWhere((f) => f.id == id);
    if (i < 0) return;
    favorites[i] = favorites[i].copyWith(lastUsedAt: DateTime.now());
    activeFavoriteId = id;
    calendarFilter = favorites[i].spec;
    notifyListeners();
    _write();
  }

  /// 현재 달력 조건을 이름과 함께 저장하고 바로 적용한다.
  SaveResult saveCurrent(String name) {
    final n = name.trim();
    if (n.isEmpty) return SaveResult.emptyName;
    if (sameAs(calendarFilter) != null) return SaveResult.duplicateSpec;
    if (favorites.any((f) => f.name == n)) return SaveResult.duplicateName;
    final now = DateTime.now();
    final f = SavedFilter(
      id: 'f${now.microsecondsSinceEpoch}',
      name: n,
      spec: calendarFilter,
      createdAt: now,
      lastUsedAt: now,
    );
    favorites = [...favorites, f];
    activeFavoriteId = f.id;
    notifyListeners();
    _write();
    return SaveResult.saved;
  }

  /// 적용 중인 즐겨찾기를 현재 조건으로 덮어쓴다.
  void updateActiveFavorite() {
    final i = favorites.indexWhere((f) => f.id == activeFavoriteId);
    if (i < 0) return;
    final f = favorites[i];
    favorites[i] = SavedFilter(
      id: f.id,
      name: f.name,
      spec: calendarFilter,
      createdAt: f.createdAt,
      lastUsedAt: DateTime.now(),
    );
    notifyListeners();
    _write();
  }

  SaveResult renameFavorite(String id, String name) {
    final n = name.trim();
    if (n.isEmpty) return SaveResult.emptyName;
    if (favorites.any((f) => f.id != id && f.name == n)) {
      return SaveResult.duplicateName;
    }
    favorites = [
      for (final f in favorites) f.id == id ? f.copyWith(name: n) : f,
    ];
    notifyListeners();
    _write();
    return SaveResult.saved;
  }

  void deleteFavorite(String id) {
    favorites = favorites.where((f) => f.id != id).toList();
    if (activeFavoriteId == id) activeFavoriteId = null;
    notifyListeners();
    _write();
  }

  void moveFavorite(int from, int to) {
    final list = [...favorites];
    final f = list.removeAt(from);
    list.insert(to > from ? to - 1 : to, f);
    favorites = list;
    notifyListeners();
    _write();
  }

  // ── 관심 공고 ──
  bool isBookmarked(String key) => bookmarks.any((b) => b.key == key);

  void toggleBookmark({
    required String key,
    required String title,
    required String source,
    String? region,
    String? supplyType,
    String? detailUrl,
  }) {
    if (isBookmarked(key)) {
      bookmarks = bookmarks.where((b) => b.key != key).toList();
    } else {
      final e = entries[key];
      bookmarks = [
        Bookmark(
          key: key,
          title: title,
          source: source,
          region: e?.region ?? region,
          supplyType: supplyType,
          detailUrl: e?.detailUrl ?? detailUrl,
          savedAt: DateTime.now(),
        ),
        ...bookmarks,
      ];
    }
    notifyListeners();
    _write();
  }

  /// 이 브라우저에 저장한 즐겨찾기·관심 공고를 모두 지운다.
  Future<void> clearLocal() async {
    favorites = [];
    bookmarks = [];
    activeFavoriteId = null;
    calendarFilter = FilterSpec.all;
    notifyListeners();
    await _prefs?.remove(_kFavorites);
    await _prefs?.remove(_kBookmarks);
    await _prefs?.remove(_kLastFavorite);
  }
}
