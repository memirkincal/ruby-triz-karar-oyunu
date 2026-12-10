# frozen_string_literal: true

require 'yaml'

# Jev karar noktası: "Bu README bölümü hangi işlem veya durumu gerektiriyor?"
# Seçenekler data/secenekler.yml'den gelir; olasılıklar yalnızca karar modelinden gelir.
class BolumKarari
  Secenek = Data.define(:kod, :etiket, :olcut)
  Karar = Data.define(:anahtar, :durum, :secim, :olasiliklar, :ms, :hata) do
    def hicbiri? = durum == :hicbiri
    def hata? = durum == :hata
    def siralama = olasiliklar.to_a.sort_by { -it.last }
  end
  HICBIRI = 'hicbiri'

  attr_reader :soru, :secenekler

  def self.yukle(istemci:, yol:)
    veri = YAML.safe_load_file(yol, symbolize_names: true)
    secenekler = veri.fetch(:secenekler).map { Secenek.new(**it) }.freeze
    raise ArgumentError, "#{yol}: '#{HICBIRI}' seçeneği zorunlu." unless secenekler.any? { it.kod == HICBIRI }

    new(istemci:, soru: veri.fetch(:soru), secenekler:)
  end

  def initialize(istemci:, soru:, secenekler:)
    @istemci = istemci
    @soru = soru
    @secenekler = secenekler
  end

  def model_etiketi
    return 'sahte model (test)' unless @istemci.respond_to?(:provider)

    "#{@istemci.provider.model_label} (#{@istemci.provider.name})"
  end

  def etiket(kod) =secenekler.detect { it.kod == kod }&.etiket || kod.to_s

  # Her bölüm için ayrı bir Thread: ağ beklemeleri örtüşür, her kararın kendi süresi ölçülür.
  def kararlar(bolumler, sonuclar, notlar)
    bolumler.zip(sonuclar).map do |bolum, sonuc|
      Thread.new do
        Thread.current.report_on_exception = false
        karar_ver(bolum, sonuc, notlar)
      end
    end.map(&:value)
  end

  def karar_ver(bolum, sonuc, notlar)
    durum = { bolum: bolum.baslik, amac: bolum.amac, komut: bolum.komut || 'yok',
              kontrol: kontrol_ozeti(sonuc), surum_notlari: notlar.ilgili(bolum.komut) }
    secenek_metni = secenekler.to_h { [it.kod, "#{it.etiket}: #{it.olcut}"] }
    sonuc = @istemci.decide(state: durum, instructions: soru, options: secenek_metni)
    self.class.yorumla(bolum.anahtar, sonuc)
  end

  # İstemci yanıtını karara çevirir. "hicbiri" seçilirse durum :hicbiri olur ve
  # program ikinci en iyi seçeneği uygulamaz; hata varsa açık hata döner.
  def self.yorumla(anahtar, sonuc)
    case sonuc.to_h
    in { error: String => hata, milliseconds: ms }
      Karar.new(anahtar:, durum: :hata, secim: nil, olasiliklar: {}, ms:, hata:)
    in { choice: HICBIRI, probabilities: Hash => olasiliklar, milliseconds: ms }
      Karar.new(anahtar:, durum: :hicbiri, secim: HICBIRI, olasiliklar:, ms:, hata: nil)
    in { choice: String => secim, probabilities: Hash => olasiliklar, milliseconds: Integer => ms }
      Karar.new(anahtar:, durum: :tamam, secim:, olasiliklar:, ms:, hata: nil)
    end
  end

  private

  def kontrol_ozeti(sonuc)
    { durum: sonuc.aciklama, cikis_kodu: sonuc.cikis_kodu,
      beklenen_cikti: sonuc.beklenen.to_s[0, 400], gerceklesen_cikti: sonuc.gerceklesen.to_s[0, 400] }
  end
end
