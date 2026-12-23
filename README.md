# Cubo

Cubo mágico 3x3 em 3D para Android, feito em Flutter com
[flutter_scene](https://pub.dev/packages/flutter_scene).

- Arraste uma face para girar a camada.
- Arraste fora do cubo para mudar o ponto de vista.
- O cronômetro começa no primeiro giro depois de embaralhar.

## Rodar

Precisa do Flutter 3.50 estável ou mais novo.

```sh
flutter run            # o Flutter GPU já está ligado no AndroidManifest.xml
flutter test
```

## Organização

| Pasta | O que tem |
| --- | --- |
| `lib/core` | Estado do cubo, giros e embaralhamento, em Dart puro |
| `lib/game` | Partida, recordes e a conta que transforma arrasto em giro |
| `lib/ui` | Telas. Só `cube_scene.dart` e `cube_stage.dart` conhecem o motor 3D |

## Gerar para a Play Store

Crie `android/key.properties` (já ignorado pelo Git) com `storeFile`,
`storePassword`, `keyAlias` e `keyPassword`, e rode
`flutter build appbundle --release`. Sem esse arquivo o build sai assinado com
a chave de debug, que serve só para testar.
