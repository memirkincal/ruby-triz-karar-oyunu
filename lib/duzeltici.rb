# frozen_string_literal: true

require 'komut_kontrolu'

# TRIZ #23 Geri besleme: başarısız kontrolün kanıtıyla bölümü düzeltir ve belgeyi
# yeniden doğrular. Ayrıntı korunur: yalnızca komut ve/veya beklenen çıktı değişir.
class Duzeltici
  Sonuc = Data.define(:belge, :kontroller, :basarili, :aciklama)

  def initialize(kontrol: KomutKontrolu.new)
    @kontrol = kontrol
  end

  def bayat_duzelt(belge, anahtar, proje_dizini, notlar)
    bolum = belge.bul(anahtar)
    adimlar = []
    yeni_komut = yeniden_adlandir(bolum.komut, notlar.yeniden_adlandirmalar)
    if yeni_komut != bolum.komut
      belge = belge.duzelt(anahtar, komut: yeni_komut)
      adimlar << "komut: `#{bolum.komut}` → `#{yeni_komut}` (sürüm notundaki yeniden adlandırma)"
    end
    kontroller = @kontrol.kontrol_et(belge, proje_dizini)
    sonuc = kontroller.detect { it.anahtar == anahtar }
    if sonuc.durum == :cikti_farki
      belge = belge.duzelt(anahtar, beklenen: sonuc.gerceklesen)
      adimlar << 'beklenen çıktı, komutun gerçek çıktısıyla güncellendi'
      kontroller = @kontrol.kontrol_et(belge, proje_dizini)
      sonuc = kontroller.detect { it.anahtar == anahtar }
    end
    adimlar << 'otomatik düzeltme bulunamadı; elle düzeltme gerekli' unless sonuc.gecti?
    Sonuc.new(belge:, kontroller:, basarili: sonuc.gecti?, aciklama: adimlar)
  end

  def sil(belge, anahtar, notlar)
    bolum = belge.bul(anahtar)
    unless notlar.kaldirma_kaniti?(bolum.komut)
      return Sonuc.new(belge:, kontroller: nil, basarili: false,
                       aciklama: ['sürüm notlarında kaldırma kanıtı yok; bölüm silinmedi, inceleme gerekli'])
    end

    Sonuc.new(belge: belge.sil(anahtar), kontroller: nil, basarili: true,
              aciklama: ['sürüm notundaki kaldırma kaydıyla bölüm README’den çıkarıldı'])
  end

  private

  # Yalnızca boşlukla ayrılmış tam parçaları değiştirir ("yardim" → "help").
  def yeniden_adlandir(komut, kurallar)
    kurallar.reduce(komut) do |metin, (eski, yeni)|
      metin.gsub(/(?<=\s)#{Regexp.escape(eski)}(?=\s|\z)/, yeni)
    end
  end
end
