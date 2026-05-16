# ServisPilot Klasor Yapisi

Ilk MVP icin onerilen repository yapisi:

```text
ServisPilot/
  SMOKE_TEST.md
  docs/
    PROJECT_STRUCTURE.md
    SECURITY_ARCHITECTURE.md
    DEPLOYMENT_ONPREM.md
  deploy/
    docker-compose.yml
    .env.example
  mobile/
    servispilot_mobile/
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
      test/
  src/
    ServisPilot.sln
    ServisPilot.Api/
      Controllers/
      Program.cs
      appsettings.json
    ServisPilot.Application/
      Auth/
      Development/
      WorkOrders/
      Ai/
      Files/
    ServisPilot.Domain/
      Common/
      Entities/
      Enums/
    ServisPilot.Infrastructure/
      Auth/
      Persistence/
      Services/
```

Ilk backend sirasinda kurulan sinirlar:

- `Domain`: entity, enum ve on-prem auth varliklari
- `Application`: use case kontratlari, auth ve audit servis tanimlari
- `Infrastructure`: EF Core, PostgreSQL, migration ve persistence implementasyonlari
- `Api`: controller'lar, startup migration ve composition root

Mobil tarafta Flutter istemcisi; login, server setup, is emri listesi, is emri
detayi, is emri olusturma, operasyon yonetimi, attachment, ses kaydi, AI
onerileri ve servis raporu akislariyla kodlandi.
