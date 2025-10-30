import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../core/services/phase_progress_calculator.dart';
import '../../models/sawah.dart';
import '../../core/theme/app_theme.dart';

/// Widget for displaying field timeline with phase progress
class FieldTimelineWidget extends StatelessWidget {
  final Sawah field;
  final FieldProgressSummary? progressSummary;
  final Function(String)? onPhaseTap;
  final bool showDetails;

  const FieldTimelineWidget({
    super.key,
    required this.field,
    this.progressSummary,
    this.onPhaseTap,
    this.showDetails = true,
  });

  @override
  Widget build(BuildContext context) {
    final phases = _getPhases();
    final currentPhaseIndex = phases.indexWhere(
      (phase) => phase.id == field.currentPhase,
    );

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              children: [
                Icon(
                  Icons.timeline,
                  color: AppTheme.accentColor,
                  size: 24,
                ),
                const SizedBox(width: 12),
                Text(
                  'Timeline Kemajuan',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textPrimaryColor,
                  ),
                ),
                const Spacer(),
                if (progressSummary != null)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: _getStatusColor(progressSummary!.trackStatusText)
                          .withOpacity(0.1),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: _getStatusColor(progressSummary!.trackStatusText),
                        width: 1,
                      ),
                    ),
                    child: Text(
                      progressSummary!.trackStatusText,
                      style: TextStyle(
                        color: _getStatusColor(progressSummary!.trackStatusText),
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 20),

            // Overall Progress Bar
            if (progressSummary != null)
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Progress Keseluruhan',
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        '${progressSummary!.overallProgress.round()}%',
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          color: _parseColor(progressSummary!.statusColor),
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Container(
                    height: 12,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade200,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Stack(
                      children: [
                        Container(
                          height: 12,
                          decoration: BoxDecoration(
                            color: _parseColor(progressSummary!.statusColor),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          width: MediaQuery.of(context).size.width *
                              (progressSummary!.overallProgress / 100) *
                              0.8, // Account for padding
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                ],
              ),

            // Phase Timeline
            ...List.generate(phases.length, (index) {
              final phase = phases[index];
              final isCompleted = index < currentPhaseIndex;
              final isCurrent = index == currentPhaseIndex;
              final isUpcoming = index > currentPhaseIndex;

              return _PhaseTimelineItem(
                phase: phase,
                isCompleted: isCompleted,
                isCurrent: isCurrent,
                isUpcoming: isUpcoming,
                isLast: index == phases.length - 1,
                onTap: () => onPhaseTap?.call(phase.id),
                showDetails: showDetails,
                progress: _getPhaseProgress(phase.id),
              ).animate().fadeIn(
                duration: 300.ms,
                delay: (index * 100).ms,
              ).slideX(
                begin: -0.1,
                duration: 300.ms,
                delay: (index * 100).ms,
              );
            }),

            // Harvest Information
            if (field.estimatedHarvestDate != null)
              Container(
                margin: const EdgeInsets.only(top: 20),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      AppTheme.accentColor.withOpacity(0.1),
                      AppTheme.accentColor.withOpacity(0.05),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: AppTheme.accentColor.withOpacity(0.3),
                    width: 1,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.agriculture,
                      color: AppTheme.accentColor,
                      size: 20,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Jangkaan Tuaian',
                            style: Theme.of(context).textTheme.labelLarge?.copyWith(
                              fontWeight: FontWeight.w600,
                              color: AppTheme.accentColor,
                            ),
                          ),
                          Text(
                            '${field.estimatedHarvestDate!.day}/${field.estimatedHarvestDate!.month}/${field.estimatedHarvestDate!.year}',
                            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: AppTheme.textPrimaryColor.withOpacity(0.8),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (field.estimatedHarvestDate != null)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: _getHarvestStatusColor(field).withOpacity(0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          field.harvestStatus,
                          style: TextStyle(
                            color: _getHarvestStatusColor(field),
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  List<_PhaseInfo> _getPhases() {
    return [
      _PhaseInfo(
        id: 'penyediaan_tanah',
        name: 'Penyediaan Tanah',
        icon: Icons.agriculture,
        color: const Color(0xFF8B4513), // Brown
      ),
      _PhaseInfo(
        id: 'penanaman',
        name: 'Penanaman',
        icon: Icons.grass,
        color: const Color(0xFF228B22), // Forest Green
      ),
      _PhaseInfo(
        id: 'pertumbuhan',
        name: 'Pertumbuhan',
        icon: Icons.eco,
        color: const Color(0xFF32CD32), // Lime Green
      ),
      _PhaseInfo(
        id: 'pembajaan_dan_penjagaan',
        name: 'Pembajaan & Penjagaan',
        icon: Icons.local_florist,
        color: const Color(0xFFFF8C00), // Dark Orange
      ),
      _PhaseInfo(
        id: 'persediaan_tuaian',
        name: 'Persediaan Tuaian',
        icon: Icons.calendar_today,
        color: const Color(0xFFFFD700), // Gold
      ),
      _PhaseInfo(
        id: 'siap_dituai',
        name: 'Siap Dituai',
        icon: Icons.inventory_2,
        color: const Color(0xFFFF6347), // Tomato
      ),
    ];
  }

  double _getPhaseProgress(String phaseId) {
    if (progressSummary?.phaseProgress[phaseId] != null) {
      return progressSummary!.phaseProgress[phaseId]!;
    }
    return 0.0;
  }

  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'on track':
        return AppTheme.successColor;
      case 'behind schedule':
        return AppTheme.errorColor;
      default:
        return Colors.grey;
    }
  }

  // Helper function to convert hex color string to Color
  Color _parseColor(String colorString) {
    if (colorString.startsWith('#')) {
      return Color(int.parse(colorString.substring(1), radix: 16) + 0xFF000000);
    }
    return Colors.grey;
  }

  Color _getHarvestStatusColor(Sawah field) {
    if (field.isHarvestOverdue) {
      return AppTheme.errorColor;
    } else if (field.isHarvestApproaching) {
      return AppTheme.warningColor;
    } else {
      return AppTheme.successColor;
    }
  }
}

/// Individual phase timeline item widget
class _PhaseTimelineItem extends StatelessWidget {
  final _PhaseInfo phase;
  final bool isCompleted;
  final bool isCurrent;
  final bool isUpcoming;
  final bool isLast;
  final VoidCallback? onTap;
  final bool showDetails;
  final double progress;

  const _PhaseTimelineItem({
    required this.phase,
    required this.isCompleted,
    required this.isCurrent,
    required this.isUpcoming,
    required this.isLast,
    this.onTap,
    required this.showDetails,
    required this.progress,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            // Phase indicator
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: _getPhaseColor().withOpacity(0.1),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: _getPhaseColor(),
                  width: isCurrent ? 3 : 2,
                ),
              ),
              child: Icon(
                _getPhaseIcon(),
                color: _getPhaseColor(),
                size: 20,
              ),
            ),

            const SizedBox(width: 16),

            // Phase information
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        phase.name,
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: isCurrent ? FontWeight.bold : FontWeight.w600,
                          color: _getTextColor(),
                        ),
                      ),
                      const SizedBox(width: 8),
                      if (showDetails && !isUpcoming)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: _getProgressColor().withOpacity(0.1),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            '${progress.round()}%',
                            style: TextStyle(
                              color: _getProgressColor(),
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                    ],
                  ),
                  if (showDetails)
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 6),
                        // Progress bar for current phase
                        if (isCurrent)
                          Container(
                            height: 4,
                            decoration: BoxDecoration(
                              color: Colors.grey.shade300,
                              borderRadius: BorderRadius.circular(2),
                            ),
                            child: FractionallySizedBox(
                              alignment: Alignment.centerLeft,
                              widthFactor: progress / 100,
                              child: Container(
                                decoration: BoxDecoration(
                                  color: _getProgressColor(),
                                  borderRadius: BorderRadius.circular(2),
                                ),
                              ),
                            ),
                          ),
                        // Status text
                        if (isCompleted)
                          Text(
                            'Selesai',
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: AppTheme.successColor,
                              fontWeight: FontWeight.w500,
                            ),
                          )
                        else if (isCurrent)
                          Text(
                            progress > 0 ? 'Dalam Proses' : 'Belum Dimulakan',
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: AppTheme.textPrimaryColor.withOpacity(0.7),
                            ),
                          )
                        else
                          Text(
                            'Akan Datang',
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: Colors.grey,
                            ),
                          ),
                      ],
                    ),
                ],
              ),
            ),

            // Status icon
            if (isCompleted)
              Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: AppTheme.successColor,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.check,
                  color: Colors.white,
                  size: 16,
                ),
              )
            else if (isCurrent)
              Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: _getPhaseColor(),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.play_arrow,
                  color: Colors.white,
                  size: 16,
                ),
              ),
          ],
        ),
      ),
    );
  }

  IconData _getPhaseIcon() {
    if (isCompleted) {
      return Icons.check_circle;
    } else if (isCurrent) {
      return Icons.play_circle;
    } else {
      return phase.icon;
    }
  }

  Color _getPhaseColor() {
    if (isCompleted) {
      return AppTheme.successColor;
    } else if (isCurrent) {
      return phase.color;
    } else {
      return Colors.grey.shade400;
    }
  }

  Color _getTextColor() {
    if (isCompleted || isCurrent) {
      return AppTheme.textPrimaryColor;
    } else {
      return Colors.grey.shade600;
    }
  }

  Color _getProgressColor() {
    if (progress >= 80) {
      return AppTheme.successColor;
    } else if (progress >= 50) {
      return AppTheme.accentColor;
    } else if (progress > 0) {
      return AppTheme.warningColor;
    } else {
      return Colors.grey;
    }
  }
}

