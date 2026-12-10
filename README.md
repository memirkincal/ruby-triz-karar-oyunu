# Vaka 30: Örnek bir Ruby projesi — README ayrıntılandıkça bayatlıyor

**YZM379 Ödev 7 · Mustafa Emir Kincal** · README komutlarını çalıştırıp doğrulayan Ruby CLI · Ruby 3.4

| Vaka kartı | |
|---|---|
| **Problem** | `gorev` adlı örnek CLI'ın README'si her görevi komut ve beklenen çıktıyla anlatıyor. Komutlar ve çıktılar değiştikçe README eski yönergeler vermeye devam ediyor. |
| **Kim etkileniyor?** | Projeyi yeni kuran geliştirici ve yönergelerin bakımını yapan ekip |
| **İyileşen** | Doküman ayrıntı kapsamı (%) = komutu ve beklenen çıktısı yazılı hedef görev / hedef görev × 100 |
| **Bozulan** | Bayat yönerge oranı (%) = kontrolü başarısız belgeli bölüm / kontrollü belgeli bölüm × 100 |
| **TRIZ #25 Self-servis** | README'nin kendisi test olur. `<!-- kontrol: ... -->` ile işaretli `sh` ve `text` blokları, örnek projenin temiz kopyasında çalıştırılan kontrollere dönüşür. Ayrıntıyı azaltmadan bayatlığı görünür kılar. |
| **TRIZ #23 Geri besleme** | Başarısız kontrol bölümü, çıkış kodunu, beklenen ve gerçekleşen çıktıyı raporlar. Onaylanan düzeltmeden sonra (sürüm notundaki yeniden adlandırma ya da gerçek çıktı) belge baştan yeniden doğrulanır. |
| **Jev karar noktası** | "Bu README bölümü, güncel proje davranışı ve kontrol sonuçları ışığında hangi işlem veya durumu gerektiriyor?" → `[Güncel, Bayat, Sil, Hiçbiri]` ([data/secenekler.yml](data/secenekler.yml)) |

**Ölçüm (5 eşleştirilmiş koşu, [ham sonuçlar](sonuclar/olcum.json)).** Önce-A: aynı ayrıntılı README, proje değiştikten sonra kontrol ve düzeltme yapılmadan. Önce-B: yalnızca yardım ve ekle görevlerini anlatan kısa README. Sonra: ayrıntılı README + komut kontrolü + Jev kararı + onaylı düzeltme ve yeniden kontrol.

<!-- OLCUM:BASLA -->
| Ölçüm (5 koşu ort.) | Önce-A: ayrıntılı, kontrolsüz | Önce-B: kısa README | Sonra: ayrıntılı + kontrol + Jev + düzeltme |
|---|---|---|---|
| Ayrıntı kapsamı (%) ↑ | 100.0 | 34.6 | 100.0 |
| Bayat yönerge oranı (%) ↓ | 36.6 | 30.0 | 0.0 |
| Jev karar süresi (ms) | — | — | 2474.2 |

| Koşu | Proje değişikliği | Kapsam A / B / Sonra | Bayat A / B / Sonra | Jev ort. ms | Jev isabeti | CLI toplam ms |
|---|---|---|---|---|---|---|
| k1 | 1.1.0: listele için --bicim seçeneği --format oldu. | 100.0 (6/6) / 33.3 (2/6) / 100.0 (6/6) | 33.3 (2/6) / 0.0 (0/2) / 0.0 (0/6) | 3655.0 | 100.0 (7/7) | 7689 |
| k2 | 1.1.0: ekle komutunun onay mesajı değişti. | 100.0 (6/6) / 33.3 (2/6) / 100.0 (6/6) | 33.3 (2/6) / 50.0 (1/2) / 0.0 (0/6) | 644.3 | 100.0 (7/7) | 5630 |
| k3 | 1.1.0: yardim alt komutu help oldu. | 100.0 (6/6) / 33.3 (2/6) / 100.0 (6/6) | 33.3 (2/6) / 50.0 (1/2) / 0.0 (0/6) | 3671.3 | 100.0 (7/7) | 8657 |
| k4 | 1.1.0: CSV dosyası cikti/ klasörüne yazılıyor. | 100.0 (6/6) / 33.3 (2/6) / 100.0 (6/6) | 33.3 (2/6) / 0.0 (0/2) / 0.0 (0/6) | 3669.6 | 100.0 (7/7) | 8761 |
| k5 | 2.0.0: disa-aktar komutu kaldırıldı. | 100.0 (5/5) / 40.0 (2/5) / 100.0 (5/5) | 50.0 (3/6) / 50.0 (1/2) / 0.0 (0/5) | 730.7 | 100.0 (7/7) | 6198 |
<!-- OLCUM:BITIR -->

**Sonuç (10 Aralık 2026, Gemini Decision 1, Ruby 3.4.7, Windows 11).** Hipotez beş koşunun beşinde tuttu: ayrıntı kapsamı %100'de kalırken bayat yönerge oranı %36,6'dan %0'a indi. Kısa README kapsamı %34,6'ya düşürdü, buna rağmen bayatlıktan kurtulamadı (%30). Ayrıntıyı azaltmak çelişkiyi çözmüyor. Jev 35 kararın 35'inde senaryonun bilinen gerçeğini seçti, buna 5 `Hiçbiri` dahil. Karar süresi koşudan koşuya 644 ms ile 3.671 ms arasında değişti. Bu süre uçtan uca ölçülüyor ve ağ ile sağlayıcı tarafındaki bekleme de içinde.

