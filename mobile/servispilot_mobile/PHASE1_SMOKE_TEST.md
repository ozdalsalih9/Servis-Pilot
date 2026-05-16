# Mobile Phase 1 Smoke Test

Bu dokuman yalnizca Faz 1 kapsami icindir:

- server setup
- login
- secure token storage
- session restore
- refresh + retry
- logout

## Done kriteri

Asagidaki maddeler gercek cihaz veya emulator uzerinde dogrulanmadan Faz 2 ana rotaya alinmamalidir:

- app ilk acilista server setup ekrani aciyor
- gecersiz URL kaydedilemiyor
- health check basarisizsa URL kaydi reddediliyor
- dogru login ile session hazir ekranina geciliyor
- yanlis kullanici veya sifrede sade hata mesaji gosteriliyor
- app yeniden acildiginda session geri geliyor
- access token expire oldugunda refresh calisiyor
- refresh sonrasi ilk korumali istek otomatik tekrar ediliyor
- refresh bozuksa kullanici login ekranina donuyor
- logout sonrasi restart yapildiginda login ekrani aciliyor
- server degisince eski session sifirlaniyor

## Kisa senaryo

1. Uygulamayi temiz kur.
2. Server URL gir.
3. `Baglantiyi test et` ile `/health/live` cevabini dogrula.
4. `Kaydet ve devam et` ile URL'nin kalici oldugunu dogrula.
5. Dogru bilgilerle login ol.
6. Uygulamayi kapat ve tekrar ac.
7. Session restore ile yeniden login istenmedigini dogrula.
8. Access token expired varsayimi altinda korumali istek at ve refresh + retry davranisini dogrula.
9. Logout ol.
10. Uygulamayi tekrar ac ve login ekranina dustugunu dogrula.
11. Server ayarini degistir ve eski session'in kullanilmadigini dogrula.

## Edge case listesi

- URL sonunda `/` var ve yok
- `http` ve `https` farki
- yanlis port
- sunucu kapaliyken acilis
- refresh token bozuk
- access token expired ve network timeout birlikte
- logout sonrasi restart
- server degisimi sonrasi eski token temizligi

## Beklenen sade hata mesajlari

- `Sunucuya ulasilamadi`
- `Giris bilgileri hatali`
- `Oturum suresi doldu. Tekrar giris yapin.`
