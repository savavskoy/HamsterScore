import 'dart:convert';
import 'package:equatable/equatable.dart';
import 'programming_setup.dart';

class ProgrammingSetupHistory extends Equatable {
  final DateTime effectiveDate;
  final ProgrammingSetup setup;

  const ProgrammingSetupHistory({
    required this.effectiveDate,
    required this.setup,
  });

  ProgrammingSetupHistory copyWith({
    DateTime? effectiveDate,
    ProgrammingSetup? setup,
  }) {
    return ProgrammingSetupHistory(
      effectiveDate: effectiveDate ?? this.effectiveDate,
      setup: setup ?? this.setup,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'effectiveDate': effectiveDate.millisecondsSinceEpoch,
      'setup': setup.toMap(),
    };
  }

  factory ProgrammingSetupHistory.fromMap(Map<String, dynamic> map) {
    return ProgrammingSetupHistory(
      effectiveDate: DateTime.fromMillisecondsSinceEpoch(map['effectiveDate'] as int),
      setup: ProgrammingSetup.fromMap(map['setup'] as Map<String, dynamic>),
    );
  }

  String toJson() => json.encode(toMap());

  factory ProgrammingSetupHistory.fromJson(String source) =>
      ProgrammingSetupHistory.fromMap(json.decode(source));

  @override
  List<Object?> get props => [effectiveDate, setup];

  @override
  String toString() {
    return 'ProgrammingSetupHistory(effectiveDate: $effectiveDate, setup: $setup)';
  }
}