/// Phase information model
class _PhaseInfo {
  final String id;
  final String name;
  final IconData icon;
  final Color color;

  const _PhaseInfo({
    required this.id,
    required this.name,
    required this.icon,
    required this.color,
  });
}

/// Compact timeline widget for cards
class CompactFieldTimeline extends StatelessWidget {
  final Sawah field;
  final VoidCallback? onTap;

  const CompactFieldTimeline({
    super.key,
    required this.field,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: Colors.grey.shade200,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: _parseColor(field.progressColor).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    Icons.timeline,
                    color: _parseColor(field.progressColor),
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        field.nama,
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        'Fasa: ${field.phaseDisplayName}',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  '${field.progressPercent.round()}%',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    color: _parseColor(field.progressColor),
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            // Compact progress bar
            Container(
              height: 6,
              decoration: BoxDecoration(
                color: Colors.grey.shade200,
                borderRadius: BorderRadius.circular(3),
              ),
              child: FractionallySizedBox(
                alignment: Alignment.centerLeft,
                widthFactor: field.progressPercent / 100,
                child: Container(
                  decoration: BoxDecoration(
                    color: _parseColor(field.progressColor),
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ),
            ),
            if (field.estimatedHarvestDate != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Row(
                  children: [
                    Icon(
                      Icons.agriculture,
                      size: 14,
                      color: Colors.grey.shade600,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'Jangkaan tuaian: ${field.estimatedHarvestDate!.day}/${field.estimatedHarvestDate!.month}/${field.estimatedHarvestDate!.year}',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}