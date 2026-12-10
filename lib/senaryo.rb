# frozen_string_literal: true

require 'fileutils'
require 'shellwords'
require 'tmpdir'
require 'yaml'

# Ölçüm deneyinin değişiklik senaryoları (data/senaryolar.yml) ve sürüm notlarından kanıt okuma.
class Senaryo
  Degisiklik = Data.define(:dosya, :eski, :yeni)
  Kayit = Data.define(:kod, :ad, :ozet, :kaldirilan, :gercek, :degisiklikler) do
    def gercek_durum(anahtar) = gercek.fetch(anahtar, 'guncel')
  end
  Deney = Data.define(:hedef_gorevler, :senaryolar) do
    def bul(kod) = senaryolar.detect { it.kod == kod }
    def hedefler(senaryo) = hedef_gorevler - senaryo.kaldirilan
  end

  def self.yukle(yol)
    veri = YAML.safe_load_file(yol, symbolize_names: true)
    senaryolar = veri.fetch(:senaryolar).map do |s|
      Kayit.new(kod: s.fetch(:kod), ad: s.fetch(:ad), ozet: s.fetch(:ozet),
                kaldirilan: s.fetch(:kaldirilan).map(&:to_s).freeze,
                gercek: s.fetch(:gercek).to_h { |k, v| [k.to_s, v.to_s] }.freeze,
                degisiklikler: s.fetch(:degisiklikler).map { Degisiklik.new(**it) }.freeze)
    end
    Deney.new(hedef_gorevler: veri.fetch(:hedef_gorevler).map(&:to_s).freeze, senaryolar: senaryolar.freeze)
  end

  # Taban projenin kopyasına senaryo değişikliklerini uygular, dizini bloğa verir.
  def self.hazirla(taban_dizin, senaryo)
    Dir.mktmpdir('senaryo') do |dizin|
      FileUtils.cp_r(File.join(taban_dizin, '.'), dizin)
      senaryo&.degisiklikler&.each { uygula(dizin, it) }
      yield dizin
    end
  end

  def self.uygula(dizin, degisiklik)
    yol = File.join(dizin, degisiklik.dosya)
    metin = File.read(yol, encoding: 'UTF-8')
    adet = metin.scan(degisiklik.eski).size
    raise ArgumentError, "#{degisiklik.dosya}: değiştirilecek metin #{adet} kez geçiyor (1 olmalı)." unless adet == 1

    File.write(yol, metin.sub(degisiklik.eski) { degisiklik.yeni })
  end

  # Sürüm notları: CHANGELOG.md'deki madde satırları.
  SurumNotlari = Data.define(:satirlar) do
    def self.oku(dizin)
      yol = File.join(dizin, 'CHANGELOG.md')
      satirlar = File.exist?(yol) ? File.readlines(yol, chomp: true, encoding: 'UTF-8') : []
      new(satirlar: satirlar.filter_map { it.strip.delete_prefix('- ') if it.start_with?('- ') }.freeze)
    end

    # Komutun bir parçasını (alt komut, seçenek) ters tırnak içinde anan satırlar.
    def ilgili(komut)
      parcalar = komut_parcalari(komut)
      satirlar.select { |s| s.scan(/`([^`]+)`/).flatten.any? { (it.split & parcalar).any? } }
    end

    def kaldirma_kaniti?(komut)
      parcalar = komut_parcalari(komut)
      satirlar.any? { it.start_with?('Kaldırıldı:') && parcalar.include?(it[/`([^`]+)`/, 1]) }
    end

    # "`eski` ... `yeni` oldu." biçimindeki satırlardan yeniden adlandırma kuralı.
    def yeniden_adlandirmalar
      satirlar.filter_map { it.match(/`([^`\s]+)`[^`]*`([^`\s]+)`\s+oldu/)&.captures }.to_h
    end

    private

    def komut_parcalari(komut) = komut.to_s.empty? ? [] : Shellwords.split(komut) - %w[ruby gorev.rb]
  end
end
