# TRIZ Karar Oyunu

Ruby terminalinde bir yazılım mühendisliği problemi seçin, iyileştirmenin hangi özelliği bozabileceğini düşünün ve TRIZ matrisinden bir çözüm adayı belirleyin. TypeSafe Jev her aşamada aynı adayları kendi olasılıklarıyla değerlendirir. Tur sonunda karne seçimlerinizi karşılaştırır.

## Kurulum ve çalıştırma

Ruby 3.4 ve Minitest gerekir. `ruby -v` ile sürümü kontrol edin. `require 'minitest/autorun'` yüklenemiyorsa `gem install minitest` ile kurun.

Bir [OpenRouter API anahtarı](https://openrouter.ai/settings/keys) oluşturup `OPENROUTER_API_KEY` ortam değişkeni olarak tanımlayın. Windows kullanıcı ortam değişkeni kullanıyorsanız değişiklikten sonra yeni bir terminal açın. Anahtarı betiklere, dosyalara veya komut geçmişine yazmayın. Jev 1.14’ün giriş tokenları ücretlidir. [OpenRouter model ve fiyat sayfası](https://openrouter.ai/typesafe/jev-1.14/)

```sh
ruby yenilik.rb
ruby -Itest test/innovation_test.rb
```

1. Yavaş API için `1`, AI destekli kod inceleme kuyruğu için `2` girin ya da kendi probleminizi yazın. Bu metin karar için OpenRouter’a gönderilir.
2. İyileştirilecek özelliği ve ardından olumsuz etkilenebilecek özelliği seçin.
3. İki özelliğin oluşturduğu çelişki için sunulan TRIZ adaylarından birini seçin.
4. Karneyi okuyun ve `e` ile yeni tur açın. Bir menüden `q` ile çıkabilirsiniz. Rengi kapatmak için `NO_COLOR` tanımlayın.

Jev her seçim ekranı açıkken `choice` türünde bir Decisions API isteğiyle değerlendirme yapar. Sonraki menünün bağlamını kullanıcının önceki seçimi belirler. `Diğer` veya `Hiçbiri / belirsiz` kararı kullanıcıdan ya da Jev’den geldiğinde tur çözüm önermeden kapanır. API hatası veya geçersiz yanıt da turu durdurur. [Jev API ve yanıt biçimi](https://openrouter.ai/blog/insights/what-is-jev/)

## Fortune 500 vakası · Workday Sana

Workday, 2026 Fortune 500 listesinde 430. sırada. Şirket, 13 Ekim 2026’da kullanıma sunulduğunu duyurduğu Workday Home deneyiminde Sana’nın, çalışanların doğal dille ifade ettiği istekleri uygun arayüzlerle karşılamak için TypeSafe Jev kullandığını açıklıyor. Örneğin toplantı planlamak isteyen bir çalışan, takvimi açmak için ayrı bir menü aramak zorunda kalmadan etkileşimli takvimi görebiliyor. [Fortune Workday profili](https://fortune.com/company/workday/) · [Workday duyurusu](https://investor.workday.com/news-and-events/press-releases/news-details/2026/Sana-Is-the-New-Workday-Home-A-Dynamic-Agentic-Experience-Built-to-Finish-the-Work-Not-Just-Answer-Questions/default.aspx)

Workday’in yapay zekâ yöneticisi Joel Hellermark, Jev’in mevcut tasarım bileşenleri arasından seçim yaptığını ve hızı buna bağladığını anlatıyor. Bu aşamanın görevi bir bileşen seçmek olduğu için karar modeli, genel amaçlı bir üretken modelin yanıtını üretmesini ve uygulamanın o yanıtı bileşene çevirmesini gerektirmeyen yapılandırılmış bir yol sunuyor. Bu teknik gerekçe, açıklanan işleyişe dayanıyor. Workday duyurusu bu kullanım için sayısal gecikme ölçümü vermiyor. [Workday yöneticisinin açıklaması](https://www.reworked.co/talent-management/workday-is-rebuilding-itself-around-sana-and-its-agents/?trk=public_post_comment-text) · [OpenRouter’ın karar modeli açıklaması](https://openrouter.ai/blog/insights/what-is-jev/)

## Karne ve gecikme

Karne her aşama için iki güçlü adayı, olasılıklarını ve yerel uçtan uca API süresini milisaniye cinsinden gösterir. Ceza, `round(10 × (en yüksek olasılık − seçimin olasılığı))` formülüyle hesaplanır. Puanlar Jev ile uyumu gösterir. Üç aşamada da sıfır ceza `Tam Uyum` rozeti kazandırır.

OpenRouter’ın 60 destek talebini sınıflandırdığı ayrı karşılaştırmada medyan süreler Jev 1.13 için 194 ms, GPT Luna için 1.106 ms ve Claude Opus için 1.957 ms. Karne bunları yayımlanmış referans olarak verir. Yerel ölçüm Jev 1.14 çağrısının ağ ve bağlantı süresini de içerir. [OpenRouter ölçümü](https://openrouter.ai/blog/tutorials/jev-vs-llm-when-to-use-each/)

### Örnek terminal çıktısı

Bu örnek karne, testlerdeki sahte karar dağılımlarını ve temsili süreleri gösterir.

```text
KARNE
Aşama | Sen | Jev’in en güçlü iki adayı | Ceza | API
2. Problem | Yanıt gecikmesi | Yanıt gecikmesi %100.0 / Bakım yükü %0.0 | 0 | 0 ms
3. Çelişki | Kaynak tüketimi | Kaynak tüketimi %100.0 / Bakım yükü %0.0 | 0 | 0 ms
3. TRIZ çözümü | Akış halinde işleme (1, bölümleme) | Boyut sınırlı önbellek (3, yerel kalite) %100.0 / Akış halinde işleme (1, bölümleme) %0.0 | 10 | 0 ms
Toplam ceza 10 / 30 (3 puanlanan aşama)
OpenRouter karşılaştırması (60 destek talebi, yayımlanmış medyan): Jev 1.13 194 ms | GPT Luna 1.106 ms | Claude Opus 1.957 ms
Seçtiğiniz TRIZ adayı — Akış halinde işleme (1, bölümleme): veriyi belleğe yığmadan parçalar hâlinde işle
Yeni tur? (e/H) >
```
