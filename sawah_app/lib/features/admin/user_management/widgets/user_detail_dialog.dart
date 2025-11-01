import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:sawah_app/core/theme/app_theme.dart';
import 'package:sawah_app/domain/entities/user_entity.dart';
import '../providers/user_management_providers.dart';

/// User Detail Dialog
/// Shows detailed user information
class UserDetailDialog extends ConsumerWidget {
  final UserEntity user;
  final VoidCallback onUserUpdated;

  const UserDetailDialog({
    super.key,
    required this.user,
    required this.onUserUpdated,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userLandsAsync = ref.watch(userLandsProvider(user.id));

    return Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
      ),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 450),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Maklumat Pengguna',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textPrimaryColor,
                    ),
                  ),
                  IconButton(
                    icon: const HugeIcon(
                      icon: HugeIcons.strokeRoundedCancel01,
                      color: AppTheme.textSecondaryColor,
                      size: 24,
                    ),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // Avatar
              Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  color: _getRoleColor().withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Center(
                  child: Text(
                    user.initials,
                    style: TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                      color: _getRoleColor(),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Name
              Text(
                user.name,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textPrimaryColor,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),

              // Role Badge
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                decoration: BoxDecoration(
                  color: _getRoleColor().withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: _getRoleColor().withValues(alpha: 0.3),
                  ),
                ),
                child: Text(
                  _getRoleLabel(),
                  style: TextStyle(
                    fontSize: 14,
                    color: _getRoleColor(),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // Contact Information
              _buildInfoSection(
                title: 'Maklumat Hubungan',
                children: [
                  _buildInfoRow(
                    icon: HugeIcons.strokeRoundedMail01,
                    label: 'Email',
                    value: user.email,
                  ),
                  if (user.phone != null)
                    _buildInfoRow(
                      icon: HugeIcons.strokeRoundedCall,
                      label: 'Telefon',
                      value: user.phone!,
                    ),
                  _buildInfoRow(
                    icon: HugeIcons.strokeRoundedUserCircle,
                    label: 'ID Pengguna',
                    value: user.id,
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Lands (if any)
              userLandsAsync.when(
                data: (lands) => lands.isNotEmpty
                    ? _buildInfoSection(
                        title: 'Tanah Dimiliki',
                        children: [
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: lands.map((land) {
                              return Chip(
                                label: Text(land.name),
                                backgroundColor: AppTheme.primaryColor.withValues(alpha: 0.15),
                                side: BorderSide.none,
                              );
                            }).toList(),
                          ),
                        ],
                      )
                    : const SizedBox.shrink(),
                loading: () => const SizedBox.shrink(),
                error: (_, __) => const SizedBox.shrink(),
              ),
              const SizedBox(height: 24),

              // Action Buttons
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => _editUser(context),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        side: const BorderSide(color: AppTheme.accentColor),
                      ),
                      child: const Text(
                        'Edit',
                        style: TextStyle(
                          color: AppTheme.accentColor,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () => Navigator.of(context).pop(),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.accentColor,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text(
                        'Tutup',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInfoSection({
    required String title,
    required List<Widget> children,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: AppTheme.textSecondaryColor,
          ),
        ),
        const SizedBox(height: 12),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppTheme.backgroundColor,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: AppTheme.borderColor.withValues(alpha: 0.5),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: children,
          ),
        ),
      ],
    );
  }

  Widget _buildInfoRow({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          HugeIcon(
            icon: icon,
            color: AppTheme.textSecondaryColor,
            size: 20,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 12,
                    color: AppTheme.textSecondaryColor,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 14,
                    color: AppTheme.textPrimaryColor,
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

  Color _getRoleColor() {
    if (user.isAdmin) return const Color(0xFF9333EA); // Purple
    if (user.isStaff) return const Color(0xFF3B82F6); // Blue
    return AppTheme.primaryColor; // Green for client
  }

  String _getRoleLabel() {
    if (user.isAdmin) return 'Admin';
    if (user.isStaff) return 'Staff';
    return 'Client';
  }

  // Edit User Functionality
  void _editUser(BuildContext context) {
    Navigator.of(context).pop();
    onUserUpdated();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Buka skrin edit pengguna'),
        backgroundColor: AppTheme.infoColor,
      ),
    );
  }
}

