import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Admin navigation provider
/// Controls which tab is currently active in AdminMainScreen
final adminNavigationProvider = StateProvider<int>((ref) => 0);
