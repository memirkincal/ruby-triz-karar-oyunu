# Vaka 30 — Proje dokümantasyonu

**YZM379 Ödev 7 · Mustafa Emir Kincal** · README komutlarını çalıştırıp doğrulayan Ruby CLI · Ruby 3.4

**Vaka kartı.** `gorev` komutları değişince README’deki ayrıntılı yönergeler bayatlıyor. Yeni geliştiriciler eski adımları izliyor, ekip de belgeyi güncel tutmakta zorlanıyor.

- **Çelişki.** Daha çok görevi ayrıntılı belgeleme (%) ↔ bayat yönerge oranı (%).
- **TRIZ.** #25 Self-servis ile README komutlarını çalıştır. #23 Geri besleme ile uyuşmazlığı göster ve onaylı düzeltmeden sonra tekrar kontrol et.
- **Jev kararı.** Kontrol ve sürüm notlarına göre bölümün durumu ne? `Güncel`, `Bayat`, `Sil`, `Hiçbiri`. [Seçenekler](data/secenekler.yml)

**Canlı demo:** `ruby uygulama.rb k3` · **Anahtarsız kontrol:** `ruby uygulama.rb kontrol` · [Terminal çıktı örneği](#terminal-çıktı-örneği)

<!-- OLCUM:BASLA -->
| Ölçüm (5 koşu ort.) | Önce-A | Önce-B | Sonra |
|---|---|---|---|
| Ayrıntı kapsamı (%) ↑ | 100.0 | 34.6 | 100.0 |
| Bayat yönerge oranı (%) ↓ | 36.6 | 30.0 | 0.0 |
| Model karar süresi (ms) | — | — | 2474.2 |
<!-- OLCUM:BITIR -->

## Yapamadıklarım

Deney örnek projeyle sınırlı. Kontroller komut ve çıktı uyuşmazlıklarını kapsıyor. [Sınırlamalar](#sınırlamalar) · [Beş koşu ve ölçüm yöntemi](#ölçüm-ayrıntıları)

## Ölçüm ayrıntıları

**Önce-A** aynı ayrıntılı README’nin proje değiştikten sonraki hâli, düzeltme yapılmadan. **Önce-B** yardım ve ekle görevlerini anlatan kısa README. **Sonra** ayrıntılı README, komut kontrolü, model kararı, onaylı düzeltme ve yeniden kontrol. [Ham sonuçlar](sonuclar/olcum.json)

<!-- OLCUM_AYRINTI:BASLA -->
**Ölçüm kaydı** — 2026-12-10 15:35 · Gemini Decision 1 (Google Gemini API) · Ruby 3.4.7

| Koşu | Proje değişikliği | Kapsam A / B / Sonra | Bayat A / B / Sonra | Model ort. ms | Model isabeti | CLI toplam ms |
|---|---|---|---|---|---|---|
| k1 | 1.1.0: listele için --bicim seçeneği --format oldu. | 100.0 (6/6) / 33.3 (2/6) / 100.0 (6/6) | 33.3 (2/6) / 0.0 (0/2) / 0.0 (0/6) | 3655.0 | 100.0 (7/7) | 7689 |
| k2 | 1.1.0: ekle komutunun onay mesajı değişti. | 100.0 (6/6) / 33.3 (2/6) / 100.0 (6/6) | 33.3 (2/6) / 50.0 (1/2) / 0.0 (0/6) | 644.3 | 100.0 (7/7) | 5630 |
| k3 | 1.1.0: yardim alt komutu help oldu. | 100.0 (6/6) / 33.3 (2/6) / 100.0 (6/6) | 33.3 (2/6) / 50.0 (1/2) / 0.0 (0/6) | 3671.3 | 100.0 (7/7) | 8657 |
| k4 | 1.1.0: CSV dosyası cikti/ klasörüne yazılıyor. | 100.0 (6/6) / 33.3 (2/6) / 100.0 (6/6) | 33.3 (2/6) / 0.0 (0/2) / 0.0 (0/6) | 3669.6 | 100.0 (7/7) | 8761 |
| k5 | 2.0.0: disa-aktar komutu kaldırıldı. | 100.0 (5/5) / 40.0 (2/5) / 100.0 (5/5) | 50.0 (3/6) / 50.0 (1/2) / 0.0 (0/5) | 730.7 | 100.0 (7/7) | 6198 |
<!-- OLCUM_AYRINTI:BITIR -->

Karar süresi uçtan uca ölçülür. Ağ ve sağlayıcı tarafındaki bekleme de bu süreye dahildir.

```sh
ruby uygulama.rb            # canlı demo: senaryo seç → kontrol → Jev (ms) → düzelt → yeniden kontrol → karne
ruby uygulama.rb kontrol k1 # k1 değişikliğini uygular ve bayat komutları gösterir, API anahtarı gerekmez
ruby uygulama.rb olc        # 5 koşuluk ölçümü README'ye ve sonuclar/olcum.json'a yazar
ruby -Itest test/dokuman_test.rb
```

## Sınırlamalar

- Ölçüm yalnızca hazırladığım örnek projede ve beş yapay değişiklik senaryosunda yapıldı. Gerçek bir açık kaynak projenin README'sinde denenmedi.
- Doğrulayıcı yalnızca `ruby gorev.rb ...` komutlarını çalıştırıyor. Kabuk boru hatları, ortam değişkenleri, ağ veya kurulum (`bundle install`) gerektiren komutlar kapsam dışında.
- Otomatik düzeltme iki kanıtla sınırlı: sürüm notundaki "`eski` … `yeni` oldu" kalıbı ve komutun gerçek çıktısı. Bunlar yetmiyorsa CLI "elle düzeltme gerekli" der.
- "Bayat oranı"nın gerçeği yeniden çalıştırılan kontrollerden gelir. Doğrulayıcının senaryoların bilinen gerçeğiyle birebir eşleştiği testte gösterildi (`test_her_senaryoda_dogrulayici_bilinen_gercegi_bulur`), ama kontrolün göremediği anlam hataları (örneğin yanlış açıklama metni) ölçülmüyor.
- Ölçüm tek bir sağlayıcıyla yapıldı. Sağlayıcı tablonun üstünde belirtilir. Karar sürelerindeki oynaklığın nedenini (sağlayıcı önbelleği veya ağ) ayrıştıramadım.
- Kullanıcı ile model karşılaştırması bu ödevde yok. Karne yalnızca Jev'in senaryo gerçeğine göre isabetini gösteriyor.
- Windows'ta her komut yeni bir Ruby süreci başlattığı için çevrimdışı test süiti yaklaşık 50 saniye sürüyor.

---

## Terminal çıktı örneği

`k3` senaryosunda `yardim` komutu `help` olarak değiştiği için yardım yönergesi bayat kalıyor. Aşağıdaki örnek, kayıtlı Gemini Decision 1 kararlarını kullanıyor. Komut kontrolü ve düzeltme sonrası kontrol yerelde yeniden çalıştırıldı. [Tam terminal çıktısı](sonuclar/demo-k3.txt) · [Beş koşunun ham sonuçları](sonuclar/olcum.json)

```text
Yardım          → Bayat     3468 ms   [Bayat %97.0 · Sil %1.5 · Hiçbiri %1.4]
Büyük listeler  → Hiçbiri   3731 ms   [Hiçbiri %96.0 · Güncel %2.6 · Bayat %0.7]
yeniden kontrol: ✓ GEÇTİ
Ayrıntı kapsamı (%):  önce 100.0 (6/6)  →  sonra 100.0 (6/6)
Bayat oranı (%):      önce 33.3 (2/6)  →  sonra 0.0 (0/6)
Rozet:                Taze README
```

## Nasıl çalışır?

1. [ornek_proje/](ornek_proje/), görevleri JSON dosyasında tutan küçük bir CLI ve ayrıntılı [README](ornek_proje/README.md) içerir. Altı hedef görev sabittir: `surum, yardim, ekle, listele, json, disa_aktar` ([data/senaryolar.yml](data/senaryolar.yml)). README'deki "Büyük listeler" bölümü bilerek kontrolsüz bırakıldı ve `Hiçbiri` örneği olarak kullanılıyor.
2. Her senaryo, projenin geçici bir kopyasında `gorev.rb` ve `CHANGELOG.md` dosyalarını değiştirir: yeni komut bayrağı (k1), değişen örnek çıktı (k2), yeniden adlandırılan alt komut (k3), değişen dosya yolu (k4), kaldırılan özellik (k5). Her senaryoda en az üç kontrollü bölüm güncel kalır, böylece yanlış uyarılar da görülebilir.
3. [KomutKontrolu](lib/komut_kontrolu.rb), README komutlarını kabuk kullanmadan (`Open3`, dizi argümanlarıyla) proje kopyasında çalıştırır. Sonucu `GEÇTİ`, `çıkış kodu`, `çıktı farkı` veya `kontrol yok` olarak etiketler.
4. [BolumKarari](lib/bolum_karari.rb) her bölüm için Jev'e bölümün başlığını, amacını, komutunu, kontrol sonucunu ve ilgili sürüm notlarını gönderir. Kararlar ayrı `Thread`'lerde istenir ve her birinin süresi `CLOCK_MONOTONIC` ile ölçülür. Çıktıda **kontrol sonucu** (teknik) ile **Jev önerisi** (bakım kararı) ayrı başlıklarla gösterilir.
5. [Geri besleme](lib/duzeltici.rb) adımında `Bayat` kararı için geliştiriciden onay istenir. Onay gelirse komut ve beklenen çıktı düzeltilir, ardından tüm README yeniden kontrol edilir. `Sil` yalnızca sürüm notlarında `Kaldırıldı:` kanıtı varsa uygulanır. Geçici hata tek başına silme gerekçesi sayılmaz. `Hiçbiri` seçildiğinde karar açık kalır ve ikinci en olası seçenek uygulanmaz. Asıl README'ye dokunulmaz, düzeltilmiş kopya `sonuclar/` altına yazılır.
6. Karne; önce/sonra kapsamı, bayat oranını, karar sayımını, Jev süresini (ortalama, en kısa, en uzun), Jev isabetini, CLI toplam süresini ve rozeti (`Taze README`, `Bakımlı`, `Tozlanmış`, `Arşivlik`) gösterir.

**Ölçüm kuralları (deneyden önce sabitlendi).** Ayrıntı kapsamı, komutu ve beklenen çıktısı yazılı hedef görevlerin tüm hedef görevlere oranıdır. Kaldırılan bir özellik o koşunun kapsam paydasından üç akışta da çıkarılır. Bayat yönerge oranı, kontrolü başarısız belgeli bölümlerin tüm kontrollü bölümlere oranıdır. Kaldırılan özelliği anlatan bölüm silinene kadar bu sayıya dahildir. `olc` modunda modelin her `Bayat` ve `Sil` önerisi onaylanmış kabul edilir. Model yanlış karar verirse sonuç `Sonra` sütununa olduğu gibi yansır. Sağlayıcı hatasında mevcut ölçüm kaydı korunur.

## Kurulum

Ruby 3.4 ve Minitest gerekir. Komutları depo kökünden çalıştırın. Karar modeli için bir anahtarı ortam değişkeni olarak tanımlayın. İkisi de tanımlıysa Google kullanılır.

- `GEMINI_API_KEY`: Google Gemini Decision 1 (ücretsiz katman). [Google AI Studio](https://aistudio.google.com/apikey)
- `OPENROUTER_API_KEY`: TypeSafe Jev 1.14 (giriş tokenları ücretli). [OpenRouter](https://openrouter.ai/settings/keys)

Anahtar `ENV.fetch` ile okunur. Koda, dosyaya veya Git geçmişine yazılmaz. Anahtar olmadan `kontrol` modu ve testler çalışır.

## Dosyalar

| Yol | İçerik |
|---|---|
| [uygulama.rb](uygulama.rb) | Giriş noktası: demo, `kontrol`, `olc` |
| [lib/](lib/) | `readme_belgesi`, `komut_kontrolu`, `senaryo`, `bolum_karari`, `duzeltici`, `olcum`, `dokuman_cli`, `decision_client` (Ödev 6'dan) |
| [data/](data/) | Jev seçenekleri ve deney senaryoları |
| [test/dokuman_test.rb](test/dokuman_test.rb) | Sahte modelle, ağa çıkmayan 18 test |
| [docs/odev-6-triz-karar-oyunu.md](docs/odev-6-triz-karar-oyunu.md) | Önceki ödev (`ruby yenilik.rb`, `ruby -Itest test/innovation_test.rb`) |

Atıf: Jev + TRIZ fikri: YZM379, Dr. Nurettin Şenyer. TRIZ kaynakları: K. Rea, "TRIZ and Software — 40 Principle Analogies" (2001); D. Mann, "TRIZ For Software?" (2004).
