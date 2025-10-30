import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:hugeicons/hugeicons.dart';
import '../../../domain/entities/field_growth_stage_entity.dart';
import '../../../core/theme/app_theme.dart';

/// Widget untuk menampilkan timeline pertumbuhan sawah
class GrowthStageTimeline extends StatefulWidget {
  final FieldGrowthStageEntity currentStage;
  final List<String> allStages;
  final Function(String)? onStageTap;

  const GrowthStageTimeline({
    super.key,
    required this.currentStage,
    required this.allStages,
    this.onStageTap,
  });

  @override
  State<GrowthStageTimeline> createState() => _GrowthStageTimelineState();
}

class _GrowthStageTimelineState extends State<GrowthStageTimeline> {
  int get currentStageIndex {
    return widget.allStages.indexOf(widget.currentStage.currentStage);
  }

  bool isStageCompleted(String stage) {
    final stageIndex = widget.allStages.indexOf(stage);
    return stageIndex < currentStageIndex;
  }

  bool isStageCurrent(String stage) {
    return stage == widget.currentStage.currentStage;
  }

  bool isStageUpcoming(String stage) {
    final stageIndex = widget.allStages.indexOf(stage);
    return stageIndex > currentStageIndex;
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              children: [
                HugeIcon(
                  icon: HugeIcons.strokeRoundedPlant04,
                  color: AppTheme.accentColor,
                  size: 24,
                ),
                const SizedBox(width: 12),
                Text(
                  'Proses Pertumbuhan',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textPrimaryColor,
                  ),
                ),
                const Spacer(),
                // Progress percentage
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.accentColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '${widget.currentStage.totalProgressPercentage}%',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.accentColor,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),

            // Timeline
            _buildTimeline(),

            const SizedBox(height: 16),

            // Current stage info
            _buildCurrentStageInfo(),

