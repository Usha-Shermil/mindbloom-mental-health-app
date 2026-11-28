// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';
import '../../services/api_service.dart';
import '../assessment/assessment_center_screen.dart';
import 'session_player_screen.dart';

// ─── Helper ──────────────────────────────────────────────────────────────────
String _categoryLabel(String category) {
  switch (category) {
    case 'anxiety':         return 'Anxiety Relief';
    case 'stress':          return 'Stress Reduction';
    case 'low_maintenance': return 'Low Maintenance Wellness';
    default:                return 'General Wellness';
  }
}

// ─── Weekly Plan Dashboard ────────────────────────────────────────────────────
class WeeklyPlanDashboardScreen extends StatefulWidget {
  const WeeklyPlanDashboardScreen({super.key});

  @override
  State<WeeklyPlanDashboardScreen> createState() => _WeeklyPlanDashboardScreenState();
}

class _WeeklyPlanDashboardScreenState extends State<WeeklyPlanDashboardScreen> {
  bool _isLoading = true;
  String? _error;

  Map<String, dynamic>? _activePlan;         // full plan doc from /api/plan/active
  List<Map<String, dynamic>> _completedPlans = []; // from /api/plan/history (status == completed)

  @override
  void initState() {
    super.initState();
    _loadPlanState();
  }

