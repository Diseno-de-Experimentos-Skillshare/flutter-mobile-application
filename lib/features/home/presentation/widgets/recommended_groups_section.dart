import 'package:flutter/material.dart';
import '../../../groups/presentation/views/group_detail_screen.dart';
import '../../../../services/analytics.dart';
import 'featured_group_card.dart';

class RecommendedGroupsSection extends StatefulWidget {
  final List<Map<String, dynamic>> recommendedGroups;
  final String title;

  const RecommendedGroupsSection({
    super.key,
    required this.recommendedGroups,
    required this.title,
  });

  @override
  State<RecommendedGroupsSection> createState() => _RecommendedGroupsSectionState();
}

class _RecommendedGroupsSectionState extends State<RecommendedGroupsSection> {
  @override
  void initState() {
    super.initState();
    _logRecommendationShown();
  }

  void _logRecommendationShown() {
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (widget.recommendedGroups.isNotEmpty) {
        final groupIds = widget.recommendedGroups
            .map((g) => (g['id'] as num).toInt())
            .toList();
        await Analytics.logRecommendationShown(
          location: 'home',
          groupIds: groupIds,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    if (widget.recommendedGroups.isEmpty) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                widget.title,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 20,
                  color: Color(0xFF2C3E50),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.blue.shade50,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Icon(Icons.auto_awesome, size: 12, color: Colors.blue.shade700),
                    const SizedBox(width: 4),
                    Text(
                      'AI Pick',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: Colors.blue.shade700,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 16),

        SizedBox(
          height: 235,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            itemCount: widget.recommendedGroups.length,
            itemBuilder: (context, index) {
              final group = widget.recommendedGroups[index];
              final groupId = (group['id'] as num).toInt();

              return FeaturedGroupCard(
                group: group,
                onTap: () async {
                  // Log recommendation_clicked
                  await Analytics.logRecommendationClicked(
                    location: 'home',
                    groupId: groupId,
                  );

                  if (mounted) {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => GroupDetailScreen(
                          groupId: groupId,
                        ),
                      ),
                    );
                  }
                },
              );
            },
          ),
        ),

        const SizedBox(height: 32),
      ],
    );
  }
}
