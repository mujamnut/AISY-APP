import 'package:flutter/material.dart';
import '../../../services/supabase_service.dart';
import '../../../services/repositories.dart';
import '../../../models/user.dart';

class ProfileController extends ChangeNotifier {
  bool _isLoading = true;
  String? _error;
  AppUser? _userProfile;

  bool get isLoading => _isLoading;
  String? get error => _error;
  AppUser? get userProfile => _userProfile;

  final UserRepository _userRepository = UserRepository();

  Future<void> loadClientProfile() async {
    try {
      _isLoading = true;
      _error = null;
      notifyListeners();

      final currentUser = SupabaseService.currentUser;
      if (currentUser == null) {
        throw Exception('Pengguna tidak log masuk');
      }

      // Ambil profile dari database berdasarkan user ID
      final profile = await _userRepository.getByUserId(currentUser.id);
      
      if (profile == null) {
        throw Exception('Profile pengguna tidak dijumpai');
      }

      // Pastikan hanya client role yang boleh akses
      if (profile.role.toLowerCase() != 'client') {
        throw Exception('Akses ditolak: Bukan pengguna client');
      }

      _userProfile = profile;
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _error = e.toString();
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> updateProfile({
    required String name,
    String? phone,
  }) async {
    try {
      if (_userProfile == null) return;

      _isLoading = true;
      notifyListeners();

      final updatedProfile = AppUser(
        id: _userProfile!.id,
        name: name,
        email: _userProfile!.email,
        role: _userProfile!.role,
        phone: phone,
        createdAt: _userProfile!.createdAt,
        userId: _userProfile!.userId,
      );

      // Update di database
      await SupabaseService.client
          .from('users')
          .update(updatedProfile.toMap())
          .eq('id', _userProfile!.id);

      _userProfile = updatedProfile;
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _error = e.toString();
      _isLoading = false;
      notifyListeners();
    }
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }
}
