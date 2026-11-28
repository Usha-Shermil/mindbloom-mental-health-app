// ignore_for_file: deprecated_member_use
import 'dart:async';
import 'package:flutter/material.dart';
import '../../services/api_service.dart';

class SessionPlayerScreen extends StatefulWidget {
  final String planType;
  final int currentDay;
  final int startProgressIndex;

  // The 3 activities for this day, passed in from the plan tracker.
  // Each map: { "type": "breathing"|"meditation"|"journaling", "name": "Box Breathing", "durationMinutes": 10 }
  final List<Map<String, dynamic>> activities;

  const SessionPlayerScreen({
    super.key,
    required this.planType,
    required this.currentDay,
    required this.startProgressIndex,
    this.activities = const [],
  });

  @override
  State<SessionPlayerScreen> createState() => _SessionPlayerScreenState();
}

class _SessionPlayerScreenState extends State<SessionPlayerScreen>
    with TickerProviderStateMixin {
  int _currentPhase = 1; // 1-indexed: 1=breathing, 2=meditation, 3=journaling
  int _timeLeft = 10;
  Timer? _timer;
  bool _timerRunning = false;
  final TextEditingController _journalController = TextEditingController();
  bool _isSubmitting = false;

  late AnimationController _breathController;
  late Animation<double> _breathAnimation;

  // Resolved list of 3 activities — falls back to generic labels if none passed
  late final List<Map<String, dynamic>> _activities;

  @override
  void initState() {
    super.initState();

    // Build the resolved activity list (always exactly 3 phases)
    _activities = _resolveActivities();

    _currentPhase = (widget.startProgressIndex + 1).clamp(1, 3);

    _breathController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    );
    _breathAnimation = Tween<double>(begin: 0.8, end: 1.2).animate(
      CurvedAnimation(parent: _breathController, curve: Curves.easeInOut),
    );

    _startTimer();
  }

  /// Maps the plan's activities list into exactly 3 ordered phases:
  /// [0] breathing, [1] meditation, [2] journaling.
  List<Map<String, dynamic>> _resolveActivities() {
    const order = ['breathing', 'meditation', 'journaling'];
    final List<Map<String, dynamic>> resolved = [];

    for (final phaseType in order) {
      final match = widget.activities.firstWhere(
        (a) => (a['type'] ?? '').toString() == phaseType,
        orElse: () => {
          'type': phaseType,
          'name': _fallbackName(phaseType),
          'durationMinutes': 5,
        },
      );
      resolved.add(match);
    }
    return resolved;
  }

  String _fallbackName(String type) {
    switch (type) {
      case 'breathing':  return 'Deep Breathing';
      case 'meditation': return 'Mindfulness Meditation';
      case 'journaling': return 'Reflective Journaling';
      default:           return type;
    }
  }

  Map<String, dynamic> get _currentActivity => _activities[_currentPhase - 1];
  String get _currentActivityName  => (_currentActivity['name'] ?? '').toString();
  String get _currentActivityType  => (_currentActivity['type'] ?? '').toString();
  int    get _currentDurationMins  => ((_currentActivity['durationMinutes'] as num?)?.toInt() ?? 5);

  @override
  void dispose() {
    _timer?.cancel();
    _breathController.dispose();
    _journalController.dispose();
    super.dispose();
  }

  void _startTimer() {
    _timer?.cancel();
    _timeLeft    = 10; // 10 s per phase for responsive testing
    _timerRunning = true;

    if (_currentActivityType == 'breathing') {
      _breathController.repeat(reverse: true);
    } else {
      _breathController.stop();
    }

    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;
      setState(() {
        if (_timeLeft > 0) {
          _timeLeft--;
        } else {
          _timerRunning = false;
          _timer?.cancel();
        }
      });
    });
  }

  Future<void> _nextPhase() async {
    _timer?.cancel();
    if (_currentPhase < 3) {
      setState(() => _currentPhase++);
      _startTimer();
    } else {
      await _submitSessionCompletion();
    }
  }

  Future<void> _submitSessionCompletion() async {
    setState(() => _isSubmitting = true);
    try {
      // 1. Submit daily check-in
      await ApiService().post('/checkin/submit', data: {
        'mood': _getMoodFromPlan(widget.planType),
        'sleepHours': 8,
        'screenTime': 2,
        'stressLevel': (widget.planType == 'anxiety' || widget.planType == 'stress') ? 2 : 1,
        'exercised': true,
        'meditated': true,
        'notes': _journalController.text.trim().isNotEmpty
            ? _journalController.text.trim()
            : 'Completed Day ${widget.currentDay} of ${widget.planType} plan.',
      });

      // 2. XP — stored locally (gamification only, not plan-critical)
      // (kept as-is since gamification still uses SharedPreferences)
      const xpPerSession = 50;

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Session completed! +$xpPerSession XP 🎉'),
            backgroundColor: const Color(0xFF2C8A4B),
          ),
        );
        Navigator.pop(context, true); // signals caller to call _completeDay()
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to submit progress: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  String _getMoodFromPlan(String planType) {
    switch (planType) {
      case 'anxiety':         return 'calm';
      case 'stress':          return 'peaceful';
      case 'low_maintenance': return 'grateful';
      default:                return 'peaceful';
    }
  }

  @override
  Widget build(BuildContext context) {
    const brand    = Color(0xFF174143);
    const bg       = Color(0xFFF3F6F6);
    const textDark = Color(0xFF0D2B2D);
    const textMid  = Color(0xFF4A7274);
    const border   = Color(0xFFDCE8E8);

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        title: Text('Day ${widget.currentDay} — Phase $_currentPhase of 3'),
        backgroundColor: brand,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // ── 3-step progress bar ──────────────────────────────────
              Row(
                children: List.generate(3, (index) {
                  final phaseNum = index + 1;
                  final isDone   = phaseNum < _currentPhase;
                  final isActive = phaseNum == _currentPhase;
                  return Expanded(
                    child: Container(
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      height: 6,
                      decoration: BoxDecoration(
                        color: isDone
                            ? const Color(0xFF2C8A4B)
                            : isActive
                                ? brand
                                : const Color(0xFFEDF2F2),
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                  );
                }),
              ),
              const SizedBox(height: 8),

              // ── Phase labels ─────────────────────────────────────────
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: _activities.asMap().entries.map((e) {
                  final i      = e.key;
                  final act    = e.value;
                  final label  = (act['name'] ?? '').toString();
                  final isHere = i + 1 == _currentPhase;
                  return Expanded(
                    child: Text(
                      label,
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 9.5,
                        fontWeight: isHere ? FontWeight.w700 : FontWeight.normal,
                        color: isHere ? brand : textMid,
                      ),
                    ),
                  );
                }).toList(),
              ),

              const SizedBox(height: 30),

              // ── Phase content ────────────────────────────────────────
              Expanded(
                child: Center(
                  child: SingleChildScrollView(
                    child: _isSubmitting
                        ? const Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              CircularProgressIndicator(color: brand),
                              SizedBox(height: 16),
                              Text('Saving session...', style: TextStyle(color: textMid)),
                            ],
                          )
                        : _buildPhaseContent(textDark, textMid, border, brand),
                  ),
                ),
              ),

              const SizedBox(height: 24),

              // ── Navigation buttons ───────────────────────────────────
              if (!_isSubmitting)
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    TextButton(
                      onPressed: () {
                        showDialog(
                          context: context,
                          builder: (_) => AlertDialog(
                            title: const Text('Quit Session?'),
                            content: const Text("Progress won't be saved."),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(context),
                                child: const Text('Continue'),
                              ),
                              TextButton(
                                onPressed: () {
                                  Navigator.pop(context);
                                  Navigator.pop(context);
                                },
                                child: const Text('Quit', style: TextStyle(color: Colors.red)),
                              ),
                            ],
                          ),
                        );
                      },
                      child: const Text('Quit', style: TextStyle(color: Colors.grey, fontWeight: FontWeight.bold)),
                    ),
                    ElevatedButton(
                      onPressed: (_timerRunning && _currentPhase < 3) ? null : _nextPhase,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: brand,
                        foregroundColor: Colors.white,
                        disabledBackgroundColor: Colors.grey.shade300,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 14),
                      ),
                      child: Text(
                        _currentPhase == 3 ? 'Finish Session' : 'Next',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPhaseContent(Color textDark, Color textMid, Color border, Color brand) {
    final name = _currentActivityName;
    final type = _currentActivityType;
    final dur  = _currentDurationMins;

    if (type == 'breathing') {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(name,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: textDark)),
          const SizedBox(height: 6),
          Text('$dur min breathing exercise',
              style: TextStyle(fontSize: 12, color: textMid)),
          const SizedBox(height: 8),
          Text(
            'Inhale as the circle expands · hold · exhale as it shrinks.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: textMid, height: 1.45),
          ),
          const SizedBox(height: 48),
          ScaleTransition(
            scale: _breathAnimation,
            child: Container(
              width: 140, height: 140,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(colors: [brand.withOpacity(0.4), brand]),
                boxShadow: [
                  BoxShadow(color: brand.withOpacity(0.24), blurRadius: 32, spreadRadius: 8),
                ],
              ),
              child: Center(
                child: Text('${_timeLeft}s',
                    style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w900, color: Colors.white)),
              ),
            ),
          ),
          const SizedBox(height: 48),
          Text(
            _timeLeft > 5 ? '💨 Inhale Slowly...' : '💨 Exhale Gently...',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: brand),
          ),
        ],
      );
    } else if (type == 'meditation') {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(name,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: textDark)),
          const SizedBox(height: 6),
          Text('$dur min meditation',
              style: TextStyle(fontSize: 12, color: textMid)),
          const SizedBox(height: 8),
          Text(
            'Rest your gaze on the visual marker. Let thoughts pass by like clouds.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: textMid, height: 1.45),
          ),
          const SizedBox(height: 48),
          Container(
            width: 130, height: 130,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white,
              border: Border.all(color: brand, width: 4),
              boxShadow: [BoxShadow(color: brand.withOpacity(0.1), blurRadius: 24, spreadRadius: 4)],
            ),
            child: Center(child: Icon(Icons.self_improvement, size: 64, color: brand)),
          ),
          const SizedBox(height: 24),
          Text('Time remaining: ${_timeLeft}s',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: brand)),
        ],
      );
    } else {
      // journaling
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(name,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: textDark)),
          const SizedBox(height: 6),
          Text('$dur min journaling',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: textMid)),
          const SizedBox(height: 8),
          Text(
            "Reflect on today's session. Jot down any sensations, thoughts, or learnings.",
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: textMid, height: 1.45),
          ),
          const SizedBox(height: 24),
          TextField(
            controller: _journalController,
            maxLines: 5,
            decoration: InputDecoration(
              hintText: 'I feel calmer, my focus is restored...',
              fillColor: Colors.white,
              filled: true,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(color: border),
              ),
            ),
            style: TextStyle(fontSize: 13.5, color: textDark),
          ),
        ],
      );
    }
  }
}
