# Herdeiros

Aplicativo Flutter para acompanhar contas de água, IPTU, manutenção e pagamentos de imóveis compartilhados.

[Baixar APK para Android](https://github.com/deartis/app_herdeiros/releases/latest) · [Versões publicadas](https://github.com/deartis/app_herdeiros/releases)

## Primeiro acesso

Instale o APK e informe o código fornecido pelo administrador. O aplicativo guarda o código no armazenamento seguro do dispositivo. O download é público. O acesso aos lançamentos, comprovantes e nomes exige autenticação.

## Atualizações no Android

O app consulta a versão mais recente ao iniciar. Também é possível usar o botão de atualização na tela inicial. O download continua em segundo plano e a barra de progresso permanece entre telas. Antes de abrir o instalador, o app confere o SHA-256, o pacote e o número da versão. O Android pede confirmação para instalar.

Após a atualização, o app remove a cópia que baixou. Arquivos baixados pelo navegador continuam na pasta de downloads.

## Desenvolvimento

Este repositório contém o cliente. A API e os dados ficam em ambiente privado. Use Flutter, JDK 21 e o Android SDK.

```sh
flutter pub get
flutter analyze
flutter test
flutter build apk --release
```

Os APKs de teste usam a assinatura de desenvolvimento. Para atualizar uma instalação, preserve a chave de assinatura e aumente o número de build. O nome do anexo segue o padrão `herdeiros-<build>.apk`.
