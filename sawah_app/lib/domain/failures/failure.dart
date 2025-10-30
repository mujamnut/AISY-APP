import 'package:equatable/equatable.dart';

/// Base failure class for domain layer
/// Kelas asas untuk kegagalan dalam domain layer
abstract class Failure extends Equatable {
  final String message;
  final String? code;

  const Failure(this.message, {this.code});

  @override
  List<Object?> get props => [message, code];

  @override
  String toString() => 'Failure: $message';
}

/// Server failure
/// Kegagalan dari server/database
class ServerFailure extends Failure {
  const ServerFailure(String message, {String? code}) : super(message, code: code);
}

/// Network failure
/// Kegagalan jaringan/internet
class NetworkFailure extends Failure {
  const NetworkFailure(String message) : super(message);
}

/// Validation failure
/// Kegagalan validasi data
class ValidationFailure extends Failure {
  const ValidationFailure(String message) : super(message);
}

/// Not found failure
/// Data tidak ditemui
class NotFoundFailure extends Failure {
  const NotFoundFailure(String message) : super(message);
}

/// Permission failure
/// Tiada kebenaran akses
class PermissionFailure extends Failure {
  const PermissionFailure(String message) : super(message);
}

/// Cache failure
/// Kegagalan cache
class CacheFailure extends Failure {
  const CacheFailure(String message) : super(message);
}

/// Unexpected failure
/// Kegagalan tidak dijangka
class UnexpectedFailure extends Failure {
  const UnexpectedFailure(String message) : super(message);
}