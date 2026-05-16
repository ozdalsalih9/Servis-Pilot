# ServisPilot Smoke Test

Bu dokuman, self-hosted ServisPilot stack'i icin yapilan manuel smoke test sonuclarini ozetler.

Test tarihi:

- `2026-04-19`

Test ortami:

- Docker Desktop `28.4.0`
- Docker Compose `v2.39.2-desktop.1`
- Stack: `postgres` + `api`

Kullanilan komutlar:

```powershell
docker compose --env-file .\deploy\.env.example -f .\deploy\docker-compose.yml up -d --build
docker compose --env-file .\deploy\.env.example -f .\deploy\docker-compose.yml down
docker compose --env-file .\deploy\.env.example -f .\deploy\docker-compose.yml up -d
```

## Kontrol listesi

1. `docker compose up` ile PostgreSQL ayağa kalkıyor mu?
Sonuc: `PASS`

2. API migration'lari otomatik uyguluyor mu?
Sonuc: `PASS`
Not: API startup sirasinda EF Core migration'lari uygulandi.

3. Seed data duzgun basiliyor mu?
Sonuc: `PASS`
Not: Ilk acilista `2` seed work order goruldu.

4. `POST /api/auth/login` calisiyor mu?
Sonuc: `PASS`
Not: `admin@demo.com` kullanicisi ile access + refresh token dondu.

5. `GET /api/auth/me` dogru kullaniciyi donuyor mu?
Sonuc: `PASS`
Not: login sonrasi `admin@demo.com` dondu.

6. Protected endpoint'ler auth olmadan kapali mi?
Sonuc: `PASS`
Not: `GET /api/work-orders` without token -> `401`.

7. Role-based authorization calisiyor mu?
Sonuc: `PASS`
Not: `technician` kullanicisi `POST /api/work-orders/{id}/assign` icin `403` aldi.

8. Refresh token akisi calisiyor mu?
Sonuc: `PASS`
Not: `POST /api/auth/refresh` yeni access token ve rotate edilmis refresh token dondu.

9. Health endpoint DB ve storage durumunu gosteriyor mu?
Sonuc: `PASS`
Not: `/health` -> `database=healthy`, `storage=healthy`.

10. Workflow akisi calisiyor mu?
Sonuc: `PASS`
Not:
- work order olusturuldu
- teknisyene atandi
- status `in_progress` yapildi
- note eklendi
- timeline goruntulendi

11. Attachment upload ve kontrollu access calisiyor mu?
Sonuc: `PASS`
Not:
- `application/pdf` upload -> `200`
- auth ile download -> `200`
- auth olmadan download -> `401`
- `text/plain` upload -> `400`
- `16MB` PDF upload -> `400`

12. Container restart sonrasi veri kaliyor mu?
Sonuc: `PASS`
Not:
- stack `down` -> `up -d` sonrasi yeniden acildi
- smoke testte olusturulan work order bulundu
- toplam work order sayisi `3` olarak korundu

## Smoke testte kullanilan demo dogrulamalari

- smoke testte olusturulan work order: `386110d0-4037-4f75-93f7-5a0a600c202e`
- attachment kontrollu download dogrulamasi: `84bec7f5-5fbd-4eef-a042-815b43f01ea5`

## Gozlemler

- Docker stack calisiyor ve self-hosted demo akisi temel seviyede dogrulandi.
- Timeline artik tek event akisi uzerinden ilerliyor: `created`, `assigned`, `status_changed`, `note_added`, `attachment_added`.
- Development log seviyesi EF debug gurultusunu azaltacak sekilde sikilastirildi.

## Acik notlar

- `docker compose logs` veya `ps` komutlari `--env-file` verilmeden calistirilirsa Compose tarafinda environment warning'leri gorulebilir. Runtime davranisini etkilemez; testte `up/down` komutlari `--env-file` ile calistirildi.
- Data Protection key persistence konteyner yeniden olusumunda ayrica volume ile sertlestirilebilir; mevcut JWT auth akisini bloke etmiyor.
