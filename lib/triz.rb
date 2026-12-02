# frozen_string_literal: true

module Triz
  PROBLEMS = {
    'latency' => 'Yanıt gecikmesi: kullanıcının veya istemcinin bir işlem için beklediği süre',
    'resources' => 'Kaynak tüketimi: CPU, bellek ve altyapı maliyeti',
    'reliability' => 'Doğruluk ve güvenilirlik: tutarsız veri, hatalı sonuç veya kesinti riski',
    'review' => 'Kod inceleme kapasitesi: değişiklikleri inceleme hızı ve inceleme kuyruğu',
    'maintenance' => 'Bakım yükü: sistemi anlama, değiştirme ve işletme maliyeti'
  }.freeze

  ABSTENTIONS = {
    'other' => 'Diğer: durum açık, ancak uygun seçenek listede yok',
    'none' => 'Hiçbiri / belirsiz: bu aşama için yeterli bilgi veya geçerli bir aday yok'
  }.freeze

  # Her satır, bir özelliği iyileştirirken diğerini korumak için iki müdahale verir.
  MATRIX = {
    'latency' => {
      'resources' => { 'bounded_cache' => 'Boyut sınırlı önbellek (3, yerel kalite): en sıcak veriyi küçük bir bellek katmanında tut',
                       'stream' => 'Akış halinde işleme (1, bölümleme): veriyi belleğe yığmadan parçalar hâlinde işle' },
      'reliability' => { 'versioned_cache' => 'Sürüm kontrollü önbellek (23, geri bildirim): yazmada ilgili önbellek sürümünü geçersiz kıl',
                         'async_outbox' => 'İşlemsel outbox (10, önceden eylem): arka plan işini veri değişikliğiyle aynı işlemde kaydet' },
      'review' => { 'profile_first' => 'Önce profille (3, yerel kalite): hız değişikliğini ölçülen en dar kod yoluyla sınırla',
                    'small_prs' => 'Küçük PR’lar (1, bölümleme): hız iyileştirmesini bağımsız, ölçülebilir değişikliklere ayır' },
      'maintenance' => { 'indexed_query' => 'Hedefli indeks (3, yerel kalite): en yavaş sorguyu tek noktada iyileştir',
                         'cache_adapter' => 'Önbellek adaptörü (24, aracı): hızlandırma mantığını tek bir arayüz arkasında tut' }
    },
    'resources' => {
      'latency' => { 'adaptive_pool' => 'Uyarlanan işçi havuzu (15, dinamiklik): kapasiteyi kuyruk bekleme süresine göre ayarla',
                     'coalesce' => 'İstek birleştirme (5, birleştirme): eşzamanlı özdeş hesaplamaları tek çalıştırmada paylaş' },
      'reliability' => { 'backpressure' => 'Geri basınç (23, geri bildirim): kapasite düşerken kuyruğa kabulü kontrollü azalt',
                         'isolate' => 'İş yükü izolasyonu (2, ayırma): toplu işleri ayırıp kritik işlemlere kaynak ayır' },
      'review' => { 'quota_config' => 'Merkezi kota ayarı (5, birleştirme): tekrarlanan kaynak sınırlarını tek incelenebilir yapılandırmaya al',
                    'one_hotspot' => 'Tek darboğazı düzelt (3, yerel kalite): tasarrufu en pahalı işlevde küçük bir PR ile yap' },
      'maintenance' => { 'retention' => 'Saklama politikası (2, ayırma): sıcak veriyi arşivden ayırıp otomatik temizleme uygula',
                         'shared_pool' => 'Paylaşılan bağlantı havuzu (5, birleştirme): servis içindeki yinelenen havuzları birleştir' }
    },
    'reliability' => {
      'latency' => { 'staged_checks' => 'Kademeli doğrulama (1, bölümleme): kritik kontrolleri eşzamanlı çalıştır, yalnızca kritik olmayanları arka plana al',
                     'precompute' => 'Önceden doğrulama (10, önceden eylem): değişmeyen kural ve şemaları istekten önce hazırla' },
      'resources' => { 'selective_retry' => 'Seçici tekrar (3, yerel kalite): yalnızca geçici hatalarda sınırlı tekrar yap',
                       'sample_audit' => 'Örneklem denetimi (26, kopyalama): pahalı ek kontrolleri üretimi temsil eden bir örneklemde çalıştır' },
      'review' => { 'contract_tests' => 'Sözleşme testleri (10, önceden eylem): tekrar eden uyumluluk kontrollerini inceleme öncesinde çalıştır',
                    'risk_review' => 'Risk bazlı inceleme (3, yerel kalite): uzman incelemesini yüksek etkili değişikliklere odakla' },
      'maintenance' => { 'shared_validation' => 'Ortak doğrulama (5, birleştirme): yinelenen veri kurallarını tek bir bileşende topla',
                         'failure_adapter' => 'Hata adaptörü (24, aracı): tekrar, zaman aşımı ve hata eşlemeyi bir arayüzle standartlaştır' }
    },
    'review' => {
      'latency' => { 'fast_ci' => 'Hızlı CI geçidi (3, yerel kalite): etkilenen modülleri önce test ederek geri bildirimi hızlandır',
                     'parallel_ci' => 'Paralel kontroller (20, yararlı eylemi sürdürme): bağımsız kontrol ve inceleme işlerini eşzamanlı başlat' },
      'resources' => { 'incremental_ci' => 'Artımlı test (2, ayırma): değişiklikle ilgili kontrolleri her PR’da, geniş paketi planlı çalıştır',
                       'reuse_artifacts' => 'Derleme çıktısını paylaş (5, birleştirme): aynı artefaktı bağımsız CI işlerinde tekrar kullan' },
      'reliability' => { 'risk_review' => 'Risk bazlı inceleme (3, yerel kalite): yüksek riskli değişikliklerde uzman onayı iste',
                         'staged_validation' => 'Kademeli doğrulama (10, önceden eylem): hızlı ve zorunlu kontrollerden sonra kapsamlı testleri birleştirmeden önce çalıştır' },
      'maintenance' => { 'pr_template' => 'PR şablonu (10, önceden eylem): inceleme için gereken kanıtı tek biçimde topla',
                         'shared_rules' => 'Ortak inceleme kuralları (5, birleştirme): depolardaki tekrarlı yapılandırmayı ortak kurallarla değiştir' }
    },
    'maintenance' => {
      'latency' => { 'thin_adapter' => 'İnce adaptör (24, aracı): iş mantığını ayırırken sıcak yola ağ çağrısı ekleme',
                     'compile_config' => 'Önceden derlenen kurallar (10, önceden eylem): bakımı kolay kuralları başlatma sırasında çalıştırılabilir biçime dönüştür' },
      'resources' => { 'lazy_load' => 'İhtiyaca göre yükle (15, dinamiklik): ortak modülleri yalnızca kullanıldığında başlat',
                       'split_runtime' => 'Çalışma zamanını ayır (2, ayırma): yönetim kodunu bellek kısıtlı çalışanlardan çıkar' },
      'reliability' => { 'incremental_replace' => 'Kademeli değiştirme (1, bölümleme): eski bileşeni parça parça taşı ve dönüş yolunu koru',
                         'shadow_compare' => 'Gölge karşılaştırma (26, kopyalama): yeni uygulamayı etkisiz çalıştırıp çıktısını eskisiyle kıyasla' },
      'review' => { 'split_refactor' => 'Refaktörü böl (1, bölümleme): yapısal değişiklikleri küçük, davranışı koruyan PR’lara ayır',
                    'characterization' => 'Davranış testleri (10, önceden eylem): taşımadan önce mevcut çıktıları testlerle sabitle' }
    }
  }.freeze

  def self.solutions(problem, impact)
    MATRIX.fetch(problem).fetch(impact).merge(ABSTENTIONS)
  end
end
