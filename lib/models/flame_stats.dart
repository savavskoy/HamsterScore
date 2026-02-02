import 'dart:convert';

import 'package:equatable/equatable.dart';

class FlameStats extends Equatable {
  final int totalFlames;
  final int currentStreakWeeks; // consecutive weeks with at least one earned flame

  const FlameStats({
    required this.totalFlames,
    required this.currentStreakWeeks,
  });

  FlameStats copyWith({int? totalFlames, int? currentStreakWeeks}) {
    return FlameStats(
      totalFlames: totalFlames ?? this.totalFlames,
      currentStreakWeeks: currentStreakWeeks ?? this.currentStreakWeeks,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'totalFlames': totalFlames,
      'currentStreakWeeks': currentStreakWeeks,
    };
  }

  factory FlameStats.fromMap(Map<String, dynamic> map) {
    return FlameStats(
      totalFlames: (map['totalFlames'] as num).toInt(),
      currentStreakWeeks: (map['currentStreakWeeks'] as num).toInt(),
    );
  }

  String toJson() => json.encode(toMap());
  factory FlameStats.fromJson(String source) =>
      FlameStats.fromMap(json.decode(source));

  @override
  List<Object?> get props => [totalFlames, currentStreakWeeks];
}


