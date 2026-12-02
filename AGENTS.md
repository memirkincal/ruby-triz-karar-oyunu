# Ödev 6 çalışma kuralları

- Ruby 3.4 kullan. CLI’ı `ruby yenilik.rb`, ağsız testleri `ruby -Itest test/innovation_test.rb` ile çalıştır.
- HTTP için `Net::HTTP`, `URI` ve `JSON` kullan. Yanıtın JSON anahtarları string olarak kalır. Zorunlu alanlara `fetch` ile eriş. Monkey patch ve `method_missing` kullanma.
- Google AI Studio anahtarını `GEMINI_API_KEY`, OpenRouter anahtarını `OPENROUTER_API_KEY` ortam değişkeninden al. Anahtarları çıktıya, dosyaya veya Git geçmişine yazma.
- Her seçimde kullanıcı ve karar modeli aynı adayları görmeli. Modelin yanıtı karnede açıklanmalı. `other`, `none` veya geçersiz API yanıtında tur çözüm önermeden tamamlanmalı.
- Testlerde ağ istemcisinin taşıma katmanını değiştir. README’de canlı API ölçümlerini, yayımlanmış ölçümleri ve test örneklerini açıkça etiketle.
