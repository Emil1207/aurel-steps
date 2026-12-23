import 'dart:convert';
import 'theme.dart';

class DayEntry {
  final String day;
  int steps;

  DayEntry({required this.day, required this.steps});

  Map<String, dynamic> toJson() => {'day': day, 'steps': steps};

  factory DayEntry.fromJson(Map<String, dynamic> json) => DayEntry(
        day: json['day'] as String? ?? 'Sun',
        steps: (json['steps'] as num?)?.toInt() ?? 0,
      );
}

class StepMetrics {
  final int steps;
  final int goal;
  final String distance;
  final String distUnit;
  final int energy;
  final String energyUnit;
  final int activeMin;
  final int flights;
  final int pctClamped;
  final int pctRaw;
  final int remaining;

  const StepMetrics({
    required this.steps,
    required this.goal,
    required this.distance,
    required this.distUnit,
    required this.energy,
    required this.energyUnit,
    required this.activeMin,
    required this.flights,
    required this.pctClamped,
    required this.pctRaw,
    required this.remaining,
  });
}

class AurelState {
  int steps;
  int goal;
  String unit; // 'km' | 'mi'
  String energyUnit; // 'kcal' | 'kj'
  int strideCm;
  String finishKey;
  String widgetTheme; // 'obsidian' | 'graphite' | 'ivory'
  bool reminderOn;
  int streakDays;
  int bestStreakDays;
  List<DayEntry> weekly;
  List<int> hourlyBase;

  AurelState({
    this.steps = 8420,
    this.goal = 10000,
    this.unit = 'km',
    this.energyUnit = 'kcal',
    this.strideCm = 76,
    this.finishKey = 'champagne',
    this.widgetTheme = 'obsidian',
    this.reminderOn = true,
    this.streakDays = 14,
    this.bestStreakDays = 28,
    List<DayEntry>? weekly,
    List<int>? hourlyBase,
  })  : weekly = weekly ??
            [
              DayEntry(day: 'Mon', steps: 10420),
              DayEntry(day: 'Tue', steps: 8910),
              DayEntry(day: 'Wed', steps: 11250),
              DayEntry(day: 'Thu', steps: 7640),
              DayEntry(day: 'Fri', steps: 12180),
              DayEntry(day: 'Sat', steps: 14090),
              DayEntry(day: 'Sun', steps: 8420),
            ],
        hourlyBase = hourlyBase ??
            const [120, 480, 960, 740, 410, 590, 1120, 620, 430, 690, 910, 760, 590];

  FinishSpec get finish => kFinishes[finishKey] ?? kFinishes['champagne']!;

  StepMetrics metricsFor(int value) {
    final distKm = (value * strideCm) / 100000.0;
    final distVal = unit == 'mi' ? distKm * 0.621371 : distKm;
    final kcal = (value * 0.041).round();
    final energy = energyUnit == 'kj' ? (kcal * 4.184).round() : kcal;
    final activeMin = (value / 122.0).round();
    final flights = value == 0 ? 0 : (value / 980.0).round().clamp(1, 999);
    final rawPct = goal <= 0 ? 0 : ((value / goal) * 100).round();
    return StepMetrics(
      steps: value,
      goal: goal,
      distance: distVal.toStringAsFixed(1),
      distUnit: unit,
      energy: energy,
      energyUnit: energyUnit,
      activeMin: activeMin,
      flights: flights,
      pctClamped: rawPct.clamp(0, 100),
      pctRaw: rawPct,
      remaining: (goal - value).clamp(0, goal),
    );
  }

  List<int> get scaledHourly {
    final baseSum = hourlyBase.fold<int>(0, (a, b) => a + b);
    if (baseSum == 0) return List<int>.filled(hourlyBase.length, 0);
    final ratio = steps / baseSum;
    return hourlyBase.map((v) => (v * ratio).round()).toList();
  }

  void syncToday() {
    if (weekly.isNotEmpty) {
      weekly[weekly.length - 1].steps = steps;
    }
  }

  String toJsonString() => jsonEncode({
        'steps': steps,
        'goal': goal,
        'unit': unit,
        'energyUnit': energyUnit,
        'strideCm': strideCm,
        'finishKey': finishKey,
        'widgetTheme': widgetTheme,
        'reminderOn': reminderOn,
        'streakDays': streakDays,
        'bestStreakDays': bestStreakDays,
        'weekly': weekly.map((e) => e.toJson()).toList(),
      });

  factory AurelState.fromJsonString(String? raw) {
    if (raw == null || raw.isEmpty) return AurelState();
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      final weeklyRaw = map['weekly'] as List<dynamic>?;
      return AurelState(
        steps: (map['steps'] as num?)?.toInt() ?? 8420,
        goal: (map['goal'] as num?)?.toInt() ?? 10000,
        unit: map['unit'] as String? ?? 'km',
        energyUnit: map['energyUnit'] as String? ?? 'kcal',
        strideCm: (map['strideCm'] as num?)?.toInt() ?? 76,
        finishKey: map['finishKey'] as String? ?? 'champagne',
        widgetTheme: map['widgetTheme'] as String? ?? 'obsidian',
        reminderOn: map['reminderOn'] as bool? ?? true,
        streakDays: (map['streakDays'] as num?)?.toInt() ?? 14,
        bestStreakDays: (map['bestStreakDays'] as num?)?.toInt() ?? 28,
        weekly: weeklyRaw
            ?.map((e) => DayEntry.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
    } catch (_) {
      return AurelState();
    }
  }
}

const List<String> kHourLabels = [
  '7 AM',
  '8 AM',
  '9 AM',
  '10 AM',
  '11 AM',
  '12 PM',
  '1 PM',
  '2 PM',
  '3 PM',
  '4 PM',
  '5 PM',
  '6 PM',
  '7 PM',
];

String formatNumber(int n) {
  final s = n.toString();
  final buf = StringBuffer();
  for (int i = 0; i < s.length; i++) {
    final fromEnd = s.length - i;
    buf.write(s[i]);
    if (fromEnd > 1 && fromEnd % 3 == 1) {
      buf.write(',');
    }
  }
  return buf.toString();
}
