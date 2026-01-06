import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../models/network_interface.dart';

class UsageChart extends StatelessWidget {
  final List<UsageData> data;
  final String title;

  const UsageChart({
    super.key,
    required this.data,
    required this.title,
  });

  @override
  Widget build(BuildContext context) {
    if (data.isEmpty) {
      return const Center(
        child: Text(
          'لا توجد بيانات',
          style: TextStyle(color: AppColors.textMuted),
        ),
      );
    }

    // Find max value for scaling
    int maxBytes = 0;
    for (var usage in data) {
      if (usage.totalBytes > maxBytes) {
        maxBytes = usage.totalBytes;
      }
    }
    if (maxBytes == 0) maxBytes = 1;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: AppColors.textPrimary,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 16),
        SizedBox(
          height: 200,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: data.asMap().entries.map((entry) {
              final index = entry.key;
              final usage = entry.value;
              final downloadPercent = usage.downloadBytes / maxBytes;
              final uploadPercent = usage.uploadBytes / maxBytes;
              
              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            // Upload bar
                            Container(
                              width: double.infinity,
                              height: (uploadPercent * 80).clamp(2, 80),
                              decoration: const BoxDecoration(
                                color: AppColors.burgundy,
                                borderRadius: BorderRadius.vertical(
                                  top: Radius.circular(4),
                                ),
                              ),
                            ),
                            const SizedBox(height: 2),
                            // Download bar
                            Container(
                              width: double.infinity,
                              height: (downloadPercent * 80).clamp(2, 80),
                              decoration: const BoxDecoration(
                                color: AppColors.success,
                                borderRadius: BorderRadius.vertical(
                                  bottom: Radius.circular(4),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _getDayLabel(usage.date, index),
                        style: const TextStyle(
                          color: AppColors.textMuted,
                          fontSize: 10,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _buildLegend(AppColors.success, 'تحميل'),
            const SizedBox(width: 24),
            _buildLegend(AppColors.burgundy, 'رفع'),
          ],
        ),
      ],
    );
  }

  String _getDayLabel(DateTime date, int index) {
    if (index == 0) return 'اليوم';
    if (index == 1) return 'أمس';
    
    final days = ['أحد', 'إثن', 'ثلا', 'أرب', 'خمي', 'جمع', 'سبت'];
    return days[date.weekday % 7];
  }

  Widget _buildLegend(Color color, String label) {
    return Row(
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: const TextStyle(
            color: AppColors.textSecondary,
            fontSize: 12,
          ),
        ),
      ],
    );
  }
}

class UsageSummaryCard extends StatelessWidget {
  final UsageData todayUsage;
  final String interfaceName;

  const UsageSummaryCard({
    super.key,
    required this.todayUsage,
    required this.interfaceName,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.burgundy, AppColors.burgundyDark],
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: AppColors.burgundy.withValues(alpha: 0.3),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          const Text(
            'استخدام اليوم',
            style: TextStyle(
              color: AppColors.textPrimary,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            todayUsage.formattedTotal,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 32,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _buildStatItem(
                icon: Icons.download,
                label: 'تحميل',
                value: todayUsage.formattedDownload,
              ),
              Container(
                width: 1,
                height: 40,
                color: AppColors.textPrimary.withValues(alpha: 0.3),
              ),
              _buildStatItem(
                icon: Icons.upload,
                label: 'رفع',
                value: todayUsage.formattedUpload,
              ),
            ],
          ),
          if (interfaceName.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              'الواجهة: $interfaceName',
              style: TextStyle(
                color: AppColors.textPrimary.withValues(alpha: 0.7),
                fontSize: 11,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildStatItem({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Column(
      children: [
        Icon(icon, color: AppColors.textPrimary, size: 20),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(
            color: AppColors.textPrimary.withValues(alpha: 0.7),
            fontSize: 12,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: const TextStyle(
            color: AppColors.textPrimary,
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
