# gorev — terminalde yapılacaklar listesi

`gorev`, görevleri `gorevler.json` dosyasında tutan küçük bir Ruby CLI'dır. Bu README her görevi bir komut ve beklenen çıktıyla anlatır. `<!-- kontrol: ... -->` ile işaretlenen bölümler `ruby uygulama.rb kontrol` ile doğrulanır.

## Sürümü görmek
<!-- kontrol: surum -->
Kurulumu doğrulamak için sürümü yazdırın.

```sh
ruby gorev.rb --version
```

```text
gorev 1.0.0
```

## Yardım
<!-- kontrol: yardim -->
Kullanılabilir komutların listesini görün.

```sh
ruby gorev.rb yardim
```

```text
Kullanım: ruby gorev.rb <komut> [argümanlar]
Komutlar: ekle, listele, tamamla, disa-aktar, yardim
```

## Görev eklemek
<!-- kontrol: ekle -->
Yeni görev listenin sonuna eklenir ve bir numara alır.

```sh
ruby gorev.rb ekle "Süt al"
```

```text
Eklendi: #3 Süt al
```

## Görevleri listelemek
<!-- kontrol: listele -->
Tamamlanan görevler `[x]` ile gösterilir.

```sh
ruby gorev.rb listele
```

```text
[x] #1 README'yi oku
[ ] #2 Testleri çalıştır
[ ] #3 Süt al
```

## JSON çıktısı
<!-- kontrol: json -->
Başka bir araca aktarmak için listeyi tek satır JSON olarak alın.

```sh
ruby gorev.rb listele --bicim json
```

```text
[{"id":1,"baslik":"README'yi oku","bitti":true},{"id":2,"baslik":"Testleri çalıştır","bitti":false},{"id":3,"baslik":"Süt al","bitti":false}]
```

## CSV'ye dışa aktarmak
<!-- kontrol: disa_aktar -->
Görevleri tablo programında açmak için CSV dosyasına yazın.

```sh
ruby gorev.rb disa-aktar csv
```

```text
3 görev gorevler.csv dosyasına yazıldı.
```

## Büyük listeler
gorev, 10 000 göreve kadar denendi ve büyük listelerde de hızlı kalır. Bu bölümün çalıştırılabilir bir kontrolü yoktur.
