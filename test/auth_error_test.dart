import 'package:appwrite/appwrite.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:keepuntildown/services/auth_error.dart';

void main() {
  test('only invalid credentials are reported as an incorrect password', () {
    expect(
      friendlyAuthError(
        AppwriteException(
          'Invalid credentials',
          401,
          'user_invalid_credentials',
        ),
      ),
      'E-mail ou senha incorretos.',
    );
    final scopeError = friendlyAuthError(
      AppwriteException(
        'User (role: guests) missing scopes (["account"])',
        401,
        'general_unauthorized_scope',
      ),
    );
    expect(scopeError, contains('general_unauthorized_scope'));
    expect(scopeError, contains('HTTP 401'));
    expect(scopeError, isNot(contains('senha incorretos')));
  });

  test('registration and session failures preserve their explanation', () {
    for (final type in [
      'account_session_unavailable',
      'account_registration_login_failed',
    ]) {
      expect(
        friendlyAuthError(AppwriteException('Etapa que falhou', 401, type)),
        contains('Etapa que falhou'),
      );
    }
  });

  test('known failures and empty messages remain actionable', () {
    expect(
      friendlyAuthError(AppwriteException('', 409, 'user_already_exists')),
      contains('Use Entrar na conta'),
    );
    expect(
      friendlyAuthError(
        AppwriteException('', 401, 'user_session_already_exists'),
      ),
      contains('Já existe uma sessão'),
    );
    expect(friendlyAuthError(AppwriteException('', 429)), contains('Aguarde'));
    expect(
      friendlyAuthError(AppwriteException()),
      'Não foi possível acessar a conta agora.',
    );
    expect(
      friendlyAuthError(
        AppwriteException('Project missing', 404, 'project_not_found'),
      ),
      contains('project_not_found'),
    );
  });
}
