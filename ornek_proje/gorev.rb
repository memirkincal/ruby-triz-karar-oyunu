# frozen_string_literal: true

# Örnek proje: terminalde yapılacaklar listesi. README doğrulayıcısı bu projenin
# README'sindeki komutları çalıştırır. Senaryolar bu dosyada küçük değişiklikler yapar.
require 'json'

SURUM = '1.0.0'
DOSYA = 'gorevler.json'
YARDIM = <<~METIN
  Kullanım: ruby gorev.rb <komut> [argümanlar]
  Komutlar: ekle, listele, tamamla, disa-aktar, yardim
METIN

def yukle = File.exist?(DOSYA) ? JSON.parse(File.read(DOSYA)) : []
def kaydet(gorevler) = File.write(DOSYA, JSON.pretty_generate(gorevler))
def satir(gorev) = "[#{gorev.fetch('bitti') ? 'x' : ' '}] ##{gorev.fetch('id')} #{gorev.fetch('baslik')}"

komut, *argumanlar = ARGV
case komut
when '--version'
  puts "gorev #{SURUM}"
when 'yardim'
  puts YARDIM
when 'ekle'
  gorevler = yukle
  gorev = { 'id' => gorevler.size + 1, 'baslik' => argumanlar.join(' '), 'bitti' => false }
  kaydet(gorevler << gorev)
  puts "Eklendi: ##{gorev.fetch('id')} #{gorev.fetch('baslik')}"
when 'listele'
  gorevler = yukle
  case argumanlar
  in [] then gorevler.each { puts satir(it) }
  in ['--bicim', 'json'] then puts JSON.generate(gorevler)
  else
    warn "Bilinmeyen seçenek: #{argumanlar.join(' ')}"
    exit 2
  end
when 'tamamla'
  gorevler = yukle
  gorev = gorevler.detect { it.fetch('id') == Integer(argumanlar.first.to_s, 10, exception: false) }
  abort "Görev bulunamadı: #{argumanlar.first}" unless gorev
  gorev['bitti'] = true
  kaydet(gorevler)
  puts "Tamamlandı: #{satir(gorev)}"
when 'disa-aktar'
  gorevler = yukle
  hedef = 'gorevler.csv'
  File.write(hedef, gorevler.map { [it.fetch('id'), it.fetch('baslik'), it.fetch('bitti')].join(',') }.join("\n"))
  puts "#{gorevler.size} görev #{hedef} dosyasına yazıldı."
else
  warn "Bilinmeyen komut: #{komut}"
  exit 1
end
