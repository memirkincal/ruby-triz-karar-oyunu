# frozen_string_literal: true

require 'json'
require 'stringio'
require 'bolum_karari'
require 'duzeltici'
require 'komut_kontrolu'
require 'olcum'
require 'readme_belgesi'
require 'senaryo'

# Vaka 30 — Proje dokümantasyonu. README komutlarını çalıştırıp doğrulayan CLI.
#   demo   : bir senaryoda kontrol → Jev önerisi → onaylı düzeltme → yeniden kontrol → karne
#   kontrol: yalnızca komut kontrolü (anahtar gerekmez, self-servis)
#   olc    : 5 senaryoda önce/sonra ölçümü, sonuçları README'ye yazar
class DokumanCLI
  Kosu = Data.define(:senaryo, :once_kapsam, :once_bayat, :sonra_kapsam, :sonra_bayat,
                     :kararlar, :isabet, :duzeltmeler, :belge, :toplam_ms)

  ISARET = { gecti: '✓', kontrol_yok: '·' }.freeze
  OLCUM_BASLA = '<!-- OLCUM:BASLA -->'
  OLCUM_BITIR = '<!-- OLCUM:BITIR -->'
  OLCUM_AYRINTI_BASLA = '<!-- OLCUM_AYRINTI:BASLA -->'
  OLCUM_AYRINTI_BITIR = '<!-- OLCUM_AYRINTI:BITIR -->'

  def initialize(kok:, karar: nil, girdi: $stdin, cikti: $stdout, kontrol: KomutKontrolu.new)
    @kok = kok
    @karar = karar
    @girdi = girdi
    @cikti = cikti
    @kontrol = kontrol
    @duzeltici = Duzeltici.new(kontrol:)
    @deney = Senaryo.yukle(yol('data/senaryolar.yml'))
  end

  attr_reader :deney

  def yol(*parcalar) = File.join(@kok, *parcalar)
  def ayrintili_readme = ReadmeBelgesi.oku(yol('ornek_proje/README.md'))
  def kisa_readme = ReadmeBelgesi.oku(yol('ornek_proje/README.kisa.md'))

  # ---- kontrol (self-servis, anahtarsız) ----
  def kontrol(kod = nil)
    senaryo = kod && senaryo_bul(kod)
    Senaryo.hazirla(yol('ornek_proje'), senaryo) do |dizin|
      @cikti.puts "Kontrol: ornek_proje/README.md · proje: #{senaryo ? "#{senaryo.kod} #{senaryo.ozet}" : 'taban sürüm 1.0.0'}"
      sonuclar = @kontrol.kontrol_et(ayrintili_readme, dizin)
      kontrolleri_yaz(sonuclar)
      @cikti.puts "Bayat oranı: %#{Olcum.bayat(sonuclar)}"
      sonuclar.any?(&:basarisiz?) ? 1 : 0
    end
  end

  # ---- demo ----
  def demo(kod = nil)
    senaryo = kod ? senaryo_bul(kod) : senaryo_sor
    return 0 unless senaryo

    kosu = kos(senaryo, ayrintili_readme, onay: method(:onay_iste), cikti: @cikti)
    karne(kosu)
    hedef = yol('sonuclar', "README.#{senaryo.kod}.duzeltilmis.md")
    FileUtils.mkdir_p(File.dirname(hedef))
    File.write(hedef, kosu.belge.to_s)
    @cikti.puts "Düzeltilmiş README çalışma kopyası: sonuclar/#{File.basename(hedef)} (asıl dosyaya dokunulmadı)"
    0
  end

  # Tek senaryo: kontrol → Jev → geri besleme döngüsü. onay: ->(soru) { true/false }
  def kos(senaryo, belge, onay:, cikti:)
    t0 = Process.clock_gettime(Process::CLOCK_MONOTONIC, :millisecond)
    Senaryo.hazirla(yol('ornek_proje'), senaryo) do |dizin|
      notlar = Senaryo::SurumNotlari.oku(dizin)
      hedefler = deney.hedefler(senaryo)
      cikti.puts "\nSenaryo #{senaryo.kod} — #{senaryo.ad}: #{senaryo.ozet}"
      cikti.puts "\n[1] KOMUT KONTROLÜ (teknik sonuç, Jev'den bağımsız)"
      once = @kontrol.kontrol_et(belge, dizin)
      kontrolleri_yaz(once, cikti)

      cikti.puts "\n[2] JEV ÖNERİSİ (karar modeli: olasılıklar ve karar süresi)"
      kararlar = @karar.kararlar(belge.bolumler, once, notlar)
      kararlar.each { karar_yaz(it, belge.bul(it.anahtar), cikti) }

      cikti.puts "\n[3] GERİ BESLEME (son karar geliştiricide)"
      yeni, duzeltmeler = geri_besleme(belge, once, kararlar, dizin, notlar, onay, cikti)
      sonra = @kontrol.kontrol_et(yeni, dizin)

      Kosu.new(senaryo:, once_kapsam: Olcum.kapsam(belge, hedefler), once_bayat: Olcum.bayat(once),
               sonra_kapsam: Olcum.kapsam(yeni, hedefler), sonra_bayat: Olcum.bayat(sonra),
               kararlar:, isabet: isabet(senaryo, once, kararlar), duzeltmeler:, belge: yeni,
               toplam_ms: Process.clock_gettime(Process::CLOCK_MONOTONIC, :millisecond) - t0)
    end
  end

  # ---- olc: 5 eşleştirilmiş koşu ----
  def olc
    sessiz = StringIO.new
    satirlar = deney.senaryolar.map do |senaryo|
      @cikti.print "#{senaryo.kod} #{senaryo.ad}… "
      kisa = Senaryo.hazirla(yol('ornek_proje'), senaryo) do |dizin|
        [Olcum.kapsam(kisa_readme, deney.hedefler(senaryo)), Olcum.bayat(@kontrol.kontrol_et(kisa_readme, dizin))]
      end
      kosu = kos(senaryo, ayrintili_readme, onay: ->(_) { true }, cikti: sessiz)
      hatalar = kosu.kararlar.select(&:hata?)
      @cikti.puts hatalar.empty? ? "#{ortalama_ms(kosu)} ms" : "Jev hatası: #{hatalar.first.hata}"
      satir(senaryo, kisa, kosu)
    end
    if satirlar.any? { it.fetch(:jev_hata).positive? }
      @cikti.puts 'Ölçüm tamamlanamadı. Önceki ölçüm sonuçları korundu.'
      return 1
    end

    sonuc_yaz(satirlar)
    0
  end

  private

  def senaryo_bul(kod)
    deney.bul(kod) or raise ArgumentError, "Bilinmeyen senaryo: #{kod}. Seçenekler: #{deney.senaryolar.map(&:kod).join(', ')}"
  end

  def senaryo_sor
    @cikti.puts 'Bir proje değişikliği seçin:'
    deney.senaryolar.each.with_index(1) { |s, i| @cikti.puts format(' %d) %-32s %s', i, s.ad, s.ozet) }
    loop do
      @cikti.print '> '
      satir = @girdi.gets or return nil
      no = Integer(satir.strip, 10, exception: false)
      return deney.senaryolar[no - 1] if no&.between?(1, deney.senaryolar.size)

      @cikti.puts "1-#{deney.senaryolar.size} arası bir sayı girin."
    end
  end

  def onay_iste(soru)
    @cikti.print "    #{soru} (e/H) > "
    @girdi.gets.to_s.strip.downcase == 'e'
  end

  def kontrolleri_yaz(sonuclar, cikti = @cikti)
    sonuclar.each do |s|
      cikti.puts format('  %s %-24s %s', ISARET.fetch(s.durum, '✗'), s.baslik, s.aciklama)
      next unless s.basarisiz?

      cikti.puts "      komut      : #{s.komut}"
      cikti.puts "      beklenen   : #{s.beklenen.to_s.lines.first(3).map(&:chomp).join(' ⏎ ')}"
      cikti.puts "      gerçekleşen: #{s.gerceklesen.to_s.lines.first(3).map(&:chomp).join(' ⏎ ')}"
    end
  end

  def karar_yaz(karar, bolum, cikti)
    if karar.hata?
      return cikti.puts(format('  %-24s HATA: %s (%d ms)', bolum.baslik, karar.hata, karar.ms))
    end

    dagilim = karar.siralama.first(3).map { |kod, p| format('%s %%%.1f', @karar.etiket(kod), 100 * p) }.join(' · ')
    cikti.puts format('  %-24s → %-8s %5d ms   [%s]', bolum.baslik, @karar.etiket(karar.secim), karar.ms, dagilim)
  end

  def geri_besleme(belge, once, kararlar, dizin, notlar, onay, cikti)
    duzeltmeler = []
    kararlar.zip(once).each do |karar, kontrol|
      ad = kontrol.baslik
      case [karar.durum, karar.secim]
      in [:hata, _]
        cikti.puts "  #{ad}: Jev'e ulaşılamadı; bölüm için karar verilmedi."
      in [:hicbiri, _]
        cikti.puts "  #{ad}: Jev 'Hiçbiri' dedi. Karar açık bırakıldı, ikinci seçenek uygulanmadı."
      in [:tamam, 'guncel']
        cikti.puts "  #{ad}: Jev 'Güncel' dedi ama kontrol başarısız — inceleme önerilir." if kontrol.basarisiz?
      in [:tamam, 'bayat'] if kontrol.komut.nil?
        cikti.puts "  #{ad}: Jev 'Bayat' dedi ama bölümde komut yok — elle inceleme gerekli."
      in [:tamam, 'bayat']
        next unless onay.call("#{ad}: Jev 'Bayat' dedi. Komut/çıktı düzeltilip yeniden kontrol edilsin mi?")

        sonuc = @duzeltici.bayat_duzelt(belge, kontrol.anahtar, dizin, notlar)
        belge = sonuc.belge
        duzeltmeler << { bolum: kontrol.anahtar, islem: 'düzelt', basarili: sonuc.basarili, adimlar: sonuc.aciklama }
        sonuc.aciklama.each { cikti.puts "      #{it}" }
        cikti.puts "      yeniden kontrol: #{sonuc.basarili ? '✓ GEÇTİ' : '✗ hâlâ başarısız'}"
      in [:tamam, 'sil']
        next unless onay.call("#{ad}: Jev 'Sil' dedi. Bölüm README'den çıkarılsın mı?")

        sonuc = @duzeltici.sil(belge, kontrol.anahtar, notlar)
        belge = sonuc.belge
        duzeltmeler << { bolum: kontrol.anahtar, islem: 'sil', basarili: sonuc.basarili, adimlar: sonuc.aciklama }
        sonuc.aciklama.each { cikti.puts "      #{it}" }
      end
    end
    [belge, duzeltmeler]
  end

  def isabet(senaryo, kontroller, kararlar)
    puanlanan = kararlar.zip(kontroller).reject { |karar, _| karar.hata? }
    dogru = puanlanan.count do |karar, kontrol|
      beklenen = kontrol.durum == :kontrol_yok ? BolumKarari::HICBIRI : senaryo.gercek_durum(kontrol.anahtar)
      karar.secim == beklenen
    end
    Olcum::Oran.new(pay: dogru, payda: puanlanan.size)
  end

  def ortalama_ms(kosu) = Olcum.ortalama(kosu.kararlar.reject(&:hata?).map(&:ms))

  def karne(kosu)
    sayim = kosu.kararlar.reject(&:hata?).map { @karar.etiket(it.secim) }.tally
    ms = kosu.kararlar.reject(&:hata?).map(&:ms)
    @cikti.puts <<~KARNE

      [4] KARNE — #{kosu.senaryo.kod} #{kosu.senaryo.ad}
        Ayrıntı kapsamı (%):  önce #{kosu.once_kapsam}  →  sonra #{kosu.sonra_kapsam}
        Bayat oranı (%):      önce #{kosu.once_bayat}  →  sonra #{kosu.sonra_bayat}
        Jev kararları:        #{sayim.map { "#{it.first} #{it.last}" }.join(', ')}
        Jev karar süresi:     ortalama #{Olcum.ortalama(ms)} ms · en kısa #{ms.min || '-'} ms · en uzun #{ms.max || '-'} ms
        Jev isabeti:          #{kosu.isabet} (senaryonun bilinen gerçeğine göre)
        CLI toplam süresi:    #{kosu.toplam_ms} ms (komutlar + Jev + yeniden kontroller)
        Rozet:                #{Olcum.rozet(kosu.sonra_bayat.yuzde)}
    KARNE
  end

  def satir(senaryo, (kisa_kapsam, kisa_bayat), kosu)
    { senaryo: senaryo.kod, ad: senaryo.ad, degisiklik: senaryo.ozet,
      once_a: { kapsam: oran_h(kosu.once_kapsam), bayat: oran_h(kosu.once_bayat) },
      once_b: { kapsam: oran_h(kisa_kapsam), bayat: oran_h(kisa_bayat) },
      sonra: { kapsam: oran_h(kosu.sonra_kapsam), bayat: oran_h(kosu.sonra_bayat) },
      jev: kosu.kararlar.map { { bolum: it.anahtar, secim: it.secim, olasiliklar: it.olasiliklar, ms: it.ms, hata: it.hata } },
      jev_ort_ms: ortalama_ms(kosu), jev_hata: kosu.kararlar.count(&:hata?), isabet: oran_h(kosu.isabet),
      duzeltmeler: kosu.duzeltmeler, cli_toplam_ms: kosu.toplam_ms }
  end

  def oran_h(oran) = { yuzde: oran.yuzde, pay: oran.pay, payda: oran.payda }

  def sonuc_yaz(satirlar)
    sonuc = olcum_zarfi(satirlar)
    ozet = olcum_ozeti(satirlar)
    ayrinti = olcum_ayrintilari(sonuc)
    readme = yol('README.md')
    metin = File.read(readme, encoding: 'UTF-8')
    metin = olcum_bolumunu_guncelle(metin, OLCUM_BASLA, OLCUM_BITIR, ozet)
    metin = olcum_bolumunu_guncelle(metin, OLCUM_AYRINTI_BASLA, OLCUM_AYRINTI_BITIR, ayrinti)

    FileUtils.mkdir_p(yol('sonuclar'))
    File.write(yol('sonuclar/olcum.json'), JSON.pretty_generate(sonuc), encoding: 'UTF-8')
    File.write(readme, metin, encoding: 'UTF-8')
    @cikti.puts "\n#{ozet}\n#{ayrinti}"
    @cikti.puts 'Ham sonuçlar: sonuclar/olcum.json · README tablosu güncellendi.'
  end

  def olcum_bolumunu_guncelle(metin, basla, bitir, icerik)
    desen = /#{Regexp.escape(basla)}.*?#{Regexp.escape(bitir)}/m
    metin.sub!(desen) { "#{basla}\n#{icerik}#{bitir}" } ||
      raise(ArgumentError, "README ölçüm işaretleri eksik (#{basla}).")
  end

  def olcum_zarfi(satirlar)
    { tarih: Time.now.strftime('%Y-%m-%d %H:%M'), ruby: RUBY_VERSION,
      model: @karar.model_etiketi, kosular: satirlar }
  end

  def olcum_ozeti(satirlar)
    ort = ->(akis, metrik) { Olcum.ortalama(satirlar.map { it.dig(akis, metrik, :yuzde) }) }
    <<~MD
      | Ölçüm (#{satirlar.size} koşu ort.) | Önce-A | Önce-B | Sonra |
      |---|---|---|---|
      | Ayrıntı kapsamı (%) ↑ | #{ort.(:once_a, :kapsam)} | #{ort.(:once_b, :kapsam)} | #{ort.(:sonra, :kapsam)} |
      | Bayat yönerge oranı (%) ↓ | #{ort.(:once_a, :bayat)} | #{ort.(:once_b, :bayat)} | #{ort.(:sonra, :bayat)} |
      | Model karar süresi (ms) | — | — | #{Olcum.ortalama(satirlar.map { it.fetch(:jev_ort_ms) })} |
    MD
  end

  def olcum_ayrintilari(sonuc)
    oran = ->(h) { "#{h.fetch(:yuzde)} (#{h.fetch(:pay)}/#{h.fetch(:payda)})" }
    baslik = <<~MD
      **Ölçüm kaydı** — #{sonuc.fetch(:tarih)} · #{sonuc.fetch(:model)} · Ruby #{sonuc.fetch(:ruby)}

      | Koşu | Proje değişikliği | Kapsam A / B / Sonra | Bayat A / B / Sonra | Model ort. ms | Model isabeti | CLI toplam ms |
      |---|---|---|---|---|---|---|
    MD
    baslik + sonuc.fetch(:kosular).map do |s|
      "| #{s[:senaryo]} | #{s[:degisiklik]} | #{oran.(s.dig(:once_a, :kapsam))} / #{oran.(s.dig(:once_b, :kapsam))} / " \
        "#{oran.(s.dig(:sonra, :kapsam))} | #{oran.(s.dig(:once_a, :bayat))} / #{oran.(s.dig(:once_b, :bayat))} / " \
        "#{oran.(s.dig(:sonra, :bayat))} | #{s[:jev_ort_ms]} | #{oran.(s[:isabet])} | #{s[:cli_toplam_ms]} |\n"
    end.join
  end
end
