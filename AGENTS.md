# Çalışma kuralları (Ödev 7 · Vaka 30: Proje dokümantasyonu)

- Ruby 3.4 kullan. Komutları depo kökünden çalıştır: `ruby uygulama.rb`, `ruby uygulama.rb kontrol [k1..k5]`, `ruby uygulama.rb olc`, `ruby -Itest test/dokuman_test.rb`. Ödev 6: `ruby yenilik.rb`, `ruby -Itest test/innovation_test.rb`.
- Türkçe karakterli yolda `require_relative` bozulabildiği için `lib/` dizinini `$LOAD_PATH`'e `Dir.pwd` ile ekle.
- HTTP için `Net::HTTP`, `URI` ve `JSON` kullan. Anahtarları `GEMINI_API_KEY` ve `OPENROUTER_API_KEY` ortam değişkenlerinden al. Çıktıya, dosyaya veya Git geçmişine yazma.
- Jev seçenekleri `data/secenekler.yml` dosyasında durur ve `hicbiri` zorunludur. Olasılıklar yalnızca karar modelinden gelir. `hicbiri` veya hata gelirse bölüm değiştirilmez, ikinci seçenek uygulanmaz.
- README doğrulayıcısı yalnızca `ruby gorev.rb ...` komutlarını kabuksuz (`Open3`, dizi argümanlarıyla) ve örnek projenin geçici kopyasında çalıştırır. `ornek_proje/` asıl dosyalarını değiştirme.
- `Sil` önerisi yalnızca `CHANGELOG.md` içinde `Kaldırıldı:` kanıtı varsa uygulanır.
- Deney sabitleri `data/senaryolar.yml` dosyasındadır. Sonuçları gördükten sonra hedef görevleri veya gerçek tablosunu değiştirme. Ölçümleri `ruby uygulama.rb olc` ile yeniden üret.
- Ruby kuralları: `Data.define` (OpenStruct yok), `YAML.safe_load_file(..., symbolize_names: true)`, `detect`/`filter_map`/`sort_by`, girdi için `Integer(s, 10, exception: false)`, süre için `CLOCK_MONOTONIC`. Monkey patch ve `method_missing` yasak.
- Ağa çıkan sınıflar bağımlılığı `initialize` ile alır. Testlerde `SahteJev` kullanılır ve testler ağa çıkmaz.