            // Harvest info if applicable
            if (widget.currentStage.estimatedHarvestDate != null) ...[
              const SizedBox(height: 16),
              _buildHarvestInfo(),
            ],
          ],
        ),
      ),
    ).animate().fadeIn(duration: 600.ms).slideY(begin: 0.3, end: 0);
  }

  Widget _buildTimeline() {
    return SizedBox(
      height: 80,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: widget.allStages.length,
        itemBuilder: (context, index) {
          final stage = widget.allStages[index];
          final isCompleted = isStageCompleted(stage);
          final isCurrent = isStageCurrent(stage);
          final isUpcoming = isStageUpcoming(stage);

          return _buildStageItem(
            stage,
            isCompleted,
            isCurrent,
            isUpcoming,
            index,
          );
        },
      ),
    );
  }

  Widget _buildStageItem(
    String stage,
    bool isCompleted,
    bool isCurrent,
    bool isUpcoming,
    int index,
  ) {
    final stageDisplayName = _getStageDisplayName(stage);
    final stageColor = _getStageColor(stage);

    return GestureDetector(
      onTap: widget.onStageTap != null ? () => widget.onStageTap!(stage) : null,
      child: Container(
        width: 120,
        margin: const EdgeInsets.only(right: 16),
        child: Column(
          children: [
            // Stage indicator
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isCompleted
                    ? AppTheme.successColor
                    : isCurrent
                    ? AppTheme.accentColor
                    : AppTheme.textDisabledColor,
                boxShadow: [
                  if (isCurrent)
                    BoxShadow(
                      color: AppTheme.accentColor.withOpacity(0.3),
                      blurRadius: 8,
                      spreadRadius: 2,
                    ),
                ],
              ),
              child: Center(
                child: isCompleted
                    ? HugeIcon(
                        icon: HugeIcons.strokeRoundedCheckmarkCircle02,
                        color: Colors.white,
                        size: 24,
                      )
                    : isCurrent
                    ? Container(
                        width: 20,
                        height: 20,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white,
                          border: Border.all(
                            color: AppTheme.accentColor,
                            width: 2,
                          ),
                        ),
                      )
                    : HugeIcon(
                        icon: HugeIcons.strokeRoundedTime01,
                        color: Colors.white,
                        size: 20,
                      ),
              ),
            ),

            const SizedBox(height: 8),

            // Stage name
            Text(
              stageDisplayName,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12,
                fontWeight: isCurrent ? FontWeight.w600 : FontWeight.w500,
                color: isCompleted
                    ? AppTheme.successColor
                    : isCurrent
                    ? AppTheme.accentColor
                    : AppTheme.textSecondaryColor,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),

            // Connecting line
            if (index < widget.allStages.length - 1)
              Expanded(
                child: Container(
                  height: 2,
                  margin: const EdgeInsets.only(top: 4),
                  color: isCompleted
                      ? AppTheme.successColor
                      : AppTheme.textDisabledColor,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildCurrentStageInfo() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.accentColor.withOpacity(0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: AppTheme.accentColor.withOpacity(0.2),
          width: 1,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 12,
            height: 12,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Color(
                int.parse(
                  widget.currentStage.stageColor.replaceFirst('#', '0xFF'),
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Tahap Semasa: ${widget.currentStage.stageDisplayName}',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textPrimaryColor,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Hari dalam tahap ini: ${widget.currentStage.daysInStage}',
                  style: TextStyle(
                    fontSize: 14,
                    color: AppTheme.textSecondaryColor,
                  ),
                ),
                if (widget.currentStage.notes?.isNotEmpty == true) ...[
                  const SizedBox(height: 4),
                  Text(
                    widget.currentStage.notes!,
                    style: TextStyle(
                      fontSize: 13,
                      color: AppTheme.textSecondaryColor,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHarvestInfo() {
    final isOverdue = widget.currentStage.isHarvestOverdue;
    final isApproaching = widget.currentStage.isHarvestApproaching;
    final harvestStatus = widget.currentStage.harvestStatus;

    Color statusColor = AppTheme.textSecondaryColor;
    IconData statusIcon = HugeIcons.strokeRoundedCalendar03;

    if (isOverdue) {
      statusColor = AppTheme.errorColor;
      statusIcon = HugeIcons.strokeRoundedAlertCircle;
    } else if (isApproaching) {
      statusColor = AppTheme.warningColor;
      statusIcon = HugeIcons.strokeRoundedTime01;
    } else {
      statusColor = AppTheme.successColor;
      statusIcon = HugeIcons.strokeRoundedCalendar03;
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: statusColor.withOpacity(0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: statusColor.withOpacity(0.2), width: 1),
      ),
      child: Row(
        children: [
          HugeIcon(icon: statusIcon, color: statusColor, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Anggaran Tuai',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textPrimaryColor,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  harvestStatus,
                  style: TextStyle(
                    fontSize: 13,
                    color: statusColor,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _getStageDisplayName(String stage) {
    switch (stage.toLowerCase()) {
      case 'penyediaan_tanah':
        return 'Penyediaan\nTanah';
      case 'penanaman':
        return 'Penanaman';
      case 'pertumbuhan':
        return 'Pertumbuhan';
      case 'pembajaan_dan_penjagaan':
        return 'Pembajaan\n& Penjagaan';
      case 'persediaan_tuaian':
        return 'Persediaan\nTuaian';
      case 'siap_dituai':
        return 'Siap\nDituai';
      case 'pertumbuhan_awal':
        return 'Pertumbuhan\nAwal';
      case 'pertumbuhan_akhir':
        return 'Pertumbuhan\nAkhir';
      case 'penjagaan':
        return 'Penjagaan';
      case 'pertumbuhan_dan_pembajaan':
        return 'Pertumbuhan\n& Pembajaan';
      default:
        return stage
            .split('_')
            .map((word) => word[0].toUpperCase() + word.substring(1))
            .join(' ');
    }
  }

  Color _getStageColor(String stage) {
    switch (stage.toLowerCase()) {
      case 'penyediaan_tanah':
        return const Color(0xFF8B4513); // Brown
      case 'penanaman':
        return const Color(0xFF228B22); // Forest Green
      case 'pertumbuhan':
        return const Color(0xFF32CD32); // Lime Green
      case 'pembajaan_dan_penjagaan':
        return const Color(0xFFFF8C00); // Dark Orange
      case 'persediaan_tuaian':
        return const Color(0xFFFFD700); // Gold
      case 'siap_dituai':
        return const Color(0xFFFF6347); // Tomato
      case 'pertumbuhan_awal':
        return const Color(0xFF90EE90); // Light Green
      case 'pertumbuhan_akhir':
        return const Color(0xFF006400); // Dark Green
      case 'penjagaan':
        return const Color(0xFF4682B4); // Steel Blue
      case 'pertumbuhan_dan_pembajaan':
        return const Color(0xFF20B2AA); // Light Sea Green
      default:
        return const Color(0xFF6B8E23); // Olive Green
    }
  }
}
