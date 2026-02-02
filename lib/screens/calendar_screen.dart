import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/calendar_day.dart';
import '../models/programming_setup.dart';
import '../models/programming_setup_history.dart';
import '../models/flame_stats.dart';
import '../services/storage_service.dart';
import '../services/flame_service.dart';

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  final StorageService _storage = StorageService();
  final FlameService _flameService = FlameService();
  late DateTime _currentDate;
  late List<CalendarDay> _calendarDays;
  late ProgrammingSetup _setup;
  late List<ProgrammingSetupHistory> _setupHistory;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _currentDate = DateTime.now();
    _loadData();
  }

  Future<void> _loadData() async {
    final List<CalendarDay> calendarDays = await _storage.loadCalendarDays();
    final ProgrammingSetup setup = await _storage.loadProgrammingSetup();
    final List<ProgrammingSetupHistory> setupHistory = await _storage.loadProgrammingSetupHistory();
    setState(() {
      _calendarDays = calendarDays;
      _setup = setup;
      _setupHistory = setupHistory;
      _isLoading = false;
    });
    
    // Check if we need to process any past weeks for fire awarding
    await _checkPastWeeksForCompletion();
  }

  Future<void> _saveCalendarDays() async {
    await _storage.saveCalendarDays(_calendarDays);
  }

  ProgrammingSetup _getEffectiveSetupForWeek(DateTime weekStart) {
    final DateTime currentWeekStart = _getWeekStart(DateTime.now());
    
    // If this is a past week (before current week), we need to find the setup that was 
    // effective at the time this week was the current week
    if (weekStart.isBefore(currentWeekStart)) {
      // For past weeks, find the most recent setup that was created BEFORE this week ended
      ProgrammingSetupHistory? effectiveHistory;
      
      // Sort history by effective date (oldest first)
      final List<ProgrammingSetupHistory> sortedHistory = List.from(_setupHistory);
      sortedHistory.sort((a, b) => a.effectiveDate.compareTo(b.effectiveDate));
      
      // Find the last setup that was created before this week ended
      for (final ProgrammingSetupHistory history in sortedHistory.reversed) {
        final DateTime historyWeekStart = _getWeekStart(history.effectiveDate);
        if (historyWeekStart.isBefore(weekStart.add(const Duration(days: 7)))) {
          effectiveHistory = history;
          break;
        }
      }
      
      // If no history found for past weeks, use default setup
      return effectiveHistory?.setup ?? ProgrammingSetup.defaultSetup;
    } else {
      // For current and future weeks, use the most recent setup
      ProgrammingSetupHistory? effectiveHistory;
      
      // Sort history by effective date (newest first)
      final List<ProgrammingSetupHistory> sortedHistory = List.from(_setupHistory);
      sortedHistory.sort((a, b) => b.effectiveDate.compareTo(a.effectiveDate));
      
      // Find the most recent setup that applies to this week
      for (final ProgrammingSetupHistory history in sortedHistory) {
        final DateTime historyWeekStart = _getWeekStart(history.effectiveDate);
        if (historyWeekStart.isBefore(weekStart.add(const Duration(days: 7)))) {
          effectiveHistory = history;
          break;
        }
      }
      
      // If no history found, use current setup
      return effectiveHistory?.setup ?? _setup;
    }
  }

  CalendarDay _getCalendarDay(DateTime date) {
    final String dateKey = _dateKey(date);
    return _calendarDays.firstWhere(
      (day) => _dateKey(day.date) == dateKey,
      orElse: () => CalendarDay(date: date),
    );
  }

  String _dateKey(DateTime date) {
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  }

  void _toggleDayStatus(DateTime date) {
    final CalendarDay currentDay = _getCalendarDay(date);
    final CalendarDay updatedDay = currentDay.copyWith(status: currentDay.status.next);
    
    setState(() {
      final int existingIndex = _calendarDays.indexWhere(
        (day) => _dateKey(day.date) == _dateKey(date),
      );
      
      if (existingIndex >= 0) {
        _calendarDays[existingIndex] = updatedDay;
      } else {
        _calendarDays.add(updatedDay);
      }
    });
    
    _saveCalendarDays();
    _checkWeeklyCompletionIfNeeded(date);
  }

  Future<void> _checkWeeklyCompletionIfNeeded(DateTime changedDate) async {
    try {
      final DateTime now = DateTime.now();
      final DateTime weekStart = _getWeekStart(now);
      
      // Only check weekly completion if:
      // 1. We're at the end of the week (Sunday or later)
      // 2. The changed date is in the current week
      // 3. We haven't already processed this week
      
      final bool isEndOfWeek = now.weekday == 7; // Sunday
      final bool isChangedDateInCurrentWeek = _getWeekStart(changedDate) == weekStart;
      final bool shouldCheck = isEndOfWeek && isChangedDateInCurrentWeek;
      
      if (!shouldCheck) {
        return; // Don't check if it's not the right time
      }
      
      // Check if we already processed this week
      final bool alreadyProcessed = await _hasProcessedWeek(weekStart);
      if (alreadyProcessed) {
        return; // Already processed this week
      }
      
      // Now check and award fire if needed
      final FlameStats updatedStats = await _flameService.checkAndUpdateWeeklyFire();
      
      // Mark this week as processed
      await _markWeekAsProcessed(weekStart);
      
      // Show notification if fire was awarded
      if (updatedStats.totalFlames > 0) {
        final bool isComplete = await _flameService.isWeeklyPlanComplete(weekStart);
        if (isComplete && mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Row(
                children: [
                  const Icon(Icons.local_fire_department, color: Colors.orange),
                  const SizedBox(width: 8),
                  Text('🔥 Hamster Fire Earned! Week Complete!'),
                ],
              ),
              backgroundColor: Colors.orange.shade700,
              duration: const Duration(seconds: 3),
            ),
          );
        }
      }
    } catch (e) {
      // Handle any errors silently
      print('Error checking weekly completion: $e');
    }
  }

  /// Check if we've already processed weekly completion for a given week
  Future<bool> _hasProcessedWeek(DateTime weekStart) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String weekKey = _getWeekKey(weekStart);
    return prefs.getBool('processed_week_$weekKey') ?? false;
  }

  /// Mark a week as processed for weekly completion checking
  Future<void> _markWeekAsProcessed(DateTime weekStart) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String weekKey = _getWeekKey(weekStart);
    await prefs.setBool('processed_week_$weekKey', true);
  }

  /// Generate a unique key for a week
  String _getWeekKey(DateTime weekStart) {
    return '${weekStart.year}-${weekStart.month.toString().padLeft(2, '0')}-${weekStart.day.toString().padLeft(2, '0')}';
  }

  /// Check past weeks for completion when app loads
  Future<void> _checkPastWeeksForCompletion() async {
    try {
      final DateTime now = DateTime.now();
      final DateTime currentWeekStart = _getWeekStart(now);
      
      // Check the previous week if we're in a new week
      final DateTime previousWeekStart = currentWeekStart.subtract(const Duration(days: 7));
      
      // Only check if we haven't processed the previous week yet
      final bool alreadyProcessed = await _hasProcessedWeek(previousWeekStart);
      if (!alreadyProcessed) {
        // Check if the previous week was complete
        final bool wasComplete = await _flameService.isWeeklyPlanComplete(previousWeekStart);
        
        if (wasComplete) {
          // Award fire for the previous week
          await _flameService.awardWeeklyFire(previousWeekStart);
          await _markWeekAsProcessed(previousWeekStart);
          
          // Show notification if we're still mounted
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Row(
                  children: [
                    const Icon(Icons.local_fire_department, color: Colors.orange),
                    const SizedBox(width: 8),
                    Text('🔥 Previous week complete! Hamster Fire earned!'),
                  ],
                ),
                backgroundColor: Colors.orange.shade700,
                duration: const Duration(seconds: 3),
              ),
            );
          }
        } else {
          // Mark as processed even if not complete (to avoid rechecking)
          await _markWeekAsProcessed(previousWeekStart);
        }
      }
    } catch (e) {
      // Handle any errors silently
      print('Error checking past weeks: $e');
    }
  }

  int _getWeekStartOffset(DateTime date) {
    // Get Monday as week start (ISO 8601)
    final int weekday = date.weekday;
    return weekday == 7 ? 6 : weekday - 1; // Sunday (7) should go back 6 days to Monday (1)
  }

  DateTime _getWeekStart(DateTime date) {
    final int offset = _getWeekStartOffset(date);
    return DateTime(date.year, date.month, date.day - offset);
  }

  List<DateTime> _getWeekDates(DateTime date) {
    final DateTime weekStart = _getWeekStart(date);
    return List.generate(7, (index) => weekStart.add(Duration(days: index)));
  }

  Map<String, int> _getWeekCounts(DateTime date) {
    final List<DateTime> weekDates = _getWeekDates(date);
    final DateTime weekStart = _getWeekStart(date);
    final ProgrammingSetup effectiveSetup = _getEffectiveSetupForWeek(weekStart);
    
    int learningCount = 0;
    int restCount = 0;
    
    for (final DateTime weekDate in weekDates) {
      final CalendarDay day = _getCalendarDay(weekDate);
      if (day.status == DayStatus.learning) {
        learningCount++;
      } else if (day.status == DayStatus.takeSomeRest) {
        restCount++;
      }
    }
    
    return {
      'learning': learningCount,
      'rest': restCount,
      'learningTarget': effectiveSetup.programmingDaysPerWeek,
      'restTarget': effectiveSetup.restDaysPerWeek,
    };
  }

  Color _getDayColor(DayStatus status) {
    switch (status) {
      case DayStatus.blank:
        return Colors.grey.shade200;
      case DayStatus.learning:
        return Colors.green.shade300;
      case DayStatus.takeSomeRest:
        return Colors.blue.shade300;
    }
  }

  Color _getTextColor(DayStatus status) {
    switch (status) {
      case DayStatus.blank:
        return Colors.grey.shade600;
      case DayStatus.learning:
        return Colors.green.shade800;
      case DayStatus.takeSomeRest:
        return Colors.blue.shade800;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        appBar: AppBar(title: const Text('Programming Calendar')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    final Map<String, int> weekCounts = _getWeekCounts(_currentDate);
    final List<DateTime> weekDates = _getWeekDates(_currentDate);
    final List<String> weekDays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Programming Calendar'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        actions: [
          IconButton(
            onPressed: () {
              setState(() {
                _currentDate = _currentDate.subtract(const Duration(days: 7));
              });
            },
            icon: const Icon(Icons.chevron_left),
          ),
          IconButton(
            onPressed: () {
              setState(() {
                _currentDate = _currentDate.add(const Duration(days: 7));
              });
            },
            icon: const Icon(Icons.chevron_right),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16.0),
        children: [
          // Week Info Card
          Card(
            elevation: 4,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            child: Padding(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.calendar_month,
                        color: Theme.of(context).colorScheme.primary,
                        size: 28,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Week of ${_formatWeekRange(weekDates.first, weekDates.last)}',
                          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: _buildCounterCard(
                          '💻 Learning',
                          weekCounts['learning']!,
                          weekCounts['learningTarget']!,
                          Colors.green,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: _buildCounterCard(
                          '😴 Rest',
                          weekCounts['rest']!,
                          weekCounts['restTarget']!,
                          Colors.blue,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          
          const SizedBox(height: 24),
          
          // Calendar Grid
          Card(
            elevation: 2,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            child: Padding(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                children: [
                  // Week day headers
                  Row(
                    children: weekDays.map((day) => Expanded(
                      child: Center(
                        child: Text(
                          day,
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    )).toList(),
                  ),
                  
                  const SizedBox(height: 16),
                  
                  // Calendar grid
                  Row(
                    children: weekDates.map((date) {
                      final CalendarDay day = _getCalendarDay(date);
                      final bool isToday = _isSameDay(date, DateTime.now());
                      final DateTime today = DateTime.now();
                      final DateTime currentWeekStart = _getWeekStart(today);
                      final bool isCurrentWeek = _getWeekStart(date) == currentWeekStart;
                      final bool isFutureDay = isCurrentWeek && !isToday && date.isAfter(today);
                      final bool isPreviousWeek = !isCurrentWeek && date.isBefore(currentWeekStart);
                      final bool isEditable = isCurrentWeek && !isFutureDay; // Only current week past/today days
                      
                      return Expanded(
                        child: GestureDetector(
                          onTap: isEditable ? () => _toggleDayStatus(date) : null,
                          child: Container(
                            height: 60,
                            margin: const EdgeInsets.all(2),
                            decoration: BoxDecoration(
                              color: (isFutureDay || isPreviousWeek)
                                  ? _getDayColor(day.status).withOpacity(0.3)
                                  : _getDayColor(day.status),
                              borderRadius: BorderRadius.circular(8),
                              border: isToday 
                                  ? Border.all(color: Colors.orange, width: 2)
                                  : (isFutureDay || isPreviousWeek)
                                      ? Border.all(color: Colors.grey.shade400, width: 1, style: BorderStyle.solid)
                                      : null,
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  date.day.toString(),
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: (isFutureDay || isPreviousWeek)
                                        ? _getTextColor(day.status).withOpacity(0.5)
                                        : _getTextColor(day.status),
                                  ),
                                ),
                                if (day.status != DayStatus.blank)
                                  Text(
                                    day.status.emoji,
                                    style: TextStyle(
                                      fontSize: 16,
                                      color: (isFutureDay || isPreviousWeek)
                                          ? Colors.black.withOpacity(0.5)
                                          : Colors.black,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
          ),
          
          const SizedBox(height: 24),
          
          // Legend
          Card(
            elevation: 2,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            child: Padding(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Legend',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      _buildLegendItem('Blank', Colors.grey.shade200, Colors.grey.shade600),
                      const SizedBox(width: 16),
                      _buildLegendItem('Learning', Colors.green.shade300, Colors.green.shade800),
                      const SizedBox(width: 16),
                      _buildLegendItem('Rest', Colors.blue.shade300, Colors.blue.shade800),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Tap on current week days to cycle through statuses',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Colors.grey[600],
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Previous weeks and future days cannot be edited',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Colors.grey[500],
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCounterCard(String title, int current, int max, Color color) {
    final double progress = max > 0 ? current / max : 0.0;
    final bool isOverLimit = current > max;
    
    // Determine over-limit color based on the base color
    // Orange for learning (green base), red for rest (blue base)
    final Color overLimitColor = color == Colors.green ? Colors.orange : Colors.red;
    
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isOverLimit ? overLimitColor : color.withOpacity(0.3),
          width: isOverLimit ? 2 : 1,
        ),
      ),
      child: Column(
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: Color.fromARGB(255, color.red, color.green, color.blue).withOpacity(0.8),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '$current / $max',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: isOverLimit ? overLimitColor : Color.fromARGB(255, color.red, color.green, color.blue).withOpacity(0.9),
            ),
          ),
          const SizedBox(height: 8),
          LinearProgressIndicator(
            value: progress > 1.0 ? 1.0 : progress,
            backgroundColor: color.withOpacity(0.2),
            valueColor: AlwaysStoppedAnimation<Color>(
              isOverLimit ? overLimitColor : color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLegendItem(String label, Color bgColor, Color textColor) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 20,
          height: 20,
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(4),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: textColor,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  String _formatWeekRange(DateTime start, DateTime end) {
    if (start.month == end.month) {
      return '${start.day}-${end.day} ${_getMonthName(start.month)} ${start.year}';
    } else {
      return '${start.day} ${_getMonthName(start.month)} - ${end.day} ${_getMonthName(end.month)} ${start.year}';
    }
  }

  String _getMonthName(int month) {
    const List<String> months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    return months[month - 1];
  }

  bool _isSameDay(DateTime date1, DateTime date2) {
    // Normalize both dates to remove time components for accurate comparison
    final DateTime normalizedDate1 = DateTime(date1.year, date1.month, date1.day);
    final DateTime normalizedDate2 = DateTime(date2.year, date2.month, date2.day);
    return normalizedDate1.isAtSameMomentAs(normalizedDate2);
  }
}
