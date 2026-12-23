import 'dart:async';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'models.dart';
import 'native_bridge.dart';
import 'theme.dart';
import 'widgets/chrono_ring.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: Color(0xFF0A0A0D),
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );
  runApp(const AurelApp());
}

class AurelApp extends StatelessWidget {
  const AurelApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'AUREL',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: AurelColors.obsidian0,
        colorScheme: const ColorScheme.dark(
          surface: AurelColors.obsidian1,
          primary: Color(0xFFD4AF6A),
        ),
        useMaterial3: true,
      ),
      home: const AurelHomeShell(),
    );
  }
}

class AurelHomeShell extends StatefulWidget {
  const AurelHomeShell({super.key});

  @override
  State<AurelHomeShell> createState() => _AurelHomeShellState();
}

class _AurelHomeShellState extends State<AurelHomeShell> {
  AurelState _state = AurelState();
  int _tabIndex = 0;
  int _selectedDayIdx = 6;
  int _selectedHourIdx = 12;
  Timer? _walkTimer;
  StreamSubscription<int>? _sensorSub;
  bool _hasSensor = false;
  bool _permissionGranted = false;

  @override
  void initState() {
    super.initState();
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    final saved = await AurelNativeBridge.loadStateJson();
    final hasSensor = await AurelNativeBridge.hasStepSensor();
    if (!mounted) return;
    setState(() {
      _state = AurelState.fromJsonString(saved);
      _hasSensor = hasSensor;
    });
    await AurelNativeBridge.saveAndSyncWidgets(_state);
    _listenToSensor();
  }

  void _listenToSensor() {
    _sensorSub?.cancel();
    _sensorSub = AurelNativeBridge.stepDeltaStream().listen((delta) {
      if (delta > 0 && mounted) {
        _addSteps(delta);
      }
    }, onError: (_) {});
  }

  Future<void> _enableHardwareTracking() async {
    final granted = await AurelNativeBridge.requestActivityPermission();
    if (!mounted) return;
    setState(() => _permissionGranted = granted);
    if (granted) {
      _listenToSensor();
      _showToast('Hardware step counter enabled');
    } else {
      _showToast('Activity permission denied — use simulator or allow in Settings');
    }
  }

  void _addSteps(int delta) {
    setState(() {
      _state.steps = (_state.steps + delta).clamp(0, 99999);
      _state.syncToday();
    });
    AurelNativeBridge.saveAndSyncWidgets(_state);
  }

  void _persistAndSync() {
    _state.syncToday();
    setState(() {});
    AurelNativeBridge.saveAndSyncWidgets(_state);
  }

  void _toggleWalkSimulation() {
    if (_walkTimer != null) {
      _walkTimer!.cancel();
      setState(() => _walkTimer = null);
      return;
    }
    setState(() {
      _walkTimer = Timer.periodic(const Duration(milliseconds: 900), (_) {
        _addSteps(24);
      });
    });
  }

  Future<void> _pinWidget(String kind, String label) async {
    await AurelNativeBridge.saveAndSyncWidgets(_state);
    final ok = await AurelNativeBridge.pinWidget(kind);
    if (!mounted) return;
    if (ok) {
      _showToast('Adding $label widget to Home Screen');
    } else {
      _showToast('Long-press your Home Screen → Widgets → AUREL');
    }
  }

