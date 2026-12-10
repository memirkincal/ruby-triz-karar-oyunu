# frozen_string_literal: true

require 'minitest/autorun'
require 'stringio'
$LOAD_PATH.unshift(File.join(Dir.pwd, 'lib'))
require 'decision_client'
require 'bolum_karari'
require 'dokuman_cli'

# Ağa çıkmayan testler. SahteJev, DecisionClient ile aynı #decide mesajına cevap verir.
class DokumanTest < Minitest::Test
  KOK = Dir.pwd
  Sonuc = DecisionClient::Result

  class SahteJev
    attr_reader :durumlar

    # cevaplar: bölüm başlığı => seçim; listede olmayan bölüm varsayilan'ı alır
    def initialize(cevaplar = {}, varsayilan: 'guncel', hata: nil)
      @cevaplar = cevaplar
      @varsayilan = varsayilan
      @hata = hata
      @durumlar = Queue.new
    end

    def decide(state:, instructions:, options:)
      @durumlar << [state, instructions, options]
      return Sonuc.new(choice: nil, probabilities: nil, milliseconds: 3, error: @hata) if @hata

      secim = @cevaplar.fetch(state.fetch(:bolum), @varsayilan)
      kalan = (options.keys - [secim])
      olasiliklar = kalan.to_h { [it, 0.1 / kalan.size] }.merge(secim => 0.9)
      Sonuc.new(choice: secim, probabilities: olasiliklar, milliseconds: 7, error: nil)
    end
  end

  # Senaryonun bilinen gerçeğini söyleyen sahte model (kontrolsüz bölüme hicbiri).
  def gercekci_jev(senaryo)
    belge = ReadmeBelgesi.oku(File.join(KOK, 'ornek_proje/README.md'))
    cevaplar = belge.bolumler.to_h do |b|
      [b.baslik, b.kontrollu? ? senaryo.gercek_durum(b.anahtar) : BolumKarari::HICBIRI]
    end
    SahteJev.new(cevaplar)
  end

  def cli(jev = SahteJev.new, girdi: StringIO.new, cikti: StringIO.new)
    karar = BolumKarari.yukle(istemci: jev, yol: File.join(KOK, 'data/secenekler.yml'))
    DokumanCLI.new(kok: KOK, karar:, girdi:, cikti:)
  end

  def deney = Senaryo.yukle(File.join(KOK, 'data/senaryolar.yml'))
  def readme = ReadmeBelgesi.oku(File.join(KOK, 'ornek_proje/README.md'))

  def kos(senaryo_kodu, jev)
    c = cli(jev)
    c.kos(c.deney.bul(senaryo_kodu), c.ayrintili_readme, onay: ->(_) { true }, cikti: StringIO.new)
  end

  # ---- README ayrıştırma ----
  def test_readme_bolumleri_ve_kontrol_bloklari_okunur
    belge = readme
    assert_equal %w[surum yardim ekle listele json disa_aktar], belge.kontrollu_bolumler.map(&:kimlik)
    json = belge.bul('json')
    assert_equal 'ruby gorev.rb listele --bicim json', json.komut
    assert_match(/\A\[\{"id":1/, json.beklenen)
    assert_match(/tek satır JSON/, json.amac)
    refute belge.bul('Büyük listeler').kontrollu?
  end

  def test_duzeltme_ve_silme_diger_ayrintiyi_korur
    belge = readme
    duzeltilmis = belge.duzelt('surum', beklenen: 'gorev 9.9.9')
    assert_equal 'gorev 9.9.9', duzeltilmis.bul('surum').beklenen
    assert_equal belge.to_s.sub('gorev 1.0.0', 'gorev 9.9.9'), duzeltilmis.to_s
    silinmis = belge.sil('disa_aktar')
    assert_nil silinmis.bul('disa_aktar')
    assert_equal belge.bolumler.size - 1, silinmis.bolumler.size
    assert_raises(KeyError) { belge.sil('yok') }
  end

  # ---- Komut kontrolü ----
  def test_taban_surumde_tum_kontroller_gecer
    Senaryo.hazirla(File.join(KOK, 'ornek_proje'), nil) do |dizin|
      sonuclar = KomutKontrolu.new.kontrol_et(readme, dizin)
      assert_equal [:gecti] * 6 + [:kontrol_yok], sonuclar.map(&:durum)
    end
  end

  def test_her_senaryoda_dogrulayici_bilinen_gercegi_bulur
    deney.senaryolar.each do |senaryo|
      Senaryo.hazirla(File.join(KOK, 'ornek_proje'), senaryo) do |dizin|
        sonuclar = KomutKontrolu.new.kontrol_et(readme, dizin)
        assert_equal senaryo.gercek.keys.sort, sonuclar.select(&:basarisiz?).map(&:anahtar).sort, senaryo.kod
      end
    end
  end

  def test_cikis_kodu_hatasi_ve_cikti_farki_ayri_raporlanir
    Senaryo.hazirla(File.join(KOK, 'ornek_proje'), deney.bul('k1')) do |dizin|
      sonuclar = KomutKontrolu.new.kontrol_et(readme, dizin).to_h { [it.anahtar, it] }
      assert_equal :cikti_farki, sonuclar.fetch('surum').durum
      assert_equal 'gorev 1.1.0', sonuclar.fetch('surum').gerceklesen
      assert_equal :cikis_kodu, sonuclar.fetch('json').durum
      assert_equal 2, sonuclar.fetch('json').cikis_kodu
    end
  end

  def test_izinsiz_komut_calistirilmaz
    belge = ReadmeBelgesi.new("## Tehlikeli\n<!-- kontrol: x -->\n\n```sh\nrm -rf .\n```\n\n```text\n\n```\n")
    Senaryo.hazirla(File.join(KOK, 'ornek_proje'), nil) do |dizin|
      assert_equal :reddedildi, KomutKontrolu.new.kontrol_et(belge, dizin).first.durum
      assert File.exist?(File.join(dizin, 'gorev.rb'))
    end
  end

  # ---- Sürüm notları ve düzeltme ----
  def test_surum_notlarindan_yeniden_adlandirma_ve_kaldirma_kaniti
    Senaryo.hazirla(File.join(KOK, 'ornek_proje'), deney.bul('k3')) do |dizin|
      assert_equal({ 'yardim' => 'help' }, Senaryo::SurumNotlari.oku(dizin).yeniden_adlandirmalar)
    end
    Senaryo.hazirla(File.join(KOK, 'ornek_proje'), deney.bul('k5')) do |dizin|
      notlar = Senaryo::SurumNotlari.oku(dizin)
      assert notlar.kaldirma_kaniti?('ruby gorev.rb disa-aktar csv')
      refute notlar.kaldirma_kaniti?('ruby gorev.rb listele --bicim json')
    end
  end

  def test_yeniden_adlandirilan_alt_komut_duzeltilir_ve_yeniden_kontrol_gecer
    Senaryo.hazirla(File.join(KOK, 'ornek_proje'), deney.bul('k3')) do |dizin|
      sonuc = Duzeltici.new.bayat_duzelt(readme, 'yardim', dizin, Senaryo::SurumNotlari.oku(dizin))
      assert sonuc.basarili
      assert_equal 'ruby gorev.rb help', sonuc.belge.bul('yardim').komut
      assert_match(/help\z/, sonuc.belge.bul('yardim').beklenen)
      assert_equal 'Kullanılabilir komutların listesini görün.', sonuc.belge.bul('yardim').amac
    end
  end

  def test_kaldirma_kaniti_yoksa_sil_uygulanmaz
    Senaryo.hazirla(File.join(KOK, 'ornek_proje'), deney.bul('k1')) do |dizin|
      sonuc = Duzeltici.new.sil(readme, 'json', Senaryo::SurumNotlari.oku(dizin))
      refute sonuc.basarili
      refute_nil sonuc.belge.bul('json')
    end
  end

  # ---- Jev kararı ----
  def test_secenekler_data_dosyasindan_gelir_ve_hicbiri_icerir
    karar = BolumKarari.yukle(istemci: SahteJev.new, yol: File.join(KOK, 'data/secenekler.yml'))
    assert_equal %w[guncel bayat sil hicbiri], karar.secenekler.map(&:kod)
    assert_equal 'Hiçbiri', karar.etiket('hicbiri')
  end

  def test_karar_ayristirma
    tamam = BolumKarari.yorumla('surum', Sonuc.new(choice: 'bayat', probabilities: { 'bayat' => 0.8, 'guncel' => 0.2 },
                                                   milliseconds: 12, error: nil))
    assert_equal [:tamam, 'bayat', 12], [tamam.durum, tamam.secim, tamam.ms]
    assert_equal %w[bayat guncel], tamam.siralama.map(&:first)
    hicbiri = BolumKarari.yorumla('x', Sonuc.new(choice: 'hicbiri', probabilities: { 'hicbiri' => 1.0 },
                                                 milliseconds: 5, error: nil))
    assert hicbiri.hicbiri?
    hata = BolumKarari.yorumla('x', Sonuc.new(choice: nil, probabilities: nil, milliseconds: 5, error: 'zaman aşımı'))
    assert hata.hata?
    assert_raises(NoMatchingPatternError) do
      BolumKarari.yorumla('x', Sonuc.new(choice: nil, probabilities: nil, milliseconds: 5, error: nil))
    end
  end

  def test_jeve_bolum_kontrol_sonucu_ve_surum_notu_gider
    jev = SahteJev.new
    kos('k1', jev)
    durumlar = Array.new(jev.durumlar.size) { jev.durumlar.pop }
    json, _talimat, secenekler = durumlar.detect { it.first.fetch(:bolum) == 'JSON çıktısı' }
    assert_equal %w[guncel bayat sil hicbiri], secenekler.keys
    assert_match(/çıkış kodu 2/, json.dig(:kontrol, :durum))
    assert_equal ['Değişti: `--bicim` seçeneği `--format` oldu.'], json.fetch(:surum_notlari)
  end

  # ---- Uçtan uca geri besleme döngüsü ----
  def test_jev_gercegi_bulursa_bayat_oran_sifira_iner_kapsam_korunur
    deney.senaryolar.each do |senaryo|
      kosu = kos(senaryo.kod, gercekci_jev(senaryo))
      assert_equal 100.0, kosu.once_kapsam.yuzde, senaryo.kod
      assert_operator kosu.once_bayat.yuzde, :>, 0, senaryo.kod
      assert_equal 100.0, kosu.sonra_kapsam.yuzde, senaryo.kod
      assert_equal 0.0, kosu.sonra_bayat.yuzde, senaryo.kod
      assert_equal 7, kosu.isabet.pay, senaryo.kod
      refute_nil kosu.belge.bul('Büyük listeler'), 'Hiçbiri bölümü olduğu gibi kalır'
    end
  end

  def test_hicbiri_secilirse_cevap_uydurulmaz_ve_bolum_degismez
    kosu = kos('k1', SahteJev.new(varsayilan: 'hicbiri'))
    assert kosu.kararlar.all?(&:hicbiri?)
    assert_empty kosu.duzeltmeler
    assert_equal readme.to_s, kosu.belge.to_s
    assert_equal kosu.once_bayat, kosu.sonra_bayat
  end

  def test_kanitsiz_sil_onerisi_bolumu_silmez
    kosu = kos('k1', SahteJev.new({ 'JSON çıktısı' => 'sil' }))
    refute_nil kosu.belge.bul('json')
    assert_equal 100.0, kosu.sonra_kapsam.yuzde
    refute kosu.duzeltmeler.detect { it[:bolum] == 'json' }.fetch(:basarili)
  end

  def test_jev_hatasinda_bolumler_degismez
    kosu = kos('k2', SahteJev.new(hata: 'Google Gemini API bağlantısı kurulamadı veya kesildi.'))
    assert kosu.kararlar.all?(&:hata?)
    assert_equal readme.to_s, kosu.belge.to_s
  end

  def test_demo_gecersiz_girdiyi_tekrar_sorar_ve_karar_suresini_gosterir
    cikti = StringIO.new
    c = cli(gercekci_jev(deney.bul('k2')), girdi: StringIO.new("08x\n9\n2\ne\nh\n"), cikti:)
    assert_equal 0, c.demo
    metin = cikti.string
    assert_equal 2, metin.scan('arası bir sayı girin').size
    assert_match(/Sürümü görmek\s+→ Bayat\s+7 ms/, metin)
    assert_match(/Büyük listeler: Jev 'Hiçbiri' dedi/, metin)
    assert_match(/Bayat oranı \(%\):\s+önce 33.3 \(2\/6\)  →  sonra 16.7 \(1\/6\)/, metin)
    assert_match(/Jev karar süresi:\s+ortalama 7.0 ms/, metin)
  ensure
    FileUtils.rm_f(File.join(KOK, 'sonuclar', 'README.k2.duzeltilmis.md'))
  end

  # ---- Ölçüm ----
  def test_olcum_formulleri_ve_rozet
    assert_equal 33.3, Olcum::Oran.new(pay: 2, payda: 6).yuzde
    assert_equal '0.0 (0/0)', Olcum::Oran.new(pay: 0, payda: 0).to_s
    kisa = ReadmeBelgesi.oku(File.join(KOK, 'ornek_proje/README.kisa.md'))
    assert_equal 33.3, Olcum.kapsam(kisa, deney.hedef_gorevler).yuzde
    assert_equal 'Taze README', Olcum.rozet(0.0)
    assert_equal 'Bakımlı', Olcum.rozet(16.7)
    assert_equal 'Arşivlik', Olcum.rozet(50.0)
  end
end
