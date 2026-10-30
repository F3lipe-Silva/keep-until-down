import 'package:appwrite/appwrite.dart';

String friendlyAuthError(AppwriteException error) {
  if (error.type == 'user_invalid_credentials') {
    return 'E-mail ou senha incorretos.';
  }
  if (error.type == 'user_already_exists') {
    return 'Já existe uma conta com esse e-mail. Use Entrar na conta.';
  }
  if (error.code == 429) {
    return 'Muitas tentativas. Aguarde um pouco e tente novamente.';
  }
  if (error.type == 'user_session_already_exists') {
    return 'Já existe uma sessão neste aparelho. Saia da conta antes de entrar novamente.';
  }
  final message = error.message?.trim();
  final detail = [
    if (error.type?.isNotEmpty == true) error.type!,
    if (error.code != null) 'HTTP ${error.code}',
  ].join(', ');
  return '${message?.isNotEmpty == true ? message! : 'Não foi possível acessar a conta agora.'}'
      '${detail.isEmpty ? '' : ' ($detail)'}';
}
