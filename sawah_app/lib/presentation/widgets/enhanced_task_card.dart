import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:hugeicons/hugeicons.dart';
import '../../../domain/entities/enhanced_field_task_entity.dart';
import '../../../core/theme/app_theme.dart';

/// Widget untuk menampilkan task card yang enhanced dengan progress tracking
class EnhancedTaskCard extends StatefulWidget {
  final EnhancedFieldTaskEntity task;
  final Function(EnhancedFieldTaskEntity)? onTaskTap;
  final Function(EnhancedFieldTaskEntity)? onCompleteTask;
  final Function(EnhancedFieldTaskEntity)? onStartTask;
  final bool showDependencies;
  final bool showProgress;

  const EnhancedTaskCard({
    super.key,
    required this.task,
    this.onTaskTap,
    this.onCompleteTask,
    this.onStartTask,
    this.showDependencies = true,
    this.showProgress = true,
  });

  @override
  State<EnhancedTaskCard> createState() => _EnhancedTaskCardState();
}

class _EnhancedTaskCardState extends State<EnhancedTaskCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _progressAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );

    _progressAnimation =
        Tween<double>(
          begin: 0.0,
          end: widget.task.completionPercentage / 100.0,
        ).animate(
          CurvedAnimation(
            parent: _animationController,
            curve: Curves.easeInOut,
          ),
        );

    _animationController.forward();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: widget.task.isHighPriority ? 4 : 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: widget.task.isHighPriority
              ? Color(
                  int.parse(
                    widget.task.priorityColor.replaceFirst('#', '0xFF'),
                  ),
                )
              : Colors.transparent,
          width: widget.task.isHighPriority ? 2 : 1,
        ),
      ),
      child: InkWell(
        onTap: widget.onTaskTap != null
            ? () => widget.onTaskTap!(widget.task)
            : null,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header with status and priority
              _buildTaskHeader(),

              const SizedBox(height: 12),

              // Task description
              if (widget.task.taskDescription?.isNotEmpty == true) ...[
                Text(
                  widget.task.taskDescription!,
                  style: TextStyle(
                    fontSize: 14,
                    color: AppTheme.textSecondaryColor,
                    height: 1.4,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 12),
              ],

              // Progress bar for multi-day tasks
              if (widget.showProgress && widget.task.estimatedDuration > 1) ...[
                _buildProgressBar(),
                const SizedBox(height: 12),
              ],

              // Dependencies visualization
              if (widget.showDependencies && widget.task.dependsOn != null) ...[
                _buildDependencies(),
                const SizedBox(height: 12),
              ],

              // Task details and actions
              _buildTaskDetails(),

              const SizedBox(height: 12),

              // Action buttons
              _buildActionButtons(),
            ],
          ),
        ),
      ),
    ).animate().fadeIn(duration: 600.ms).slideY(begin: 0.2, end: 0);
  }

  Widget _buildTaskHeader() {
    return Row(
      children: [
        // Status indicator
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Color(
              int.parse(widget.task.status.color.replaceFirst('#', '0xFF')),
            ).withValues(alpha: 0.1),
            border: Border.all(
              color: Color(
                int.parse(widget.task.status.color.replaceFirst('#', '0xFF')),
              ),
              width: 2,
            ),
          ),
          child: Center(
            child: HugeIcon(
              icon: _getStatusIcon(),
              color: Color(
                int.parse(widget.task.status.color.replaceFirst('#', '0xFF')),
              ),
              size: 24,
            ),
          ),
        ),

        const SizedBox(width: 12),

        // Task title and status
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      widget.task.taskName,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.textPrimaryColor,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (widget.task.isHighPriority)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Color(
                          int.parse(
                            widget.task.priorityColor.replaceFirst('#', '0xFF'),
                          ),
                        ).withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        widget.task.priorityText,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: Color(
                            int.parse(
                              widget.task.priorityColor.replaceFirst(
                                '#',
                                '0xFF',
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                widget.task.status.displayName,
                style: TextStyle(
                  fontSize: 13,
                  color: Color(
                    int.parse(
                      widget.task.status.color.replaceFirst('#', '0xFF'),
                    ),
                  ),
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),

        // Due date indicator
        if (widget.task.dueDate != null)
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              HugeIcon(
                icon: widget.task.isOverdue
                    ? HugeIcons.strokeRoundedAlertCircle
                    : HugeIcons.strokeRoundedCalendar03,
                color: widget.task.isOverdue
                    ? AppTheme.errorColor
                    : AppTheme.textSecondaryColor,
                size: 16,
              ),
              const SizedBox(height: 2),
              Text(
                widget.task.dueStatusText,
                style: TextStyle(
                  fontSize: 11,
                  color: widget.task.isOverdue
                      ? AppTheme.errorColor
                      : AppTheme.textSecondaryColor,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
      ],
    );
  }

  Widget _buildProgressBar() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              'Progress',
              style: TextStyle(
                fontSize: 12,
                color: AppTheme.textSecondaryColor,
                fontWeight: FontWeight.w500,
              ),
            ),
            const Spacer(),
            Text(
              '${widget.task.completionPercentage.toInt()}%',
              style: TextStyle(
                fontSize: 12,
                color: AppTheme.textSecondaryColor,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Container(
          height: 6,
          decoration: BoxDecoration(
            color: AppTheme.borderColor.withValues(alpha: 0.3),
            borderRadius: BorderRadius.circular(3),
          ),
          child: AnimatedBuilder(
            animation: _progressAnimation,
            builder: (context, child) {
              return FractionallySizedBox(
                alignment: Alignment.centerLeft,
                widthFactor: _progressAnimation.value,
                child: Container(
                  decoration: BoxDecoration(
                    color: widget.task.completionPercentage >= 80
                        ? AppTheme.successColor
                        : widget.task.completionPercentage >= 50
                        ? AppTheme.accentColor
                        : AppTheme.warningColor,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildDependencies() {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: AppTheme.infoColor.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: AppTheme.infoColor.withValues(alpha: 0.2),
          width: 1,
        ),
      ),
      child: Row(
        children: [
          HugeIcon(
            icon: HugeIcons.strokeRoundedLink02,
            color: AppTheme.infoColor,
            size: 16,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Task ini bergantung kepada task sebelumnya',
              style: TextStyle(
                fontSize: 12,
                color: AppTheme.infoColor,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTaskDetails() {
    return Row(
      children: [
        // Duration
        if (widget.task.estimatedDuration > 0)
          _buildDetailChip(
            HugeIcons.strokeRoundedClock01,
            widget.task.durationText,
            AppTheme.textSecondaryColor,
          ),

        if (widget.task.estimatedDuration > 0) const SizedBox(width: 8),

        // Quality rating if completed
        if (widget.task.hasQualityRating)
          _buildDetailChip(
            HugeIcons.strokeRoundedStar,
            widget.task.qualityRatingText,
            Color(
              int.parse(
                widget.task.qualityRatingColor.replaceFirst('#', '0xFF'),
              ),
            ),
          ),

        if (widget.task.hasQualityRating) const SizedBox(width: 8),

        // Photo evidence
        if (widget.task.hasPhotoEvidence)
          _buildDetailChip(
            HugeIcons.strokeRoundedImage01,
            '${widget.task.photoEvidence.length} foto',
            AppTheme.successColor,
          ),

        if (widget.task.hasPhotoEvidence) const SizedBox(width: 8),

        // Location data
        if (widget.task.hasLocationData)
          _buildDetailChip(
            HugeIcons.strokeRoundedLocation01,
            'Lokasi',
            AppTheme.accentColor,
          ),
      ],
    );
  }

  Widget _buildDetailChip(IconData icon, String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              color: color,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButtons() {
    return Row(
      children: [
        // Start task button
        if (widget.task.status == TaskStatus.pending && widget.task.canStart)
          Expanded(
            child: ElevatedButton.icon(
              onPressed: widget.onStartTask != null
                  ? () => widget.onStartTask!(widget.task)
                  : null,
              icon: HugeIcon(
                icon: HugeIcons.strokeRoundedPlay,
                color: Colors.white,
                size: 16,
              ),
              label: const Text(
                'Mula',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.accentColor,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 8),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
          ),

        if (widget.task.status == TaskStatus.pending && widget.task.canStart)
          const SizedBox(width: 8),

        // Complete task button
        if (widget.task.status == TaskStatus.inProgress)
          Expanded(
            child: ElevatedButton.icon(
              onPressed: widget.onCompleteTask != null
                  ? () => widget.onCompleteTask!(widget.task)
                  : null,
              icon: HugeIcon(
                icon: HugeIcons.strokeRoundedCheckmarkCircle02,
                color: Colors.white,
                size: 16,
              ),
              label: const Text(
                'Selesai',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.successColor,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 8),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
          ),

        // View details button
        Expanded(
          child: OutlinedButton.icon(
            onPressed: widget.onTaskTap != null
                ? () => widget.onTaskTap!(widget.task)
                : null,
            icon: HugeIcon(
              icon: HugeIcons.strokeRoundedEye,
              color: AppTheme.accentColor,
              size: 16,
            ),
            label: Text(
              'Lihat',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: AppTheme.accentColor,
              ),
            ),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 8),
              side: BorderSide(color: AppTheme.accentColor),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          ),
        ),
      ],
    );
  }

  HugeIconStroke _getStatusIcon() {
    switch (widget.task.status) {
      case TaskStatus.pending:
        return HugeIcons.strokeRoundedTime01;
      case TaskStatus.inProgress:
        return HugeIcons.strokeRoundedLoading01;
      case TaskStatus.completed:
        return HugeIcons.strokeRoundedCheckmarkCircle02;
      case TaskStatus.overdue:
        return HugeIcons.strokeRoundedAlertCircle;
      case TaskStatus.cancelled:
        return HugeIcons.strokeRoundedCancelCircle;
      case TaskStatus.onHold:
        return HugeIcons.strokeRoundedPause;
    }
  }
}
