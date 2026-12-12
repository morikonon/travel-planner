import 'package:flutter/material.dart';

import '../api/api_exception.dart';
import '../routes.dart';
import '../storage/secure_store.dart';

class ErrorView extends StatelessWidget {
  const ErrorView({super.key, required this.error, required this.onRetry});

  final ApiException error;
  final VoidCallback onRetry;

  // Без default: новый подкласс ApiException ломает компиляцию здесь, а не у пользователя.
  static String messageFor(ApiException e) => switch (e) {
    NoConnectionException() => 'Offline: no connection and nothing saved yet.',
    ServerException(:final status) => 'Server error ($status). Try again.',
    NotFoundException() => 'This item no longer exists. Go back to the list.',
    UnauthorizedException() => 'Your session expired. Please sign in again.',
    ClientErrorException(:final status) => 'Request rejected ($status).',
    BadResponseException() => 'Unexpected response from the server.',
  };

  // 401: токен больше не действует — стираем его и уходим на логин (F3, F10).
  // Весь стек убираем, чтобы "назад" не вернул на экран без доступа.
  static Future<void> signInAgain(BuildContext context) async {
    await const SecureStore().clear();
    if (!context.mounted) return;
    await Navigator.pushNamedAndRemoveUntil(
      context,
      Routes.login,
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    // действие зависит от причины: 401 → логин, 404 → назад, остальное → повтор
    final (label, action) = switch (error) {
      UnauthorizedException() => ('Sign in', () => signInAgain(context)),
      NotFoundException() when Navigator.canPop(context) => (
        'Go back',
        () => Navigator.pop(context),
      ),
      _ => ('Retry', onRetry),
    };
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off, size: 48),
            const SizedBox(height: 12),
            Text(messageFor(error), textAlign: TextAlign.center),
            const SizedBox(height: 12),
            FilledButton(onPressed: action, child: Text(label)),
          ],
        ),
      ),
    );
  }
}
