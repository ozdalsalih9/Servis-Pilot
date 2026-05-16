# ServisPilot Security Architecture

ServisPilot on-prem yonunde su guvenlik prensipleri ile ilerler:

- veri varsayilan olarak sirket icinde tutulur
- mobil istemci backend'e sirket agi, VPN veya private endpoint uzerinden baglanir
- dis AI servisleri zorunlu degildir; local provider sonradan takilabilir
- access token kisa omurlu, refresh token veritabaninda kalici tutulur
- rol bazli yetkilendirme `admin`, `operations`, `technician` uzerinden uygulanir
- development yardimci endpoint'leri production ortaminda kapalidir
- `/api/dev/seed` rotasi sadece Development ortaminda map edilir
- audit trail tablosu hassas aksiyonlari kaydetmek icin ayrilmistir
- dosya erisimi public URL mantigi yerine controlled access mantigina evrilecektir
- Data Protection key'leri kalici volume ile saklanir

Mevcut ilk uygulama notlari:

- JWT signing key environment ile override edilebilir
- refresh token'lar plain text degil hash olarak saklanir
- hassas veri request log'lama aktif degildir
- uygulama baslangicinda migration otomatik calisir; bu davranis self-hosted tek kurulum modeline uygundur
- attachment indirme `no-store` ve `nosniff` header'lari ile doner

Halen backlog'ta olan basliklar:

- audit log detay zenginlestirme
- controlled attachment access
- HTTPS termination ve reverse proxy dokumantasyonu
- cloud/local AI provider secimi
