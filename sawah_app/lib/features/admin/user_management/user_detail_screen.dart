import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:hugeicons/hugeicons.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/logger.dart';
import '../../../../domain/entities/user_entity.dart';
import '../../../../domain/entities/land_entity.dart';
import 'providers/user_management_providers.dart';
import 'widgets/edit_user_bottom_sheet.dart';
import 'widgets/delete_confirmation_bottom_sheet.dart';

/// User Detail Screen - Full screen view
/// Shows complete user information with edit and delete functionality
class UserDetailScreen extends ConsumerStatefulWidget {
  final UserEntity user;

  const UserDetailScreen({
    super.key,
    required this.user,
  });

  @override
  ConsumerState<UserDetailScreen> createState() => _UserDetailScreenState();
}

class _UserDetailScreenState extends ConsumerState<UserDetailScreen> {
  bool _isDeleting = false;

  @override
  Widget build(BuildContext context) {
    final userAsync = ref.watch(userByIdProvider(widget.user.id));
    final userLandsAsync = ref.watch(userLandsProvider(widget.user.id));
    final userManagementState = ref.watch(userManagementProvider);

    // Show error snackbar if there's a user management error
    userManagementState.when(
      data: (_) => null,
      loading: () => null,
      error: (error, stack) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _showErrorMessage(error.toString());
        });
      },
    );

    return userAsync.when(
      data: (currentUser) => _buildUserDetail(currentUser, userLandsAsync),
      loading: () => const Scaffold(
        backgroundColor: AppTheme.backgroundColor,
        body: Center(
          child: CircularProgressIndicator(
            valueColor: AlwaysStoppedAnimation(AppTheme.accentColor),
          ),
        ),
      ),
      error: (error, stack) => Scaffold(
        backgroundColor: AppTheme.backgroundColor,
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              HugeIcon(
                icon: HugeIcons.strokeRoundedAlertCircle,
                size: 64,
                color: AppTheme.errorColor.withValues(alpha: 0.5),
              ),
              const SizedBox(height: 16),
              Text(
                'Ralat memuatkan data',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.textPrimaryColor,
                ),
              ),
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 32),
                child: Text(
                  error.toString(),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    color: AppTheme.textSecondaryColor,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildUserDetail(UserEntity currentUser, AsyncValue<List<LandEntity>> userLandsAsync) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const HugeIcon(
            icon: HugeIcons.strokeRoundedArrowLeft01,
            color: AppTheme.textPrimaryColor,
            size: 28,
          ),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text(
          'Detail Pengguna',
          style: TextStyle(
            color: AppTheme.textPrimaryColor,
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          IconButton(
            icon: const HugeIcon(
              icon: HugeIcons.strokeRoundedEdit01,
              color: AppTheme.accentColor,
              size: 24,
            ),
            onPressed: () => _showEditBottomSheet(context, currentUser),
          ),
          IconButton(
            icon: const HugeIcon(
              icon: HugeIcons.strokeRoundedDelete01,
              color: AppTheme.errorColor,
              size: 24,
            ),
            onPressed: () => _showDeleteBottomSheet(context, currentUser),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Profile Section
            _buildProfileSection(currentUser).animate().fadeIn(duration: 300.ms),
            const SizedBox(height: 24),

            // Contact Information
            _buildContactSection(currentUser).animate().fadeIn(delay: 100.ms),
            const SizedBox(height: 24),

            // Role Information
            _buildRoleSection(currentUser).animate().fadeIn(delay: 200.ms),
            const SizedBox(height: 24),

            // Lands Information
            userLandsAsync.when(
              data: (lands) {
                Logger.info('Lands loaded successfully. Count: ${lands.length}');
                if (lands.isNotEmpty) {
                  Logger.info('First land: ${lands.first.name}');
                }
                // Always show the section, even if empty
                return _buildLandsSection(lands).animate().fadeIn(delay: 300.ms);
              },
              loading: () {
                Logger.info('Loading lands for user: ${currentUser.id}');
                return _buildLandsSection([]).animate().fadeIn(delay: 300.ms);
              },
              error: (error, stack) {
                Logger.error('Error loading lands: $error', error, stack);
                return _buildLandsSection([]).animate().fadeIn(delay: 300.ms);
              },
            ),

            // Account Status
            _buildAccountStatusSection(currentUser).animate().fadeIn(delay: 400.ms),
            const SizedBox(height: 32),

            // Action Buttons
            _buildActionButtons(currentUser).animate().fadeIn(delay: 500.ms),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  Widget _buildProfileSection(UserEntity user) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppTheme.cardColor,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          // Avatar
          Container(
            width: 100,
            height: 100,
            decoration: BoxDecoration(
              color: _getRoleColor(user).withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(25),
            ),
            child: Center(
              child: Text(
                user.initials,
                style: TextStyle(
                  fontSize: 40,
                  fontWeight: FontWeight.bold,
                  color: _getRoleColor(user),
                ),
              ),
            ),
          ),
          const SizedBox(height: 20),

          // Name
          Text(
            user.name,
            style: const TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.bold,
              color: AppTheme.textPrimaryColor,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 12),

          // Role Badge
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            decoration: BoxDecoration(
              color: _getRoleColor(user).withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: _getRoleColor(user).withValues(alpha: 0.3),
              ),
            ),
            child: Text(
              _getRoleLabel(user),
              style: TextStyle(
                fontSize: 16,
                color: _getRoleColor(user),
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContactSection(UserEntity user) {
    return _buildSection(
      title: 'Maklumat Hubungan',
      icon: HugeIcons.strokeRoundedContact,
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
    );
  }

  Widget _buildRoleSection(UserEntity user) {
    return _buildSection(
      title: 'Maklumat Peranan',
      icon: HugeIcons.strokeRoundedSecurityCheck,
      children: [
        _buildInfoRow(
          icon: HugeIcons.strokeRoundedUserCircle,
          label: 'Peranan',
          value: _getRoleLabel(user),
        ),
        _buildInfoRow(
          icon: HugeIcons.strokeRoundedCalendar01,
          label: 'Status',
          value: 'Aktif',
          valueColor: AppTheme.successColor,
        ),
        _buildInfoRow(
          icon: HugeIcons.strokeRoundedClock01,
          label: 'Ahli Sejak',
          value: _formatDate(user.createdAt),
        ),
      ],
    );
  }

  Widget _buildLandsSection(List<LandEntity>? lands) {
    return _buildSection(
      title: 'Tanah Dimiliki',
      icon: HugeIcons.strokeRoundedLocation01,
      children: lands == null
          ? [
              // Loading state
              Container(
                width: double.infinity,
                height: 120,
                decoration: BoxDecoration(
                  color: AppTheme.backgroundColor,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: AppTheme.borderColor.withValues(alpha: 0.3),
                  ),
                ),
                child: const Center(
                  child: CircularProgressIndicator(
                    valueColor: AlwaysStoppedAnimation(AppTheme.accentColor),
                  ),
                ),
              ),
            ]
          : lands.isEmpty
              ? [
                  // Empty state
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(32),
                    decoration: BoxDecoration(
                      color: AppTheme.backgroundColor,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: AppTheme.borderColor.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Column(
                      children: [
                        HugeIcon(
                          icon: HugeIcons.strokeRoundedLocation01,
                          size: 48,
                          color: AppTheme.textSecondaryColor.withValues(alpha: 0.5),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Tiada sawah didaftarkan',
                          style: TextStyle(
                            fontSize: 16,
                            color: AppTheme.textSecondaryColor,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Pengguna ini belum mempunyai sebarang sawah',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppTheme.textSecondaryColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                ]
              : [
                  // List of lands
                  ...lands.map((land) => _buildLandRow(land)),
                ],
    );
  }

  Widget _buildAccountStatusSection(UserEntity user) {
    return _buildSection(
      title: 'Status Akaun',
      icon: HugeIcons.strokeRoundedSecurityCheck,
      children: [
        _buildStatusRow(
          icon: HugeIcons.strokeRoundedUserCircle,
          label: 'Status Pengguna',
          isActive: true,
        ),
        _buildStatusRow(
          icon: HugeIcons.strokeRoundedMail01,
          label: 'Email Disahkan',
          isActive: true,
        ),
        if (user.createdAt != null)
          _buildInfoRow(
            icon: HugeIcons.strokeRoundedClock01,
            label: 'Log Masuk Terakhir',
            value: _formatDateTime(user.createdAt!),
          ),
      ],
    );
  }

  Widget _buildSection({
    required String title,
    required IconData icon,
    required List<Widget> children,
  }) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppTheme.cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppTheme.borderColor.withValues(alpha: 0.5),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Section Header
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppTheme.backgroundColor,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(16),
                topRight: Radius.circular(16),
              ),
              border: Border(
                bottom: BorderSide(
                  color: AppTheme.borderColor.withValues(alpha: 0.5),
                ),
              ),
            ),
            child: Row(
              children: [
                HugeIcon(
                  icon: icon,
                  color: AppTheme.accentColor,
                  size: 20,
                ),
                const SizedBox(width: 12),
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textPrimaryColor,
                  ),
                ),
              ],
            ),
          ),
          // Section Content
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: children,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow({
    required IconData icon,
    required String label,
    required String value,
    Color? valueColor,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppTheme.accentColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Center(
              child: HugeIcon(
                icon: icon,
                color: AppTheme.accentColor,
                size: 20,
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 12,
                    color: AppTheme.textSecondaryColor,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 15,
                    color: valueColor ?? AppTheme.textPrimaryColor,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLandRow(LandEntity land) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          color: AppTheme.cardColor,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: AppTheme.borderColor.withValues(alpha: 0.5),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header Row
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: _getLandStatusColor(land.status).withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Center(
                      child: HugeIcon(
                        icon: HugeIcons.strokeRoundedLocation01,
                        color: _getLandStatusColor(land.status),
                        size: 22,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          land.name,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.textPrimaryColor,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          land.location,
                          style: TextStyle(
                            fontSize: 13,
                            color: AppTheme.textSecondaryColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: _getLandStatusColor(land.status).withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: _getLandStatusColor(land.status).withValues(alpha: 0.3),
                      ),
                    ),
                    child: Text(
                      _getLandStatusLabel(land.status),
                      style: TextStyle(
                        fontSize: 11,
                        color: _getLandStatusColor(land.status),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Land Details Grid
              Row(
                children: [
                  Expanded(
                    child: _buildLandDetailItem(
                      icon: HugeIcons.strokeRoundedMaximize01,
                      label: 'Luas',
                      value: '${land.areaHectares} ha',
                    ),
                  ),
                  Expanded(
                    child: _buildLandDetailItem(
                      icon: HugeIcons.strokeRoundedUserCircle,
                      label: 'Status',
                      value: land.rentalStatus,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Additional Details Row
              Row(
                children: [
                  Expanded(
                    child: _buildLandDetailItem(
                      icon: HugeIcons.strokeRoundedPlant01,
                      label: 'Tanaman',
                      value: land.cropType ?? 'Tidak diketahui',
                    ),
                  ),
                  if (land.assignedStaffName != null)
                    Expanded(
                      child: _buildLandDetailItem(
                        icon: HugeIcons.strokeRoundedUserCircle,
                        label: 'Staf',
                        value: land.assignedStaffName!,
                      ),
                    ),
                ],
              ),

              // Rental Info (if rented)
              if (land.isRented) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppTheme.backgroundColor,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: AppTheme.borderColor.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Row(
                    children: [
                      HugeIcon(
                        icon: HugeIcons.strokeRoundedHome01,
                        color: AppTheme.accentColor,
                        size: 16,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Disewakan kepada: ${land.tenant ?? "Tidak diketahui"}',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppTheme.textSecondaryColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLandDetailItem({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            HugeIcon(
              icon: icon,
              color: AppTheme.textSecondaryColor,
              size: 14,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                color: AppTheme.textSecondaryColor,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            fontSize: 13,
            color: AppTheme.textPrimaryColor,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  Color _getLandStatusColor(String? status) {
    switch (status?.toLowerCase()) {
      case 'active':
        return AppTheme.successColor;
      case 'inactive':
        return AppTheme.errorColor;
      case 'maintenance':
        return const Color(0xFFF59E0B); // Amber
      default:
        return AppTheme.accentColor;
    }
  }

  String _getLandStatusLabel(String? status) {
    switch (status?.toLowerCase()) {
      case 'active':
        return 'Aktif';
      case 'inactive':
        return 'Tidak Aktif';
      case 'maintenance':
        return 'Penyelenggaraan';
      default:
        return 'Aktif';
    }
  }

  Widget _buildStatusRow({
    required IconData icon,
    required String label,
    required bool isActive,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: (isActive ? AppTheme.successColor : AppTheme.errorColor).withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Center(
              child: HugeIcon(
                icon: icon,
                color: isActive ? AppTheme.successColor : AppTheme.errorColor,
                size: 20,
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 12,
                    color: AppTheme.textSecondaryColor,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  isActive ? 'Aktif' : 'Tidak Aktif',
                  style: TextStyle(
                    fontSize: 15,
                    color: isActive ? AppTheme.successColor : AppTheme.errorColor,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButtons(UserEntity user) {
    return Column(
      children: [
        // Edit Button
        SizedBox(
          width: double.infinity,
          height: 50,
          child: ElevatedButton.icon(
            onPressed: () => _showEditBottomSheet(context, user),
            icon: const HugeIcon(
              icon: HugeIcons.strokeRoundedEdit01,
              color: Colors.white,
              size: 20,
            ),
            label: const Text(
              'Edit Pengguna',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.accentColor,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),

        // Delete Button
        SizedBox(
          width: double.infinity,
          height: 50,
          child: OutlinedButton.icon(
            onPressed: _isDeleting ? null : () => _showDeleteBottomSheet(context, user),
            icon: _isDeleting
                ? SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation(AppTheme.errorColor),
                    ),
                  )
                : const HugeIcon(
                    icon: HugeIcons.strokeRoundedDelete01,
                    color: AppTheme.errorColor,
                    size: 20,
                  ),
            label: Text(
              _isDeleting ? 'Memadam...' : 'Padam Pengguna',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: _isDeleting ? AppTheme.textSecondaryColor : AppTheme.errorColor,
              ),
            ),
            style: OutlinedButton.styleFrom(
              side: BorderSide(
                color: _isDeleting ? AppTheme.borderColor : AppTheme.errorColor,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
        ),
      ],
    );
  }

  void _showEditBottomSheet(BuildContext context, UserEntity user) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (bottomSheetContext) => EditUserBottomSheet(
        user: user,
        onUserUpdated: () {
          Navigator.of(bottomSheetContext).pop(); // Close bottom sheet only
          // Invalidate user provider to refresh data
          ref.invalidate(userByIdProvider(user.id));
          _showSuccessMessage('Pengguna berjaya dikemaskini');
        },
      ),
    );
  }

  void _showDeleteBottomSheet(BuildContext context, UserEntity user) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (bottomSheetContext) => DeleteConfirmationBottomSheet(
        userName: user.name,
        onConfirm: () async {
          Navigator.of(bottomSheetContext).pop(); // Close bottom sheet
          await _deleteUser(user.id);
        },
      ),
    );
  }

  Future<void> _deleteUser(String userId) async {
    setState(() {
      _isDeleting = true;
    });

    try {
      // Use provider to delete user
      final success = await ref.read(userManagementProvider.notifier).deleteUser(userId);

      if (success && mounted) {
        // Invalidate all users list provider to refresh user list
        ref.invalidate(allUsersListProvider);
        Navigator.of(context).pop(); // Go back to user list
        _showSuccessMessage('Pengguna berjaya dipadam');
      } else if (mounted) {
        _showErrorMessage('Gagal memadam pengguna');
      }
    } catch (e) {
      if (mounted) {
        _showErrorMessage('Ralat: ${e.toString()}');
      }
    } finally {
      if (mounted) {
        setState(() {
          _isDeleting = false;
        });
      }
    }
  }

  void _showSuccessMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: AppTheme.successColor,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    );
  }

  void _showErrorMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: AppTheme.errorColor,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    );
  }

  Color _getRoleColor(UserEntity user) {
    if (user.isAdmin) return const Color(0xFF9333EA); // Purple
    if (user.isStaff) return const Color(0xFF3B82F6); // Blue
    return AppTheme.primaryColor; // Green for client
  }

  String _getRoleLabel(UserEntity user) {
    if (user.isAdmin) return 'Admin';
    if (user.isStaff) return 'Staff';
    return 'Client';
  }

  String _formatDate(DateTime? date) {
    if (date == null) return 'Tidak diketahui';
    return '${date.day}/${date.month}/${date.year}';
  }

  String _formatDateTime(DateTime dateTime) {
    return '${dateTime.day}/${dateTime.month}/${dateTime.year} ${dateTime.hour}:${dateTime.minute.toString().padLeft(2, '0')}';
  }
}