# frozen_string_literal: true

# Ayrıntılı README'yi "## " başlıklı bölümlere ayırır. İşaretli bölümler
# (<!-- kontrol: kimlik -->) bir ```sh komutu ve onu izleyen ```text beklenen çıktı taşır.
# Belge değiştirilemez; düzeltme ve silme yeni bir belge döndürür.
class ReadmeBelgesi
  Bolum = Data.define(:kimlik, :baslik, :amac, :komut, :beklenen, :ham) do
    def kontrollu? = !kimlik.nil? && !komut.nil? && !beklenen.nil?
    def anahtar = kimlik || baslik
  end

  KONTROL = /<!--\s*kontrol:\s*([\w-]+)\s*-->/
  KOMUT_BLOGU = /```sh\n(.*?)\n```/m
  CIKTI_BLOGU = /```text\n(.*?)\n```/m

  attr_reader :giris, :bolumler

  def self.oku(yol) = new(File.read(yol, encoding: 'UTF-8'))

  def initialize(metin)
    parcalar = metin.gsub("\r\n", "\n").split(/^(?=## )/)
    @giris = parcalar.first&.start_with?('## ') ? '' : parcalar.shift.to_s
    @bolumler = parcalar.map { bolum_oku(it) }.freeze
  end

  def kontrollu_bolumler = bolumler.select(&:kontrollu?)
  def bul(anahtar) = bolumler.detect { it.anahtar == anahtar }
  def to_s = giris + bolumler.map(&:ham).join

  # Komutu ve/veya beklenen çıktıyı değiştirir; geri kalan ayrıntıya dokunmaz.
  def duzelt(anahtar, komut: nil, beklenen: nil)
    yenile(anahtar) do |bolum|
      ham = bolum.ham
      ham = ham.sub(KOMUT_BLOGU) { "```sh\n#{komut}\n```" } if komut
      ham = ham.sub(CIKTI_BLOGU) { "```text\n#{beklenen}\n```" } if beklenen
      ham
    end
  end

  def sil(anahtar) = yenile(anahtar) { '' }

  private

  def yenile(anahtar)
    bolum = bul(anahtar) or raise KeyError, "README'de '#{anahtar}' bölümü yok."
    ReadmeBelgesi.new(giris + bolumler.map { it.equal?(bolum) ? yield(it) : it.ham }.join)
  end

  def bolum_oku(ham)
    baslik = ham.lines.first.delete_prefix('## ').strip
    govde = ham.lines.drop(1).join
    komut = govde[KOMUT_BLOGU, 1]
    beklenen = komut && govde.split(KOMUT_BLOGU, 2).last[CIKTI_BLOGU, 1]
    amac = govde.gsub(/^<!--.*?-->\n?/, '').split(/\n{2,}/).map(&:strip).detect { !it.empty? && !it.start_with?('<!--', '```') }
    Bolum.new(kimlik: govde[KONTROL, 1], baslik:, amac: amac.to_s, komut:, beklenen:, ham:)
  end
end
