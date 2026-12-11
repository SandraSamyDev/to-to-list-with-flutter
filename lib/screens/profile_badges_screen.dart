import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

typedef BadgeItem = Map<String, dynamic>;

class ProfileBadgesScreen extends StatelessWidget {
  const ProfileBadgesScreen({super.key});

  int _calculateStreak(List<QueryDocumentSnapshot> docs) {
    final Set<DateTime> activeDays = {};
    for (final doc in docs) {
      final data = doc.data() as Map<String, dynamic>;
      final bool isDone = data['isDone'] == true;
      final int focusMin = (data['focusMinutes'] as num?)?.toInt() ?? 0;
      if (!isDone && focusMin <= 0) continue;

      final ts = data['lastFocusedAt'] ?? data['createdAt'];
      if (ts is Timestamp) {
        final dt = ts.toDate();
        activeDays.add(DateTime(dt.year, dt.month, dt.day));
      }
    }

    if (activeDays.isEmpty) return 0;

    final now = DateTime.now();
    DateTime cursor = DateTime(now.year, now.month, now.day);
    if (!activeDays.contains(cursor)) {
      cursor = cursor.subtract(const Duration(days: 1));
      if (!activeDays.contains(cursor)) return 0;
    }

    int streak = 0;
    while (activeDays.contains(cursor)) {
      streak++;
      cursor = cursor.subtract(const Duration(days: 1));
    }
    return streak;
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final String displayName =
        (user?.displayName != null && user!.displayName!.trim().isNotEmpty)
        ? user.displayName!.trim()
        : (user?.email?.split('@').first ?? 'Productivity Queen 👑');
    final String emailText = user?.email ?? 'Signed in with Firebase';

    return Scaffold(
      backgroundColor: const Color(0xFFFFF0F5),
      appBar: AppBar(
        backgroundColor: const Color(0xFFFF758F),
        elevation: 0,
        title: const Text(
          "Profile & Badges 👑",
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('tasks')
            .where('userId', isEqualTo: user?.uid)
            .snapshots(),
        builder: (context, snapshot) {
          final docs = snapshot.data?.docs ?? [];
          int totalTasks = docs.length;
          int completedTasks = docs
              .where(
                (d) => (d.data() as Map<String, dynamic>)['isDone'] == true,
              )
              .length;
          int totalFocusMinutes = docs.fold<int>(0, (sum, d) {
            final data = d.data() as Map<String, dynamic>;
            return sum + ((data['focusMinutes'] as num?)?.toInt() ?? 0);
          });
          int streakDays = _calculateStreak(docs);

          final List<BadgeItem> badges = <BadgeItem>[
            {
              'title': 'First Step 🌸',
              'desc': 'Complete at least 1 task',
              'unlocked': completedTasks >= 1,
            },
            {
              'title': 'Task Master 💖',
              'desc': 'Complete 5 or more tasks',
              'unlocked': completedTasks >= 5,
            },
            {
              'title': 'Focus Queen 🍅',
              'desc': 'Reach 50+ focus minutes',
              'unlocked': totalFocusMinutes >= 50,
            },
            {
              'title': 'Streak Star 🔥',
              'desc': 'Keep a 2+ day active streak',
              'unlocked': streakDays >= 2,
            },
          ];

          return SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.pink.withOpacity(0.08),
                        blurRadius: 15,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 32,
                        backgroundColor: const Color(0xFFFFE4EC),
                        child: const Icon(
                          Icons.person_rounded,
                          size: 36,
                          color: Color(0xFFFF758F),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              displayName,
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF6B4F4F),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              emailText,
                              style: TextStyle(
                                fontSize: 13,
                                color: Colors.grey[600],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: _MetricCard(
                        label: 'Done Tasks',
                        value: '$completedTasks / $totalTasks',
                        icon: Icons.check_circle_outline,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _MetricCard(
                        label: 'Focus Time',
                        value: '$totalFocusMinutes min',
                        icon: Icons.timer_outlined,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _MetricCard(
                        label: 'Streak',
                        value: '$streakDays d',
                        icon: Icons.local_fire_department_outlined,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                const Text(
                  "Achievement Badges ✨",
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF6B4F4F),
                  ),
                ),
                const SizedBox(height: 12),
                ...badges.map((b) {
                  final bool unlocked = b['unlocked'] == true;
                  return Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: unlocked
                          ? Colors.white
                          : Colors.white.withOpacity(0.55),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: unlocked
                            ? const Color(0xFFFF758F)
                            : Colors.pink.shade100,
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          unlocked ? Icons.emoji_events : Icons.lock_outline,
                          color: unlocked
                              ? const Color(0xFFFF758F)
                              : Colors.grey,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                b['title'].toString(),
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: unlocked
                                      ? const Color(0xFF333333)
                                      : Colors.grey,
                                ),
                              ),
                              Text(
                                b['desc'].toString(),
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey[600],
                                ),
                              ),
                            ],
                          ),
                        ),
                        Text(
                          unlocked ? 'Unlocked' : 'Locked',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: unlocked
                                ? const Color(0xFFFF758F)
                                : Colors.grey,
                          ),
                        ),
                      ],
                    ),
                  );
                }),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;

  const _MetricCard({
    required this.label,
    required this.value,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.pink.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Icon(icon, color: const Color(0xFFFF758F), size: 22),
          const SizedBox(height: 6),
          Text(
            value,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 14,
              color: Color(0xFF333333),
            ),
          ),
          const SizedBox(height: 2),
          Text(label, style: TextStyle(fontSize: 11, color: Colors.grey[600])),
        ],
      ),
    );
  }
}
