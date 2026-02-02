import 'package:shared_preferences/shared_preferences.dart';

import '../models/flame_stats.dart';
import '../models/calendar_day.dart';
import '../models/programming_setup.dart';
import '../models/programming_setup_history.dart';
import 'storage_service.dart';

class FlameService {
  final StorageService _storage = StorageService();

  /// Check if the weekly learning plan is complete for a given week
  Future<bool> isWeeklyPlanComplete(DateTime weekStart) async {
    // Get the programming setup that was effective for this week
    final ProgrammingSetup effectiveSetup = await _getEffectiveSetupForWeek(weekStart);
    
    // Get all calendar days for this week
    final List<CalendarDay> weekDays = await _getWeekCalendarDays(weekStart);
    
    // Count learning days in this week
    int learningDaysCount = 0;
    for (final CalendarDay day in weekDays) {
      if (day.status == DayStatus.learning) {
        learningDaysCount++;
      }
    }
    
    // Check if we met or exceeded the target
    return learningDaysCount >= effectiveSetup.programmingDaysPerWeek;
  }

  /// Award a hamster fire for completing the weekly plan
  Future<FlameStats> awardWeeklyFire(DateTime weekStart) async {
    final FlameStats currentStats = await _storage.loadFlameStats();
    
    // Check if we already awarded a fire for this week
    if (await _hasFireForWeek(weekStart)) {
      return currentStats; // Already awarded
    }
    
    // Award the fire
    final FlameStats updatedStats = currentStats.copyWith(
      totalFlames: currentStats.totalFlames + 1,
      currentStreakWeeks: currentStats.currentStreakWeeks + 1,
    );
    
    await _storage.saveFlameStats(updatedStats);
    await _markFireAwardedForWeek(weekStart);
    
    return updatedStats;
  }

  /// Reset the fire streak if weekly plan is not complete
  Future<FlameStats> resetFireStreak() async {
    final FlameStats currentStats = await _storage.loadFlameStats();
    
    // Only reset if we had a streak
    if (currentStats.currentStreakWeeks > 0) {
      final FlameStats updatedStats = currentStats.copyWith(
        currentStreakWeeks: 0,
      );
      
      await _storage.saveFlameStats(updatedStats);
      return updatedStats;
    }
    
    return currentStats;
  }

  /// Check and update fire status for the current week
  Future<FlameStats> checkAndUpdateWeeklyFire() async {
    final DateTime currentWeekStart = _getWeekStart(DateTime.now());
    final bool isComplete = await isWeeklyPlanComplete(currentWeekStart);
    
    if (isComplete) {
      return await awardWeeklyFire(currentWeekStart);
    } else {
      // Check if we're at the end of the week and haven't completed it
      final DateTime now = DateTime.now();
      final DateTime weekEnd = currentWeekStart.add(const Duration(days: 6));
      
      // If we're past the end of the week and didn't complete it, reset streak
      if (now.isAfter(weekEnd) && !await _hasFireForWeek(currentWeekStart)) {
        return await resetFireStreak();
      }
    }
    
    return await _storage.loadFlameStats();
  }

  /// Get all calendar days for a specific week
  Future<List<CalendarDay>> _getWeekCalendarDays(DateTime weekStart) async {
    final List<CalendarDay> allCalendarDays = await _storage.loadCalendarDays();
    final List<CalendarDay> weekDays = [];
    
    for (int i = 0; i < 7; i++) {
      final DateTime dayDate = weekStart.add(Duration(days: i));
      final String dateKey = _dateKey(dayDate);
      
      // Find existing calendar day or create default
      final CalendarDay day = allCalendarDays.firstWhere(
        (day) => _dateKey(day.date) == dateKey,
        orElse: () => CalendarDay(date: dayDate),
      );
      
      weekDays.add(day);
    }
    
    return weekDays;
  }

  /// Get the effective programming setup for a given week
  Future<ProgrammingSetup> _getEffectiveSetupForWeek(DateTime weekStart) async {
    final List<ProgrammingSetupHistory> setupHistory = await _storage.loadProgrammingSetupHistory();
    final ProgrammingSetup currentSetup = await _storage.loadProgrammingSetup();
    
    // Find the setup that was effective for this week
    ProgrammingSetupHistory? effectiveHistory;
    
    // Sort history by effective date (oldest first)
    final List<ProgrammingSetupHistory> sortedHistory = List.from(setupHistory);
    sortedHistory.sort((a, b) => a.effectiveDate.compareTo(b.effectiveDate));
    
    // Find the last setup that was created before this week ended
    for (final ProgrammingSetupHistory history in sortedHistory.reversed) {
      final DateTime historyWeekStart = _getWeekStart(history.effectiveDate);
      if (historyWeekStart.isBefore(weekStart.add(const Duration(days: 7)))) {
        effectiveHistory = history;
        break;
      }
    }
    
    // If no history found, use current setup
    return effectiveHistory?.setup ?? currentSetup;
  }

  /// Check if a fire was already awarded for a specific week
  Future<bool> _hasFireForWeek(DateTime weekStart) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String weekKey = _getWeekKey(weekStart);
    return prefs.getBool('fire_week_$weekKey') ?? false;
  }

  /// Mark that a fire was awarded for a specific week
  Future<void> _markFireAwardedForWeek(DateTime weekStart) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String weekKey = _getWeekKey(weekStart);
    await prefs.setBool('fire_week_$weekKey', true);
  }

  /// Helper methods
  DateTime _getWeekStart(DateTime date) {
    final int weekday = date.weekday;
    final int offset = weekday == 7 ? 6 : weekday - 1; // Sunday (7) should go back 6 days to Monday (1)
    return DateTime(date.year, date.month, date.day - offset);
  }

  String _dateKey(DateTime date) {
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  }

  String _getWeekKey(DateTime weekStart) {
    return '${weekStart.year}-${weekStart.month.toString().padLeft(2, '0')}-${weekStart.day.toString().padLeft(2, '0')}';
  }
}
