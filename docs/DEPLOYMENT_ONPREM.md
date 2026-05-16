# ServisPilot On-Prem Deployment

Minimum hedef, tek makinede API + PostgreSQL calisan bir kurulumdur.

## Gereksinimler

- Docker
- Docker Compose
- sirket ici ag veya VPN uzerinden erisilebilir bir host

## Hazirlik

1. [deploy/.env.example](/c:/Users/musta/OneDrive/Desktop/ServisPilot/deploy/.env.example) dosyasini referans alin.
2. JWT signing key degerini degistirin.
3. Gerekirse `ConnectionStrings__DefaultConnection` degerini ortama gore ayarlayin.
4. `DataProtection__KeysPath` ve `FileStorage__RootPath` dizinlerinin kalici volume ile eslestiginden emin olun.

## Baslatma

```powershell
docker compose --env-file .\deploy\.env.example -f .\deploy\docker-compose.yml up --build
```

Production benzeri self-hosted profil:

```powershell
docker compose --env-file .\deploy\.env.production.example -f .\deploy\docker-compose.production.yml up -d --build
```

## Calisma modeli

- `postgres`: kalici veritabani
- `api`: ASP.NET Core Web API
- opsiyonel `local-ai`: FastAPI tabanli lokal AI servisi
- opsiyonel `ollama`: lokal LLM runtime ve model volume'u
- `reverse-proxy`: HTTPS terminasyonu ve dis erisim katmani
- `servispilot_dpkeys` volume'u Data Protection key'lerini korur
- `servispilot_storage` volume'u attachment dosyalarini korur
- migration'lar API startup sirasinda uygulanir
- seed veri sadece bosta veritabaninda yuklenir
- `/health/live` uygulama canliligini, `/health/ready` ise DB ve storage hazirligini gosterir
- production compose kullanildiginda API portu disariya acilmaz, yalniz reverse proxy yayin yapar

## Lokal AI / LLM overlay

Ana compose dosyasi lokal LLM'i zorunlu baslatmaz. Token maliyetsiz ve kurum
ici calisan AI icin overlay'i ekleyin:

```powershell
docker compose --env-file .\deploy\.env.example `
  -f .\deploy\docker-compose.yml `
  -f .\deploy\docker-compose.local-ai.yml up -d --build
```

Ilk kurulumda Ollama modelini bir kez indirin:

```powershell
docker compose -f .\deploy\docker-compose.yml `
  -f .\deploy\docker-compose.local-ai.yml exec ollama ollama pull qwen3:0.6b
```

Bu overlay API'yi `http://local-ai:9000` adresine baglar ve transcript provider
olarak `local-http` kullanir. LLM ayarlari `.env` uzerinden degistirilebilir:
`SERVISPILOT_OLLAMA_MODEL`, `SERVISPILOT_LLM_TIMEOUT_SECONDS`,
`SERVISPILOT_LLM_MAX_OUTPUT_TOKENS`.

## Backup / Restore

Basit operasyonel iskelet:

- backup script: [backup-db.ps1](/c:/Users/musta/OneDrive/Desktop/ServisPilot/deploy/scripts/backup-db.ps1)
- restore script: [restore-db.ps1](/c:/Users/musta/OneDrive/Desktop/ServisPilot/deploy/scripts/restore-db.ps1)

Ornek backup:

```powershell
.\deploy\scripts\backup-db.ps1
```

Ornek restore:

```powershell
.\deploy\scripts\restore-db.ps1 -BackupFile .\backups\servispilot-YYYYMMDD-HHMMSS.sql
```

## Production notlari

- development seed endpoint'ini production'da kullanmayin
- production compose Caddy ile HTTPS terminasyonu yapar ve API'ye forwarded header gonderir
- demo TLS icin `tls internal` kullanilir; gercek sertifika modeline gecilecekse [deploy/Caddyfile](/c:/Users/musta/OneDrive/Desktop/ServisPilot/deploy/Caddyfile) dosyasini guncelleyin
- env dosyasindaki default sirlari degistirin
- database backup plani tanimlayin ve duzenli test edin
- production ortaminda `ASPNETCORE_ENVIRONMENT=Production` kullanin
- `PUBLIC_HOST` degerini kurum ici DNS veya reverse proxy host adina gore ayarlayin
