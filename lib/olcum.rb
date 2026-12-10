# frozen_string_literal: true

# İki çelişen parametre:
#   Ayrıntı kapsamı (%) = komutu ve beklenen çıktısı yazılı hedef görev / hedef görev × 100
#   Bayat oranı (%)     = kontrolü başarısız belgeli bölüm / kontrollü belgeli bölüm × 100
module Olcum
  Oran = Data.define(:pay, :payda) do
    def yuzde = payda.zero? ? 0.0 : (100.0 * pay / payda).round(1)
    def to_s = format('%.1f (%d/%d)', yuzde, pay, payda)
  end

  module_function

  def kapsam(belge, hedefler)
    Oran.new(pay: hedefler.count { belge.bul(it)&.kontrollu? }, payda: hedefler.size)
  end

  def bayat(kontroller)
    belgeli = kontroller.reject { it.durum == :kontrol_yok }
    Oran.new(pay: belgeli.count(&:basarisiz?), payda: belgeli.size)
  end

  def ortalama(sayilar) = sayilar.empty? ? 0.0 : (sayilar.sum.to_f / sayilar.size).round(1)

  # Oyunlaştırma: düzeltme sonrası bayat orana göre README rozeti.
  def rozet(bayat_yuzde)
    case bayat_yuzde
    in 0.0 then 'Taze README'
    in (...20.0) then 'Bakımlı'
    in (...50.0) then 'Tozlanmış'
    else 'Arşivlik'
    end
  end
end
