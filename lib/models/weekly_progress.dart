import 'dart:convert';

import 'package:equatable/equatable.dart';

// Represents progress for a single habit within a specific ISO week (year+weekNumber)
class WeeklyProgress extends Equatable {
  final String habitId;
  final int isoYear;
  final int isoWeek;
  // 7 booleans for Mon..Sun (ISO week starts Monday). Length must be 7.
  final List<bool> daysDone;
  final bool rewarded; // whether a flame was granted for this habit-week

  const WeeklyProgress({
    required this.habitId,
    required this.isoYear,
    required this.isoWeek,
    required this.daysDone,
    this.rewarded = false,
  }) : assert(daysDone.length == 7);

  int get completedDays => daysDone.where((d) => d).length;

  WeeklyProgress toggleDay(int dayIndex) {
    final List<bool> updated = List<bool>.from(daysDone);
    updated[dayIndex] = !updated[dayIndex];
    return copyWith(daysDone: updated);
  }

  WeeklyProgress copyWith({
    String? habitId,
    int? isoYear,
    int? isoWeek,
    List<bool>? daysDone,
    bool? rewarded,
  }) {
    return WeeklyProgress(
      habitId: habitId ?? this.habitId,
      isoYear: isoYear ?? this.isoYear,
      isoWeek: isoWeek ?? this.isoWeek,
      daysDone: daysDone ?? this.daysDone,
      rewarded: rewarded ?? this.rewarded,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'habitId': habitId,
      'isoYear': isoYear,
      'isoWeek': isoWeek,
      'daysDone': daysDone,
      'rewarded': rewarded,
    };
  }

  factory WeeklyProgress.fromMap(Map<String, dynamic> map) {
    return WeeklyProgress(
      habitId: map['habitId'] as String,
      isoYear: (map['isoYear'] as num).toInt(),
      isoWeek: (map['isoWeek'] as num).toInt(),
      daysDone: List<bool>.from(map['daysDone'] as List<dynamic>),
      rewarded: (map['rewarded'] as bool?) ?? false,
    );
  }

  String toJson() => json.encode(toMap());

  factory WeeklyProgress.fromJson(String source) =>
      WeeklyProgress.fromMap(json.decode(source));

  @override
  List<Object?> get props => [habitId, isoYear, isoWeek, daysDone, rewarded];
}