```sh
ruby uygulama.rb            # canlı demo: senaryo seç → kontrol → Jev (ms) → düzelt → yeniden kontrol → karne
ruby uygulama.rb kontrol k1 # yalnızca komut kontrolü, API anahtarı gerekmez
ruby uygulama.rb olc        # 5 koşuluk ölçüm; yukarıdaki tabloyu ve sonuclar/olcum.json'u yazar
ruby -Itest test/dokuman_test.rb
```

## Yapamadıklarım

- Ölçüm yalnızca hazırladığım örnek projede ve beş yapay değişiklik senaryosunda yapıldı. Gerçek bir açık kaynak projenin README'sinde denenmedi.
- Doğrulayıcı yalnızca `ruby gorev.rb ...` komutlarını çalıştırıyor. Kabuk boru hatları, ortam değişkenleri, ağ veya kurulum (`bundle install`) gerektiren komutlar kapsam dışında.
- Otomatik düzeltme iki kanıtla sınırlı: sürüm notundaki "`eski` … `yeni` oldu" kalıbı ve komutun gerçek çıktısı. Bunlar yetmiyorsa CLI "elle düzeltme gerekli" der.
- "Bayat oranı"nın gerçeği yeniden çalıştırılan kontrollerden gelir. Doğrulayıcının senaryoların bilinen gerçeğiyle birebir eşleştiği testte gösterildi (`test_her_senaryoda_dogrulayici_bilinen_gercegi_bulur`), ama kontrolün göremediği anlam hataları (örneğin yanlış açıklama metni) ölçülmüyor.
- Ölçüm tek bir sağlayıcıyla yapıldı (Gemini Decision 1). OpenRouter Jev ile tekrarlanmadı. Karar sürelerindeki büyük oynaklığın nedenini (sağlayıcı önbelleği veya ağ) ayrıştıramadım.
- Kullanıcı ile model karşılaştırması bu ödevde yok. Karne yalnızca Jev'in senaryo gerçeğine göre isabetini gösteriyor.
- Windows'ta her komut yeni bir Ruby süreci başlattığı için çevrimdışı test süiti yaklaşık 50 saniye sürüyor.

---

## Nasıl çalışır?

1. [ornek_proje/](ornek_proje/), görevleri JSON dosyasında tutan küçük bir CLI ve ayrıntılı [README](ornek_proje/README.md) içerir. Altı hedef görev sabittir: `surum, yardim, ekle, listele, json, disa_aktar` ([data/senaryolar.yml](data/senaryolar.yml)). README'deki "Büyük listeler" bölümü bilerek kontrolsüz bırakıldı ve `Hiçbiri` örneği olarak kullanılıyor.
2. Her senaryo, projenin geçici bir kopyasında `gorev.rb` ve `CHANGELOG.md` dosyalarını değiştirir: yeni komut bayrağı (k1), değişen örnek çıktı (k2), yeniden adlandırılan alt komut (k3), değişen dosya yolu (k4), kaldırılan özellik (k5). Her senaryoda en az dört bölüm güncel kalır, böylece yanlış uyarılar da görülebilir.
3. [KomutKontrolu](lib/komut_kontrolu.rb), README komutlarını kabuk kullanmadan (`Open3`, dizi argümanlarıyla) proje kopyasında çalıştırır. Sonucu `GEÇTİ`, `çıkış kodu`, `çıktı farkı` veya `kontrol yok` olarak etiketler.
4. [BolumKarari](lib/bolum_karari.rb) her bölüm için Jev'e bölümün başlığını, amacını, komutunu, kontrol sonucunu ve ilgili sürüm notlarını gönderir. Kararlar ayrı `Thread`'lerde istenir ve her birinin süresi `CLOCK_MONOTONIC` ile ölçülür. Çıktıda **kontrol sonucu** (teknik) ile **Jev önerisi** (bakım kararı) ayrı başlıklarla gösterilir.
5. [Geri besleme](lib/duzeltici.rb) adımında `Bayat` kararı için geliştiriciden onay istenir. Onay gelirse komut ve beklenen çıktı düzeltilir, ardından tüm README yeniden kontrol edilir. `Sil` yalnızca sürüm notlarında `Kaldırıldı:` kanıtı varsa uygulanır. Geçici hata tek başına silme gerekçesi sayılmaz. `Hiçbiri` seçildiğinde karar açık kalır ve ikinci en olası seçenek uygulanmaz. Asıl README'ye dokunulmaz, düzeltilmiş kopya `sonuclar/` altına yazılır.
6. Karne; önce/sonra kapsamı, bayat oranını, karar sayımını, Jev süresini (ortalama, en kısa, en uzun), Jev isabetini, CLI toplam süresini ve rozeti (`Taze README`, `Bakımlı`, `Tozlanmış`, `Arşivlik`) gösterir.

**Ölçüm kuralları (deneyden önce sabitlendi).** Kaldırılan bir özellik o koşunun kapsam paydasından üç akışta da çıkarılır, çünkü artık var olmayan bir görevi anlatmak kapsam sayılmaz. Bayat oranının paydası README'deki kontrollü bölüm sayısıdır, kaldırılan özelliği anlatan bölüm silinene kadar bu sayıya dahildir. `olc` modunda Jev'in her `Bayat` ve `Sil` önerisi onaylanmış kabul edilir. Jev yanlış karar verirse bu sonuç `Sonra` sütununa olduğu gibi yansır.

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
