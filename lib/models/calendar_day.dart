import 'dart:convert';

import 'package:equatable/equatable.dart';

enum DayStatus {
  blank,
  learning,
  takeSomeRest;

  String get displayName {
    switch (this) {
      case DayStatus.blank:
        return 'Blank';
      case DayStatus.learning:
        return 'Learning';
      case DayStatus.takeSomeRest:
        return 'Take Some Rest';
    }
  }

  String get emoji {
    switch (this) {
      case DayStatus.blank:
        return '';
      case DayStatus.learning:
        return '💻';
      case DayStatus.takeSomeRest:
        return '😴';
    }
  }

  DayStatus get next {
    switch (this) {
      case DayStatus.blank:
        return DayStatus.learning;
      case DayStatus.learning:
        return DayStatus.takeSomeRest;
      case DayStatus.takeSomeRest:
        return DayStatus.blank;
    }
  }
}

class CalendarDay extends Equatable {
  final DateTime date;
  final DayStatus status;

  const CalendarDay({
    required this.date,
    this.status = DayStatus.blank,
  });

  CalendarDay copyWith({
    DateTime? date,
    DayStatus? status,
  }) {
    return CalendarDay(
      date: date ?? this.date,
      status: status ?? this.status,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'date': date.millisecondsSinceEpoch,
      'status': status.name,
    };
  }

  factory CalendarDay.fromMap(Map<String, dynamic> map) {
    return CalendarDay(
      date: DateTime.fromMillisecondsSinceEpoch(map['date'] as int),
      status: DayStatus.values.firstWhere(
        (e) => e.name == map['status'],
        orElse: () => DayStatus.blank,
      ),
    );
  }

  String toJson() => json.encode(toMap());

  factory CalendarDay.fromJson(String source) =>
      CalendarDay.fromMap(json.decode(source));

  @override
  List<Object?> get props => [date, status];

  @override
  String toString() {
    return 'CalendarDay(date: $date, status: $status)';
  }
}
