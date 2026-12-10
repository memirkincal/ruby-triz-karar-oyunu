# TRIZ Karar Oyunu

Ruby terminalinde bir yazılım mühendisliği problemi seçin, iyileştirmenin hangi özelliği bozabileceğini düşünün ve TRIZ matrisinden bir çözüm adayı belirleyin. Gemini Decision 1 veya TypeSafe Jev her aşamada aynı adayları kendi olasılıklarıyla değerlendirir. Tur sonunda karne seçimlerinizi karşılaştırır.

## Kurulum ve çalıştırma

Ruby 3.4 ve Minitest gerekir. `ruby -v` ile sürümü kontrol edin. `require 'minitest/autorun'` yüklenemiyorsa `gem install minitest` ile kurun.

Bir sağlayıcının anahtarını ortam değişkeni olarak tanımlayın. İki anahtar da tanımlıysa CLI Google’ı kullanır.

- `GEMINI_API_KEY` ile doğrudan Gemini Decision 1 kullanılır. Google bu model için ücretsiz katman sunuyor. [Google AI Studio anahtarları](https://aistudio.google.com/apikey) · [Google duyurusu](https://blog.google/innovation-and-ai/technology/developers-tools/gemini-decisions-api/)
- `OPENROUTER_API_KEY` ile TypeSafe Jev 1.14 kullanılır. Giriş tokenları ücretlidir. [OpenRouter anahtarları](https://openrouter.ai/settings/keys) · [Model fiyatı](https://openrouter.ai/typesafe/jev-1.14/)

Windows kullanıcı ortam değişkeni kullanıyorsanız değişiklikten sonra yeni bir terminal açın. Anahtarı betiklere, dosyalara veya komut geçmişine yazmayın.

```sh
ruby yenilik.rb
ruby -Itest test/innovation_test.rb
```

1. Yavaş API için `1`, AI destekli kod inceleme kuyruğu için `2` girin ya da kendi probleminizi yazın. Bu metin karar için seçili API sağlayıcısına gönderilir.
2. İyileştirilecek özelliği ve ardından olumsuz etkilenebilecek özelliği seçin.
3. İki özelliğin oluşturduğu çelişki için sunulan TRIZ adaylarından birini seçin.
4. Karneyi okuyun ve `e` ile yeni tur açın. Bir menüden `q` ile çıkabilirsiniz. Rengi kapatmak için `NO_COLOR` tanımlayın.

Model, her seçim ekranı açıkken `choice` türünde bir Decisions API isteğiyle değerlendirme yapar. Sonraki menünün bağlamını kullanıcının önceki seçimi belirler. `Diğer` veya `Hiçbiri / belirsiz` kararı kullanıcıdan ya da modelden geldiğinde tur çözüm önermeden kapanır. API hatası veya geçersiz yanıt da turu durdurur. [Google Decisions API](https://aistudio.google.com/api-reference/decisions) · [Jev API ve yanıt biçimi](https://openrouter.ai/blog/insights/what-is-jev/)

## Fortune 500 vakası · Workday Sana

Workday, 2026 Fortune 500 listesinde 430. sırada. Şirket, 13 Ekim 2026’da kullanıma sunulduğunu duyurduğu Workday Home deneyiminde Sana’nın, çalışanların doğal dille ifade ettiği istekleri uygun arayüzlerle karşılamak için TypeSafe Jev kullandığını açıklıyor. Örneğin toplantı planlamak isteyen bir çalışan, takvimi açmak için ayrı bir menü aramak zorunda kalmadan etkileşimli takvimi görebiliyor. [Fortune Workday profili](https://fortune.com/company/workday/) · [Workday duyurusu](https://investor.workday.com/news-and-events/press-releases/news-details/2026/Sana-Is-the-New-Workday-Home-A-Dynamic-Agentic-Experience-Built-to-Finish-the-Work-Not-Just-Answer-Questions/default.aspx)

Workday’in yapay zekâ yöneticisi Joel Hellermark, Jev’in mevcut tasarım bileşenleri arasından seçim yaptığını ve hızı buna bağladığını anlatıyor. Bu aşamanın görevi bir bileşen seçmek olduğu için karar modeli, genel amaçlı bir üretken modelin yanıtını üretmesini ve uygulamanın o yanıtı bileşene çevirmesini gerektirmeyen yapılandırılmış bir yol sunuyor. Bu teknik gerekçe, açıklanan işleyişe dayanıyor. Workday duyurusu bu kullanım için sayısal gecikme ölçümü vermiyor. [Workday yöneticisinin açıklaması](https://www.reworked.co/talent-management/workday-is-rebuilding-itself-around-sana-and-its-agents/?trk=public_post_comment-text) · [OpenRouter’ın karar modeli açıklaması](https://openrouter.ai/blog/insights/what-is-jev/)

## Karne ve gecikme

Karne her aşama için iki güçlü adayı, olasılıklarını ve yerel uçtan uca API süresini milisaniye cinsinden gösterir. Ceza, `round(10 × (en yüksek olasılık − seçimin olasılığı))` formülüyle hesaplanır. Puanlar karar modeliyle uyumu gösterir. Üç aşamada da sıfır ceza `Tam Uyum` rozeti kazandırır.

OpenRouter’ın 60 destek talebini sınıflandırdığı ayrı karşılaştırmada medyan süreler Jev 1.13 için 194 ms, GPT Luna için 1.106 ms ve Claude Opus için 1.957 ms. Karne bunları yayımlanmış referans olarak verir. Yerel ölçüm seçili modele yapılan çağrının ağ ve bağlantı süresini de içerir. [OpenRouter ölçümü](https://openrouter.ai/blog/tutorials/jev-vs-llm-when-to-use-each/)

### Örnek terminal çıktısı

Bu karne 2 Aralık 2026’da Google Gemini Decisions API üzerinden tamamlanan **Yavaş API** turundan alındı. Süreler bu çalıştırmada ölçülen uçtan uca değerlerdir.

```text
KARNE
Aşama | Sen | En güçlü iki aday (Gemini Decision 1) | Ceza | API
2. Problem | Yanıt gecikmesi | Yanıt gecikmesi %89.8 / Kaynak tüketimi %6.7 | 0 | 3661 ms
3. Çelişki | Kaynak tüketimi | Kaynak tüketimi %82.4 / Doğruluk ve güvenilirlik %6.2 | 0 | 487 ms
3. TRIZ çözümü | Boyut sınırlı önbellek (3, yerel kalite) | Boyut sınırlı önbellek (3, yerel kalite) %96.7 / Diğer %1.4 | 0 | 407 ms
Toplam ceza 0 / 30 (3 puanlanan aşama)
Rozet: Tam Uyum
OpenRouter karşılaştırması (60 destek talebi, yayımlanmış medyan): Jev 1.13 194 ms | GPT Luna 1.106 ms | Claude Opus 1.957 ms
Seçtiğiniz TRIZ adayı — Boyut sınırlı önbellek (3, yerel kalite): en sıcak veriyi küçük bir bellek katmanında tut
Yeni tur? (e/H) >
```
