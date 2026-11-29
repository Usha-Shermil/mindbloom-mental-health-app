import '../services/api_service.dart';

class PlanTreeProgress {
  final double completion;
  final int remainingDays;
  final int completedPlans;
  final bool hasPlan;

  const PlanTreeProgress._(this.completion, this.remainingDays, this.completedPlans, this.hasPlan);

  static Future<PlanTreeProgress> load() async {
    final response = await ApiService().get('/plan/history');
    final plans = (response.data['plans'] as List).cast<Map<String, dynamic>>();
    final completed = plans.where((plan) => plan['status'] == 'completed').length;
    for (final plan in plans) {
      if (plan['status'] != 'active') continue;
      final days = (plan['days'] as List).cast<Map<String, dynamic>>();
      final remaining = days.where((day) => day['completed'] != true).length;
      final activities = days.expand((day) =>
          (day['activities'] as List).cast<Map<String, dynamic>>());
      final progress = activities.isEmpty ? 0.0 :
          activities.where((activity) => activity['completed'] == true).length / activities.length;
      return PlanTreeProgress._(progress, remaining, completed, true);
    }
    return PlanTreeProgress._(completed > 0 ? 1 : 0, 0, completed, completed > 0);
  }

  String get stage {
    if (!hasPlan || completion == 0) return 'Seedling';
    if (completion >= 1) return 'Thriving';
    if (completion >= 0.5) return 'Flourishing';
    return 'Growing';
  }
}
