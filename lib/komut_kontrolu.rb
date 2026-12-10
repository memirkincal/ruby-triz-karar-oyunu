# frozen_string_literal: true

require 'fileutils'
require 'open3'
require 'rbconfig'
require 'shellwords'
require 'tmpdir'
require 'readme_belgesi'

# TRIZ #25 Self-servis: README'deki komutları çalıştırılabilir kontrollere çevirir.
# Her çalıştırma örnek projenin temiz bir kopyasında, README sırasıyla yapılır;
# böylece bir bölüm düzeltildiğinde tüm belge baştan ve aynı koşulda yeniden doğrulanır.
class KomutKontrolu
  Sonuc = Data.define(:anahtar, :baslik, :durum, :komut, :cikis_kodu, :beklenen, :gerceklesen) do
    def gecti? = durum == :gecti
    def basarisiz? = %i[cikis_kodu cikti_farki reddedildi zaman_asimi].include?(durum)

    def aciklama
      case durum
      in :gecti then 'GEÇTİ: çıkış kodu 0, çıktı beklenenle aynı'
      in :cikis_kodu then "BAŞARISIZ: çıkış kodu #{cikis_kodu}"
      in :cikti_farki then 'BAŞARISIZ: çıkış kodu 0 ama çıktı README ile uyuşmuyor'
      in :reddedildi then 'ÇALIŞTIRILMADI: yalnızca `ruby gorev.rb ...` komutlarına izin var'
      in :zaman_asimi then 'BAŞARISIZ: zaman aşımı'
      in :kontrol_yok then 'KONTROL YOK: bölümde çalıştırılabilir komut yok'
      end
    end
  end

  IZINLI_BETIK = 'gorev.rb'
  ZAMAN_SINIRI = 10

  def initialize(ruby: RbConfig.ruby)
    @ruby = ruby
  end

  # proje_dizini: dokunulmayan kaynak; kopyası üzerinde çalışılır.
  def kontrol_et(belge, proje_dizini)
    Dir.mktmpdir('readme-kontrol') do |calisma|
      FileUtils.cp_r(File.join(proje_dizini, '.'), calisma)
      belge.bolumler.map { bolum_kontrol(it, calisma) }
    end
  end

  def self.normalize(metin) = metin.to_s.gsub("\r\n", "\n").lines.map(&:rstrip).join("\n").strip

  private

  def bolum_kontrol(bolum, dizin)
    taban = { anahtar: bolum.anahtar, baslik: bolum.baslik, komut: bolum.komut, beklenen: bolum.beklenen }
    return Sonuc.new(**taban, durum: :kontrol_yok, cikis_kodu: nil, gerceklesen: nil) unless bolum.kontrollu?

    argumanlar = Shellwords.split(bolum.komut.strip)
    unless argumanlar.first(2) == ['ruby', IZINLI_BETIK]
      return Sonuc.new(**taban, durum: :reddedildi, cikis_kodu: nil, gerceklesen: nil)
    end

    cikti, kod = calistir([@ruby, *argumanlar.drop(1)], dizin)
    durum = if kod.nil? then :zaman_asimi
            elsif !kod.zero? then :cikis_kodu
            elsif self.class.normalize(cikti) == self.class.normalize(bolum.beklenen) then :gecti
            else :cikti_farki
            end
    Sonuc.new(**taban, durum:, cikis_kodu: kod, gerceklesen: self.class.normalize(cikti))
  end

  def calistir(komut, dizin)
    Open3.popen2e(*komut, chdir: dizin) do |girdi, cikti, bekleyen|
      girdi.close
      okuyucu = Thread.new { cikti.read.force_encoding(Encoding::UTF_8) }
      unless bekleyen.join(ZAMAN_SINIRI)
        Process.kill(:KILL, bekleyen.pid)
        return [okuyucu.value, nil]
      end
      [okuyucu.value, bekleyen.value.exitstatus]
    end
  end
end