  Future<void> _loadPlanState() async {
    setState(() { _isLoading = true; _error = null; });
    try {
      // Active plan
      Map<String, dynamic>? active;
      try {
        final res = await ApiService().get('/plan/active');
        active = (res.data['plan'] as Map<String, dynamic>?);
      } catch (_) {
        active = null; // 404 = no active plan, that's fine
      }

      // History (completed plans)
      List<Map<String, dynamic>> completed = [];
      try {
        final histRes = await ApiService().get('/plan/history');
        final all = (histRes.data['plans'] as List<dynamic>? ?? [])
            .cast<Map<String, dynamic>>();
        completed = all.where((p) => p['status'] == 'completed').toList();
      } catch (_) {}

      setState(() {
        _activePlan     = active;
        _completedPlans = completed;
        _isLoading      = false;
      });
    } catch (e) {
      setState(() { _error = e.toString(); _isLoading = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    const brand   = Color(0xFF174143);
    const bg      = Color(0xFFF3F6F6);
    const textDark = Color(0xFF0D2B2D);
    const textMid  = Color(0xFF4A7274);
    const border   = Color(0xFFDCE8E8);

    if (_isLoading) {
      return const Scaffold(
        backgroundColor: bg,
        body: Center(child: CircularProgressIndicator(color: brand)),
      );
    }

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        title: const Text('My Wellness Plans'),
        backgroundColor: brand,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: RefreshIndicator(
        onRefresh: _loadPlanState,
        color: brand,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text('Error: $_error', style: const TextStyle(color: Colors.red, fontSize: 12)),
                ),
              _buildSectionHeader('Ongoing Plan', textDark),
              const SizedBox(height: 10),
              _buildActivePlanSection(textDark, textMid, border, brand),
              const SizedBox(height: 24),
              _buildSectionHeader('Completed Plans History', textDark),
              const SizedBox(height: 10),
              _buildCompletedPlansSection(textDark, textMid, border, brand),
              const SizedBox(height: 30),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title, Color textDark) => Text(
    title,
    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: textDark, letterSpacing: -0.3),
  );

  Widget _buildActivePlanSection(Color textDark, Color textMid, Color border, Color brand) {
    if (_activePlan == null) {
      return Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: border),
        ),
        child: Column(
          children: [
            const Icon(Icons.assignment_outlined, size: 48, color: Color(0xFF98A6A4)),
            const SizedBox(height: 12),
            Text('No Active Wellness Plan',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: textDark)),
            const SizedBox(height: 6),
            Text(
              'Generate a customized 7-Day Plan by taking an assessment.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 11.5, color: textMid, height: 1.45),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () async {
                await Navigator.push(context,
                    MaterialPageRoute(builder: (_) => const AssessmentCenterScreen()));
                _loadPlanState();
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: brand, foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                minimumSize: const Size(double.infinity, 44),
              ),
              child: const Text('Go to Assessment Center', style: TextStyle(fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      );
    }

    final plan       = _activePlan!;
    final category   = (plan['category'] ?? 'general').toString();
    final severity   = (plan['severity'] ?? 'low').toString();
    final completion = (plan['completionRate'] as num?)?.toInt() ?? 0;
    final days       = (plan['days'] as List<dynamic>? ?? []).cast<Map<String, dynamic>>();
    final doneDay    = days.where((d) => d['completed'] == true).length;
    final currentDay = (doneDay < 7) ? doneDay + 1 : 7;
    final title      = '${_categoryLabel(category)} Plan';

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: border),
        boxShadow: [BoxShadow(color: brand.withOpacity(0.04), blurRadius: 10, offset: const Offset(0, 4))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(child: Text(title,
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: textDark))),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(color: brand.withOpacity(0.08), borderRadius: BorderRadius.circular(8)),
                child: Text('Day $currentDay/7',
                    style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: brand)),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text('$severity intensity', style: TextStyle(fontSize: 11, color: textMid)),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Overall completion', style: TextStyle(fontSize: 12, color: textMid)),
              Text('$completion%', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: textDark)),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: completion / 100.0,
              backgroundColor: const Color(0xFFEDF2F2),
              valueColor: AlwaysStoppedAnimation<Color>(brand),
              minHeight: 8,
            ),
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: () async {
              await Navigator.push(context,
                  MaterialPageRoute(builder: (_) => SinglePlanTrackerScreen(planData: plan)));
              _loadPlanState();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: brand, foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              minimumSize: const Size(double.infinity, 44),
            ),
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text('Open Plan Tracker', style: TextStyle(fontWeight: FontWeight.bold)),
                SizedBox(width: 6),
                Icon(Icons.arrow_forward, size: 16),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCompletedPlansSection(Color textDark, Color textMid, Color border, Color brand) {
    if (_completedPlans.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Colors.white, borderRadius: BorderRadius.circular(20), border: Border.all(color: border),
        ),
        child: Column(
          children: [
            const Icon(Icons.history, size: 40, color: Color(0xFF98A6A4)),
            const SizedBox(height: 12),
            Text('No Completed Plans Yet',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: textDark)),
            const SizedBox(height: 4),
            Text('Plans you finish (7 Days) will be saved here.',
                textAlign: TextAlign.center, style: TextStyle(fontSize: 11.5, color: textMid)),
          ],
        ),
      );
    }

    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: _completedPlans.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, i) {
        final plan        = _completedPlans[i];
        final category    = (plan['category'] ?? 'general').toString();
        final completion  = (plan['completionRate'] as num?)?.toInt() ?? 100;
        final createdAt   = DateTime.tryParse(plan['createdAt']?.toString() ?? '')?.toLocal();

        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: border),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFF2C8A4B).withOpacity(0.08), borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.emoji_events_outlined, color: Color(0xFF2C8A4B), size: 24),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${_categoryLabel(category)} Plan',
                        style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: textDark)),
                    const SizedBox(height: 3),
                    Text(
                      createdAt != null
                          ? 'Completed on: ${createdAt.month}/${createdAt.day}/${createdAt.year}'
                          : '$completion% completion',
                      style: TextStyle(fontSize: 11, color: textMid),
                    ),
                  ],
                ),
              ),
              ElevatedButton(
                onPressed: () {
                  Navigator.push(context, MaterialPageRoute(
                    builder: (_) => SinglePlanTrackerScreen(planData: plan, isReadOnly: true),
                  ));
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFEDF2F2), foregroundColor: brand,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                child: const Text('View', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
        );
      },
    );
  }
}

// ─── Single Plan Tracker ──────────────────────────────────────────────────────
class SinglePlanTrackerScreen extends StatefulWidget {
  final Map<String, dynamic> planData;
  final bool isReadOnly;

  const SinglePlanTrackerScreen({
    super.key,
    required this.planData,
    this.isReadOnly = false,
  });

  @override
  State<SinglePlanTrackerScreen> createState() => _SinglePlanTrackerScreenState();
}

