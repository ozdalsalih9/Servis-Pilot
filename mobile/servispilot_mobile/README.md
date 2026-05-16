# ServisPilot Mobile

Flutter istemcisi icin Faz 1, Faz 2, Faz 3 ve Faz 4 omurgasi bu klasore yerlestirildi.

Bu asamada tamamlanan akislar:

- server setup ekrani
- login
- secure token storage
- auth bootstrap
- auth interceptor
- refresh token akisi
- logout
- work order list
- work order detail
- timeline goruntuleme
- pull-to-refresh
- status update
- note ekleme
- attachment upload
- upload progress feedback
- basarili / hatali islem geri bildirimi
- son senkronize liste ve detay cache'i
- gecici ag hatalarinda retry
- server ulasilamazsa cache fallback banner'i
- attachment metadata listesi
- attachment dosyasini indirip cihazda acma

Faz 1 smoke checklist'i:

- [PHASE1_SMOKE_TEST.md](/c:/Users/musta/OneDrive/Desktop/ServisPilot/mobile/servispilot_mobile/PHASE1_SMOKE_TEST.md)

## Beklenen calistirma

Flutter SDK bu makinede kurulduktan sonra proje su komutlarla calistirilir:

```powershell
cd .\mobile\servispilot_mobile
flutter pub get
flutter run --dart-define=SERVISPILOT_API_BASE_URL=https://servispilot.local
```

Android emulator icin local backend kullaniminda tipik base URL:

```text
http://10.0.2.2:8080
```

USB ile bagli fiziksel cihazda `adb reverse tcp:8080 tcp:8080` acildiysa su adres de kullanilabilir:

```text
http://127.0.0.1:8080
```

Production benzeri self-hosted kurulumda ise reverse proxy host adini kullanin:

```text
https://servispilot.local
```

## Klasor yapisi

```text
lib/
  app/
  core/
    config/
    files/
    network/
    storage/
    theme/
  features/
    auth/
    profile/
    server_setup/
    work_orders/
```

Sonraki sprintler sirayla su fazlari acmali:

- Faz 5: assignment UX, filtreler, local draft queue, kamera/recorder hizlandirma, saha optimizasyonlari
