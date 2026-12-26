import 'home_activity.dart';

class HomeDashboard {
  final int streakCount;
  final bool hasDecks;
  final ReviewRecommendationItem? recommendation;
  final List<RecentActivityItem> recentActivities;

  const HomeDashboard({
    required this.streakCount,
    required this.hasDecks,
    this.recommendation,
    this.recentActivities = const [],
  });
}
