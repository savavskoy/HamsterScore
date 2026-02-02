import 'dart:convert';

import 'package:equatable/equatable.dart';

// Represents the programming setup configuration for a programmer
class ProgrammingSetup extends Equatable {
  final int programmingDaysPerWeek;
  final int restDaysPerWeek;

  const ProgrammingSetup({
    required this.programmingDaysPerWeek,
    required this.restDaysPerWeek,
  }) : assert(programmingDaysPerWeek + restDaysPerWeek == 7,
         'Programming days and rest days must total 7'),
       assert(programmingDaysPerWeek >= 0 && programmingDaysPerWeek <= 7,
         'Programming days must be between 0 and 7'),
       assert(restDaysPerWeek >= 0 && restDaysPerWeek <= 7,
         'Rest days must be between 0 and 7');

  // Default setup: 5 programming days, 2 rest days
  static const ProgrammingSetup defaultSetup = ProgrammingSetup(
    programmingDaysPerWeek: 5,
    restDaysPerWeek: 2,
  );

  ProgrammingSetup copyWith({
    int? programmingDaysPerWeek,
    int? restDaysPerWeek,
  }) {
    return ProgrammingSetup(
      programmingDaysPerWeek: programmingDaysPerWeek ?? this.programmingDaysPerWeek,
      restDaysPerWeek: restDaysPerWeek ?? this.restDaysPerWeek,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'programmingDaysPerWeek': programmingDaysPerWeek,
      'restDaysPerWeek': restDaysPerWeek,
    };
  }

  factory ProgrammingSetup.fromMap(Map<String, dynamic> map) {
    return ProgrammingSetup(
      programmingDaysPerWeek: (map['programmingDaysPerWeek'] as num).toInt(),
      restDaysPerWeek: (map['restDaysPerWeek'] as num).toInt(),
    );
  }

  String toJson() => json.encode(toMap());

  factory ProgrammingSetup.fromJson(String source) =>
      ProgrammingSetup.fromMap(json.decode(source));

  @override
  List<Object?> get props => [programmingDaysPerWeek, restDaysPerWeek];

  @override
  String toString() {
    return 'ProgrammingSetup(programmingDaysPerWeek: $programmingDaysPerWeek, restDaysPerWeek: $restDaysPerWeek)';
  }
}
