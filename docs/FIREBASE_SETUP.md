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

## 6. Premium (compra única) e cards na nuvem

O Premium libera salvar os cards no Firestore. A compra passa pela
cobrança da Google Play (aceita Pix no Brasil) e da App Store, com o
RevenueCat no meio.

### 6.1 Plano Blaze do Firebase

O RevenueCat precisa de uma Cloud Function, que só roda no plano
**Blaze** (pago por uso, com cota gratuita). Ative em
**Firebase > Uso e faturamento** e crie um **alerta de orçamento**
(por exemplo, US$ 5).

### 6.2 Firestore

1. Em **Firestore Database**, crie o banco (modo produção, região
   `southamerica-east1`).
2. Em **Regras**, cole o conteúdo de `firestore.rules` deste repositório e
   publique. Só quem tem Premium consegue gravar cards.

### 6.3 Produto na Google Play

1. Na Play Console, configure o **perfil de pagamentos** (conta bancária).
2. Em **Monetizar > Produtos > Produtos no app**, crie
   `premium_vitalicio` com o preço (sugestão: R$ 19,90) e ative.
3. A Play só mostra produtos para apps enviados ao menos para o
   **teste interno**; suba um AAB nessa faixa e adicione seu e-mail como
   testador de licença.

### 6.4 RevenueCat

1. Crie a conta em https://app.revenuecat.com e um projeto.
2. Adicione o app **Play Store** (package `ai.fliplearn.fliplearnai`) e
   conecte a conta de serviço da Play (o RevenueCat mostra o passo a passo).
3. Em **Product catalog**:
   - Products: importe `premium_vitalicio`.
   - Entitlements: crie `premium` e ligue o produto a ele.
   - Offerings: na oferta `default`, crie o pacote **Lifetime** com o
     produto.
4. Em **Project > Integrations > Firebase**, gere o shared secret e
   instale o kit de funções na pasta do projeto Firebase:

   ```bash
   firebase functions:kits:install \
     --package @revenuecat/firestore-revenuecat-purchases \
     --project <id-do-projeto>
   ```

   Respostas: coleção de clientes `users`, **SET_CUSTOM_CLAIMS =
   ENABLED**. Depois rode
   `firebase deploy --only functions:<instancia> --project <id>` e cole a
   URL da função em **Webhook URL** no RevenueCat.
5. Copie a **Public SDK key** do app Android (começa com `goog_`).

### 6.5 Rodar com a chave

A chave entra na hora de compilar, não fica no código:

```bash
flutter run --dart-define=REVENUECAT_ANDROID_KEY=goog_xxx
flutter build appbundle --dart-define=REVENUECAT_ANDROID_KEY=goog_xxx
```

Sem a chave, o app funciona, e a tela Premium diz que ainda não está
disponível. No iOS, use `REVENUECAT_IOS_KEY` (`appl_...`) depois de criar o
produto na App Store Connect.

### Como funciona no app

1. Pessoa entra com Google. O app liga as compras ao uid do Firebase.
2. Na tela **Premium**, toca em "Unlock for R$ 19,90" e paga pela Google
   Play (Pix, cartão etc.).
3. O RevenueCat confirma, a função marca `premium` na conta e o app
   envia os cards do celular para `users/{uid}/flashcards`. Logo depois da
   compra o Firestore pode recusar por alguns segundos; o app tenta de
   novo em 5 e 20 segundos.
4. Depois disso, adicionar, editar, favoritar e apagar vão para o
   celular e para a nuvem. Sem internet, o Firestore guarda e envia depois.
5. Num celular novo: entrar com Google e tocar em "Restore purchase"
   traz o Premium e todos os cards.

Cards apagados ficam marcados como apagados na nuvem (`deleted: true`)
para sumirem também nos outros aparelhos.

## O que já está pronto

- Modo demo sem cadastro, com aviso convidando a criar conta.
- Tela **Account**: entrar com Google, sair e **apagar a conta**.
- Tela **Premium**: preço da loja, comprar e restaurar compra.
- Cards na nuvem para quem tem Premium, com sincronização entre aparelhos.
- Apagar a conta apaga antes os cards da nuvem (os do celular ficam).
- Sem Firebase ou sem chave do RevenueCat, o app não quebra.

## Ainda falta antes de publicar

1. Link na web para pedir exclusão da conta e política de privacidade
   atualizada (exigências da Google Play).
2. Atualizar o formulário de **Segurança dos dados** na Play Console
   (e-mail, compras, conteúdo do usuário).
