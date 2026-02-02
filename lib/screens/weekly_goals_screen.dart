import 'package:flutter/material.dart';

import '../models/habit.dart';
import '../models/weekly_progress.dart';
import '../services/storage_service.dart';

class WeeklyGoalsScreen extends StatefulWidget {
  const WeeklyGoalsScreen({super.key});

  @override
  State<WeeklyGoalsScreen> createState() => _WeeklyGoalsScreenState();
}

class _WeeklyGoalsScreenState extends State<WeeklyGoalsScreen> {
  final StorageService _storage = StorageService();
  List<Habit> _habits = <Habit>[];
  List<WeeklyProgress> _progress = <WeeklyProgress>[];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final List<Habit> habits = await _storage.loadHabits();
    final List<WeeklyProgress> progress = await _storage.loadProgress();
    setState(() {
      _habits = habits;
      _progress = progress;
    });
  }

  (int year, int week) _currentIsoWeek() {
    final DateTime now = DateTime.now();
    // Rough ISO week calc using weekday and difference to Thursday
    final DateTime thursday = now.add(Duration(days: 4 - (now.weekday == 7 ? 0 : now.weekday)));
    final DateTime firstThursday = DateTime(thursday.year, 1, 4);
    final int week = ((thursday.difference(firstThursday).inDays) / 7).floor() + 1;
    return (thursday.year, week);
  }

  WeeklyProgress _ensureProgress(Habit habit) {
    final (int y, int w) = _currentIsoWeek();
    final WeeklyProgress existing = _progress.firstWhere(
      (p) => p.habitId == habit.id && p.isoYear == y && p.isoWeek == w,
      orElse: () => WeeklyProgress(
        habitId: '',
        isoYear: 0,
        isoWeek: 0,
        daysDone: <bool>[false, false, false, false, false, false, false],
      ),
    );
    if (existing.habitId.isNotEmpty) return existing;
    final WeeklyProgress created = WeeklyProgress(
      habitId: habit.id,
      isoYear: y,
      isoWeek: w,
      daysDone: <bool>[false, false, false, false, false, false, false],
    );
    _progress = List<WeeklyProgress>.from(_progress)..add(created);
    return created;
  }

  Future<void> _saveAll() async {
    await _storage.saveHabits(_habits);
    await _storage.saveProgress(_progress);
  }

  Future<void> _addHabit() async {
    final Habit? created = await showDialog<Habit>(
      context: context,
      builder: (BuildContext ctx) => _HabitDialog(),
    );
    if (created != null) {
      setState(() {
        _habits = List<Habit>.from(_habits)..add(created);
      });
      await _saveAll();
    }
  }

  Future<void> _editHabit(Habit habit) async {
    final Habit? edited = await showDialog<Habit>(
      context: context,
      builder: (BuildContext ctx) => _HabitDialog(initial: habit),
    );
    if (edited != null) {
      setState(() {
        _habits = _habits.map((h) => h.id == habit.id ? edited : h).toList();
      });
      await _saveAll();
    }
  }

  Future<void> _deleteHabit(Habit habit) async {
    setState(() {
      _habits = _habits.where((h) => h.id != habit.id).toList();
      _progress = _progress.where((p) => p.habitId != habit.id).toList();
    });
    await _saveAll();
  }

  Future<void> _toggleDay(Habit habit, int dayIndex) async {
    final WeeklyProgress p = _ensureProgress(habit);
    final WeeklyProgress updated = p.toggleDay(dayIndex);
    setState(() {
      _progress = _progress
          .map((x) =>
              x.habitId == updated.habitId && x.isoYear == updated.isoYear && x.isoWeek == updated.isoWeek
                  ? updated
                  : x)
          .toList();
    });
    await _saveAll();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Weekly Goals'),
        actions: <Widget>[
          IconButton(onPressed: _addHabit, icon: const Icon(Icons.add_circle_outline)),
        ],
      ),
      body: ListView.builder(
        itemCount: _habits.length,
        itemBuilder: (BuildContext context, int index) {
          final Habit habit = _habits[index];
          final WeeklyProgress progress = _ensureProgress(habit);
          return Card(
            margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          habit.name,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ),
                      IconButton(onPressed: () => _editHabit(habit), icon: const Icon(Icons.edit)),
                      IconButton(onPressed: () => _deleteHabit(habit), icon: const Icon(Icons.delete_outline)),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text('Weekly Target: ${habit.targetDaysPerWeek}/7'),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: List<Widget>.generate(7, (int i) {
                      final bool done = progress.daysDone[i];
                      final String label = const <String>['M', 'T', 'W', 'T', 'F', 'S', 'S'][i];
                      return GestureDetector(
                        onTap: () => _toggleDay(habit, i),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: done ? Theme.of(context).colorScheme.primary : Colors.grey.shade300,
                            shape: BoxShape.circle,
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            label,
                            style: TextStyle(
                              color: done ? Colors.white : Colors.black87,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      );
                    }),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _HabitDialog extends StatefulWidget {
  const _HabitDialog({this.initial});
  final Habit? initial;

  @override
  State<_HabitDialog> createState() => _HabitDialogState();
}

class _HabitDialogState extends State<_HabitDialog> {
  late final TextEditingController _name;
  int _target = 5;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.initial?.name ?? '');
    _target = widget.initial?.targetDaysPerWeek ?? 5;
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.initial == null ? 'Add Habit' : 'Edit Habit'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          TextField(
            controller: _name,
            decoration: const InputDecoration(labelText: 'Name'),
          ),
          const SizedBox(height: 12),
          Row(
            children: <Widget>[
              const Text('Target days/week'),
              Expanded(
                child: Slider(
                  min: 1,
                  max: 7,
                  divisions: 6,
                  value: _target.toDouble(),
                  label: _target.toString(),
                  onChanged: (double v) => setState(() => _target = v.round()),
                ),
              ),
            ],
          )
        ],
      ),
      actions: <Widget>[
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        ElevatedButton(
          onPressed: () {
            if (_name.text.trim().isEmpty) return;
            final Habit h = widget.initial == null
                ? Habit(id: UniqueKey().toString(), name: _name.text.trim(), targetDaysPerWeek: _target)
                : widget.initial!.copyWith(name: _name.text.trim(), targetDaysPerWeek: _target);
            Navigator.pop(context, h);
          },
          child: const Text('Save'),
        ),
      ],
    );
  }
}


