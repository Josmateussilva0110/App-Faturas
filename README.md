### Rodar o APK  

```flutter
cd /home/mateus/projetos/App-Faturas/app 

flutter build apk --release --split-per-abi --target-platform android-arm64 --obfuscate --split-debug-info=build/symbols --dart-define-from-file=config/api.json
```
