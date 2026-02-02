import 'dart:convert';

import 'package:equatable/equatable.dart';

class Habit extends Equatable {
  final String id;
  final String name;
  final int targetDaysPerWeek; // 1..7

  const Habit({
    required this.id,
    required this.name,
    required this.targetDaysPerWeek,
  });

  Habit copyWith({String? id, String? name, int? targetDaysPerWeek}) {
    return Habit(
      id: id ?? this.id,
      name: name ?? this.name,
      targetDaysPerWeek: targetDaysPerWeek ?? this.targetDaysPerWeek,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'targetDaysPerWeek': targetDaysPerWeek,
    };
  }

  factory Habit.fromMap(Map<String, dynamic> map) {
    return Habit(
      id: map['id'] as String,
      name: map['name'] as String,
      targetDaysPerWeek: (map['targetDaysPerWeek'] as num).toInt(),
    );
  }

  String toJson() => json.encode(toMap());

  factory Habit.fromJson(String source) => Habit.fromMap(json.decode(source));

  @override
  List<Object?> get props => [id, name, targetDaysPerWeek];
}