class _SinglePlanTrackerScreenState extends State<SinglePlanTrackerScreen> {
  late Map<String, dynamic> _plan;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _plan = Map<String, dynamic>.from(widget.planData);
  }

  List<Map<String, dynamic>> get _days =>
      (_plan['days'] as List<dynamic>? ?? []).cast<Map<String, dynamic>>();

  int get _currentDayIndex {
    final idx = _days.indexWhere((d) => d['completed'] != true);
    return idx == -1 ? _days.length - 1 : idx;
  }

  Map<String, dynamic>? get _currentDay =>
      _days.isNotEmpty ? _days[_currentDayIndex] : null;

  List<Map<String, dynamic>> get _currentActivities =>
      ((_currentDay?['activities']) as List<dynamic>? ?? []).cast<Map<String, dynamic>>();

  int get _completedDays => _days.where((d) => d['completed'] == true).length;
  int get _completionRate => (_plan['completionRate'] as num?)?.toInt() ?? 0;

  Future<void> _completeDay() async {
    if (_isSubmitting || widget.isReadOnly) return;
    final dayNumber = (_currentDay?['dayNumber'] as num?)?.toInt();
    if (dayNumber == null) return;

    setState(() => _isSubmitting = true);
    try {
      final res = await ApiService().put('/plan/day/$dayNumber/complete');
      final updated = res.data['plan'] as Map<String, dynamic>?;
      if (updated != null && mounted) {
        setState(() { _plan = updated; });
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(res.data['message']?.toString() ?? 'Day $dayNumber completed! 🎉'),
          backgroundColor: const Color(0xFF2C8A4B),
        ));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Error: $e'), backgroundColor: Colors.red,
        ));
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  IconData _activityIcon(String type) {
    switch (type) {
      case 'breathing':  return Icons.air;
      case 'meditation': return Icons.self_improvement;
      case 'journaling': return Icons.edit_note;
      default:           return Icons.star_outline;
    }
  }

  @override
  Widget build(BuildContext context) {
    const brand    = Color(0xFF174143);
    const bg       = Color(0xFFF3F6F6);
    const textDark = Color(0xFF0D2B2D);
    const textMid  = Color(0xFF4A7274);
    const border   = Color(0xFFDCE8E8);

    final category  = (_plan['category'] ?? 'general').toString();
    final severity  = (_plan['severity'] ?? 'low').toString();
    final planTitle = '${_categoryLabel(category)} Plan';
    final planId    = _plan['_id']?.toString() ?? '';

    final allDone   = _completedDays >= 7;
    final dayDone   = _currentDay?['completed'] == true;

    return Scaffold(
      backgroundColor: bg,
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          SliverAppBar(
            expandedHeight: 140,
            pinned: true,
            elevation: 0,
            backgroundColor: brand,
            foregroundColor: Colors.white,
            flexibleSpace: FlexibleSpaceBar(
              title: Text(planTitle,
                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
              background: Container(
                color: brand,
                padding: const EdgeInsets.only(left: 48, bottom: 48),
                alignment: Alignment.bottomLeft,
                child: planId.isNotEmpty
                    ? Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          '$severity intensity  •  ${_completionRate}% done',
                          style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                        ),
                      )
                    : const SizedBox(),
              ),
            ),
          ),

          SliverPadding(
            padding: const EdgeInsets.all(16),
            sliver: SliverList(
              delegate: SliverChildListDelegate([

                // ── 7-Day Progress Map ───────────────────────────────────
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 12),
                  decoration: BoxDecoration(
                    color: Colors.white, borderRadius: BorderRadius.circular(20), border: Border.all(color: border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('7-Day Progress Map',
                              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: textDark)),
                          Text(
                            widget.isReadOnly || allDone ? 'Completed 🌱' : 'Day ${_currentDayIndex + 1} of 7',
                            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13, color: brand),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: List.generate(7, (i) {
                          final dayNum   = i + 1;
                          final isDone   = i < _completedDays;
                          final isToday  = !widget.isReadOnly && i == _currentDayIndex && !isDone;

                          Color bg2 = const Color(0xFFEDF2F2);
                          Widget child = Text('$dayNum',
                              style: TextStyle(fontWeight: FontWeight.bold, color: textMid, fontSize: 12));

                          if (isDone) {
                            bg2   = const Color(0xFF2C8A4B).withOpacity(0.12);
                            child = const Icon(Icons.check, color: Color(0xFF2C8A4B), size: 14);
                          } else if (isToday) {
                            bg2   = brand;
                            child = Text('$dayNum',
                                style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white, fontSize: 12));
                          }

                          return Container(
                            width: 32, height: 32,
                            decoration: BoxDecoration(
                              color: bg2, shape: BoxShape.circle,
                              border: isToday ? Border.all(color: const Color(0xFFEAF4EF), width: 2) : null,
                            ),
                            child: Center(child: child),
                          );
                        }),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // ── Today's Activities (from backend) ────────────────────
                Text(
                  widget.isReadOnly
                      ? 'Activities Checklist'
                      : allDone
                          ? 'Plan Complete!'
                          : 'Day ${_currentDayIndex + 1} Activities',
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: textDark),
                ),
                const SizedBox(height: 12),

                if (_currentActivities.isEmpty)
                  const Text('No activities found for this day.',
                      style: TextStyle(color: textMid, fontSize: 13))
                else
                  ..._currentActivities.asMap().entries.map((entry) {
                    final act  = entry.value;
                    final type = (act['type'] ?? '').toString();
                    final name = (act['name'] ?? type).toString();
                    final dur  = (act['durationMinutes'] as num?)?.toInt() ?? 5;
                    final done = act['completed'] == true || widget.isReadOnly || dayDone;

                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white, borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: border),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: done
                                    ? const Color(0xFF2C8A4B).withOpacity(0.08)
                                    : brand.withOpacity(0.08),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Icon(_activityIcon(type),
                                  color: done ? const Color(0xFF2C8A4B) : brand, size: 20),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(name,
                                      style: TextStyle(
                                        fontSize: 13.5, fontWeight: FontWeight.w800, color: textDark,
                                        decoration: done ? TextDecoration.lineThrough : null,
                                      )),
                                  const SizedBox(height: 4),
                                  Text(type[0].toUpperCase() + type.substring(1),
                                      style: TextStyle(fontSize: 11, color: textMid)),
                                  const SizedBox(height: 4),
                                  Text('$dur mins',
                                      style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: brand)),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            done
                                ? const Icon(Icons.check_circle, color: Color(0xFF2C8A4B), size: 22)
                                : const Icon(Icons.radio_button_unchecked, color: Colors.grey, size: 22),
                          ],
                        ),
                      ),
                    );
                  }),

                const SizedBox(height: 24),

                // ── Action buttons ───────────────────────────────────────
                if (!widget.isReadOnly) ...[
                  if (allDone) ...[
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEAF4EF),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: const Color(0xFF2C8A4B).withOpacity(0.3)),
                      ),
                      child: Column(
                        children: [
                          const Icon(Icons.emoji_events, color: Color(0xFFE8842B), size: 48),
                          const SizedBox(height: 12),
                          const Text('Congratulations! 🌱',
                              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: textDark)),
                          const SizedBox(height: 6),
                          const Text(
                            'You completed the entire 7-day programme. Start a new assessment to get a fresh personalised plan.',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 12, color: textMid, height: 1.45),
                          ),
                          const SizedBox(height: 16),
                          ElevatedButton(
                            onPressed: () => Navigator.pop(context, true),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF2C8A4B), foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              minimumSize: const Size(double.infinity, 48),
                            ),
                            child: const Text('Back to Dashboard', style: TextStyle(fontWeight: FontWeight.bold)),
                          ),
                        ],
                      ),
                    ),
                  ] else if (dayDone) ...[
                    // Current day already completed — unlock next
                    SizedBox(
                      width: double.infinity, height: 52,
                      child: ElevatedButton(
                        onPressed: () => Navigator.pop(context, true),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF2C8A4B),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text('Day ${_currentDayIndex + 1} done — back to dashboard',
                                style: const TextStyle(fontWeight: FontWeight.bold)),
                            const SizedBox(width: 8),
                            const Icon(Icons.lock_open, size: 18),
                          ],
                        ),
                      ),
                    ),
                  ] else ...[
                    // Start / Complete today's session
                    SizedBox(
                      width: double.infinity, height: 52,
                      child: ElevatedButton(
                        onPressed: _isSubmitting
                            ? null
                            : () async {
                                // Optionally launch session player, then mark day complete
                                await Navigator.push(context, MaterialPageRoute(
                                  builder: (_) => SessionPlayerScreen(
                                    planType: (_plan['category'] ?? 'general').toString(),
                                    currentDay: _currentDayIndex + 1,
                                    startProgressIndex: 0,
                                    activities: _currentActivities,
                                  ),
                                ));
                                await _completeDay();
                              },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: brand,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        ),
                        child: _isSubmitting
                            ? const SizedBox(
                                width: 20, height: 20,
                                child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                              )
                            : Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text('Start Day ${_currentDayIndex + 1} Session',
                                      style: const TextStyle(fontWeight: FontWeight.bold)),
                                  const SizedBox(width: 8),
                                  const Icon(Icons.play_arrow, size: 18),
                                ],
                              ),
                      ),
                    ),
                  ],
                ] else ...[
                  SizedBox(
                    width: double.infinity, height: 50,
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context),
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: brand, width: 1.5),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      child: const Text('Back to Wellness Dashboard',
                          style: TextStyle(color: brand, fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],

                const SizedBox(height: 30),
              ]),
            ),
          ),
        ],
      ),
    );
  }
}
