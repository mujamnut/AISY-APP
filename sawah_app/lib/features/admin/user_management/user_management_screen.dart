import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:sawah_app/core/theme/app_theme.dart';
import 'package:sawah_app/domain/entities/user_entity.dart';
import 'providers/user_management_providers.dart';
import 'widgets/user_card.dart';
import 'widgets/add_user_dialog.dart';
import 'widgets/user_actions_bottom_sheet.dart';
import 'widgets/edit_user_bottom_sheet.dart';
import 'widgets/delete_confirmation_bottom_sheet.dart';
import 'user_detail_screen.dart';

/// User Management Screen - Clean Architecture
/// Uses Riverpod for state management
class UserManagementScreen extends ConsumerWidget {
  const UserManagementScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filteredUsers = ref.watch(filteredUsersProvider);

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text(
          'Pengguna',
          style: TextStyle(
            color: AppTheme.textPrimaryColor,
            fontWeight: FontWeight.bold,
          ),
        ),
        automaticallyImplyLeading: false,
      ),
      body: Column(
        children: [
          _buildSearchAndFilters(ref),
          Expanded(
            child: filteredUsers.when(
              data: (users) => _buildUserList(context, ref, users),
              loading: () => const Center(
                child: CircularProgressIndicator(
                  valueColor: AlwaysStoppedAnimation(AppTheme.accentColor),
                ),
              ),
              error: (error, stack) => _buildErrorState(error.toString()),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddUserDialog(context, ref),
        backgroundColor: AppTheme.accentColor,
        child: const HugeIcon(
          icon: HugeIcons.strokeRoundedUserAdd01,
          color: Colors.white,
          size: 24,
        ),
      ),
    );
  }

  Widget _buildSearchAndFilters(WidgetRef ref) {
    final searchQuery = ref.watch(userSearchQueryProvider);
    final selectedRole = ref.watch(userRoleFilterProvider);

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Column(
        children: [
          // Search Bar
          TextField(
            onChanged: (value) => ref.read(userSearchQueryProvider.notifier).state = value,
            decoration: InputDecoration(
              hintText: 'Cari nama, email atau ID',
              hintStyle: TextStyle(color: AppTheme.textSecondaryColor),
              prefixIcon: const HugeIcon(
                icon: HugeIcons.strokeRoundedSearch01,
                color: AppTheme.textSecondaryColor,
                size: 20,
              ),
              suffixIcon: searchQuery.isNotEmpty
                  ? IconButton(
                      icon: const HugeIcon(
                        icon: HugeIcons.strokeRoundedCancel01,
                        color: AppTheme.textSecondaryColor,
                        size: 20,
                      ),
                      onPressed: () => ref.read(userSearchQueryProvider.notifier).state = '',
                    )
                  : null,
              filled: true,
              fillColor: AppTheme.cardColor,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: AppTheme.borderColor.withValues(alpha: 0.5)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: AppTheme.borderColor.withValues(alpha: 0.5)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: AppTheme.accentColor, width: 2),
              ),
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            ),
          ).animate().fadeIn(duration: 300.ms),
          const SizedBox(height: 16),

          // Role Filters
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: ['All Roles', 'Admins', 'Staff', 'Clients'].map((role) {
                final isSelected = selectedRole == role;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: FilterChip(
                    label: Text(role),
                    selected: isSelected,
                    onSelected: (selected) {
                      ref.read(userRoleFilterProvider.notifier).state = role;
                    },
                    backgroundColor: AppTheme.cardColor,
                    selectedColor: AppTheme.accentColor.withValues(alpha: 0.15),
                    checkmarkColor: AppTheme.accentColor,
                    side: BorderSide(
                      color: isSelected
                          ? AppTheme.accentColor
                          : AppTheme.borderColor.withValues(alpha: 0.5),
                    ),
                    labelStyle: TextStyle(
                      color: isSelected ? AppTheme.accentColor : AppTheme.textSecondaryColor,
                      fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                    ),
                  ),
                );
              }).toList(),
            ),
          ).animate().fadeIn(delay: 100.ms),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  Widget _buildUserList(BuildContext context, WidgetRef ref, List<UserEntity> users) {
    if (users.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            HugeIcon(
              icon: HugeIcons.strokeRoundedUserMultiple,
              size: 64,
              color: AppTheme.textSecondaryColor.withValues(alpha: 0.5),
            ),
            const SizedBox(height: 16),
            Text(
              'Tiada pengguna dijumpai',
              style: TextStyle(
                fontSize: 18,
                color: AppTheme.textSecondaryColor,
              ),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 88),
      itemCount: users.length,
      itemBuilder: (context, index) {
        return UserCard(
          user: users[index],
          onTap: () => _showUserDetail(context, ref, users[index]),
          onShowActions: () => _showUserActions(context, ref, users[index]),
        ).animate().fadeIn(delay: (50 * index).ms).slideY(begin: 0.1, end: 0);
      },
    );
  }

  Widget _buildErrorState(String error) {
    return Center(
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
              error,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                color: AppTheme.textSecondaryColor,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showAddUserDialog(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (ctx) => AddUserDialog(
        onUserAdded: () {
          // Refresh user list
          ref.invalidate(allUsersListProvider);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text('Pengguna berjaya ditambah'),
              backgroundColor: AppTheme.successColor,
            ),
          );
        },
      ),
    );
  }

  void _showUserDetail(BuildContext context, WidgetRef ref, UserEntity user) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => UserDetailScreen(user: user),
      ),
    );
  }

  void _showUserActions(BuildContext context, WidgetRef ref, UserEntity user) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => UserActionsBottomSheet(
        user: user,
        onViewDetails: () => _showUserDetail(context, ref, user),
        onEdit: () => _showEditUserDialog(context, ref, user),
        onDelete: () => _showDeleteUserDialog(context, ref, user),
      ),
    );
  }

  void _showEditUserDialog(BuildContext context, WidgetRef ref, UserEntity user) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => EditUserBottomSheet(
        user: user,
        onUserUpdated: () {
          Navigator.of(ctx).pop(); // Close bottom sheet
          ref.invalidate(allUsersListProvider); // Refresh user list
          _showSuccessMessage(context, 'Pengguna berjaya dikemaskini');
        },
      ),
    );
  }

  void _showDeleteUserDialog(BuildContext context, WidgetRef ref, UserEntity user) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => DeleteConfirmationBottomSheet(
        userName: user.name,
        onConfirm: () async {
          Navigator.of(ctx).pop(); // Close bottom sheet
          final success = await ref.read(userManagementProvider.notifier).deleteUser(user.id);

          if (success && context.mounted) {
            ref.invalidate(allUsersListProvider); // Refresh user list
            _showSuccessMessage(context, 'Pengguna berjaya dipadam');
          } else if (context.mounted) {
            _showErrorMessage(context, 'Gagal memadam pengguna');
          }
        },
      ),
    );
  }

  void _showSuccessMessage(BuildContext context, String message) {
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

  void _showErrorMessage(BuildContext context, String message) {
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
}
