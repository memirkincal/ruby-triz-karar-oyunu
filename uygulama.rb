# frozen_string_literal: true

# Vaka 30 — Proje dokümantasyonu: README komutlarını çalıştırıp doğrulayan CLI.
#   ruby uygulama.rb            canlı demo (senaryo seçilir)
#   ruby uygulama.rb k1         canlı demo, k1 senaryosu
#   ruby uygulama.rb kontrol    yalnızca komut kontrolü (API anahtarı gerekmez)
#   ruby uygulama.rb olc        5 koşuluk önce/sonra ölçümü
# RubyInstaller, Türkçe karakterli proje yolunda require_relative yolunu bozabilir.
$LOAD_PATH.unshift(File.join(Dir.pwd, 'lib'))
require 'decision_client'
require 'bolum_karari'
require 'dokuman_cli'

def jev_karari
  istemci = DecisionClient.from_env
  BolumKarari.yukle(istemci:, yol: File.join(Dir.pwd, 'data', 'secenekler.yml'))
end

if $PROGRAM_NAME == __FILE__
  begin
    komut, arguman = ARGV
    $stdout.sync = true
    case komut
    when 'kontrol'
      exit DokumanCLI.new(kok: Dir.pwd).kontrol(arguman)
    when 'olc'
      karar = jev_karari
      puts "Ölçüm: 5 senaryo × (Önce-A, Önce-B, Sonra) · karar modeli #{karar.model_etiketi}"
      exit DokumanCLI.new(kok: Dir.pwd, karar:).olc
    when nil, /\Ak\d\z/
      karar = jev_karari
      puts 'README Doğrulayıcı — Vaka 30: Proje dokümantasyonu (TRIZ #25 Self-servis + #23 Geri besleme)'
      puts "Karar modeli: #{karar.model_etiketi}. Bölüm özeti ve kontrol sonucu bu sağlayıcıya gönderilir."
      exit DokumanCLI.new(kok: Dir.pwd, karar:).demo(komut)
    else
      warn 'Kullanım: ruby uygulama.rb [k1..k5 | kontrol [k1..k5] | olc]'
      exit 2
    end
  rescue ArgumentError => e
    warn e.message
    exit 1
  rescue Interrupt
    warn "\nOturum sonlandırıldı."
    exit 130
  end
end
