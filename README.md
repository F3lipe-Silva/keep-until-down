# Stride Pro

Aplicativo Flutter para acompanhar treinos de academia, corrida e cardio, rotina semanal, alimentação, histórico e perfil.

## Executar

Requisitos: Flutter com Dart compatível com o SDK indicado em `pubspec.yaml`.

```bash
flutter pub get
flutter run
```

Para executar no navegador: `flutter run -d chrome`. Para gerar a versão Web: `flutter build web`.

## Endpoint Appwrite

Web, Android e desktop usam `https://api.nozdog.xyz/v1` por padrão, com validação
normal do certificado HTTPS. O projeto e o banco existentes são mantidos; o IP
da rede local não é necessário para acessar a API. A configuração fica em
`lib/services/appwrite_service.dart`.

Para apontar uma compilação para outra instância, use
`--dart-define=APPWRITE_ENDPOINT=https://outro-servidor/v1` e, se necessário,
`--dart-define=APPWRITE_PROJECT_ID=...`. `APPWRITE_SELF_SIGNED` é desativado por
padrão. Builds anteriores precisam ser recompilados para usar o novo endereço;
uma sessão associada ao IP anterior pode exigir login novamente no domínio.

## Armazenamento local

A versão atual abre diretamente no aplicativo e **não solicita conta, banco de dados ou conexão com o Appwrite**. Treinos, fichas, alimentação, rotinas, metas e perfil são gravados no dispositivo usando `LocalStorageService`.

- Android e desktop: arquivo `keep_until_down_local.json` no diretório de suporte da aplicação, com recuperação a partir de uma cópia `.bak` quando necessário.
- Web: `localStorage` do navegador, com cópia na chave `keep_until_down_local.json.bak`.
- Os escopos existentes (`guest` e `user:<id>`) são mantidos. O aplicativo continua usando o último escopo ativo para preservar registros criados anteriormente com uma conta.
- A troca de dispositivo, a limpeza dos dados do aplicativo ou a limpeza dos dados do site no navegador **não transfere nem preserva os registros automaticamente**. Faça cópia dos arquivos locais antes de desinstalar ou limpar dados. O armazenamento Web tem limites de capacidade.

O código antigo de autenticação/sincronização foi mantido no repositório para uma eventual reativação, mas não é chamado pelo fluxo atual do aplicativo.

## Limitações offline

As demonstrações dos exercícios que dependiam do armazenamento remoto não estão disponíveis. A tela exibe o nome de cada exercício e um ícone local. GPS e recursos do aparelho dependem das permissões e capacidades da plataforma.

## Verificações

```bash
flutter analyze
flutter test
flutter build web
```

Os testes de integração com o Appwrite são ignorados por padrão e exigem um servidor externo; não são necessários para usar o aplicativo localmente.
