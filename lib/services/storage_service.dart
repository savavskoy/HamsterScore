import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/habit.dart';
import '../models/weekly_progress.dart';
import '../models/flame_stats.dart';
import '../models/programming_setup.dart';
import '../models/calendar_day.dart';
import '../models/programming_setup_history.dart';

class StorageService {
  static const String _habitsKey = 'habits';
  static const String _progressKey = 'progress';
  static const String _flamesKey = 'flameStats';
  static const String _programmingSetupKey = 'programmingSetup';
  static const String _programmingSetupHistoryKey = 'programmingSetupHistory';
  static const String _calendarDaysKey = 'calendarDays';

  Future<void> saveHabits(List<Habit> habits) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String data = jsonEncode(habits.map((h) => h.toMap()).toList());
    await prefs.setString(_habitsKey, data);
  }

  Future<List<Habit>> loadHabits() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String? data = prefs.getString(_habitsKey);
    if (data == null) return <Habit>[];
    final List<dynamic> list = jsonDecode(data) as List<dynamic>;
    return list.map((m) => Habit.fromMap(m as Map<String, dynamic>)).toList();
  }

  Future<void> saveProgress(List<WeeklyProgress> progresses) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String data = jsonEncode(progresses.map((p) => p.toMap()).toList());
    await prefs.setString(_progressKey, data);
  }

  Future<List<WeeklyProgress>> loadProgress() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String? data = prefs.getString(_progressKey);
    if (data == null) return <WeeklyProgress>[];
    final List<dynamic> list = jsonDecode(data) as List<dynamic>;
    return list
        .map((m) => WeeklyProgress.fromMap(m as Map<String, dynamic>))
        .toList();
  }

  Future<void> saveFlameStats(FlameStats stats) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setString(_flamesKey, stats.toJson());
  }

  Future<FlameStats> loadFlameStats() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String? data = prefs.getString(_flamesKey);
    if (data == null) return const FlameStats(totalFlames: 0, currentStreakWeeks: 0);
    return FlameStats.fromJson(data);
  }

  Future<void> saveProgrammingSetup(ProgrammingSetup setup) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setString(_programmingSetupKey, setup.toJson());
  }

  Future<ProgrammingSetup> loadProgrammingSetup() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String? data = prefs.getString(_programmingSetupKey);
    if (data == null) return ProgrammingSetup.defaultSetup;
    return ProgrammingSetup.fromJson(data);
  }

  Future<void> saveCalendarDays(List<CalendarDay> calendarDays) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String data = jsonEncode(calendarDays.map((d) => d.toMap()).toList());
    await prefs.setString(_calendarDaysKey, data);
  }

  Future<List<CalendarDay>> loadCalendarDays() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String? data = prefs.getString(_calendarDaysKey);
    if (data == null) return <CalendarDay>[];
    final List<dynamic> list = jsonDecode(data) as List<dynamic>;
    return list.map((m) => CalendarDay.fromMap(m as Map<String, dynamic>)).toList();
  }

  Future<void> saveProgrammingSetupHistory(List<ProgrammingSetupHistory> history) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String data = jsonEncode(history.map((h) => h.toMap()).toList());
    await prefs.setString(_programmingSetupHistoryKey, data);
  }

  Future<List<ProgrammingSetupHistory>> loadProgrammingSetupHistory() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String? data = prefs.getString(_programmingSetupHistoryKey);
    if (data == null) return <ProgrammingSetupHistory>[];
    final List<dynamic> list = jsonDecode(data) as List<dynamic>;
    return list.map((m) => ProgrammingSetupHistory.fromMap(m as Map<String, dynamic>)).toList();
  }

  Future<void> addProgrammingSetupChange(ProgrammingSetup newSetup) async {
    final List<ProgrammingSetupHistory> history = await loadProgrammingSetupHistory();
    final ProgrammingSetupHistory newEntry = ProgrammingSetupHistory(
      effectiveDate: DateTime.now(),
      setup: newSetup,
    );
    
    // Remove any existing entries for current and future weeks
    // This ensures we only keep historical settings for past weeks
    final DateTime currentWeekStart = _getWeekStart(DateTime.now());
    history.removeWhere((entry) {
      final DateTime entryWeekStart = _getWeekStart(entry.effectiveDate);
      return entryWeekStart.isAtSameMomentAs(currentWeekStart) || 
             entryWeekStart.isAfter(currentWeekStart);
    });
    
    // Add the new entry for current and future weeks
    history.add(newEntry);
    
    // Sort by effective date
    history.sort((a, b) => a.effectiveDate.compareTo(b.effectiveDate));
    
    await saveProgrammingSetupHistory(history);
  }

  DateTime _getWeekStart(DateTime date) {
    final int weekday = date.weekday;
    final int offset = weekday == 7 ? 6 : weekday - 1; // Sunday (7) should go back 6 days to Monday (1)
    return DateTime(date.year, date.month, date.day - offset);
  }
}


