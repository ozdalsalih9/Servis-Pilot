# ServisPilot

ServisPilot; teknik servis, bakim ve saha operasyon ekipleri icin gelistirilmis
Turkce, mobil odakli, self-hosted is emri ve servis raporlama platformudur.
Proje; on-prem calisan .NET backend, PostgreSQL veri katmani, Flutter mobil
istemci ve OpenAI kullanmadan calisabilen lokal AI servisinden olusur.

## Ekran goruntuleri

| Operasyon akisi | Yeni is emri | Is emri detayi |
| --- | --- | --- |
| ![Operasyon akisi](docs/screenshots/mobile-dashboard.jpeg) | ![Yeni is emri](docs/screenshots/mobile-create-work-order.jpeg) | ![Is emri detayi](docs/screenshots/mobile-work-order-detail.jpeg) |

| AI onerileri | Servis raporu | Is emri listesi |
| --- | --- | --- |
| ![AI onerileri](docs/screenshots/mobile-ai-suggestions.jpeg) | ![Servis raporu](docs/screenshots/mobile-service-report.jpeg) | ![Is emri listesi](docs/screenshots/mobile-work-order-list.jpeg) |

## Temel ozellikler

- Mobil uygulamadan musteri, lokasyon ve cihaz secerek is emri olusturma
- Operasyon ekibi icin arama, filtreleme, durum ve teknisyen bazli takip
- Is emri atama, durum guncelleme, not ekleme, kapatma ve silme akislari
- Is emri timeline'i: olusturma, atama, durum degisimi, not, ek ve rapor olaylari
- Foto, PDF ve ses dosyasi ekleme; auth kontrollu dosya indirme
- Ses kaydindan transcript uretme ve kanit paketine ekleme
- Lokal AI ile ariza tipi, risk, oncelik ve aksiyon onerisi uretme
- Duzenlenebilir servis raporu taslagi, teknisyen onayi ve PDF ciktisi
- Bildirimler, okunmamis sayaci ve okundu isaretleme
- Admin/operasyon/teknisyen rolleri ve role-based authorization
- Docker Compose ile PostgreSQL, API, lokal AI ve Caddy deployment akisi

## Mimari

Backend tarafi Clean Architecture / katmanli mimari prensibiyle ayrildi:

- `ServisPilot.Domain`: entity, enum ve ortak domain tabani
- `ServisPilot.Application`: DTO, request modelleri ve servis kontratlari
- `ServisPilot.Infrastructure`: EF Core, PostgreSQL, dosya depolama, auth, AI,
  PDF, audit, notification ve workflow implementasyonlari
- `ServisPilot.Api`: ASP.NET Core controller'lari, DI, middleware, health check
  ve startup migration akisi
- `mobile/servispilot_mobile`: Flutter tabanli mobil istemci
- `ai-service`: FastAPI tabanli lokal AI, transcription ve rapor taslagi servisi
- `deploy`: Docker Compose, production overlay, local AI overlay, Caddy ve
  backup/restore scriptleri

Detayli klasor yapisi: [docs/PROJECT_STRUCTURE.md](docs/PROJECT_STRUCTURE.md)

## Teknoloji stack'i

### Backend

- .NET 9
- ASP.NET Core Web API
- Entity Framework Core 9
- PostgreSQL
- Npgsql EF Core provider
- ASP.NET Core Authentication/Authorization
- Custom JWT access token + refresh token akisi
- ASP.NET Core Data Protection key persistence
- ASP.NET Core Health Checks
- Options pattern ve option validator siniflari
- PDFsharp / MigraDoc ile Turkce font destekli PDF raporlama

### Mobil uygulama

- Flutter
- Dart
- Dio ve `http` ile REST API haberlesmesi
- `flutter_secure_storage` ile oturum verisi saklama
- `shared_preferences` ile lokal tercih ve cache destegi
- `image_picker` ile kamera/fotograf akisi
- `file_picker` ile dosya secimi
- `record` ile ses kaydi
- `open_filex` ile PDF/dosya acma
- `path_provider` ile cihaz dosya yollari
- Flutter widget ve model testleri

### Lokal AI servisi

- Python
- FastAPI
- Uvicorn
- PyTorch
- scikit-learn
- pandas / NumPy
- faster-whisper ile lokal speech-to-text
- Ollama uzerinden lokal LLM
- Varsayilan lokal LLM: `qwen3:0.6b`
- AI4I 2020 Predictive Maintenance datasetiyle egitilen failure-mode modeli
- Deterministik fallback: model veya LLM kapaliysa rapor akisi devam eder

