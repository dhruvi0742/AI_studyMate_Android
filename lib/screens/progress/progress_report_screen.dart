
import 'package:flutter/material.dart';
import '../../services/placement_service.dart';

class ProgressReportScreen extends StatefulWidget {
  const ProgressReportScreen({super.key});

  @override
  State<ProgressReportScreen> createState() =>
      _ProgressReportScreenState();
}

class _ProgressReportScreenState
    extends State<ProgressReportScreen> {
  final Color primaryColor = const Color(0xFF6C35DE);
  final Color backgroundColor = const Color(0xFFF7F5FC);

  bool isLoading = true;
  String? errorMessage;

  List<Map<String, dynamic>> quizHistory = [];

  @override
  void initState() {
    super.initState();
    loadProgress();
  }

  Future<void> loadProgress() async {
    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      final history = await PlacementService.getQuizHistory();

      if (!mounted) return;

      setState(() {
        quizHistory = history;
        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        errorMessage = e.toString();
        isLoading = false;
      });
    }
  }

  double get averagePercentage {
    if (quizHistory.isEmpty) return 0;

    final total = quizHistory.fold<double>(
      0,
      (sum, item) =>
          sum + (item['percentage'] as num).toDouble(),
    );

    return total / quizHistory.length;
  }

  int get totalCorrectAnswers {
    return quizHistory.fold<int>(
      0,
      (sum, item) =>
          sum + (item['score'] as num).toInt(),
    );
  }

  int get totalQuestions {
    return quizHistory.fold<int>(
      0,
      (sum, item) =>
          sum + (item['totalQuestions'] as num).toInt(),
    );
  }

  Map<String, List<Map<String, dynamic>>> get categoryResults {
    final Map<String, List<Map<String, dynamic>>> result = {};

    for (final attempt in quizHistory) {
      final category = attempt['category']?.toString() ?? 'Other';

      result.putIfAbsent(category, () => []);
      result[category]!.add(attempt);
    }

    return result;
  }

  double categoryAverage(List<Map<String, dynamic>> attempts) {
    if (attempts.isEmpty) return 0;

    final total = attempts.fold<double>(
      0,
      (sum, item) =>
          sum + (item['percentage'] as num).toDouble(),
    );

    return total / attempts.length;
  }

  String formatDate(dynamic value) {
    if (value == null) return 'Date unavailable';

    final date = DateTime.tryParse(value.toString());

    if (date == null) return 'Date unavailable';

    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/'
        '${date.year}';
  }

  Widget buildStatCard({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 27),
          const SizedBox(height: 12),
          Text(
            value,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            style: TextStyle(
              color: Colors.grey.shade600,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget buildCategoryCard(
    String category,
    List<Map<String, dynamic>> attempts,
  ) {
    final average = categoryAverage(attempts);
    final progress = (average / 100).clamp(0.0, 1.0);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  category,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                ),
              ),
              Text(
                '${average.toStringAsFixed(1)}%',
                style: TextStyle(
                  color: primaryColor,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 9,
              backgroundColor: Colors.grey.shade200,
              valueColor: AlwaysStoppedAnimation<Color>(
                primaryColor,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '${attempts.length} quiz attempt(s)',
            style: TextStyle(
              color: Colors.grey.shade600,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget buildRecentAttempt(Map<String, dynamic> attempt) {
    final score = (attempt['score'] as num?)?.toInt() ?? 0;
    final total =
        (attempt['totalQuestions'] as num?)?.toInt() ?? 0;
    final percentage =
        (attempt['percentage'] as num?)?.toDouble() ?? 0;

    final category =
        attempt['category']?.toString() ?? 'Unknown';

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(
        children: [
          Container(
            height: 45,
            width: 45,
            decoration: BoxDecoration(
              color: primaryColor.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              Icons.quiz_outlined,
              color: primaryColor,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  category,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  '$score / $total correct answers',
                  style: TextStyle(
                    color: Colors.grey.shade600,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  formatDate(attempt['completedAt']),
                  style: TextStyle(
                    color: Colors.grey.shade500,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          Text(
            '${percentage.toStringAsFixed(1)}%',
            style: TextStyle(
              color: primaryColor,
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
        ],
      ),
    );
  }

  Widget buildEmptyState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        children: [
          Icon(
            Icons.bar_chart_rounded,
            size: 65,
            color: primaryColor.withValues(alpha: 0.6),
          ),
          const SizedBox(height: 15),
          const Text(
            'No Progress Data Yet',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Complete a placement quiz to see your '
            'learning progress here.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.grey.shade600,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,
      body: RefreshIndicator(
        onRefresh: loadProgress,
        color: primaryColor,
        child: isLoading
            ? ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: const [
                  SizedBox(height: 250),
                  Center(child: CircularProgressIndicator()),
                ],
              )
            : errorMessage != null
                ? ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(25),
                    children: [
                      const SizedBox(height: 100),
                      const Icon(
                        Icons.error_outline,
                        color: Colors.red,
                        size: 55,
                      ),
                      const SizedBox(height: 15),
                      const Text(
                        'Unable to Load Progress',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        errorMessage!,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 20),
                      Center(
                        child: ElevatedButton.icon(
                          onPressed: loadProgress,
                          icon: const Icon(Icons.refresh),
                          label: const Text('Try Again'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: primaryColor,
                            foregroundColor: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  )
                : ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(20),
                    children: [
                      Row(
                        mainAxisAlignment:
                            MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Your Learning Progress',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          IconButton(
                            onPressed: loadProgress,
                            icon: Icon(
                              Icons.refresh,
                              color: primaryColor,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 5),
                      Text(
                        'Track your placement preparation performance.',
                        style: TextStyle(
                          color: Colors.grey.shade600,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 20),

                      if (quizHistory.isEmpty)
                        buildEmptyState()
                      else ...[
                        GridView.count(
                          crossAxisCount: 2,
                          shrinkWrap: true,
                          physics:
                              const NeverScrollableScrollPhysics(),
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                          childAspectRatio: 1.45,
                          children: [
                            buildStatCard(
                              title: 'Total Quizzes',
                              value: '${quizHistory.length}',
                              icon: Icons.quiz_outlined,
                              color: Colors.blue,
                            ),
                            buildStatCard(
                              title: 'Average Score',
                              value:
                                  '${averagePercentage.toStringAsFixed(1)}%',
                              icon: Icons.trending_up,
                              color: Colors.green,
                            ),
                            buildStatCard(
                              title: 'Correct Answers',
                              value: '$totalCorrectAnswers',
                              icon: Icons.check_circle_outline,
                              color: Colors.teal,
                            ),
                            buildStatCard(
                              title: 'Total Questions',
                              value: '$totalQuestions',
                              icon: Icons.help_outline,
                              color: Colors.orange,
                            ),
                          ],
                        ),
                        const SizedBox(height: 25),

                        const Text(
                          'Category Performance',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 14),

                        ...categoryResults.entries.map(
                          (entry) => buildCategoryCard(
                            entry.key,
                            entry.value,
                          ),
                        ),

                        const SizedBox(height: 15),
                        const Text(
                          'Recent Quiz Attempts',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 14),

                        ...quizHistory.map(buildRecentAttempt),
                      ],
                      const SizedBox(height: 20),
                    ],
                  ),
      ),
    );
  }
}
