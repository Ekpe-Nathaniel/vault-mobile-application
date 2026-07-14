import 'package:equatable/equatable.dart';

abstract class Failure extends Equatable {
  final String message;
  const Failure({required this.message});

  @override
  List<Object> get props => [message];
}

class NetworkFailure extends Failure {
  const NetworkFailure({super.message = 'No internet connection'});
}

class AuthFailure extends Failure {
  final int? statusCode;
  const AuthFailure({super.message = 'Authentication failed', this.statusCode});

  @override
  List<Object> get props => [message, statusCode ?? 0];
}

class ServerFailure extends Failure {
  final int? statusCode;
  const ServerFailure({super.message = 'Server error occurred', this.statusCode});

  @override
  List<Object> get props => [message, statusCode ?? 0];
}

class ValidationFailure extends Failure {
  const ValidationFailure({required super.message});
}

class CacheFailure extends Failure {
  const CacheFailure({super.message = 'Failed to read from cache'});
}