### Deployment ve operasyon

- Docker
- Docker Compose
- Docker Compose production overlay
- Docker Compose local AI overlay
- Caddy reverse proxy
- PostgreSQL volume persistence
- API, storage ve database health check
- PowerShell backup/restore scriptleri
- On-prem/self-hosted calisma modeli

## Uygulanan teknikler

- Katmanli mimari ve dependency inversion
- Domain entity'leri icin auditable base model
- EF Core Fluent API entity configuration
- EF Core migration ve startup database initializer
- PostgreSQL kalici veri modeli
- Refresh token rotation ve token hashleme
- Role-based policy authorization
- Auth kontrollu attachment download
- Dosya tipi ve boyut validasyonu
- Local file storage abstraction
- Work order event sourcing benzeri tek timeline akisi
- Audit log ve notification akislari
- Data Protection key persistence
- Health/readiness/liveness endpoint ayrimi
- CORS ve forwarded header ayarlari
- Options validation ile hatali config'i erken yakalama
- Lokal AI client abstraction ve HTTP tabanli servis entegrasyonu
- OpenAI-compatible transcription provider destegi
- Local HTTP transcription provider destegi
- AI extraction + service report workflow ayrimi
- LLM JSON cikti dogrulama ve fallback sablon uretimi
- Turkce karakter destekli PDF font gomumu
- Mobil tarafta repository/controller/screen ayrimi
- Offline'a uygun lokal session/server config saklama

## Backend API

Solution: [src/ServisPilot.sln](src/ServisPilot.sln)

Projeler:

- `src/ServisPilot.Api`
- `src/ServisPilot.Application`
- `src/ServisPilot.Domain`
- `src/ServisPilot.Infrastructure`

### Auth endpointleri

- `POST /api/auth/login`
- `POST /api/auth/refresh`
- `GET /api/auth/me`

### Work order endpointleri

- `GET /api/work-orders`
- `GET /api/work-orders/{id}`
- `POST /api/work-orders`
- `PATCH /api/work-orders/{id}/assign`
- `POST /api/work-orders/{id}/assign`
- `PATCH /api/work-orders/{id}/status`
- `POST /api/work-orders/{id}/status`
- `POST /api/work-orders/{id}/notes`
- `GET /api/work-orders/{id}/timeline`
- `POST /api/work-orders/{id}/close`
- `DELETE /api/work-orders/{id}` admin only

### Catalog endpointleri

- `GET /api/catalog/customers`
- `GET /api/catalog/customers/{customerId}/locations`
- `GET /api/catalog/locations/{locationId}/assets`
- `POST /api/catalog/customers`
- `PATCH /api/catalog/customers/{id}`
- `POST /api/catalog/locations`
- `PATCH /api/catalog/locations/{id}`
- `POST /api/catalog/assets`
- `PATCH /api/catalog/assets/{id}`

### Attachment endpointleri

- `POST /api/work-orders/{id}/attachments`
- `GET /api/attachments/{id}`

### AI ve rapor endpointleri

- `POST /api/work-orders/{id}/audio-transcripts`
- `POST /api/work-orders/{id}/ai-extractions`
- `POST /api/work-orders/{id}/reports/draft`
- `GET /api/work-orders/{id}/reports/latest`
- `PATCH /api/work-orders/{id}/reports/{reportId}`
- `GET /api/work-orders/{id}/reports/{reportId}/pdf`

### Bildirim endpointleri

- `GET /api/notifications`
- `GET /api/notifications/unread-count`
- `POST /api/notifications/{id}/read`
- `POST /api/notifications/read-all`

### Kullanici endpointleri

- `GET /api/users`
- `GET /api/users/assignable`
- `POST /api/users`
- `PATCH /api/users/{id}`

### Health endpointleri

- `GET /health/live`
- `GET /health/ready`
- `GET /health`

## Demo kullanici hesaplari

- `admin@demo.com` / `Password123!`
- `ops@demo.com` / `Password123!`
- `tech@demo.com` / `Password123!`

## Lokal calistirma

Backend:

```powershell
dotnet build .\src\ServisPilot.sln
dotnet run --project .\src\ServisPilot.Api
```

Varsayilan connection string:

```text
Host=localhost;Port=5432;Database=servispilot;Username=servispilot;Password=servispilot
```

