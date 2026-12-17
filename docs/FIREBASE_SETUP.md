# Configurar o Firebase e o login com Google

Este guia liga as contas do FlipLearnAI. Sem ele, o app continua abrindo
normalmente em **modo demo** (cards só no celular) e o botão
"Continue with Google" mostra "Accounts are not available right now".

## 1. Criar o projeto no Firebase

1. Acesse https://console.firebase.google.com e crie o projeto
   `fliplearnai` (o Analytics pode ficar ligado).
2. Em **Authentication > Sign-in method**, ative **Google**.

## 2. Ligar o app ao Firebase (gera os arquivos de configuração)

No terminal, na pasta do projeto:

```bash
dart pub global activate flutterfire_cli
firebase login            # se ainda não tiver o Firebase CLI: npm i -g firebase-tools
flutterfire configure --project=<id-do-projeto> \
  --platforms=android,ios \
  --android-package-name=ai.fliplearn.fliplearnai
```

O comando cria `android/app/google-services.json`,
`ios/Runner/GoogleService-Info.plist` e `lib/firebase_options.dart`, e
adiciona o plugin `com.google.gms.google-services` no Gradle.

> O app inicia o Firebase com `Firebase.initializeApp()`, que lê os
> arquivos nativos. Não precisa importar `firebase_options.dart`.

Os flavors `dev` e `stg` usam outro applicationId
(`ai.fliplearn.fliplearnai.dev`, `.stg`). Se for testar com eles, adicione
esses apps Android no mesmo projeto Firebase ou rode o flavor de produção.

## 3. Android: cadastrar a impressão digital SHA-1

O login com Google no Android só funciona com o SHA-1 cadastrado.

```bash
cd android
./gradlew signingReport
```

Copie o **SHA-1** e o **SHA-256** de `debug` e de `release`
(o `upload-keystore.jks`) e cole em
**Configurações do projeto > Seus apps > Android > Adicionar impressão digital**.

Depois de publicar na Play Store, adicione também o SHA-1 da
**Chave de assinatura do app** (Play Console > Configuração >
Integridade do app). Sem isso, o login funciona no seu celular mas falha
para quem baixou da loja.

Depois de adicionar as impressões, rode `flutterfire configure` de novo
(ou baixe o `google-services.json` atualizado).

## 4. iOS: URL de retorno do Google

No `ios/Runner/Info.plist`, adicione o `REVERSED_CLIENT_ID` que está no
`GoogleService-Info.plist`:

```xml
<key>CFBundleURLTypes</key>
<array>
  <dict>
    <key>CFBundleTypeRole</key>
    <string>Editor</string>
    <key>CFBundleURLSchemes</key>
    <array>
      <string>com.googleusercontent.apps.XXXXXXXX</string>
    </array>
  </dict>
</array>
```

O iOS mínimo subiu para 15.0, exigido pelo Firebase.
A Apple pede **Sign in with Apple** quando o app oferece login com Google;
isso entra antes de publicar na App Store.

## 5. Rodar

```bash
flutter pub get
dart run build_runner build --delete-conflicting-outputs
flutter run
```

Toque no ícone de conta no topo da tela inicial ou no aviso de modo demo.

## O que já está pronto nesta etapa

- Modo demo sem cadastro, igual ao app de hoje, com um aviso convidando a
  criar conta.
- Tela **Account**: entrar com Google, ver nome e e-mail, sair e
  **apagar a conta** (a Google Play exige essa opção em apps com cadastro).
- Se o Firebase não estiver configurado, o app não quebra.

## Próximas etapas

1. Produto `premium_vitalicio` na Play Console e compra pelo RevenueCat.
2. Firestore com regra: só grava em `users/{uid}/flashcards` quem tem
   `premium = true`.
3. Sincronizar os cards do Hive com o Firestore.
4. Link na web para pedir exclusão da conta (também exigido pela Google
   Play) e política de privacidade atualizada.