  void _showToast(String message) {
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: luxurySans(fontSize: 12, color: AurelColors.ivory)),
        backgroundColor: AurelColors.obsidian3,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: AurelColors.hairline(_state.finish, 0.35)),
        ),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  @override
  void dispose() {
    _walkTimer?.cancel();
    _sensorSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final finish = _state.finish;
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: const Alignment(0, -1.05),
            radius: 1.15,
            colors: [
              finish.accent.withValues(alpha: 0.13),
              AurelColors.obsidian0,
            ],
          ),
        ),
        child: SafeArea(
          bottom: false,
          child: IndexedStack(
            index: _tabIndex,
            children: [
              _buildTodayView(),
              _buildActivityView(),
              _buildWidgetsView(),
              _buildGoalView(),
            ],
          ),
        ),
      ),
      bottomNavigationBar: _buildBottomNav(finish),
    );
  }

  Widget _buildBottomNav(FinishSpec finish) {
    const items = [
      (Icons.watch_later_outlined, Icons.watch_later, 'Today'),
      (Icons.bar_chart_rounded, Icons.bar_chart_rounded, 'Activity'),
      (Icons.widgets_outlined, Icons.widgets_rounded, 'Widgets'),
      (Icons.tune_rounded, Icons.tune_rounded, 'Goal'),
    ];
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xEC0A0A0D),
        border: Border(top: BorderSide(color: AurelColors.hairline(finish))),
      ),
      padding: EdgeInsets.only(
        top: 10,
        bottom: MediaQuery.of(context).padding.bottom + 10,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: List.generate(items.length, (idx) {
          final active = _tabIndex == idx;
          final (iconOff, iconOn, label) = items[idx];
          return InkWell(
            onTap: () => setState(() => _tabIndex = idx),
            borderRadius: BorderRadius.circular(14),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    active ? iconOn : iconOff,
                    size: 22,
                    color: active ? finish.bright : AurelColors.ivoryDim,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    label,
                    style: luxurySans(
                      fontSize: 11,
                      fontWeight: active ? FontWeight.w600 : FontWeight.w400,
                      color: active ? finish.bright : AurelColors.ivoryDim,
                      letterSpacing: 0.4,
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // SHARED CARD SHELL
  // ---------------------------------------------------------------------------
  Widget _surfaceCard({
    required Widget child,
    EdgeInsetsGeometry padding = const EdgeInsets.all(16),
    bool elevated = false,
    double radius = 20,
    Color? borderColor,
  }) {
    final f = _state.finish;
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: borderColor ?? AurelColors.hairline(f)),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: elevated
              ? [f.accent.withValues(alpha: 0.08), AurelColors.obsidian2]
              : [const Color(0x0AFFFFFF), AurelColors.obsidian1],
        ),
      ),
      child: child,
    );
  }

  // ---------------------------------------------------------------------------
  // TODAY TAB
  // ---------------------------------------------------------------------------
  Widget _buildTodayView() {
    final f = _state.finish;
    final m = _state.metricsFor(_state.steps);
    final hrs = _state.scaledHourly;
    final maxH = hrs.fold<int>(1, (a, b) => a > b ? a : b);
    final isWalking = _walkTimer != null;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
      children: [
        // Top header
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'DAILY MOVEMENT',
                  style: luxurySans(
                    fontSize: 11,
                    color: AurelColors.ivoryDim,
                    letterSpacing: 2.6,
                  ),
                ),
                const SizedBox(height: 3),
                Text('AUREL', style: luxurySerif(fontSize: 28, letterSpacing: 2.0)),
              ],
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              decoration: BoxDecoration(
                color: f.accent.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: AurelColors.hairline(f, 0.3)),
              ),
              child: Row(
                children: [
                  Icon(Icons.local_fire_department_rounded, size: 14, color: f.bright),
                  const SizedBox(width: 5),
                  Text(
                    '${_state.streakDays}d',
                    style: luxurySans(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: f.bright,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),

        const SizedBox(height: 22),

        // Hero Chronograph Ring
        Center(
          child: ChronoRing(
            size: 274,
            strokeWidth: 10,
            progress: m.pctClamped / 100.0,
            finish: f,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  m.pctRaw >= 100 ? 'GOAL COMPLETE' : 'DAILY STEPS',
                  style: luxurySans(
                    fontSize: 11,
                    color: f.accent,
                    letterSpacing: 2.6,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  formatNumber(m.steps),
                  style: luxurySerif(fontSize: 52, color: AurelColors.ivory),
                ),
                const SizedBox(height: 8),
                Text(
                  'of ${formatNumber(_state.goal)} · ${m.pctRaw}%',
                  style: luxurySans(fontSize: 12.5, color: AurelColors.ivoryMuted),
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 22),

        // Quick Controls Row
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _ghostPill('+250', () => _addSteps(250)),
            const SizedBox(width: 10),
            _goldPill('+1,000 STEPS', () => _addSteps(1000)),
            const SizedBox(width: 10),
            _ghostPill(
              isWalking ? 'Pause' : 'Walk',
              _toggleWalkSimulation,
              dotColor: isWalking ? f.bright : AurelColors.ivoryDim,
            ),
          ],
        ),

        const SizedBox(height: 22),

        // Triple Metrics Row
        _surfaceCard(
          elevated: true,
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
          child: Row(
            children: [
              _metricColumn('DISTANCE', m.distance, m.distUnit, f),
              Container(width: 1, height: 42, color: AurelColors.hairline(f)),
              _metricColumn('ENERGY', formatNumber(m.energy), m.energyUnit, f),
              Container(width: 1, height: 42, color: AurelColors.hairline(f)),
              _metricColumn('ACTIVE', '${m.activeMin}', 'min', f),
            ],
          ),
        ),

        const SizedBox(height: 14),

        // Remaining / Sensor Strip
        _surfaceCard(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: f.accent.withValues(alpha: 0.14),
                ),
                child: Icon(Icons.directions_walk_rounded, size: 18, color: f.bright),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      m.remaining > 0
                          ? '${formatNumber(m.remaining)} steps to goal'
                          : 'Daily target surpassed',
                      style: luxurySans(fontSize: 13, fontWeight: FontWeight.w500),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${m.flights} flights climbed · ~102 spm avg',
                      style: luxurySans(fontSize: 11.5, color: AurelColors.ivoryDim),
                    ),
                  ],
                ),
              ),
              TextButton(
                onPressed: () => setState(() => _tabIndex = 1),
                child: Text('Detail →', style: luxurySans(fontSize: 12, color: f.accent)),
              ),
            ],
          ),
        ),

        const SizedBox(height: 14),

        // Today's Cadence Sparkline
        _surfaceCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    "TODAY'S CADENCE",
                    style: luxurySans(
                      fontSize: 11,
                      color: AurelColors.ivoryMuted,
                      letterSpacing: 1.8,
                    ),
                  ),
                  Text('7 AM – 7 PM', style: luxurySans(fontSize: 11, color: f.accent)),
                ],
              ),
              const SizedBox(height: 14),
              SizedBox(
                height: 52,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: List.generate(hrs.length, (i) {
                    final v = hrs[i];
                    final ratio = (v / maxH).clamp(0.14, 1.0);
                    final isPeak = v == maxH;
                    return Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 2),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 350),
                          height: 52 * ratio,
                          decoration: BoxDecoration(
                            color: isPeak ? f.bright : f.accent.withValues(alpha: 0.45),
                            borderRadius: const BorderRadius.vertical(top: Radius.circular(3)),
                          ),
                        ),
                      ),
                    );
                  }),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _metricColumn(String label, String value, String unit, FinishSpec f) {
    return Expanded(
      child: Column(
        children: [
          Text(
            label,
            style: luxurySans(fontSize: 10.5, color: AurelColors.ivoryDim, letterSpacing: 1.6),
          ),
          const SizedBox(height: 5),
          Text(value, style: luxurySerif(fontSize: 23, color: AurelColors.ivory)),
          const SizedBox(height: 2),
          Text(unit, style: luxurySans(fontSize: 11.5, color: f.accent)),
        ],
      ),
    );
  }

  Widget _goldPill(String label, VoidCallback onTap) {
    final f = _state.finish;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [f.bright, f.accent, f.deep],
          ),
          boxShadow: [
            BoxShadow(
              color: f.accent.withValues(alpha: 0.25),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Text(
          label,
          style: luxurySans(
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            color: const Color(0xFF0D0B08),
            letterSpacing: 1.2,
          ),
        ),
      ),
    );
  }

  Widget _ghostPill(String label, VoidCallback onTap, {Color? dotColor}) {
    final f = _state.finish;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 11),
        decoration: BoxDecoration(
          color: f.accent.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: AurelColors.hairline(f, 0.26)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (dotColor != null) ...[
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(shape: BoxShape.circle, color: dotColor),
              ),
              const SizedBox(width: 6),
            ],
            Text(
              label,
              style: luxurySans(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: AurelColors.ivory,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // ACTIVITY TAB
  // ---------------------------------------------------------------------------
  Widget _buildActivityView() {
    _state.syncToday();
    final f = _state.finish;
    final maxW = _state.weekly
        .map((e) => e.steps)
        .fold<int>((_state.goal * 1.05).round(), (a, b) => a > b ? a : b);
    final goalBottomPct = (_state.goal / maxW).clamp(0.1, 0.95);
    final selDay = _state.weekly[_selectedDayIdx.clamp(0, _state.weekly.length - 1)];
    final selM = _state.metricsFor(selDay.steps);

    final hrs = _state.scaledHourly;
    final maxH = hrs.fold<int>(1, (a, b) => a > b ? a : b);

    final milestones = [
      ('First Dawn', '5,000 steps in a day', (_state.steps / 5000).clamp(0.0, 1.0)),
      ('Ten Thousand', 'Classic daily mark', (_state.steps / 10000).clamp(0.0, 1.0)),
      ('Fourteen Days', 'Unbroken 14d streak', 1.0),
      ('Grand Atelier', '15,000 steps in a day', (_state.steps / 15000).clamp(0.0, 1.0)),
    ];

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
      children: [
        Text(
          'MOVEMENT LEDGER',
          style: luxurySans(fontSize: 11, color: AurelColors.ivoryDim, letterSpacing: 2.4),
        ),
        const SizedBox(height: 3),
        Text('Activity & Streaks', style: luxurySerif(fontSize: 28)),
        const SizedBox(height: 18),

        // Streaks Pair
        Row(
          children: [
            Expanded(
              child: _surfaceCard(
                elevated: true,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('CURRENT STREAK', style: luxurySans(fontSize: 10.5, color: AurelColors.ivoryDim, letterSpacing: 1.5)),
                    const SizedBox(height: 6),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Text('${_state.streakDays}', style: luxurySerif(fontSize: 32, color: f.bright)),
                        const SizedBox(width: 6),
                        Text('days', style: luxurySans(fontSize: 12.5, color: AurelColors.ivoryMuted)),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _surfaceCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('BEST STREAK', style: luxurySans(fontSize: 10.5, color: AurelColors.ivoryDim, letterSpacing: 1.5)),
                    const SizedBox(height: 6),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Text('${_state.bestStreakDays}', style: luxurySerif(fontSize: 32, color: AurelColors.ivory)),
                        const SizedBox(width: 6),
                        Text('days', style: luxurySans(fontSize: 12.5, color: AurelColors.ivoryMuted)),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),

        const SizedBox(height: 16),

        // Weekly Bar Chart
        _surfaceCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('WEEKLY OVERVIEW', style: luxurySans(fontSize: 11, color: AurelColors.ivoryMuted, letterSpacing: 1.8)),
                  Text(
                    '${selDay.day}: ${formatNumber(selDay.steps)}',
                    style: luxurySans(fontSize: 12, color: f.accent, fontWeight: FontWeight.w500),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              SizedBox(
                height: 150,
                child: Stack(
                  children: [
                    // Goal dashed line
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 24 + (116 * goalBottomPct),
                      child: Row(
                        children: [
                          Expanded(
                            child: Container(
                              height: 1,
                              color: f.accent.withValues(alpha: 0.35),
                            ),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '${(_state.goal / 1000).round()}k',
                            style: luxurySans(fontSize: 10, color: f.accent),
                          ),
                        ],
                      ),
                    ),
                    // Bars
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: List.generate(_state.weekly.length, (i) {
                        final entry = _state.weekly[i];
                        final active = i == _selectedDayIdx;
                        final met = entry.steps >= _state.goal;
                        final barH = (116 * (entry.steps / maxW)).clamp(10.0, 116.0);
                        return Expanded(
                          child: GestureDetector(
                            onTap: () => setState(() => _selectedDayIdx = i),
                            behavior: HitTestBehavior.opaque,
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                AnimatedContainer(
                                  duration: const Duration(milliseconds: 350),
                                  width: 24,
                                  height: barH,
                                  decoration: BoxDecoration(
                                    borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
                                    gradient: active
                                        ? LinearGradient(
                                            begin: Alignment.topCenter,
                                            end: Alignment.bottomCenter,
                                            colors: [f.bright, f.accent],
                                          )
                                        : null,
                                    color: active
                                        ? null
                                        : met
                                            ? f.accent.withValues(alpha: 0.65)
                                            : const Color(0x28FFFFFF),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  entry.day.substring(0, 1),
                                  style: luxurySans(
                                    fontSize: 12,
                                    color: active ? f.bright : AurelColors.ivoryDim,
                                    fontWeight: active ? FontWeight.w600 : FontWeight.w400,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      }),
                    ),
                  ],
                ),
              ),
              Divider(color: AurelColors.hairline(f), height: 22),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('${selM.distance} ${selM.distUnit}', style: luxurySans(fontSize: 12, color: AurelColors.ivoryMuted)),
                  Text('${formatNumber(selM.energy)} ${selM.energyUnit}', style: luxurySans(fontSize: 12, color: AurelColors.ivoryMuted)),
                  Text('${selM.activeMin} active min', style: luxurySans(fontSize: 12, color: AurelColors.ivoryMuted)),
                ],
              ),
            ],
          ),
        ),

        const SizedBox(height: 16),

        // Hourly Timeline
        _surfaceCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('HOURLY TIMELINE', style: luxurySans(fontSize: 11, color: AurelColors.ivoryMuted, letterSpacing: 1.8)),
                  Text(
                    '${kHourLabels[_selectedHourIdx]} · ${formatNumber(hrs[_selectedHourIdx])}',
                    style: luxurySans(fontSize: 12, color: f.accent),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              SizedBox(
                height: 78,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: List.generate(hrs.length, (i) {
                    final sel = i == _selectedHourIdx;
                    final h = (78 * (hrs[i] / maxH)).clamp(8.0, 78.0);
                    return Expanded(
                      child: GestureDetector(
                        onTap: () => setState(() => _selectedHourIdx = i),
                        behavior: HitTestBehavior.opaque,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 2),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 280),
                            height: h,
                            decoration: BoxDecoration(
                              color: sel ? f.bright : f.accent.withValues(alpha: 0.36),
                              borderRadius: const BorderRadius.vertical(top: Radius.circular(3)),
                            ),
                          ),
                        ),
                      ),
                    );
                  }),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('7 AM', style: luxurySans(fontSize: 11, color: AurelColors.ivoryDim)),
                  Text('1 PM', style: luxurySans(fontSize: 11, color: AurelColors.ivoryDim)),
                  Text('7 PM', style: luxurySans(fontSize: 11, color: AurelColors.ivoryDim)),
                ],
              ),
            ],
          ),
        ),

        const SizedBox(height: 18),
        Text('MILESTONES', style: luxurySans(fontSize: 11, color: AurelColors.ivoryMuted, letterSpacing: 1.8)),
        const SizedBox(height: 10),

        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 1.45,
          children: milestones.map((item) {
            final (title, desc, ratio) = item;
            final done = ratio >= 1.0;
            return _surfaceCard(
              padding: const EdgeInsets.all(13),
              borderColor: done ? f.accent.withValues(alpha: 0.42) : AurelColors.hairline(f),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Icon(
                        done ? Icons.verified_rounded : Icons.radio_button_unchecked_rounded,
                        size: 18,
                        color: done ? f.bright : AurelColors.ivoryDim,
                      ),
                      Text(
                        '${(ratio * 100).round()}%',
                        style: luxurySans(fontSize: 11.5, color: done ? f.accent : AurelColors.ivoryDim),
                      ),
                    ],
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: luxurySans(fontSize: 12.5, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 2),
                      Text(desc, style: luxurySans(fontSize: 11, color: AurelColors.ivoryDim)),
                    ],
                  ),
                ],
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // WIDGETS TAB (Native Android Home Screen Pinning!)
  // ---------------------------------------------------------------------------
  Widget _buildWidgetsView() {
    final f = _state.finish;
    final m = _state.metricsFor(_state.steps);
    final isIvory = _state.widgetTheme == 'ivory';
    final isGraphite = _state.widgetTheme == 'graphite';

    final bgColors = isIvory
        ? [const Color(0xFFFAF6EE), const Color(0xFFEFE7D8)]
        : isGraphite
            ? [const Color(0xFF282930), const Color(0xFF15161B)]
            : [const Color(0xFF15151B), const Color(0xFF0A0A0D)];
    final ink = isIvory ? const Color(0xFF1A1713) : AurelColors.ivory;
    final muted = isIvory ? const Color(0xFF6B6254) : AurelColors.ivoryMuted;
    final border = isIvory
        ? const Color(0x459E7A3D)
        : isGraphite
            ? const Color(0x28FFFFFF)
            : f.accent.withValues(alpha: 0.28);

    BoxDecoration wBox() => BoxDecoration(
          borderRadius: BorderRadius.circular(26),
          border: Border.all(color: border),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: bgColors,
          ),
        );

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
      children: [
        Text(
          'HOME SCREEN WIDGETS',
          style: luxurySans(fontSize: 11, color: AurelColors.ivoryDim, letterSpacing: 2.4),
        ),
        const SizedBox(height: 3),
        Text('Widgets Gallery', style: luxurySerif(fontSize: 28)),
        const SizedBox(height: 6),
        Text(
          'Choose a surface finish, then tap Add to Home Screen to pin native Android widgets.',
          style: luxurySans(fontSize: 12, color: AurelColors.ivoryMuted),
        ),
        const SizedBox(height: 16),

        // Surface Switcher
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: AurelColors.obsidian0,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: AurelColors.hairline(f)),
          ),
          child: Row(
            children: ['obsidian', 'graphite', 'ivory'].map((mode) {
              final active = _state.widgetTheme == mode;
              final label = mode[0].toUpperCase() + mode.substring(1);
              return Expanded(
                child: GestureDetector(
                  onTap: () {
                    _state.widgetTheme = mode;
                    _persistAndSync();
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: active ? f.accent.withValues(alpha: 0.22) : Colors.transparent,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      label,
                      style: luxurySans(
                        fontSize: 12,
                        fontWeight: active ? FontWeight.w600 : FontWeight.w400,
                        color: active ? f.bright : AurelColors.ivoryDim,
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),

        const SizedBox(height: 20),

        // Small (2x2) Pair
        Row(
          children: [
            Expanded(
              child: Column(
                children: [
                  Container(
                    height: 166,
                    padding: const EdgeInsets.all(14),
                    decoration: wBox(),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('AUREL', style: luxurySans(fontSize: 10, color: muted, letterSpacing: 2.0)),
                            Container(width: 6, height: 6, decoration: BoxDecoration(shape: BoxShape.circle, color: f.accent)),
                          ],
                        ),
                        ChronoRing(
                          size: 92,
                          strokeWidth: 5.5,
                          progress: m.pctClamped / 100.0,
                          finish: f,
                          trackColor: isIvory ? const Color(0x1E1A1713) : const Color(0x1AFFFFFF),
                          tickColor: isIvory ? const Color(0x281A1713) : const Color(0x2AFFFFFF),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(formatNumber(m.steps), style: luxurySerif(fontSize: 18, color: ink)),
                              Text('${m.pctRaw}%', style: luxurySans(fontSize: 10, color: muted)),
                            ],
                          ),
                        ),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('${m.distance} ${m.distUnit}', style: luxurySans(fontSize: 10.5, color: muted)),
                            Text('${m.energy}', style: luxurySans(fontSize: 10.5, color: muted)),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  _widgetPinButton('Small · 2×2 Ring', () => _pinWidget('small', 'Small Ring')),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                children: [
                  Container(
                    height: 166,
                    padding: const EdgeInsets.all(14),
                    decoration: wBox(),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('STEPS', style: luxurySans(fontSize: 10, color: muted, letterSpacing: 1.8)),
                            Text('${m.pctRaw}%', style: luxurySans(fontSize: 11, color: f.accent, fontWeight: FontWeight.w600)),
                          ],
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(formatNumber(m.steps), style: luxurySerif(fontSize: 32, color: ink)),
                            const SizedBox(height: 4),
                            Text('Goal ${formatNumber(_state.goal)}', style: luxurySans(fontSize: 11, color: muted)),
                          ],
                        ),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(999),
                          child: LinearProgressIndicator(
                            value: m.pctClamped / 100.0,
                            minHeight: 4,
                            backgroundColor: isIvory ? const Color(0x1E1A1713) : const Color(0x20FFFFFF),
                            valueColor: AlwaysStoppedAnimation<Color>(f.accent),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  _widgetPinButton('Small · 2×2 Ring', () => _pinWidget('small', 'Small Ring')),
                ],
              ),
            ),
          ],
        ),

        const SizedBox(height: 18),

        // Medium (4x2) Widget
        Container(
          padding: const EdgeInsets.all(16),
          decoration: wBox(),
          child: Row(
            children: [
              ChronoRing(
                size: 88,
                strokeWidth: 5.5,
                progress: m.pctClamped / 100.0,
                finish: f,
                trackColor: isIvory ? const Color(0x1E1A1713) : const Color(0x1AFFFFFF),
                tickColor: isIvory ? const Color(0x281A1713) : const Color(0x2AFFFFFF),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('${m.pctRaw}%', style: luxurySerif(fontSize: 17, color: ink)),
                    Text('goal', style: luxurySans(fontSize: 10, color: muted)),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('AUREL', style: luxurySans(fontSize: 10, color: f.accent, letterSpacing: 2.2)),
                    const SizedBox(height: 2),
                    Text(formatNumber(m.steps), style: luxurySerif(fontSize: 28, color: ink)),
                    Text('steps today', style: luxurySans(fontSize: 11, color: muted)),
                    const SizedBox(height: 10),
                    Divider(height: 1, color: border),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('${m.distance} ${m.distUnit}', style: luxurySans(fontSize: 11, color: ink)),
                        Text('${formatNumber(m.energy)} ${m.energyUnit}', style: luxurySans(fontSize: 11, color: ink)),
                        Text('${m.activeMin}m', style: luxurySans(fontSize: 11, color: ink)),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        _goldPill('ADD MEDIUM (4×2) WIDGET TO HOME SCREEN', () => _pinWidget('medium', 'Medium Summary')),
        const SizedBox(height: 12),
        Center(
          child: Text(
            'Tip: You can also long-press your Android Home Screen → Widgets → AUREL.',
            textAlign: TextAlign.center,
            style: luxurySans(fontSize: 11.5, color: AurelColors.ivoryDim),
          ),
        ),
      ],
    );
  }

  Widget _widgetPinButton(String label, VoidCallback onTap) {
    final f = _state.finish;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 8),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: AurelColors.hairline(f, 0.3)),
          color: f.accent.withValues(alpha: 0.08),
        ),
        child: Text(
          '+ $label',
          style: luxurySans(fontSize: 11, color: f.bright, fontWeight: FontWeight.w500),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // GOAL TAB
  // ---------------------------------------------------------------------------
  Widget _buildGoalView() {
    final f = _state.finish;
    final m = _state.metricsFor(_state.steps);

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
      children: [
        Text(
          'PERSONAL CALIBRATION',
          style: luxurySans(fontSize: 11, color: AurelColors.ivoryDim, letterSpacing: 2.4),
        ),
        const SizedBox(height: 3),
        Text('Goal & Finish', style: luxurySerif(fontSize: 28)),
        const SizedBox(height: 18),

        // Daily Goal Slider
        _surfaceCard(
          elevated: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('DAILY TARGET', style: luxurySans(fontSize: 11, color: AurelColors.ivoryMuted, letterSpacing: 1.8)),
                  Text(formatNumber(_state.goal), style: luxurySerif(fontSize: 24, color: f.bright)),
                ],
              ),
              SliderTheme(
                data: SliderThemeData(
                  activeTrackColor: f.accent,
                  inactiveTrackColor: const Color(0x22FFFFFF),
                  thumbColor: f.bright,
                  overlayColor: f.accent.withValues(alpha: 0.16),
                ),
                child: Slider(
                  min: 4000,
                  max: 25000,
                  divisions: 42,
                  value: _state.goal.toDouble().clamp(4000, 25000),
                  onChanged: (v) {
                    _state.goal = v.round();
                    _persistAndSync();
                  },
                ),
              ),
              Row(
                children: [6000, 8000, 10000, 15000].map((preset) {
                  final active = _state.goal == preset;
                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 3),
                      child: GestureDetector(
                        onTap: () {
                          _state.goal = preset;
                          _persistAndSync();
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(color: active ? f.accent : AurelColors.hairline(f)),
                            color: active ? f.accent.withValues(alpha: 0.18) : Colors.transparent,
                          ),
                          child: Text(
                            '${preset ~/ 1000}k',
                            style: luxurySans(fontSize: 12, color: active ? f.bright : AurelColors.ivoryMuted),
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
        ),

        const SizedBox(height: 16),

        // Metallic Finish Picker
        _surfaceCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('METALLIC FINISH', style: luxurySans(fontSize: 11, color: AurelColors.ivoryMuted, letterSpacing: 1.8)),
                  Text(f.label, style: luxurySans(fontSize: 12, color: f.accent)),
                ],
              ),
              const SizedBox(height: 12),
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 8,
                mainAxisSpacing: 8,
                childAspectRatio: 3.1,
                children: kFinishes.values.map((spec) {
                  final active = spec.key == _state.finishKey;
                  return GestureDetector(
                    onTap: () {
                      _state.finishKey = spec.key;
                      _persistAndSync();
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: active ? spec.accent : AurelColors.hairline(f)),
                        color: active ? spec.accent.withValues(alpha: 0.1) : Colors.transparent,
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 14,
                            height: 14,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: LinearGradient(colors: [spec.bright, spec.deep]),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              spec.label,
                              overflow: TextOverflow.ellipsis,
                              style: luxurySans(fontSize: 12, color: AurelColors.ivory),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
        ),

        const SizedBox(height: 16),

        // Units & Stride
        _surfaceCard(
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Distance Unit', style: luxurySans(fontSize: 13, color: AurelColors.ivoryMuted)),
                  _segmentedPair('km', 'mi', _state.unit, (val) {
                    _state.unit = val;
                    _persistAndSync();
                  }),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Energy Unit', style: luxurySans(fontSize: 13, color: AurelColors.ivoryMuted)),
                  _segmentedPair('kcal', 'kj', _state.energyUnit, (val) {
                    _state.energyUnit = val;
                    _persistAndSync();
                  }),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Stride Length', style: luxurySans(fontSize: 13, color: AurelColors.ivoryMuted)),
                  Text('${_state.strideCm} cm (${m.distance} ${m.distUnit})', style: luxurySans(fontSize: 12, color: f.accent)),
                ],
              ),
              SliderTheme(
                data: SliderThemeData(
                  activeTrackColor: f.accent,
                  inactiveTrackColor: const Color(0x22FFFFFF),
                  thumbColor: f.bright,
                ),
                child: Slider(
                  min: 60,
                  max: 95,
                  divisions: 35,
                  value: _state.strideCm.toDouble().clamp(60, 95),
                  onChanged: (v) {
                    _state.strideCm = v.round();
                    _persistAndSync();
                  },
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 16),

        // Hardware Step Sensor Status
        _surfaceCard(
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Phone Step Sensor', style: luxurySans(fontSize: 13, fontWeight: FontWeight.w500)),
                    const SizedBox(height: 3),
                    Text(
                      _hasSensor
                          ? (_permissionGranted
                              ? 'Hardware counter active'
                              : 'Tap to enable Activity Recognition')
                          : 'No hardware step sensor detected',
                      style: luxurySans(fontSize: 11.5, color: AurelColors.ivoryDim),
                    ),
                  ],
                ),
              ),
              _ghostPill(_permissionGranted ? 'Active' : 'Enable', _enableHardwareTracking),
            ],
          ),
        ),

        const SizedBox(height: 12),

        // Evening Reminder Toggle
        _surfaceCard(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Evening Pacing Reminder', style: luxurySans(fontSize: 13, fontWeight: FontWeight.w500)),
                  const SizedBox(height: 2),
                  Text('Daily check-in at 19:30', style: luxurySans(fontSize: 11.5, color: AurelColors.ivoryDim)),
                ],
              ),
              Switch(
                value: _state.reminderOn,
                activeThumbColor: const Color(0xFF0D0B08),
                activeTrackColor: f.accent,
                onChanged: (val) {
                  _state.reminderOn = val;
                  _persistAndSync();
                },
              ),
            ],
          ),
        ),

        const SizedBox(height: 12),

        // Reset Today Button
        _ghostPill('Reset Today’s Steps to 0', () {
          _state.steps = 0;
          _persistAndSync();
          _showToast('Daily steps reset');
        }),
      ],
    );
  }

  Widget _segmentedPair(String a, String b, String current, ValueChanged<String> onSelect) {
    final f = _state.finish;
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: AurelColors.obsidian0,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AurelColors.hairline(f)),
      ),
      child: Row(
        children: [a, b].map((val) {
          final active = val == current;
          return GestureDetector(
            onTap: () => onSelect(val),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
              decoration: BoxDecoration(
                color: active ? f.accent.withValues(alpha: 0.22) : Colors.transparent,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                val == 'kj' ? 'kJ' : val,
                style: luxurySans(
                  fontSize: 12,
                  color: active ? f.bright : AurelColors.ivoryDim,
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}