API baslangicta migration calistirir ve veritabani bossa demo seed verisini
yukler.

Mobil uygulama:

```powershell
cd .\mobile\servispilot_mobile
flutter pub get
flutter run
```

## Transcription provider

Varsayilan kurulumda transcription provider kapali gelir ve transcript istegi
`provider_unavailable` doner. OpenAI-compatible speech-to-text icin:

```powershell
$env:Ai__Transcription__Provider="openai"
$env:Ai__Transcription__ApiKey="sk-..."
$env:Ai__Transcription__Model="gpt-4o-mini-transcribe"
$env:Ai__Transcription__Language="tr"
```

`BaseUrl` varsayilan olarak `https://api.openai.com/v1` degerini kullanir.

## Local AI

OpenAI token maliyeti olmadan calismak icin repo icinde lokal AI servisi
bulunur: [ai-service](ai-service). Backend `Ai:Local:Enabled=true` oldugunda
AI extraction ve rapor taslagi icin bu servisi kullanir.

```powershell
# Terminal 1: lokal AI
ollama pull qwen3:0.6b
pip install -r .\ai-service\requirements.txt
python .\ai-service\train_ai4i.py
$env:SERVISPILOT_LLM_ENABLED="true"
$env:SERVISPILOT_OLLAMA_BASE_URL="http://127.0.0.1:11434"
$env:SERVISPILOT_OLLAMA_MODEL="qwen3:0.6b"
.\ai-service\start.ps1

# Terminal 2: backend
$env:Ai__Local__Enabled="true"
$env:Ai__Local__BaseUrl="http://127.0.0.1:9000"
$env:Ai__Transcription__Provider="local-http"
dotnet run --project .\src\ServisPilot.Api
```

Model dosyalari `ai-service/models` altinda lokal uretilir. Dataset ve model
artifact'lari GitHub'a eklenmez; `train_ai4i.py` ile yeniden uretilebilir.
Ollama kapaliysa veya LLM gecersiz cikti donerse servis deterministik rapor
sablonuna geri doner.

## Docker ile calistirma

```powershell
docker compose --env-file .\deploy\.env.example -f .\deploy\docker-compose.yml up --build
```

Local AI overlay:

```powershell
docker compose --env-file .\deploy\.env.example `
  -f .\deploy\docker-compose.yml `
  -f .\deploy\docker-compose.local-ai.yml up --build

docker compose -f .\deploy\docker-compose.yml `
  -f .\deploy\docker-compose.local-ai.yml exec ollama ollama pull qwen3:0.6b
```

On-prem kurulum dokumani: [docs/DEPLOYMENT_ONPREM.md](docs/DEPLOYMENT_ONPREM.md)

## Production notlari

- Production icin `deploy/.env.production.example` kopyalanip guclu secret'lar
  ile doldurulmalidir.
- `JWT__SIGNINGKEY` development degeriyle kullanilmamalidir.
- PostgreSQL parolasi ve public host ortama gore degistirilmelidir.
- `Security:RequireHttps`, `EnableHsts` ve forwarded header ayarlari reverse
  proxy arkasinda acilmalidir.
- Data Protection key path volume olarak kalici tutulmalidir.
- Dosya storage path'i volume ile diske baglanmalidir.

## Dokumanlar

- [docs/PROJECT_STRUCTURE.md](docs/PROJECT_STRUCTURE.md)
- [docs/SECURITY_ARCHITECTURE.md](docs/SECURITY_ARCHITECTURE.md)
- [docs/DEPLOYMENT_ONPREM.md](docs/DEPLOYMENT_ONPREM.md)
- [SMOKE_TEST.md](SMOKE_TEST.md)
- [ai-service/README.md](ai-service/README.md)

## Smoke test ozeti

Self-hosted stack icin temel smoke testler yapildi:

- Docker Compose ile PostgreSQL + API ayaga kalkti
- Migration ve seed akisi calisti
- Login, refresh token ve `/api/auth/me` dogrulandi
- Protected endpoint'ler auth olmadan `401` dondu
- Role-based authorization `403` senaryolariyla test edildi
- Work order create/assign/status/note/timeline akisi dogrulandi
- PDF upload, auth kontrollu download ve dosya validasyonlari test edildi
- Container restart sonrasi veri kaliciligi dogrulandi

Detaylar: [SMOKE_TEST.md](SMOKE_TEST.md)
