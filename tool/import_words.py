#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
Word Importer & Processor for Yazımı Karıştırılan Kelimeler.
Parses raw Turkish word pairs, infers categories, meanings, examples, and tips,
and safely merges them into assets/data/words.json.
"""

import json
import os
import re
import sys

# Turkish casing helpers
def tr_capitalize(s):
    if not s:
        return s
    s = s.strip()
    first = s[0]
    rest = s[1:]
    if first == 'i':
        first = 'İ'
    elif first == 'ı':
        first = 'I'
    else:
        first = first.upper()
    return first + rest

def tr_lower(s):
    if not s:
        return s
    return (s.replace('İ', 'i')
             .replace('I', 'ı')
             .lower()
             .strip())

# Word metadata dictionary for custom high-quality meanings, tips, and categories
RAW_METADATA = {
    "amblem": {
        "category": "Teknoloji & Tasarım",
        "meaning": "Bir kurumu, markayı veya ürünü simgeleyen görsel işaret, simge.",
        "example": "Şirketin yeni amblemi herkes tarafından çok beğenildi.",
        "tip": "‘b’ harfinden önce ‘n’ değil, ‘m’ harfi gelir: Amblem."
    },
    "acayip": {
        "category": "Günlük Yaşam",
        "meaning": "Alışılmadık, garip, tuhaf.",
        "example": "Sokakta yürürken çok acayip bir ses duyduk.",
        "tip": "Son hecesinde ‘y’ harfi bulunur: A-ca-yip."
    },
    "acente": {
        "category": "Ticaret & İş",
        "meaning": "Bir kuruluşun işlerini yürüten yetkili şube veya aracı kurum.",
        "example": "Uçak biletini tatil acentesinden temin ettik.",
        "tip": "Son harfi ‘a’ değil, ‘e’ harfidir: Acente."
    },
    "ajitasyon": {
        "category": "Duygu & Davranış",
        "meaning": "Kışkırtma, duygu sömürüsü yaparak yönlendirme.",
        "example": "Tartışma sırasında ajitasyon yapmayı bırakmalısın.",
        "tip": "‘c’ harfiyle değil, ‘j’ harfiyle yazılır: Ajitasyon."
    },
    "adale": {
        "category": "Sağlık & Vücut",
        "meaning": "Kas dokusu, vücuttaki kas.",
        "example": "Ağır spor antrenmanından sonra adale ağrısı çekti.",
        "tip": "İlk harften sonra ‘d’ gelir ve ‘a’ ile devam eder: A-da-le."
    },
    "aforoz": {
        "category": "Kültür & İnanç",
        "meaning": "Hristiyanlıkta cemaatten çıkarma cezası; darılıp ilişkisini kesme.",
        "example": "Orta Çağ'da kilise düşünürleri kolayca aforoz edebiliyordu.",
        "tip": "İlk iki sesli harf ‘a’ ve ‘o’ şeklindedir: Aforoz."
    },
    "afili": {
        "category": "Günlük Konuşma",
        "meaning": "Gösterişli, çalımlı, fiyakalı.",
        "example": "Üzerine çok afili bir deri ceket giymişti.",
        "tip": "Tek ‘l’ harfiyle yazılır: A-fi-li."
    },
    "aşçı": {
        "category": "Meslekler",
        "meaning": "Yemek pişirmeyi meslek edinen kimse.",
        "example": "Restoranın baş aşçısı enfes tatlılar hazırladı.",
        "tip": "Sertleşme kuralı gereği ‘ş’ ve ‘ç’ harfleri yan yana gelir: Aşçı."
    },
    "ahbap": {
        "category": "Sosyal Yaşam",
        "meaning": "Kendisiyle yakın ilişki kurulmuş olan dost, arkadaş.",
        "example": "Eski bir ahbapla yıllar sonra çarşıda karşılaştık.",
        "tip": "Son harfi ‘p’ değil, ‘b’ ile biter: Ahbap."
    },
    "akupunktur": {
        "category": "Sağlık & Tıp",
        "meaning": "Vücudun belirli noktalarına özel iğneler batırılarak uygulanan geleneksel tedavi yöntemi.",
        "example": "Boyun fıtığı için akupunktur seanslarına başladı.",
        "tip": "‘a’ değil ‘u’ harfi içerir: A-ku-punk-tur."
    },
    "alarm": {
        "category": "Ev & Eşya",
        "meaning": "Tehlikeyi haber veren sesli veya ışıklı uyarıcı düzenek.",
        "example": "Sabah işe geç kalmamak için iki farklı alarm kurdu.",
        "tip": "Son hecede ‘ı’ harfi bulunmaz: A-larm."
    },
    "alüminyum": {
        "category": "Bilim & Sanayi",
        "meaning": "Gümüş beyazlığında, hafif ve kolay işlenebilen metal element.",
        "example": "Balkon korkuluklarında paslanmaz alüminyum malzeme kullanıldı.",
        "tip": "İkinci hecedeki sesli harf ‘ü’ şeklindedir: A-lü-min-yum."
    },
    "alerji": {
        "category": "Sağlık & Tıp",
        "meaning": "Vücudun bazı maddelere karşı gösterdiği aşırı duyarlılık tepkisi.",
        "example": "Bahar aylarında polen alerjisi yüzünden sürekli hapşırıyor.",
        "tip": "Tek ‘l’ harfi ile yazılır: A-ler-ji."
    },
    "alabora": {
        "category": "Denizcilik & Terim",
        "meaning": "Geminin veya sandalların devrilmesi, yan yatması.",
        "example": "Fırtınaya yakalanan balıkçı teknesi alabora oldu.",
        "tip": "İkinci hecede ‘a’ harfi bulunur: A-la-bo-ra."
    },
    "amortisör": {
        "category": "Araç & Teknoloji",
        "meaning": "Motorlu taşıtlarda sarsıntıları hafifleten yaylı düzenek.",
        "example": "Çukurlara sert girince arabanın amortisörü patladı.",
        "tip": "İlk hecede ‘o’ sesi yer alır: A-mor-ti-sör."
    },
    "ambulans": {
        "category": "Sağlık & Acil",
        "meaning": "Hasta ve yaralıları hastaneye ulaştıran donanımlı özel taşıt.",
        "example": "Trafik kazasının ardından olay yerine hemen ambulans çağrıldı.",
        "tip": "‘ü’ harfi içermez, Fransızca ‘ambulance’ kökenlidir: Am-bu-lans."
    },
    "ambar": {
        "category": "Tarım & Depo",
        "meaning": "Tahıl, eşya veya ürünlerin saklandığı büyük depo.",
        "example": "Hasat edilen buğdaylar çuvallarla ambara taşındı.",
        "tip": "‘b’ harfinden önce ‘n’ değil ‘m’ kuralı geçerlidir: Am-bar."
    },
    "amfi": {
        "category": "Eğitim & Sanat",
        "meaning": "Basamaklı olarak yükselen sıralara sahip büyük derslik veya salon.",
        "example": "Hukuk fakültesinin tarihi amfisinde konferans düzenlendi.",
        "tip": "‘n’ harfiyle değil ‘m’ ile yazılır: Am-fi."
    },
    "anatomi": {
        "category": "Bilim & Tıp",
        "meaning": "Canlıların yapısını ve organlarını inceleyen bilim dalı.",
        "example": "Tıp fakültesi birinci sınıfta yoğun bir anatomi eğitimi verilir.",
        "tip": "İkinci hece ‘a’ harfi içerir: A-na-to-mi."
    },
    "antrparantez": {
        "category": "Günlük Konuşma",
        "meaning": "Söz arasında, sırası gelmişken belirtilen kısa açıklama.",
        "example": "Antrparantez belirteyim ki bu teklif sadece yarına kadar geçerlidir.",
        "tip": "Fransızca ‘entre parenthèses’ kökenlidir: Antr-pa-ran-tez."
    },
    "antrenman": {
        "category": "Spor & Egzersiz",
        "meaning": "Beden gücünü ve beceriyi artırmak için yapılan düzenli çalışma.",
        "example": "Milli takım turnuva öncesi günde iki antrenman yapıyor.",
        "tip": "İçinde ‘n’ harfi bulunur: Ant-ren-man."
    },
    "aperitif": {
        "category": "Yiyecek & İçecek",
        "meaning": "Yemekten önce iştah açmak için tüketilen hafif içecek veya atıştırmalık.",
        "example": "Akşam yemeğinden önce misafirlere küçük aperitif ikramlar sunuldu.",
        "tip": "‘e’ ve ‘i’ sıralamasına dikkat: A-pe-ri-tif."
    },
    "hoparlör": {
        "category": "Teknoloji & Müzik",
        "meaning": "Elektrik dalgalarını ses dalgalarına çevirip yayan aygıt.",
        "example": "Salondaki hoparlörden çalınan müzik herkesi büyüledi.",
        "tip": "‘h’ harfi ile başlar, Fransızca ‘haut-parleur’ kökenlidir: Ho-par-lör."
    },
    "abdest": {
        "category": "Kültür & İnanç",
        "meaning": "Müslümanların namaz kılmadan önce belirli organları yıkaması.",
        "example": "Camiye girmeden önce şadırvanda abdest aldı.",
        "tip": "Farsça ‘âb’ (su) ve ‘dest’ (el) birleşiminden gelir: Ab-dest."
    },
    "arabesk": {
        "category": "Müzik & Sanat",
        "meaning": "Arap tarzını andıran, süslü bezeme veya melankolik Türk müzik türü.",
        "example": "Gençliğinde arabesk müzik kasetlerini biriktirirdi.",
        "tip": "Son hecesi ‘k’ harfiyle biter: A-ra-besk."
    },
    "arife": {
        "category": "Kültür & Takvim",
        "meaning": "Belirli bir bayram veya olayın hemen öncesindeki gün.",
        "example": "Arife günü çarşıda büyük bir bayram alışverişi telaşı vardı.",
        "tip": "Arapça kökenlidir, ‘a’ ile başlar: A-ri-fe."
    },
    "art arda": {
        "category": "Deyim & Kalıp",
        "meaning": "Birbiri arkasından, kesintisiz olarak, peş peşe.",
        "example": "Soruları art arda doğru cevaplayarak rekor kırdı.",
        "tip": "İkilemeler kuralı gereği her zaman AYRI yazılır: Art arda."
    },
    "arazöz": {
        "category": "Araç & Belediye",
        "meaning": "Yolları ve yeşil alanları sulamakta veya yıkamakta kullanılan su tankeri.",
        "example": "Belediyenin arazöz aracı cadde kenarındaki ağaçları suladı.",
        "tip": "Fransızca ‘arroseuse’ kelimesinden gelir: A-ra-zöz."
    },
    "artist": {
        "category": "Sanat & Sinema",
        "meaning": "Güzel sanatların bir dalında eser veren kişi; oyuncu.",
        "example": "Ünlü artist basın toplantısında yeni filmini tanıttı.",
        "tip": "Son hecesinde ‘st’ harfleri vardır: Ar-tist."
    },
    "asgari": {
        "category": "Hukuk & Ekonomi",
        "meaning": "En az, en düşük, minimum.",
        "example": "Komisyon asgari ücret tutarını belirlemek için toplandı.",
        "tip": "‘k’ harfiyle değil, ‘g’ harfiyle yazılır: As-ga-ri."
    },
    "astsubay": {
        "category": "Askeriye & Resmi",
        "meaning": "Silahlı kuvvetlerde subay ile uzman çavuş arasındaki rütbeli asker.",
        "example": "Kardeşim sınavları geçerek astsubay okuluna kabul edildi.",
        "tip": "‘ast’ (alt) kökünden gelir, ‘t’ harfi düşmez: Ast-su-bay."
    },
    "asteğmen": {
        "category": "Askeriye & Resmi",
        "meaning": "Orduda teğmenden önceki en düşük subay rütbesi.",
        "example": "Askerliğini asteğmen olarak tamamladı.",
        "tip": "‘ast’ + ‘teğmen’ birleşimidir, ‘ğ’ harfi unutulmamalıdır: As-teğ-men."
    },
    "asfalt": {
        "category": "Ulaşım & Sanayi",
        "meaning": "Yolların kaplanmasında kullanılan siyah renkli ziftli karışım.",
        "example": "Mahallenin yollarına yeni asfalt döküldü.",
        "tip": "‘v’ değil, ‘f’ harfiyle yazılır: As-falt."
    },
    "eşantiyon": {
        "category": "Ticaret & Reklam",
        "meaning": "Tanıtım amacıyla bedelsiz olarak dağıtılan numune ürün.",
        "example": "Fuarda ziyaretçilere minik eşantiyon parfümler dağıtıldı.",
        "tip": "Fransızca ‘échantillon’ kökenlidir, ‘e’ ile başlar: E-şan-ti-yon."
    },
    "eşofman": {
        "category": "Giyim & Spor",
        "meaning": "Spor yaparken ya da evde giyilen rahat iki parçalı giysi.",
        "example": "Sabah koşusuna çıkmadan önce eşofman takımını giydi.",
        "tip": "‘r’ veya ‘t’ harfi bulunmaz, Fransızca ‘échauffement’: E-şof-man."
    },
    "ataş": {
        "category": "Kırtasiye & Ofis",
        "meaning": "Kağıtları birbirine tutturmaya yarayan kıvrık tel araç.",
        "example": "Önemli belgeleri birbirine pembe bir ataş ile tutturdu.",
        "tip": "Son harfi ‘ç’ değil, ‘ş’ ile biter: A-taş."
    },
    "atölye": {
        "category": "Meslek & Zanaat",
        "meaning": "Zanaatçıların veya sanatçıların çalıştığı iş yeri.",
        "example": "Ressam bütün gününü küçük atölyesinde resim yaparak geçirdi.",
        "tip": "‘e’ değil, ‘ö’ harfiyle yazılır: A-töl-ye."
    },
    "ataşe": {
        "category": "Diplomasi & Resmi",
        "meaning": "Bir elçiliğe bağlı uzman memur (askeri, basın veya kültür ataşesi).",
        "example": "Kültür ataşesi iki ülke arasındaki öğrenci değişimini koordine etti.",
        "tip": "‘e’ değil, ‘a’ harfiyle başlar: A-ta-şe."
    },
    "aut": {
        "category": "Spor & Futbol",
        "meaning": "Futbolda topun kale çizgisi dışına çıkması hali.",
        "example": "Forvetin sert şutu az farkla auta gitti.",
        "tip": "İngilizce ‘out’ kelimesinden dilimize geçmiştir: Aut."
    },
    "azerbaycan": {
        "category": "Coğrafya & Ülke",
        "meaning": "Güney Kafkasya'da yer alan kardeş Türk devleti.",
        "example": "Azerbaycan ile Türkiye arasında güçlü tarihi bağlar vardır.",
        "tip": "İkinci hecedeki harf ‘e’ değil ‘a’ harfidir: Azerbaycan."
    },
    "barkod": {
        "category": "Ticaret & Teknoloji",
        "meaning": "Ürünlerin üzerine basılan ve optik okuyucularla okunan çizgili kod.",
        "example": "Kasiyer ürünün barkodunu okutarak işlemi tamamladı.",
        "tip": "Son harfi ‘t’ değil, ‘d’ ile biter: Bar-kod."
    },
    "bağırsak": {
        "category": "Biyoloji & Vücut",
        "meaning": "Mideden anüse kadar uzanan sindirim kanalı bölümü.",
        "example": "Sağlıklı beslenme güçlü bir bağırsak florası için şarttır.",
        "tip": "‘ğ’ harfi düşürülmemelidir: Ba-ğır-sak."
    },
    "bazen": {
        "category": "Günlük Yaşam",
        "meaning": "Kimi zaman, arada bir.",
        "example": "Bazen eski fotoğraflara bakıp anıları tazelerim.",
        "tip": "Son harfi ‘n’ ile biter, ‘a’ değil ‘e’ içerir: Ba-zen."
    },
    "birader": {
        "category": "Sosyal Yaşam",
        "meaning": "Erkek kardeş veya samimi konuşmada kullanılan seslenme sözü.",
        "example": "Birader, saat kaç oldu biliyor musun?",
        "tip": "İlk hecede ‘r’ harfi vardır: Bi-ra-der."
    },
    "bilumum": {
        "category": "Resmi & Hukuk",
        "meaning": "Bütün, hep, kamu.",
        "example": "Bilumum masraflar şirket bütçesinden karşılanacaktır.",
        "tip": "‘i’ ve ‘u’ dizilimine dikkat: Bi-lu-mum."
    },
    "bilinçaltı": {
        "category": "Psikoloji & Terim",
        "meaning": "Bilinç dışı kalan ruhsal süreçlerin tümü.",
        "example": "Rüyalar çoğu zaman bilinçaltımızın bir yansımasıdır.",
        "tip": "Alt/üst sözcükleriyle kurulan soyut bileşikler BİTİŞİK yazılır: Bilinçaltı."
    },
    "bilfiil": {
        "category": "Resmi & Hukuk",
        "meaning": "İş olarak, fiilen, bizzat çalışarak.",
        "example": "Bu projede on yıl boyunca bilfiil görev aldım.",
        "tip": "Arapça kökenlidir, ‘r’ değil ‘l’ ile yazılır: Bil-fi-il."
    },
    "bihaber": {
        "category": "Günlük Konuşma",
        "meaning": "Habersiz, bir durumdan bilgisi olmayan.",
        "example": "Yaşanan büyük değişikliklerden tamamen bihaber görünüyordu.",
        "tip": "Farsça yokluk bildiren ‘bi-’ ön ekiyle kurulur: Bi-ha-ber."
    },
    "bisküvi": {
        "category": "Yiyecek & İçecek",
        "meaning": "Un, şeker, yağ vb. maddelerle fırında pişirilen kuru gevrek tatlı.",
        "example": "Çayın yanında taze tereyağlı bisküvi ikram etti.",
        "tip": "Fransızca ‘biscuit’ kökenlidir: Bis-kü-vi."
    },
    "boa yılanı": {
        "category": "Hayvanlar & Doğa",
        "meaning": "Avını sararak boğan zehirsiz devasa yılan türü.",
        "example": "Belgeselde devasa bir boa yılanının avlanışı gösterildi.",
        "tip": "‘ğ’ harfi içermez: Boa yılanı."
    },
    "boy bos": {
        "category": "Deyim & Kalıp",
        "meaning": "Boy ve beden yapısı, endam.",
        "example": "Maşallah, boyu bosu tam bir basketbolcu gibi.",
        "tip": "İkilemedeki ikinci sözcük ‘pos’ değil ‘bos’tur: Boy bos."
    },
    "cambaz": {
        "category": "Sanat & Gösteri",
        "meaning": "İp veya tel üzerinde akrobatik gösteriler yapan kimse.",
        "example": "Sirkteki ip cambazı izleyenlerin yüreğini ağzına getirdi.",
        "tip": "‘b’ harfinden önce ‘n’ değil ‘m’ gelir: Cam-baz."
    },
    "jandarma": {
        "category": "Güvenlik & Resmi",
        "meaning": "Kırsal alanlarda emniyet ve asayişi sağlayan askeri kolluk kuvveti.",
        "example": "Trafik kontrolünü ilçe girişinde jandarma ekipleri yapıyordu.",
        "tip": "‘c’ değil, ‘j’ harfi ile başlar: Jan-dar-ma."
    },
    "jelatin": {
        "category": "Sanayi & Mutfak",
        "meaning": "Hayvansal dokulardan elde edilen yarı şeffaf kıvam artırıcı madde.",
        "example": "Tatlı yapımında bitkisel jelatin kullanmayı tercih ediyor.",
        "tip": "‘j’ harfiyle başlar: Je-la-tin."
    },
    "cereyan": {
        "category": "Günlük Yaşam",
        "meaning": "Hava akımı; akım veya elektrik akışı.",
        "example": "İki pencereyi karşılıklı açınca oda cereyan yaptı.",
        "tip": "‘c’ harfiyle başlar: Ce-re-yan."
    },
    "jeton": {
        "category": "Eşya & Teknoloji",
        "meaning": "Haberleşme, oyun veya geçiş turnikelerinde kullanılan madeni disk.",
        "example": "Eski ankesörlü telefonlar jeton ile çalışırdı.",
        "tip": "‘j’ harfiyle başlar: Je-ton."
    },
    "jimnastik": {
        "category": "Spor & Egzersiz",
        "meaning": "Vücudu çevikleştirmek için aletli ya da aletsiz yapılan beden hareketleri.",
        "example": "Erken yaşta başlanan jimnastik sporu esnekliği artırır.",
        "tip": "‘j’ harfiyle başlar: Jim-nas-tik."
    },
    "ciğer": {
        "category": "Biyoloji & Vücut",
        "meaning": "Vücuttaki akciğer veya karaciğer organı.",
        "example": "Temiz orman havası ciğerlerimizi tertemiz yaptı.",
        "tip": "‘y’ değil, ‘ğ’ harfiyle yazılır: Ci-ğer."
    },
    "çekimser": {
        "category": "Resmi & Sosyal",
        "meaning": "Oy vermekten veya bir tarafı tutmaktan kaçınan, tarafsız kalan.",
        "example": "Oylamada üç delege çekimser oy kullandı.",
        "tip": "‘çekin-’ değil ‘çekim-’ kökünden gelir: Çe-kim-ser."
    },
    "çiftlik": {
        "category": "Tarım & Doğa",
        "meaning": "Tarım yapılan ve hayvan yetiştirilen geniş arazi.",
        "example": "Hafta sonu organik çiftlikten taze süt ve yumurta aldık.",
        "tip": "‘f’ ve ‘t’ yan yanadır: Çift-lik."
    },
    "çinekop": {
        "category": "Balık & Denizcilik",
        "meaning": "Lüfer balığının küçüğü olan lezzetli deniz balığı.",
        "example": "Boğaz'da olta balıkçıları bolca çinekop yakaladı.",
        "tip": "İkinci hecedeki sesli harf ‘e’dir: Çi-ne-kop."
    },
    "cıva": {
        "category": "Bilim & Element",
        "meaning": "Oda sıcaklığında sıvı olan gümüş rengi ağır metal element.",
        "example": "Eski termometrelerin içinde metalik cıva bulunurdu.",
        "tip": "‘i’ değil, ‘ı’ harfiyle yazılır: Cı-va."
    },
    "çikolata": {
        "category": "Yiyecek & İçecek",
        "meaning": "Kakao çekirdeklerinden yapılan sevilen tatlı yiyecek.",
        "example": "Kahvenin yanında bitter çikolata ikram edildi.",
        "tip": "İlk hece ‘u’ değil, ‘i’ şeklindedir: Çi-ko-la-ta."
    },
    "dekorasyon": {
        "category": "Ev & Tasarım",
        "meaning": "Bir mekanı süsleme ve estetik biçimde düzenleme sanatı.",
        "example": "Salonun dekorasyonunu minimal tarzda yenilediler.",
        "tip": "İkinci sesli harf ‘o’dur: De-ko-ras-yon."
    },
    "dekoratör": {
        "category": "Meslekler",
        "meaning": "İç mekanların süslenmesi ve düzenlenmesini meslek edinen uzman.",
        "example": "Ofisin yeni tasarımı için profesyonel bir dekoratörle anlaştılar.",
        "tip": "Fransızca ‘décorateur’ kökenlidir: De-ko-ra-tör."
    },
    "dershane": {
        "category": "Eğitim & Kurum",
        "meaning": "Öğrencilerin sınavlara hazırlandığı özel öğretim kurumu.",
        "example": "Hafta sonları üniversiteye hazırlık dershanesine gidiyor.",
        "tip": "Farsça ‘hane’ (ev) eki ‘h’ harfi ile birlikte yazılır: Ders-ha-ne."
    },
    "direkt": {
        "category": "Günlük Yaşam",
        "meaning": "Aracısız, dolaysız, doğruca.",
        "example": "Uçak aktarma yapmadan direkt Ankara'ya indi.",
        "tip": "Son harfi ‘kt’ ile biter: Di-rekt."
    },
    "dövmek": {
        "category": "Günlük Yaşam",
        "meaning": "Canını yakacak biçimde vurmak veya ezmek.",
        "example": "Sosu hazırlamak için sarımsakları havanda güzelce dövdü.",
        "tip": "‘ğ’ ile değil, ‘v’ harfiyle yazılır: Döv-mek."
    },
    "doküman": {
        "category": "Ofis & Resmi",
        "meaning": "Belge, vesika, resmi kanıt niteliğindeki yazı.",
        "example": "Toplantı tutanaklarını ve dokümanları e-posta ile paylaştı.",
        "tip": "İlk hecede ‘o’ harfi bulunur: Do-kü-man."
    },
    "dokümanter": {
        "category": "Medya & Sinema",
        "meaning": "Belgesel niteliğinde olan yapım veya film.",
        "example": "Kutup ayılarını anlatan dokümanter bir film izledik.",
        "tip": "İlk hece ‘o’ sesiyle yazılır: Do-kü-man-ter."
    },
    "eksantrik": {
        "category": "Teknoloji & Terim",
        "meaning": "Dış merkezli; alışılagelmişin dışında, ayrıksı.",
        "example": "Motorun eksantrik mili ustalar tarafından kontrol edildi.",
        "tip": "‘ks’ harfleriyle yazılır: Ek-san-trik."
    },
    "enstitü": {
        "category": "Eğitim & Akademi",
        "meaning": "Bir üniversiteye bağlı veya bağımsız araştırma kurumu.",
        "example": "Yüksek lisans tezini Fen Bilimleri Enstitüsüne teslim etti.",
        "tip": "İçinde ‘st’ harfleri yer alır: Ens-ti-tü."
    },
    "entelektüel": {
        "category": "Kültür & Düşünce",
        "meaning": "Aydın, fikir ve kültür alanında derin bilgiye sahip kimse.",
        "example": "Toplumun gelişmesinde entelektüel insanların katkısı büyüktür.",
        "tip": "Tek ‘l’ harfiyle yazılır: En-te-lek-tü-el."
    },
    "enteresan": {
        "category": "Günlük Konuşma",
        "meaning": "İlgi çekici, şaşırtıcı, tuhaf.",
        "example": "Kitapta çok enteresan bir tarihi olay anlatılıyordu.",
        "tip": "Fransızca ‘intéressant’ kelimesinden gelir: En-te-re-san."
    },
    "erozyon": {
        "category": "Coğrafya & Doğa",
        "meaning": "Toprağın su veya rüzgar etkisiyle aşınıp taşınması.",
        "example": "Ağaçlandırma çalışmaları erozyonu büyük oranda önler.",
        "tip": "İlk harfi ‘e’ ile başlar: E-roz-yon."
    },
    "eskrim": {
        "category": "Spor & Oyun",
        "meaning": "Özel kılıçlarla yapılan savunma ve saldırı sporu.",
        "example": "Olimpiyatlarda eskrim müsabakaları büyük heyecan yarattı.",
        "tip": "‘i’ harfi türetilmez: Esk-rim."
    },
    "espri": {
        "category": "Mizah & Sosyal",
        "meaning": "İnce, güldürücü ve zekice söylenmiş nükte.",
        "example": "Yaptığı ince espri salondaki herkesi güldürdü.",
        "tip": "‘s’ ile ‘p’ arasına ‘i’ harfi konmaz: Esp-ri."
    },
    "eşkâl": {
        "category": "Resmi & Hukuk",
        "meaning": "Dış görünüş, biçim, bir kimsenin fiziksel özellikleri.",
        "example": "Görgü tanıkları şüphelinin eşkâlini polise tarif etti.",
        "tip": "Arapça kökenlidir, ‘k’ harfi üzerinde inceltme işareti bulunur: Eş-kâl."
    },
    "efsane": {
        "category": "Edebiyat & Mitoloji",
        "meaning": "Kulaktan kulağa yayılan olağanüstü öykü, söylence.",
        "example": "Truva Savaşı hakkında sayısız efsane anlatılır.",
        "tip": "‘v’ değil, ‘f’ harfiyle yazılır: Ef-sa-ne."
    },
    "eczane": {
        "category": "Sağlık & Hizmet",
        "meaning": "İlaçların hazırlandığı ve satıldığı yer.",
        "example": "Nöbetçi eczaneden reçeteli ilaçlarımızı aldık.",
        "tip": "‘z’ harfiyle değil, ‘c’ ile yazılır: Ec-za-ne."
    },
    "faaliyet": {
        "category": "İş & Sosyal",
        "meaning": "Çalışma, etkinlik, hareketlilik.",
        "example": "Derneğin gençlere yönelik faaliyetleri devam ediyor.",
        "tip": "Çift ‘a’ harfiyle yazılır: Fa-a-li-yet."
    },
    "fantezi": {
        "category": "Sanat & Düşünce",
        "meaning": "Sonsuz hayal gücü, değişik beğeni ve heves.",
        "example": "Edebiyatta fantezi türü romanlar gençlerin ilgisini çekiyor.",
        "tip": "İlk hecesi ‘a’ ile yazılır: Fan-te-zi."
    },
    "fasulye": {
        "category": "Yiyecek & Tarım",
        "meaning": "Baklagillerden, taze veya kuru olarak tüketilen bitki.",
        "example": "Akşam yemeğinde taze fasulye ve pirinç pilavı vardı.",
        "tip": "İkinci hecesi ‘u’ harfidir: Fa-sul-ye."
    },
    "fermuar": {
        "category": "Giyim & Aksesuar",
        "meaning": "Giysilerde iki kenarı birbirine bağlayan dişli kapatıcı.",
        "example": "Montun fermuarı sıkışınca dikkatlice düzeltti.",
        "tip": "Fransızca ‘fermoir’ kökenlidir: Fer-mu-ar."
    },
    "feshetmek": {
        "category": "Hukuk & Resmi",
        "meaning": "Bir sözleşmeyi, antlaşmayı veya kuruluşu hükümsüz kılmak, bozmak.",
        "example": "Şirket kurallara uymayan bayinin sözleşmesini feshetti.",
        "tip": "Arapça ‘fesh’ kökünden gelir, ‘h’ harfi unutulmamalıdır: Fes-het-mek."
    },
    "fiyat": {
        "category": "Ekonomi & Alışveriş",
        "meaning": "Bir mal veya hizmetin para karşılığı olan değeri.",
        "example": "Kitapların etiket fiyatı oldukça makuldü.",
        "tip": "‘i’ ve ‘y’ birlikte yazılır: Fi-yat."
    },
    "film": {
        "category": "Sanat & Sinema",
        "meaning": "Sinema eseri veya görüntü kaydeden şerit.",
        "example": "Dün akşam vizyona giren ödüllü filmi izledik.",
        "tip": "Tek hecelidir, araya ‘i’ girmez: Film."
    },
    "vites": {
        "category": "Araç & Ulaşım",
        "meaning": "Motorlu taşıtlarda hız ve çekişi ayarlayan dişliler takımı.",
        "example": "Yokuş yukarı çıkarken arabanın vitesini küçülttü.",
        "tip": "‘f’ ile değil, ‘v’ harfiyle başlar: Vi-tes."
    },
    "floresan": {
        "category": "Ev & Aydınlatma",
        "meaning": "İç yüzeyi floresan maddeyle kaplı tasarruflu aydınlatma tüpü.",
        "example": "Mutfaktaki floresan lamba gözü yormadan aydınlatıyor.",
        "tip": "İçinde ‘e’ sesi bulunur: Flo-re-san."
    },
    "gangster": {
        "category": "Hukuk & Sinema",
        "meaning": "Yasa dışı işler yapan silahlı çete üyesi.",
        "example": "Polis şehirdeki ünlü gangster çetesini çökertti.",
        "tip": "‘a’ harfi türetilmez: Gangs-ter."
    },
    "kangren": {
        "category": "Sağlık & Tıp",
        "meaning": "Dokuların kan dolaşımının kesilmesiyle ölmesi durumu.",
        "example": "Donan parmakların kangren olmasını doktorlar son anda önledi.",
        "tip": "İlk harfi ‘k’ ile başlar: Kan-gren."
    },
    "gardırop": {
        "category": "Ev & Mobilya",
        "meaning": "Elbiseleri asmak ve saklamak için kullanılan büyük dolap.",
        "example": "Yeni aldığı gardırobu yatak odasına yerleştirdiler.",
        "tip": "Fransızca ‘garde-robe’ kökenlidir, ‘ı’ ve ‘o’ içerir: Gar-dı-rop."
    },
    "gazete": {
        "category": "Medya & Basın",
        "meaning": "Günlük olayları ve haberleri aktaran basılı yayın.",
        "example": "Pazar sabahları kahve eşliğinde gazete okumak harikadır.",
        "tip": "Ortadaki harf ‘z’dir: Ga-ze-te."
    },
    "hakikaten": {
        "category": "Günlük Konuşma",
        "meaning": "Gerçekten, doğrusu, şüphesiz.",
        "example": "Hakikaten anlattığın kadar güzel bir manzaraymış.",
        "tip": "‘k’ harfinden sonra ‘i’ gelir: Ha-ki-ka-ten."
    },
    "halüsinasyon": {
        "category": "Sağlık & Psikoloji",
        "meaning": "Gerçekte var olmayan şeyleri görme veya işitme hali, sanrı.",
        "example": "Yüksek ateş yüzünden gece boyunca halüsinasyon gördü.",
        "tip": "Fransızca ‘hallucination’ kökenlidir: Ha-lü-si-nas-yon."
    },
    "haremlik selamlık": {
        "category": "Tarih & Kültür",
        "meaning": "Geleneksel evlerde kadınlar ve erkekler için ayrılmış bölümler.",
        "example": "Tarihi konakta harem selamlık düzeni korunmuştu.",
        "tip": "İki ayrı kelime olarak yazılır: Harem selamlık."
    },
    "hafriyat": {
        "category": "İnşaat & Sanayi",
        "meaning": "Toprağı kazma, boşaltma ve taşıma işlerinin bütünü.",
        "example": "Temel kazısı için gelen hafriyat kamyonları işe başladı.",
        "tip": "İlk hecesi ‘haf-’ ile yazılır: Haf-ri-yat."
    },
    "helal": {
        "category": "Kültür & İnanç",
        "meaning": "Dinin kurallarına aykırı olmayan, dinî bakımdan yasaklanmamış olan, haram karşıtı.",
        "example": "Alın teriyle kazanılan helal lokma en kıymetlisidir.",
        "tip": "Arapça kökenlidir: He-lal."
    },
    "helâl": {
        "category": "Kültür & İnanç",
        "meaning": "Dinin kurallarına aykırı olmayan, dinî bakımdan yasaklanmamış olan, haram karşıtı.",
        "example": "Alın teriyle kazanılan helal lokma en kıymetlisidir.",
        "tip": "Arapça kökenlidir: He-lâl."
    },
    "heyecan": {
        "category": "Duygu & Durum",
        "meaning": "Korku, sevinç veya coşku sebebiyle duyulan güçlü ruhsal kıpırtı.",
        "example": "Sınav sonuçları açıklanırken kalbi heyecandan küt küt attı.",
        "tip": "İkinci hecedeki ‘e’ harfi unutulmamalıdır: He-ye-can."
    },
    "iskonto": {
        "category": "Ticaret & Finans",
        "meaning": "Fiyatta yapılan indirim veya tenzilat.",
        "example": "Toplu alımlarda yüzde yirmi iskonto uyguluyorlar.",
        "tip": "‘i’ harfiyle başlar: İs-kon-to."
    },
    "istanbul": {
        "category": "Coğrafya & Şehir",
        "meaning": "Türkiye'nin en kalabalık ve tarihi metropol şehri.",
        "example": "İstanbul Boğazı iki kıtayı birbirine bağlar.",
        "tip": "Noktalı ‘İ’ harfiyle başlar: İs-tan-bul."
    },
    "ızdırap": {
        "category": "Duygu & Durum",
        "meaning": "Büyük acı, keder, üzüntü.",
        "example": "Hastalık sürecinde büyük bir ızdırap çekti.",
        "tip": "İlk harfi ‘ı’ ve ortasında ‘zd’ bulunur: Iz-dı-rap."
    },
    "ıstakoz": {
        "category": "Deniz & Canlılar",
        "meaning": "Denizlerde yaşayan, kıskaçlı kabuklu deniz canlısı.",
        "example": "Restoranda taze ıstakoz siparişi verildi.",
        "tip": "İlk harfi ‘ı’dır: Is-ta-koz."
    },
    "illüzyon": {
        "category": "Sanat & Gösteri",
        "meaning": "Göz bağcılığı veya duyu yanılması.",
        "example": "Sihirbazın yaptığı illüzyon gösterisi herkesi hayrete düşürdü.",
        "tip": "Çift ‘l’ harfiyle yazılır: İl-lüz-yon."
    },
    "inkılap": {
        "category": "Tarih & Siyaset",
        "meaning": "Toplum hayatında köklü değişim ve yenilik yapma.",
        "example": "Cumhuriyet inkılapları ülkeyi modernleştirdi.",
        "tip": "‘ı’ harfiyle yazılır: İn-kı-lap."
    },
    "inisiyatif": {
        "category": "İş & Kişisel",
        "meaning": "Gerekli durumlarda karar alıp harekete geçme önceliği.",
        "example": "Zor anlarda inisiyatif almaktan asla çekinmezdi.",
        "tip": "Fransızca ‘initiative’ kökenlidir: İ-ni-si-ya-tif."
    },
    "stepne": {
        "category": "Araç & Ulaşım",
        "meaning": "Taşıtlarda bulunan yedek lastik.",
        "example": "Lastik patlayınca bagajdaki stepneyi çıkardı.",
        "tip": "‘i’ harfi türetilmez: Step-ne."
    },
    "istiap haddi": {
        "category": "Ulaşım & Hukuk",
        "meaning": "Bir taşıtın yasal olarak taşıyabileceği azami yük sınırı.",
        "example": "Kamyon istiap haddini aştığı için ceza kesildi.",
        "tip": "Arapça kökenlidir: İs-ti-ap had-di."
    },
    "izolasyon": {
        "category": "İnşaat & Terim",
        "meaning": "Yalıtım, tecrit etme işlemi.",
        "example": "Binalarda ısı izolasyonu enerji tasarrufu sağlar.",
        "tip": "İkinci hecesi ‘o’dur: İ-zo-las-yon."
    },
    "karoser": {
        "category": "Araç & Sanayi",
        "meaning": "Otomobil veya otobüslerin dış gövdesi ve şasisi.",
        "example": "Otobüsün karoseri fabrikada özenle monte edildi.",
        "tip": "Fransızca ‘carrosserie’ kökenlidir: Ka-ro-ser."
    },
    "kakofoni": {
        "category": "Müzik & Dil",
        "meaning": "Kulağa hoş gelmeyen ses uyumsuzluğu, gürültü.",
        "example": "Caddedeki korna sesleri korkunç bir kakofoni oluşturuyordu.",
        "tip": "İkinci hecesi ‘o’dur: Ka-ko-fo-ni."
    },
    "kalemşor": {
        "category": "Edebiyat & Basın",
        "meaning": "Yazılarıyla belirli bir görüşü sertçe savunan kalem erbabı.",
        "example": "Dönemin ünlü kalemşorları gazetelerde hararetli tartışmalar yapardı.",
        "tip": "Farsça ‘-şor’ eki ‘o’ ile yazılır: Ka-lem-şor."
    },
    "kampanya": {
        "category": "Ticaret & İletişim",
        "meaning": "Belirli bir hedefe ulaşmak için yürütülen düzenli etkinlikler bütünü.",
        "example": "Mağaza kış sezonu için büyük bir indirim kampanyası başlattı.",
        "tip": "‘p’ harfinden önce ‘m’ gelir: Kam-pan-ya."
    },
    "kaparo": {
        "category": "Ticaret & Alışveriş",
        "meaning": "Bir alışverişi kesinleştirmek için önceden verilen ön ödeme.",
        "example": "Evi kiralamak için ev sahibine küçük bir kaparo verdi.",
        "tip": "Son hecede ‘o’ sesi bulunur: Ka-pa-ro."
    },
    "koreografi": {
        "category": "Sanat & Dans",
        "meaning": "Bale veya dansta adımların ve figürlerin bütünü.",
        "example": "Gösterideki büyüleyici koreografi ayakta alkışlandı.",
        "tip": "Yunanca kökenlidir, ‘ko-re-og-ra-fi’ şeklinde yazılır."
    },
    "karakter": {
        "category": "Psikoloji & Edebiyat",
        "meaning": "Bir kimsenin kendine özgü ahlaki ve ruhsal nitelikleri.",
        "example": "Dürüstlük onun en belirgin karakter özelliklerindendir.",
        "tip": "İkinci hecede ‘a’ harfi yer alır: Ka-rak-ter."
    },
    "karnabahar": {
        "category": "Yiyecek & Sebze",
        "meaning": "Beyaz çiçekli, besleyici bir kış sebzesi.",
        "example": "Fırında beşamel soslu karnabahar yemeği pişirdi.",
        "tip": "Araya ‘ı’ girmez: Kar-na-ba-har."
    },
    "kavanoz": {
        "category": "Mutfak & Eşya",
        "meaning": "Cam veya topraktan yapılmış ağzı geniş kap.",
        "example": "Yazın yapılan reçeller cam kavanozlara dolduruldu.",
        "tip": "İlk iki hece ‘a’ içerir: Ka-va-noz."
    },
    "katalog": {
        "category": "Ticaret & Yayın",
        "meaning": "Ürün veya kitapların sıralandığı tanıtım kitapçığı.",
        "example": "Yeni mobilya modellerini renkli katalogdan inceledik.",
        "tip": "Son harfi ‘g’ ile biter: Ka-ta-log."
    },
    "kayısı": {
        "category": "Meyve & Tarım",
        "meaning": "Sarı-turuncu renkli, tatlı ve etli meyve.",
        "example": "Malatya'nın taze ve kurutulmuş kayısısı dünyaca meşhurdur.",
        "tip": "Ortadaki ‘ı’ harfi düşürülmez: Ka-yı-sı."
    },
    "kıraathane": {
        "category": "Kültür & Mekan",
        "meaning": "Kitap ve gazete okunup sohbet edilen mekan.",
        "example": "Eski kıraathanelerde edebiyatçılar saatlerce edebi tartışmalar yapardı.",
        "tip": "Arapça ‘kıraat’ (okuma) ve ‘hane’ birleşimidir: Kı-ra-at-ha-ne."
    },
    "külot": {
        "category": "Giyim & Moda",
        "meaning": "Kısa iç çamaşırı.",
        "example": "Pamuklu kumaştan üretilen külotlar sağlık için uygundur.",
        "tip": "İlk hecesi ‘ü’ harfiyledir: Kü-lot."
    },
    "kirpi": {
        "category": "Hayvanlar & Doğa",
        "meaning": "Sırtı dikenlerle kaplı küçük memeli hayvan.",
        "example": "Bahçedeki çalıların arasında sevimli bir kirpi dolaşıyordu.",
        "tip": "Önce ‘r’, sonra ‘p’ harfi gelir: Kir-pi."
    },
    "kirpik": {
        "category": "Biyoloji & Vücut",
        "meaning": "Göz kapaklarının kenarındaki koruyucu kıllar.",
        "example": "Uzun ve kıvrık kirpikleriyle dikkat çekiyordu.",
        "tip": "Önce ‘r’, sonra ‘p’ gelir: Kir-pik."
    },
    "kilitlemek": {
        "category": "Günlük Yaşam",
        "meaning": "Bir kapıyı veya kapağı kilit ile kapatmak.",
        "example": "Evden çıkarken çelik kapıyı iki tur kilitledi.",
        "tip": "Kökü ‘kilit’tir, ‘i’ harfi düşmez: Ki-lit-le-mek."
    },
    "kılavuz": {
        "category": "Eğitim & Rehber",
        "meaning": "Yol gösteren kimse veya açıklayıcı el kitabı.",
        "example": "Cihazı kurmadan önce kullanım kılavuzunu dikkatlice okudu.",
        "tip": "İlk hecede ‘ı’ harfi bulunur: Kı-la-vuz."
    },
    "kulüp": {
        "category": "Sosyal & Spor",
        "meaning": "Ortak ilgi alanına sahip kişilerin oluşturduğu topluluk.",
        "example": "Üniversitenin tiyatro kulübüne üye oldu.",
        "tip": "İlk hecesi ‘u’ iledir: Ku-lüp."
    },
    "kokoreç": {
        "category": "Yiyecek & İçecek",
        "meaning": "Şişe sarılıp kömür ateşinde pişirilen geleneksel sakatat yemeği.",
        "example": "Gece sokak lezzeti olarak sıcacık kokoreç yedik.",
        "tip": "İkinci hecesi ‘o’ iledir: Ko-ko-reç."
    },
    "kolonya": {
        "category": "Kişisel Bakım",
        "meaning": "İçinde esans bulunan alkollü ferahlatıcı sıvı.",
        "example": "Bayram ziyaretine gelen misafirlere limon kolonyası ikram edildi.",
        "tip": "İkinci hecesi ‘o’ iledir: Ko-lon-ya."
    },
    "kolej": {
        "category": "Eğitim & Okul",
        "meaning": "Genellikle yabancı dil öğreten özel lise veya okul.",
        "example": "Lise eğitimini yabancı dilde eğitim veren bir kolejde tamamladı.",
        "tip": "Tek ‘l’ harfiyle yazılır: Ko-lej."
    },
    "koleksiyon": {
        "category": "Hobi & Sanat",
        "meaning": "Öğrenme, yarar veya zevk amacıyla bir araya getirilmiş nesneler bütünü.",
        "example": "Yıllardır eski madeni para koleksiyonu yapıyor.",
        "tip": "Tek ‘l’ harfiyle yazılır: Ko-lek-si-yon."
    },
    "kolektif": {
        "category": "Sosyal & İş",
        "meaning": "Birçok kimsenin katılımıyla ortaklaşa yapılan.",
        "example": "Başarı bireysel çabayla değil, kolektif çalışmayla kazanıldı.",
        "tip": "Tek ‘l’ harfiyle yazılır: Ko-lek-tif."
    },
    "komodin": {
        "category": "Ev & Mobilya",
        "meaning": "Yatak başlarında kullanılan küçük çekmeceli dolap.",
        "example": "Okuma kitabını ve gözlüğünü komodinin üzerine bıraktı.",
        "tip": "İkinci sesli harf ‘o’dur: Ko-mo-din."
    },
    "komünist": {
        "category": "Siyaset & Düşünce",
        "meaning": "Komünizm öğretisini benimseyen kimse.",
        "example": "Tarih dersinde 20. yüzyıl siyasi akımları tartışıldı.",
        "tip": "İlk iki sesli harf ‘o’ ve ‘ü’ şeklindedir: Ko-mü-nist."
    },
    "komünikasyon": {
        "category": "İletişim & Terim",
        "meaning": "İletişim, haberleşme.",
        "example": "Küresel dünyada güçlü bir komünikasyon ağı şarttır.",
        "tip": "Fransızca ‘communication’ kökenlidir: Ko-mü-ni-kas-yon."
    },
    "konsensüs": {
        "category": "Siyaset & Uzlaşma",
        "meaning": "Görüş birliği, genel mutabakat, uzlaşma.",
        "example": "Meclisteki partiler yeni yasa tasarısında konsensüs sağladı.",
        "tip": "İkinci hecede ‘e’ harfi bulunur: Kon-sen-süs."
    },
    "kontör": {
        "category": "Teknoloji & İletişim",
        "meaning": "Telefon veya sayaçlarda kullanılan ön ödemeli birim.",
        "example": "Hattına konuşma paketi için kontör yükledi.",
        "tip": "Son hecesi ‘ö’ harfi içerir: Kon-tör."
    },
    "kopya": {
        "category": "Eğitim & Belge",
        "meaning": "Bir belgenin veya eserin tıpkısı, sureti.",
        "example": "Sözleşmenin imzalı bir kopyasını dosyaya koydu.",
        "tip": "Sonunda ‘e’ değil ‘a’ vardır: Kop-ya."
    },
    "kurdele": {
        "category": "Eşya & Tören",
        "meaning": "İpek veya satenden yapılan dar süs şeridi.",
        "example": "Açılış töreninde kırmızı kurdele protokol tarafından kesildi.",
        "tip": "İkinci ve üçüncü hecede ‘e’ sesi yer alır: Kur-de-le."
    },
    "kuvöz": {
        "category": "Sağlık & Tıp",
        "meaning": "Erken doğan bebeklerin yaşatılması için kullanılan korunaklı cam beşik.",
        "example": "Prematüre doğan bebek birkaç gün kuvözde tutuldu.",
        "tip": "İlk hecesi ‘u’ ile yazılır: Ku-vöz."
    },
    "laik": {
        "category": "Hukuk & Siyaset",
        "meaning": "Din ve devlet işlerinin birbirinden ayrıldığı yönetim anlayışı.",
        "example": "Türkiye Cumhuriyeti demokratik ve laik bir hukuk devletidir.",
        "tip": "‘y’ harfi türetilmez: La-ik."
    },
    "laboratuvar": {
        "category": "Bilim & Eğitim",
        "meaning": "Bilimsel araştırmaların ve deneylerin yapıldığı özel donanımlı yer.",
        "example": "Kimya dersinde öğrenciler laboratuvarda deney yaptı.",
        "tip": "Fransızca ‘laboratoire’ kökenlidir, ‘v’ harfi unutulmamalıdır: La-bo-ra-tu-var."
    },
    "lavabo": {
        "category": "Ev & Yapı",
        "meaning": "El ve yüz yıkamaya yarayan su teknesi; tuvalet.",
        "example": "Yemekten önce lavaboda ellerini sabunla yıkadı.",
        "tip": "‘ğ’ harfi bulunmaz: La-va-bo."
    },
    "naylon": {
        "category": "Sanayi & Malzeme",
        "meaning": "Sentetik polimerik plastik malzeme.",
        "example": "Pazardan alınan sebzeler naylon poşetlere kondu.",
        "tip": "‘n’ harfiyle başlar: Nay-lon."
    },
    "mahcup": {
        "category": "Duygu & Durum",
        "meaning": "Utangaç, sıkılgan, boynu bükük.",
        "example": "Yaptığı hatanın farkına varınca çok mahcup oldu.",
        "tip": "Son hecede ‘c’ harfi kullanılır: Mah-cup."
    },
    "mahvolmak": {
        "category": "Duygu & Durum",
        "meaning": "Yok olmak, perişan duruma gelmek.",
        "example": "Yağmur bastırınca bütün hazırlıklarımız mahvoldu.",
        "tip": "‘v’ harfi ile yazılır ve bitişiktir: Mah-vol-mak."
    },
    "mahsus": {
        "category": "Günlük Konuşma",
        "meaning": "Özgü, özel; şakadan yapılan.",
        "example": "Bu hediyeyi mahsus senin doğum günün için seçtim.",
        "tip": "İlk hecede ‘h’ harfi bulunur: Mah-sus."
    },
    "makine": {
        "category": "Teknoloji & Sanayi",
        "meaning": "Mekanik işleri yapmaya yarayan düzenek veya aygıt.",
        "example": "Çamaşır makinesinin programını başlattı.",
        "tip": "Son harfi ‘a’ değil, ‘e’ ile biter: Ma-ki-ne."
    },
    "maktul": {
        "category": "Hukuk & Adli",
        "meaning": "Cinayete kurban gitmiş, öldürülmüş kimse.",
        "example": "Adli tıp uzmanları maktulün ölüm saatini belirledi.",
        "tip": "İkinci hecede ‘u’ harfi yer alır: Mak-tul."
    },
    "manipülasyon": {
        "category": "Psikoloji & Sosyal",
        "meaning": "İnsanları kendi çıkarları doğrultusunda yönlendirme, etkileme.",
        "example": "Medyada yapılan manipülasyonlara karşı eleştirel olmak gerekir.",
        "tip": "İkinci hecede ‘i’ harfi yer alır: Ma-ni-pü-las-yon."
    },
    "matematik": {
        "category": "Bilim & Eğitim",
        "meaning": "Sayılar, formüller ve geometrik şekilleri inceleyen temel bilim.",
        "example": "Matematik olimpiyatlarında okulumuz birinci oldu.",
        "tip": "İkinci sesli harf ‘e’dir: Ma-te-ma-tik."
    },
    "materyal": {
        "category": "Eğitim & Bilim",
        "meaning": "Gereç, malzeme, bir işin yapılması için kullanılan nesneler.",
        "example": "Öğretmen derste görsel materyaller kullanarak konuyu anlattı.",
        "tip": "İkinci sesli harf ‘e’dir: Ma-ter-yal."
    },
    "maydanoz": {
        "category": "Yiyecek & Sebze",
        "meaning": "Hoş kokulu, yeşil yapraklı bir mutfak bitkisi.",
        "example": "Salatanın üzerine taze kıyılmış maydanoz serpti.",
        "tip": "İkinci hece ‘a’ iledir: May-da-noz."
    },
    "mevta": {
        "category": "Kültür & Yaşam",
        "meaning": "Ölü, ölmüş kimse.",
        "example": "Cenaze namazının ardından mevta dualarla defnedildi.",
        "tip": "‘v’ harfiyle yazılır: Mev-ta."
    },
    "megaloman": {
        "category": "Psikoloji & Kişilik",
        "meaning": "Kendini aşırı büyük, üstün ve önemli gören kimse.",
        "example": "Sürekli kendisini öven megaloman tavırları insanları sıktı.",
        "tip": "İkinci hecede ‘a’ harfi bulunur: Me-ga-lo-man."
    },
    "menemen": {
        "category": "Yiyecek & İçecek",
        "meaning": "Domates, biber ve yumurtayla pişirilen nefis kahvaltı yemeği.",
        "example": "Pazar sabahı kahvaltısında dumanı tüten tereyağlı menemen yaptı.",
        "tip": "İçindeki tüm sesli harfler ‘e’dir: Me-ne-men."
    },
    "merhem": {
        "category": "Sağlık & Tıp",
        "meaning": "Deriye sürülerek uygulanan şifalı koyu yağlı karışım.",
        "example": "Yaranın çabuk iyileşmesi için antiseptik merhem sürdü.",
        "tip": "İlk hecede ‘r’ harfi yer alır: Mer-hem."
    },
    "menopoz": {
        "category": "Sağlık & Biyoloji",
        "meaning": "Kadınlarda doğurganlık döneminin sona ermesi evresi.",
        "example": "Menopoz döneminde düzenli egzersiz ve kalsiyum desteği önerilir.",
        "tip": "İkinci sesli harf ‘o’dur: Me-no-poz."
    },
    "menajer": {
        "category": "Meslek & Spor",
        "meaning": "Bir sanatçının veya sporcunun mesleki işlerini yöneten kimse.",
        "example": "Futbolcunun menajeri transfer görüşmelerini yürüttü.",
        "tip": "Fransızca ‘manager’ kökenlidir: Me-na-jer."
    },
    "mantalite": {
        "category": "Düşünce & Sosyal",
        "meaning": "Zihniyet, anlayış, düşünüş biçimi.",
        "example": "Takımın yeni antrenörü sahada kazanma mantalitesini oturttu.",
        "tip": "İlk hece ‘man-’ ile başlar: Man-ta-li-te."
    },
    "menisküs": {
        "category": "Sağlık & Vücut",
        "meaning": "Diz ekleminde bulunan kıkırdak dokusu.",
        "example": "Halı sahada dizini burkunca menisküs yırtığı teşhisi kondu.",
        "tip": "İkinci hecede ‘i’ harfi yer alır: Me-nis-küs."
    },
    "meyve": {
        "category": "Yiyecek & Tarım",
        "meaning": "Bitkilerin tohumlarını taşıyan tatlı veya ekşi yenebilen bölümü.",
        "example": "Yemekten sonra sofraya taze mevsim meyveleri getirildi.",
        "tip": "Son hecesi ‘ve’ ile biter: Mey-ve."
    },
    "mide": {
        "category": "Biyoloji & Vücut",
        "meaning": "Yemek borusu ile onikiparmak bağırsağı arasındaki sindirim organı.",
        "example": "Acılı yemekleri fazla kaçırınca midesi yandı.",
        "tip": "‘ğ’ harfi içermez: Mi-de."
    },
    "makosen": {
        "category": "Giyim & Ayakkabı",
        "meaning": "Kısa ökçeli, bağcıksız ve rahat deri ayakkabı.",
        "example": "Takım elbisenin altına kahverengi şık bir makosen giydi.",
        "tip": "İlk hece ‘ma-’ ile başlar: Ma-ko-sen."
    },
    "motosiklet": {
        "category": "Araç & Ulaşım",
        "meaning": "İki veya üç tekerlekli motorlu taşıt.",
        "example": "Trafik sıkışıklığına takılmamak için motosiklet kullanıyor.",
        "tip": "İlk hecede ‘r’ harfi bulunmaz: Mo-to-sik-let."
    },
    "mozaik": {
        "category": "Sanat & Mimari",
        "meaning": "Farklı renklerdeki küçük taş veya cam parçalarının yan yana getirilmesiyle oluşan resim.",
        "example": "Zeugma Antik Kenti'ndeki mozaikler göz alıcı bir güzelliğe sahip.",
        "tip": "‘y’ harfi türetilmez: Mo-za-ik."
    },
    "menü": {
        "category": "Yiyecek & Restoran",
        "meaning": "Yemek listesi; yazılımlardaki seçenekler listesi.",
        "example": "Garson masaya günün spesiyallerini içeren menüyü bıraktı.",
        "tip": "İlk hecede ‘e’ harfi yer alır: Me-nü."
    },
    "muhacir": {
        "category": "Tarih & Toplum",
        "meaning": "Göçmen, bir ülkeden başka bir ülkeye göç eden kimse.",
        "example": "Balkan muhacirleri zengin kültürlerini yanlarında getirdiler.",
        "tip": "İçinde ‘h’ harfi bulunur: Mu-ha-cir."
    },
    "muvaffak": {
        "category": "Resmi & Yaşam",
        "meaning": "Başarılı olmuş, amacına ulaşmış.",
        "example": "Zorlu mülakat sürecinde muvaffak oldu.",
        "tip": "Tek ‘v’ ve çift ‘f’ harfiyle yazılır: Mu-vaf-fak."
    },
    "muhatap": {
        "category": "Sosyal & İletişim",
        "meaning": "Kendisine söz söylenen, hitap edilen kişi veya taraf.",
        "example": "Sorunun çözümü için doğrudan yetkili muhatapla görüştük.",
        "tip": "Tek ‘t’ harfiyle yazılır: Mu-ha-tap."
    },
    "murdar": {
        "category": "Günlük Konuşma",
        "meaning": "Dinen temiz olmayan, kirli, pis.",
        "example": "Kedi uzanamadığı ciğere murdar der.",
        "tip": "Farsça kökenlidir, ‘r’ harfi içerir: Mur-dar."
    },
    "muzdarip": {
        "category": "Duygu & Sağlık",
        "meaning": "Izdırap çeken, bir dertten ötürü acı veya sıkıntı duyan.",
        "example": "Uzun süredir kronik bel ağrısından muzdaripti.",
        "tip": "‘z’ harfiyle yazılır: Muz-da-rip."
    },
    "muşamba": {
        "category": "Ev & Eşya",
        "meaning": "Su geçirmez su geçirmez bez veya yer döşemesi.",
        "example": "Mutfak masasının üzerine desenli bir muşamba örttü.",
        "tip": "‘b’ harfinden önce ‘m’ gelir: Mu-şam-ba."
    },
    "muzır": {
        "category": "Kişilik & Günlük",
        "meaning": "Zararlı; yaramaz ve ele avuca sığmaz.",
        "example": "Muzır çocuk sokakta komşulara şakalar yapıyordu.",
        "tip": "‘ı’ harfiyle yazılır: Mu-zır."
    },
    "minibüs": {
        "category": "Ulaşım & Taşıt",
        "meaning": "Küçük otobüs, dolmuş aracı.",
        "example": "Sabah işe giderken durağa yanaşan ilk minibüse bindi.",
        "tip": "İlk hecesi ‘mi-’ iledir: Mi-ni-büs."
    },
    "müracaat": {
        "category": "Resmi & İş",
        "meaning": "Başvuru, bir iş için yetkili makama başvurma.",
        "example": "Pasaport yenileme müracaatını internetten tamamladı.",
        "tip": "Çift ‘a’ harfiyle yazılır: Mü-ra-ca-at."
    },
    "mürüvvet": {
        "category": "Kültür & Aile",
        "meaning": "Çocukların evlenip mutlu günlerini görme sevinci; cömertlik.",
        "example": "Anne ve babalar evlatlarının mürüvvetini görmeyi çok ister.",
        "tip": "İçinde ‘ü’ harfi yer alır: Mü-rüv-vet."
    },
    "müsait": {
        "category": "Sosyal & Günlük",
        "meaning": "Uygun, elverişli, müsait zamanı olan.",
        "example": "Eğer müsaitseniz yarın kahve içmeye gelelim.",
        "tip": "‘y’ harfi türetilmez: Mü-sa-it."
    },
    "müspet": {
        "category": "Bilim & Düşünce",
        "meaning": "Olumlu, pozitif, kanıtlanmış.",
        "example": "Yaptığımız başvuruya nihayet müspet bir cevap aldık.",
        "tip": "‘p’ harfi ile yazılır: Müs-pet."
    },
    "müsvedde": {
        "category": "Eğitim & Yazı",
        "meaning": "Bir yazının temize çekilmeden önceki taslak hali.",
        "example": "Kompozisyonunu önce müsvedde kağıdına karaladı.",
        "tip": "Çift ‘d’ harfiyle yazılır: Müs-ved-de."
    },
    "müteakip": {
        "category": "Resmi & Zaman",
        "meaning": "Ardından gelen, sonradan gelen, takip eden.",
        "example": "Toplantıyı müteakip akşam yemeğine geçildi.",
        "tip": "‘e’ harfiyle yazılır: Mü-te-a-kip."
    },
    "müteahhit": {
        "category": "Meslek & İnşaat",
        "meaning": "Bir yapının inşasını üstlenen yüklenici.",
        "example": "Konut projesinin müteahhidi inşaatı zamanında teslim etti.",
        "tip": "Arapça kökenlidir, çift ‘h’ harfiyle yazılır: Mü-te-ah-hit."
    },
    "lanet": {
        "category": "Duygu & Söz",
        "meaning": "Tanrı'nın veya insanların gazabı, kargış.",
        "example": "Bütün gün aksilikler peşini bırakmayınca içinden söylendi.",
        "tip": "‘l’ ile başlar: La-net."
    },
    "natürel": {
        "category": "Doğa & Ürün",
        "meaning": "Doğal, tabiî, katkısız.",
        "example": "Sabah kahvaltısında natürel sızma zeytinyağı tüketti.",
        "tip": "Fransızca ‘naturel’ kökenlidir, ‘ü’ içerir: Na-tü-rel."
    },
    "nergis": {
        "category": "Bitkiler & Doğa",
        "meaning": "Beyaz veya sarı çiçekli, çok güzel kokulu süs bitkisi.",
        "example": "Vazodaki taze nergisler tüm odayı mis gibi kokuttu.",
        "tip": "Son harfi ‘s’ ile biter: Ner-gis."
    },
    "nispet": {
        "category": "Sosyal & Günlük",
        "meaning": "Oran; birini kıskandırmak veya kızdırmak amacıyla yapılan hareket.",
        "example": "Arkadaşına nispet yaparcasına yeni arabasıyla turladı.",
        "tip": "‘p’ harfi ile yazılır: Nis-pet."
    },
    "nötr": {
        "category": "Bilim & Fizik",
        "meaning": "Elektrik yükü olmayan; tarafsız, etkisiz.",
        "example": "Kimyasal çözeltinin pH değeri tam nötr çıktı.",
        "tip": "Tek hecelidir, ‘ü’ harfi türetilmez: Nötr."
    },
    "oje": {
        "category": "Kozmetik & Bakım",
        "meaning": "Tırnaklara sürülen renkli koruyucu cila.",
        "example": "Tırnaklarına kırmızı renkli parlak bir oje sürdü.",
        "tip": "‘c’ değil, ‘j’ harfiyle yazılır: O-je."
    },
    "oksijen": {
        "category": "Bilim & Element",
        "meaning": "Canlıların solunumu için vazgeçilmez olan renksiz gaz element.",
        "example": "Yaylaya çıkınca temiz oksijeni derin derin içimize çektik.",
        "tip": "‘ks’ ve ‘j’ harflerine dikkat: Ok-si-jen."
    },
    "operasyon": {
        "category": "Sağlık & Güvenlik",
        "meaning": "Cerrahi ameliyat; planlı askeri veya ticari harekat.",
        "example": "Doktorlar başarılı bir cerrahi operasyon gerçekleştirdi.",
        "tip": "İlk hece ‘o’ sesiyle başlar: O-pe-ras-yon."
    },
    "ofsayt": {
        "category": "Spor & Futbol",
        "meaning": "Futbolda hücum oyuncusunun toptan ve rakipten önde olması kural dışılığı.",
        "example": "Hakem atılan golü ofsayt gerekçesiyle iptal etti.",
        "tip": "İngilizce ‘offside’ kökenlidir, ‘f’ ve ‘t’ ile yazılır: Of-sayt."
    },
    "şoke olmak": {
        "category": "Duygu & Durum",
        "meaning": "Büyük bir şaşkınlık ve sarsıntı yaşamak.",
        "example": "Haber bültenindeki acı haberi duyunca adeta şoke oldu.",
        "tip": "Fransızca ‘choqué’ kökenlidir, ‘e’ harfiyle biter: Şoke olmak."
    },
    "öge": {
        "category": "Dil Bilgisi & Bilim",
        "meaning": "Bir bütünü oluşturan parçalardan her biri, unsur.",
        "example": "Türkçe öğretmenimiz cümlenin temel ögelerini tahtaya yazdı.",
        "tip": "‘ğ’ değil, ‘g’ harfiyle yazılır: Ö-ge."
    },
    "ötanazi": {
        "category": "Tıp & Hukuk",
        "meaning": "İyileşme umudu olmayan hastanın acısız biçimde hayatına son verilmesi.",
        "example": "Bazı Avrupa ülkelerinde ötanazi yasal düzenlemelerle uygulanmaktadır.",
        "tip": "İlk iki sesli harf ‘ö’ ve ‘a’ şeklindedir: Ö-ta-na-zi."
    },
    "palyaço": {
        "category": "Sanat & Gösteri",
        "meaning": "Sirk ve eğlencelerde yüzü boyalı, komik giysili gösterici.",
        "example": "Doğum günü partisine gelen sevimli palyaço çocukları çok eğlendirdi.",
        "tip": "İtalyanca ‘pagliaccio’ kökenlidir, ‘l-y’ harfleriyle yazılır: Pal-ya-ço."
    },
    "panorama": {
        "category": "Sanat & Doğa",
        "meaning": "Yüksek bir yerden bakıldığında görülen geniş manzara.",
        "example": "Kalenin tepesinden şehrin muhteşem bir panoramasını seyrettik.",
        "tip": "İkinci hecesi ‘o’dur: Pa-no-ra-ma."
    },
    "pantolon": {
        "category": "Giyim & Moda",
        "meaning": "Beli saran, paçaları ayak bileklerine kadar inen giysi.",
        "example": "Mezuniyet gecesi için siyah kumaş bir pantolon satın aldı.",
        "tip": "İkinci ve üçüncü hecede ‘o’ sesi vardır: Pan-to-lon."
    },
    "paragraf": {
        "category": "Edebiyat & Yazı",
        "meaning": "Bir düşünceyi açıklayan satır başıyla başlayan yazı bölümü.",
        "example": "Sınavdaki uzun paragraf sorularını dikkatle okumak gerekir.",
        "tip": "Son hecesi ‘raf’ ile biter: Pa-rag-raf."
    },
    "pardösü": {
        "category": "Giyim & Dış Giyim",
        "meaning": "Mevsim geçişlerinde giyilen hafif kumaş üstlük.",
        "example": "Sonbahar rüzgarından korunmak için pardösüsünün yakasını kaldırdı.",
        "tip": "İkinci hecede ‘ö’ harfi bulunur: Par-dö-sü."
    },
    "paralel": {
        "category": "Geometri & Coğrafya",
        "meaning": "Birbirine eşit uzaklıkta bulunan ve hiç kesişmeyen çizgiler.",
        "example": "Tren rayları kilometrelerce birbirine paralel şekilde uzanır.",
        "tip": "İkinci hecede ‘a’ harfi yer alır: Pa-ra-lel."
    },
    "perende": {
        "category": "Spor & Akrobasi",
        "meaning": "Elleri yere koyup ayakları havadan savurarak atılan takla.",
        "example": "Jimnastikçi minderde art arda üç perende attı.",
        "tip": "Farsça kökenlidir, ilk hece ‘pe-’ iledir: Pe-ren-de."
    },
    "parlamenter": {
        "category": "Siyaset & Hukuk",
        "meaning": "Milletvekili; parlamentoyla ilgili olan.",
        "example": "Avrupa Konseyi parlamenterleri ortak bildiriye imza attı.",
        "tip": "Fransızca ‘parlementaire’ kökenlidir: Par-la-men-ter."
    },
    "parlamento": {
        "category": "Siyaset & Hukuk",
        "meaning": "Milletvekillerinden oluşan yasama meclisi.",
        "example": "Bütçe görüşmeleri parlamentoda sabaha kadar sürdü.",
        "tip": "İkinci hecede ‘a’ harfi yer alır: Par-la-men-to."
    },
    "fayton": {
        "category": "Ulaşım & Tarih",
        "meaning": "Tek veya çift atla çekilen dört tekerlekli körüklü araba.",
        "example": "Adalar'da nostaljik fayton turları geçmişte çok popülerdi.",
        "tip": "‘f’ harfi ile başlar: Fay-ton."
    },
    "pembe": {
        "category": "Renkler & Sanat",
        "meaning": "Açık kırmızı renk.",
        "example": "Bahar geldiğinde bahçedeki şeftali ağaçları pembe çiçekler açtı.",
        "tip": "‘b’ harfinden önce ‘n’ değil ‘m’ kuralı: Pem-be."
    },
    "peştamal": {
        "category": "Tekstil & Hamam",
        "meaning": "Hamamda veya banyoda bele sarılan dokuma bez.",
        "example": "Hamama girerken pamuklu çizgili bir peştamal kuşandı.",
        "tip": "İkinci sesli harf ‘a’dır: Peş-ta-mal."
    },
    "bisiklet": {
        "category": "Araç & Spor",
        "meaning": "İki tekerlekli, pedalla hareket eden insan gücü aracı.",
        "example": "Hafta sonları sahil yolunda bisiklet sürmek harika bir spor.",
        "tip": "‘b’ harfiyle başlar: Bi-sik-let."
    },
    "program": {
        "category": "Teknoloji & Medya",
        "meaning": "Belirli bir amaca yönelik plan; televizyon yayını; yazılım.",
        "example": "Haftalık çalışma programını ajandasına tek tek not etti.",
        "tip": "‘ğ’ harfi içermez: Prog-ram."
    },
    "proletarya": {
        "category": "Siyaset & Toplum",
        "meaning": "Emekçi sınıfı, işçi sınıfı.",
        "example": "Sanayi Devrimi sonrası Avrupa'da proletarya hareketi güçlendi.",
        "tip": "Fransızca ‘prolétariat’ kökenlidir: Pro-le-tar-ya."
    },
    "promosyon": {
        "category": "Ticaret & Reklam",
        "meaning": "Satışları artırmak amacıyla uygulanan özendirme yöntemi veya hediye.",
        "example": "Bankalar emeklilere yüksek promosyon ödemesi yapıyor.",
        "tip": "Fransızca ‘promotion’ kökenlidir, ‘o’ harfleriyle yazılır: Pro-mos-yon."
    },
    "provokatör": {
        "category": "Siyaset & Toplum",
        "meaning": "Halkı veya topluluğu kışkırtan kimse, provokatör.",
        "example": "Miting alanında olay çıkarmak isteyen provokatörler yakalandı.",
        "tip": "İkinci ve dördüncü hecede ‘o’ harfi bulunur: Pro-vo-ka-tör."
    },
    "psikiyatr": {
        "category": "Sağlık & Tıp",
        "meaning": "Ruh sağlığı ve hastalıkları alanında uzmanlaşmış tıp hekimi.",
        "example": "Stres ve uyku bozukluğu şikayetiyle bir psikiyatra başvurdu.",
        "tip": "TDK'ye göre ‘psikiyatrist’ yerine ‘psikiyatr’ biçimi de tercih edilir: Psi-ki-yatr."
    },
    "radyasyon": {
        "category": "Bilim & Fizik",
        "meaning": "Elektromanyetik dalgalar veya parçacıklar biçiminde yayılan ışıma.",
        "example": "Röntgen odalarında kurşun kaplamalar radyasyonu engeller.",
        "tip": "İkinci hecesi ‘a’ ile yazılır: Rad-yas-yon."
    },
    "rakam": {
        "category": "Matematik & Sayılar",
        "meaning": "Sayıları göstermek için kullanılan sembollerin her biri (0-9).",
        "example": "Telefon numarasının son rakamını bir türlü hatırlayamadı.",
        "tip": "Tek ‘k’ harfiyle yazılır: Ra-kam."
    },
    "rastlantı": {
        "category": "Günlük Yaşam",
        "meaning": "Önceden planlanmamış, tesadüfi olay veya karşılaşma.",
        "example": "Yıllar sonra eski bir dostla karşılaşmamız harika bir rastlantıydı.",
        "tip": "İçinde ‘t’ harfi bulunur: Rast-lan-tı."
    },
    "rastgele": {
        "category": "Günlük Yaşam",
        "meaning": "Seçmeden, gelişigüzel, tesadüfi olarak.",
        "example": "Kitaplıktan rastgele bir roman çekip okumaya başladı.",
        "tip": "‘t’ harfi düşürülmez ve bitişik yazılır: Rast-ge-le."
    },
    "restoran": {
        "category": "Mekan & Hizmet",
        "meaning": "Yemek yenen lüks veya standart lokanta.",
        "example": "Evlilik yıldönümünde Boğaz manzaralı bir restorana gittiler.",
        "tip": "Fransızca ‘restaurant’ kökenlidir, son harfi ‘n’dir: Res-to-ran."
    },
    "rövanş": {
        "category": "Spor & Rekabet",
        "meaning": "Yenilgiyle sonuçlanan bir karşılaşmanın ardından yapılan ikinci maç.",
        "example": "Takımımız geçen haftaki mağlubiyetin rövanşını farklı kazandı.",
        "tip": "İlk hecede ‘ö’ harfi bulunur: Rö-vanş."
    },
    "rezervasyon": {
        "category": "Hizmet & Turizm",
        "meaning": "Otel, restoran veya uçakta önceden yer ayırtma işlemi.",
        "example": "Bayram tatili için otel rezervasyonunu şimdiden tamamladı.",
        "tip": "İkinci hecesi ‘e’ harfidir: Re-zer-vas-yon."
    },
    "risk": {
        "category": "Ekonomi & Yaşam",
        "meaning": "Zarara uğrama veya tehlikeye girme olasılığı.",
        "example": "Finansal yatırımlarda risk yönetimini iyi planlamak gerekir.",
        "tip": "‘ks’ ile biter, ‘iks’ değil: Risk."
    },
    "romen rakamları": {
        "category": "Tarih & Matematik",
        "meaning": "Eski Romalıların kullandığı harflerle oluşturulan sayı sistemi (I, V, X).",
        "example": "Kitabın giriş bölümü Romen rakamlarıyla numaralandırılmıştı.",
        "tip": "‘Roma’ değil, ‘Romen rakamları’ şeklinde kullanılır."
    },
    "röportaj": {
        "category": "Medya & Basın",
        "meaning": "Bir konu veya kişi hakkında soru-cevap yapılarak hazırlanan haber yazısı.",
        "example": "Gazeteci ödüllü yazarla kapsamlı bir röportaj gerçekleştirdi.",
        "tip": "Fransızca ‘reportage’ kökenlidir: Rö-por-taj."
    },
    "seda": {
        "category": "Kültür & Sanat",
        "meaning": "Ses, yankı, tınlama.",
        "example": "Şairin 'Baki kalan bu kubbede bir hoş sada imiş' dizesi çok ünlüdür.",
        "tip": "‘e’ harfiyle yazılır: Se-da."
    },
    "sefa": {
        "category": "Duygu & Yaşam",
        "meaning": "Gönül rahatlığı, rahatlık, neşe, zevk.",
        "example": "Deniz kenarında çayını yudumlarken adeta sefa sürüyordu.",
        "tip": "‘e’ harfiyle yazılır: Se-fa."
    },
    "sağanak": {
        "category": "Hava Durumu & Doğa",
        "meaning": "Birdenbire başlayan ve genellikle kısa süren şiddetli yağmur.",
        "example": "Aniden bastıran sağanak yağış sebebiyle caddeler göle döndü.",
        "tip": "İçinde ‘ğ’ harfi bulunur: Sa-ğa-nak."
    },
    "sandviç": {
        "category": "Yiyecek & İçecek",
        "meaning": "İki ekmek dilimi arasına çeşitli malzemeler konularak hazırlanan yiyecek.",
        "example": "Öğle arasında peynirli ve domatesli pratik bir sandviç yedi.",
        "tip": "İngilizce ‘sandwich’ kökenlidir: Sand-viç."
    },
    "satılık": {
        "category": "Ticaret & Emlak",
        "meaning": "Satılmak üzere piyasaya çıkarılmış olan.",
        "example": "Caddenin köşesindeki dükkanın camına satılık ilanı asıldı.",
        "tip": "‘ı’ harfi düşürülmez: Sa-tı-lık."
    },
    "selektör": {
        "category": "Araç & Trafik",
        "meaning": "Taşıtlarda uzun ve kısa farları art arda yakarak uyarı verme düzeneği.",
        "example": "Karşıdan gelen sürücü selektör yaparak yol verdi.",
        "tip": "Tek ‘l’ harfiyle yazılır: Se-lek-tör."
    },
    "seremoni": {
        "category": "Kültür & Tören",
        "meaning": "Tören, resmi kutlama veya anma merasimi.",
        "example": "Olimpiyat oyunlarının açılış seremonisi nefes kesti.",
        "tip": "Fransızca ‘cérémonie’ kökenlidir: Se-re-mo-ni."
    },
    "serbest": {
        "category": "Sosyal & Hukuk",
        "meaning": "Hiçbir şarta veya kısıtlamaya bağlı olmayan, özgür.",
        "example": "Hafta sonu serbest kıyafet uygulaması başladı.",
        "tip": "Sonunda ‘t’ harfi bulunur: Ser-best."
    },
    "seyahat": {
        "category": "Gezi & Turizm",
        "meaning": "Yolculuk, bir yerden başka bir yere gitme.",
        "example": "Yaz tatilinde Ege kıyılarına keyifli bir seyahat planladılar.",
        "tip": "İkinci hecesi ‘a’ ile yazılır: Se-ya-hat."
    },
    "sezaryen": {
        "category": "Sağlık & Tıp",
        "meaning": "Doğumun cerrahi bir operasyonla gerçekleştirilmesi.",
        "example": "Bebek ve annenin sağlığı için doktor sezaryen doğum kararı aldı.",
        "tip": "Fransızca ‘césarienne’ kökenlidir: Se-zar-yen."
    },
    "silahşor": {
        "category": "Tarih & Edebiyat",
        "meaning": "Silah kullanmada usta olan kimse, savaşçı.",
        "example": "Alexandre Dumas'nın Üç Silahşorlar romanı dünya klasiğidir.",
        "tip": "‘ö’ değil, ‘o’ harfiyle yazılır: Si-lah-şor."
    },
    "sohbet": {
        "category": "Sosyal & İletişim",
        "meaning": "Dostça, samimi ve karşılıklı konuşma, hasbihal.",
        "example": "Çay ocağında dostlarla sıcak bir sohbet ettik.",
        "tip": "‘b’ harfiyle yazılır: Soh-bet."
    },
    "soykırım": {
        "category": "Tarih & Hukuk",
        "meaning": "Bir insan topluluğunu veya ırkı planlı şekilde yok etme suçu.",
        "example": "İnsanlık suçu olan soykırım uluslararası mahkemelerde yargılanır.",
        "tip": "Bitişik yazılır: Soy-kı-rım."
    },
    "stadyum": {
        "category": "Spor & Tesis",
        "meaning": "Spor müsabakalarının yapıldığı büyük tribünlü alan.",
        "example": "Derbi maçını izlemek için stadyumu binlerce taraftar doldurdu.",
        "tip": "‘a’ harfi türetilmez: Stad-yum."
    },
    "subasman": {
        "category": "İnşaat & Mimari",
        "meaning": "Yapılarda zemin seviyesini su basmasına karşı yükselten temel duvarı.",
        "example": "Evin subasman perdesi neme karşı özel yalıtımla kaplandı.",
        "tip": "Fransızca ‘soubassement’ kökenlidir: Su-bas-man."
    },
    "supap": {
        "category": "Teknoloji & Motor",
        "meaning": "Borularda veya motor silindirlerinde gaz ve sıvı akışını denetleyen vana.",
        "example": "Araba motorunun supap ayarları serviste yeniden yapıldı.",
        "tip": "‘u’ ve ‘a’ harfleriyle yazılır: Su-pap."
    },
    "süveter": {
        "category": "Giyim & Moda",
        "meaning": "Genellikle kolları olmayan, trikodan örülmüş üst giysisi.",
        "example": "Gömleğin üzerine lacivert bir süveter giyince çok şık oldu.",
        "tip": "İlk hecesi ‘sü-’ iledir: Sü-ve-ter."
    },
    "sütyen": {
        "category": "Giyim & İç Giyim",
        "meaning": "Kadınların göğüslerini toparlayıcı iç çamaşırı.",
        "example": "Spor yaparken göğsü destekleyen pamuklu sütyen modelleri tercih edilir.",
        "tip": "‘t’ ve ‘y’ yan yanadır: Süt-yen."
    },
    "sukutuhayal": {
        "category": "Duygu & Durum",
        "meaning": "Büyük beklentilerin boşa çıkmasıyla yaşanan hayal kırıklığı.",
        "example": "Sınavdan beklediği sonucu alamayınca derin bir sukutuhayale uğradı.",
        "tip": "Arapça kökenlidir, ‘u’ harfiyle başlar: Su-ku-tu-ha-yal."
    },
    "stüdyo": {
        "category": "Sanat & Medya",
        "meaning": "Sanatçıların çalıştığı özel ses, film veya fotoğraf atölyesi.",
        "example": "Müzik grubu yeni albüm kayıtları için stüdyoya kapandı.",
        "tip": "‘ü’ harfiyle yazılır: Stüd-yo."
    },
    "şanzıman": {
        "category": "Araç & Mekanik",
        "meaning": "Motorlu taşıtlarda vites kutusu, hız değiştirme mekanizması.",
        "example": "Aracın otomatik şanzıman yağı periyodik bakımda değiştirildi.",
        "tip": "İkinci hecede ‘ı’ harfi yer alır: Şan-zı-man."
    },
    "şarj": {
        "category": "Teknoloji & Cihaz",
        "meaning": "Bir pil veya aküye elektrik enerjisi doldurma işlemi.",
        "example": "Telefonumun şarjı bitmek üzere olduğu için prize taktım.",
        "tip": "Son harfi ‘j’ ile biter: Şarj."
    },
    "şaibe": {
        "category": "Hukuk & Toplum",
        "meaning": "Şüphe uyandıran durum, leke, kir.",
        "example": "İhalede herhangi bir şaibe olmaması için süreç şeffaf yürütüldü.",
        "tip": "‘y’ harfi türetilmez: Şa-i-be."
    },
    "şemsiye": {
        "category": "Aksesuar & Günlük",
        "meaning": "Yağmurdan veya güneşten korunmak için kullanılan katlanır siperlik.",
        "example": "Hava bulutlanınca yanıma büyük bir şemsiye aldım.",
        "tip": "‘m’ harfiyle yazılır: Şem-si-ye."
    },
    "şifahi": {
        "category": "Resmi & İletişim",
        "meaning": "Sözlü olarak yapılan, yazıya dökülmemiş.",
        "example": "Müdürümüz şifahi olarak izin talebimizi onayladı.",
        "tip": "Arapça kökenlidir: Şi-fa-hi."
    },
    "şofben": {
        "category": "Ev & Tesisat",
        "meaning": "Musluktan akan suyu ısıtan gazlı veya elektrikli aygıt.",
        "example": "Banyodaki şofbenin bakımı kış gelmeden yaptırıldı.",
        "tip": "Fransızca ‘chauffe-bain’ kökenlidir: Şof-ben."
    },
    "şoför": {
        "category": "Meslekler & Ulaşım",
        "meaning": "Motorlu taşıtları kullanan sürücü.",
        "example": "Okul servisinin şoförü çocuklara karşı çok dikkatliydi.",
        "tip": "İlk hece ‘o’, ikinci hece ‘ö’ harfidir: Şo-för."
    },
    "tabiat": {
        "category": "Doğa & Çevre",
        "meaning": "Doğa, doğal çevre; insanın yaratılış özellikleri, huy.",
        "example": "İlkbaharda tabiatın uyanışını izlemek büyük bir huzur verir.",
        "tip": "‘y’ harfi türetilmez: Ta-bi-at."
    },
    "taahhüt": {
        "category": "Hukuk & Ticaret",
        "meaning": "Bir işi yapmayı resmi olarak üstüne alma, söz verme.",
        "example": "Şirket projeyi altı ay içinde tamamlama taahhüdünde bulundu.",
        "tip": "Arapça kökenlidir, çift ‘a’ ve çift ‘h’ içerir: Ta-ah-hüt."
    },
    "taammüden": {
        "category": "Hukuk & Adli",
        "meaning": "Kasten, önceden tasarlayarak ve planlayarak.",
        "example": "Mahkeme sanığın suçu taammüden işlediğine hükmetti.",
        "tip": "Çift ‘a’ ve çift ‘m’ harfleriyle yazılır: Ta-am-mü-den."
    },
    "tavsiye": {
        "category": "Sosyal & Günlük",
        "meaning": "Bir şeyi yapmanın iyi olacağını bildirme, öğüt.",
        "example": "Arkadaşımın tavsiyesi üzerine bu harika romanı okudum.",
        "tip": "‘v’ harfiyle yazılır: Tav-si-ye."
    },
    "tahterevalli": {
        "category": "Oyun & Park",
        "meaning": "Ortasından dayalı, iki ucunda birer kişinin oturup birbirini kaldırdığı oyun tahtası.",
        "example": "Çocuklar parktaki tahterevallide neşeyle oynuyorlardı.",
        "tip": "Farsça kökenlidir: Tah-te-re-val-li."
    },
    "takdim": {
        "category": "Sosyal & Tören",
        "meaning": "Birini başkasına tanıtma, sunma, hediye etme.",
        "example": "Törenin sonunda birincilere madalyaları takdim edildi.",
        "tip": "‘d’ harfiyle yazılır: Tak-dim."
    },
    "takdir": {
        "category": "Duygu & Sosyal",
        "meaning": "Beğenme, değerini bilme; yazgı, hüküm.",
        "example": "Öğrencinin azmi ve başarısı tüm öğretmenlerin takdirini kazandı.",
        "tip": "‘d’ harfiyle yazılır: Tak-dir."
    },
    "tasdik": {
        "category": "Resmi & Hukuk",
        "meaning": "Onaylama, doğrulama, imza ile resmileştirme.",
        "example": "Diplomanın noter tasdikli suretini kuruma teslim etti.",
        "tip": "‘d’ harfiyle yazılır: Tas-dik."
    },
    "tampon": {
        "category": "Araç & Sağlık",
        "meaning": "Araba gövdelerini çarpmalardan koruyan parça; kanamayı durdurucu tıkaç.",
        "example": "Aracın ön tamponunda küçük bir çizik oluştu.",
        "tip": "‘p’ harfinden önce ‘m’ gelir: Tam-pon."
    },
    "tasvir": {
        "category": "Edebiyat & Sanat",
        "meaning": "Bir olayı, kişiyi veya manzarayı kelimelerle betimleme.",
        "example": "Yazar romanda köy hayatını son derece canlı tasvir etmiş.",
        "tip": "‘v’ harfiyle yazılır: Tas-vir."
    },
    "tasfiye": {
        "category": "Ticaret & Hukuk",
        "meaning": "Arıtma, temizleme; şirketin hesaplarını kapatıp varlıklarını dağıtma.",
        "example": "İflas eden işletme tasfiye sürecine girdi.",
        "tip": "‘f’ harfiyle yazılır: Tas-fi-ye."
    },
    "taşeron": {
        "category": "İş & İnşaat",
        "meaning": "Ana yükleniciden işin bir bölümünü alıp üstlenen ikinci derecede müteahhit.",
        "example": "Hastanenin temizlik işleri taşeron firma tarafından yürütülüyor.",
        "tip": "Fransızca ‘tâcheron’ kökenlidir, ‘e’ harfiyle yazılır: Ta-şe-ron."
    },
    "teferruat": {
        "category": "Günlük Yaşam",
        "meaning": "Ayrıntılar, detaylar, ikincil derecedeki önemsiz hususlar.",
        "example": "Gereksiz teferruatlara boğulmadan ana fikre odaklanmalıyız.",
        "tip": "Çift ‘r’ harfiyle yazılır: Te-fer-ru-at."
    },
    "teknoloji": {
        "category": "Bilim & Sanayi",
        "meaning": "İnsan ihtiyaçlarını karşılamak için bilginin pratik alana uygulanması.",
        "example": "Yapay zeka teknolojisi dünyayı hızla dönüştürüyor.",
        "tip": "İkinci sesli harf ‘o’dur: Tek-no-lo-ji."
    },
    "tekrar": {
        "category": "Günlük Konuşma",
        "meaning": "Yeniden, bir daha.",
        "example": "Konuyu daha iyi anlamak için notlarımı tekrar okudum.",
        "tip": "‘tekrardan’ gereksiz ek almasıdır, doğrusu ‘tekrar’dır."
    },
    "temyize gitmek": {
        "category": "Hukuk & Adalet",
        "meaning": "Mahkeme kararının bozulması için üst mahkemeye (Yargıtay/Danıştay) başvurmak.",
        "example": "Avukat yerel mahkemenin haksız kararına karşı temyize gitti.",
        "tip": "Hukuki terim ‘temyiz’dir: Temyize gitmek."
    },
    "tembel": {
        "category": "Kişilik & Davranış",
        "meaning": "İş yapmaktan kaçınan, çalışmayı sevmeyen.",
        "example": "Tembel insanlar bahanelerin arkasına sığınır.",
        "tip": "‘b’ harfinden önce ‘m’ gelir: Tem-bel."
    },
    "tembih": {
        "category": "Sosyal & Aile",
        "meaning": "Bir işin nasıl yapılacağını kesin olarak söyleme, uyarı.",
        "example": "Annem evden çıkarken kapıyı kilitlememi sıkı sıkı tembih etti.",
        "tip": "‘b’ harfinden önce ‘m’ kuralı: Tem-bih."
    },
    "teneffüs": {
        "category": "Eğitim & Okul",
        "meaning": "Okullarda ders aralarında verilen dinlenme molası; soluma.",
        "example": "Zil çalınca çocuklar neşeyle teneffüse koştular.",
        "tip": "Arapça kökenlidir, çift ‘f’ ile yazılır: Te-nef-füs."
    },
    "teravih": {
        "category": "Kültür & İnanç",
        "meaning": "Ramazan gecelerinde yatsı namazından sonra kılınan sünnet namaz.",
        "example": "Ramazan ayında mahalle camisinde cemaatle teravih namazı kılındı.",
        "tip": "Arapça kökenlidir, son harfi ‘h’dir: Te-ra-vih."
    },
    "tespih": {
        "category": "Kültür & Eşya",
        "meaning": "Dini ibadette veya elde çekilen ipe dizili taneler.",
        "example": "Dedem kehribar tespihini elinden hiç düşürmezdi.",
        "tip": "Sertleşme kuralı gereği ‘p’ harfiyle yazılır: Tes-pih."
    },
    "tespit": {
        "category": "Bilim & Resmi",
        "meaning": "Bir durumu belirleme, sabitleştirme, saptama.",
        "example": "Mühendisler binadaki hasarı tespit etmek için ölçüm yaptı.",
        "tip": "‘p’ harfiyle yazılır: Tes-pit."
    },
    "teşvik": {
        "category": "Ekonomi & Motivasyon",
        "meaning": "İsteklendirme, özendirme, cesaretlendirme.",
        "example": "Hükümet genç girişimcilere vergi teşviki sağladı.",
        "tip": "‘v’ harfiyle yazılır: Teş-vik."
    },
    "tetanos": {
        "category": "Sağlık & Tıp",
        "meaning": "Paslı metaller veya kirli yaralanmalarla bulaşan tehlikeli enfeksiyon hastalığı.",
        "example": "Ayağına paslı çivi batınca hastanede tetanos aşısı oldu.",
        "tip": "Son harfi ‘s’ ile biter: Te-ta-nos."
    },
    "tiksinmek": {
        "category": "Duygu & Duyum",
        "meaning": "Bir şeyden iğrenmek, hoşlanmayıp uzak durmak.",
        "example": "Bozuk süt kokusundan fena halde tiksindi.",
        "tip": "‘k’ ve ‘s’ harfleri sırasıyla gelir: Tik-sin-mek."
    },
    "tüyo": {
        "category": "Günlük Yaşam",
        "meaning": "Gizli ipucu, sınavda veya yarışta verilen faydalı bilgi.",
        "example": "Öğretmen sınavda çıkabilecek sorularla ilgili minik bir tüyo verdi.",
        "tip": "Fransızca ‘tuyau’ kökenlidir, ‘ü’ ile başlar: Tü-yo."
    },
    "tolerans": {
        "category": "Düşünce & Sosyal",
        "meaning": "Hoşgörü; teknik parçalarda kabul edilebilir hata payı.",
        "example": "Toplumsal barış için farklı görüşlere tolerans göstermeliyiz.",
        "tip": "İkinci hecesi ‘e’dir: To-le-rans."
    },
    "tost": {
        "category": "Yiyecek & İçecek",
        "meaning": "Özel makinede kızartılarak yapılan kaşarlı veya sucuklu sıcak sandviç.",
        "example": "Sabah kahvaltısında sıcacık kaşarlı tost ve çay içti.",
        "tip": "Sonunda ‘st’ bulunur: Tost."
    },
    "tıraş": {
        "category": "Kişisel Bakım",
        "meaning": "Sakal veya saç kesme işlemi.",
        "example": "Sabah işe gitmeden önce berberde sinekkaydı tıraş oldu.",
        "tip": "Farsça ‘tırâş’ kelimesinden gelir, ‘ı’ harfi vardır: Tı-raş."
    },
    "tirbuşon": {
        "category": "Mutfak & Araç",
        "meaning": "Şişe mantarlarını çekip çıkarmaya yarayan helezonlu burgu araç.",
        "example": "Şişeyi açmak için çekmeceden tirbuşonu çıkardı.",
        "tip": "Fransızca ‘tire-bouchon’ kökenlidir: Tir-bu-şon."
    },
    "tribün": {
        "category": "Spor & Tesis",
        "meaning": "Stadyum ve spor salonlarında seyircilerin oturduğu basamaklı yer.",
        "example": "Maçın son dakikalarında bütün tribün ayağa kalktı.",
        "tip": "İlk hecede ‘i’ harfi türetilmez: Tri-bün."
    },
    "ukde": {
        "category": "Duygu & Durum",
        "meaning": "İçte kalan, ulaşılamadığı için acı veren arzu veya düğüm.",
        "example": "Üniversite okuyamamak onun içinde hep bir ukde olarak kaldı.",
        "tip": "Arapça kökenlidir, ‘d’ harfiyle yazılır: Uk-de."
    },
    "ultrason": {
        "category": "Sağlık & Tıp",
        "meaning": "Yüksek frekanslı ses dalgalarıyla iç organları görüntüleme yöntemi.",
        "example": "Hamileliğin beşinci ayında detaylı ultrason çekimi yapıldı.",
        "tip": "Son hecesi ‘son’ ile biter: Ul-tra-son."
    },
    "ültimatom": {
        "category": "Diplomasi & Siyaset",
        "meaning": "Bir devletin veya gücün karşı tarafa tanıdığı kesin ve son süre uyarısı.",
        "example": "Büyükelçilik hükümete taleplerini içeren bir ültimatom verdi.",
        "tip": "İlk harfi ‘ü’ ile başlar: Ül-ti-ma-tom."
    },
    "usul": {
        "category": "Hukuk & Müzik",
        "meaning": "Yöntem, tarz, kural; klasik Türk müziğinde ritim kalıbı.",
        "example": "Mahkemede işlemler belirli bir kanuni usule göre yürütülür.",
        "tip": "Düzeltme işareti gerekmez: U-sul."
    },
    "ütopya": {
        "category": "Felsefe & Düşünce",
        "meaning": "Gerçekleşmesi imkansız olan, zihinde tasarlanmış kusursuz toplum modeli.",
        "example": "Thomas More ünlü eserinde ideal bir ütopya kurgulamıştır.",
        "tip": "İlk harfi ‘ü’ ile başlar: Ü-top-ya."
    },
    "üniforma": {
        "category": "Giyim & Meslek",
        "meaning": "Belirli bir meslek veya okul mensuplarının giydiği tek tip kıyafet.",
        "example": "Pilotlar şık üniformalarıyla havalimanında dikkat çekiyordu.",
        "tip": "İlk harfi ‘ü’ ile başlar: Ü-ni-for-ma."
    },
    "unvan": {
        "category": "Resmi & Meslek",
        "meaning": "Bir kimsenin mesleki veya toplumsal konumu gereği kazandığı san, makam.",
        "example": "Yıllar süren akademik çalışmaların ardından profesörlük unvanı aldı.",
        "tip": "TDK kuralı: ‘ü’ ile değil, ‘u’ harfiyle yazılır: Un-van."
    },
    "uvertür": {
        "category": "Müzik & Sanat",
        "meaning": "Opera veya konserlerin açılışında çalınan giriş müziği.",
        "example": "Orkestra konsere büyüleyici bir uvertür ile başladı.",
        "tip": "Fransızca ‘ouverture’ kökenlidir, ‘u’ ile başlar: U-ver-tür."
    },
    "voleybol": {
        "category": "Spor & Oyun",
        "meaning": "Altışar kişilik iki takımın topu file üzerinden geçirerek oynadığı spor.",
        "example": "Filenin Sultanları uluslararası voleybol turnuvasında şampiyon oldu.",
        "tip": "İngilizce ‘volleyball’ kökenlidir: Vo-ley-bol."
    },
    "vahamet": {
        "category": "Günlük Yaşam",
        "meaning": "Durumun tehlikeli, korkunç ve ağır olması.",
        "example": "Yetkililer deprem bölgesindeki tablonun vahametini açıkladı.",
        "tip": "İlk hecesi ‘va-’ iledir: Va-ha-met."
    },
    "vejetaryen": {
        "category": "Beslenme & Yaşam",
        "meaning": "Et ve et ürünleri tüketmeyen, bitkisel beslenen kimse.",
        "example": "Üç yıldır vejetaryen beslenme tarzını benimsedi.",
        "tip": "Fransızca ‘végétarien’ kökenlidir: Ve-je-tar-yen."
    },
    "virüs": {
        "category": "Sağlık & Biyoloji",
        "meaning": "Hücre içinde çoğalan mikroskobik bulaşıcı hastalık etkeni.",
        "example": "Grip virüsü kış aylarında bağışıklığı zayıf kişileri etkiler.",
        "tip": "İlk hecesi ‘vi-’ iledir: Vi-rüs."
    },
    "yayımlamak": {
        "category": "Medya & Basın",
        "meaning": "Bir eseri basıp çoğaltarak kamuoyuna sunmak, neşretmek.",
        "example": "Yazar yeni romanını önümüzdeki ay yayımlayacağını duyurdu.",
        "tip": "Eserler, kitaplar ve gazeteler ‘m’ ile ‘yayımlanır’; radyo ve TV dalgaları ‘yayınlanır’."
    },
    "yumurta": {
        "category": "Yiyecek & Beslenme",
        "meaning": "Kuşların ve sürüngenlerin üreme hücresi; zengin proteinli kahvaltılık.",
        "example": "Sabah kahvaltısında haşlanmış köy yumurtası yedi.",
        "tip": "İlk hece ‘yu-’ iledir: Yu-mur-ta."
    },
    "yevmiye": {
        "category": "İş & Ekonomi",
        "meaning": "Günlük çalışma karşılığı ödenen ücret, gündelik.",
        "example": "Tarlada çalışan işçilerin yevmiyeleri akşam mesai bitiminde ödendi.",
        "tip": "Arapça kökenlidir, ‘e’ ile yazılır: Yev-mi-ye."
    },
    "zanaat": {
        "category": "Meslek & Zanaat",
        "meaning": "El becerisine ve ustalığa dayalı üretim işi.",
        "example": "Bakırcılık nesilden nesile aktarılan kadim bir zanaattır.",
        "tip": "İlk hece ‘za-’ iledir ve çift ‘a’ içerir: Za-na-at."
    },
    "zarafet": {
        "category": "Kişilik & Görünüş",
        "meaning": "İncelik, kibarlık, estetik güzellik.",
        "example": "Davetteki hanımefendi duruşu ve zarafetiyle hayranlık uyandırdı.",
        "tip": "İlk iki sesli harf ‘a’dır: Za-ra-fet."
    },
    "zımba": {
        "category": "Kırtasiye & Ofis",
        "meaning": "Evrakları tel ile birbirine tutturan ya da delik açan mekanik alet.",
        "example": "Raporları bir araya getirip köşesinden zımba ile tutturdu.",
        "tip": "‘b’ harfinden önce ‘m’ kuralı: Zım-ba."
    }
}

# Normalize keys
METADATA_LOOKUP = {tr_lower(k): v for k, v in RAW_METADATA.items()}

def parse_and_merge(raw_text: str, words_json_path: str):
    """Parses raw text and merges into words.json safely."""
    with open(words_json_path, 'r', encoding='utf-8') as f:
        existing_words = json.load(f)

    existing_map = {}
    for w in existing_words:
        existing_map[tr_lower(w['correct'])] = w

    next_id_num = len(existing_words) + 1
    merged_count = 0
    added_count = 0

    for line in raw_text.strip().split('\n'):
        line = line.strip().rstrip(',').rstrip('…').rstrip('.')
        if not line or line.startswith('-'):
            continue

        if '⇒' in line:
            parts = line.split('⇒', 1)
        elif '/' in line:
            parts = line.split('/', 1)
        else:
            continue

        wrongs_raw = parts[0].strip()
        correct_raw = parts[1].strip()

        m = re.search(r'\((.*?)\)', correct_raw)
        parenthesis_meaning = m.group(1).strip() if m else ''
        correct_clean = re.sub(r'\(.*?\)', '', correct_raw).replace(':', '').rstrip('…').rstrip('.').strip()

        wrongs = [w.strip().rstrip('-').rstrip('…').rstrip('.') for w in re.split(r'[–-]', wrongs_raw) if w.strip().rstrip('-').rstrip('…').rstrip('.')]

        key = tr_lower(correct_clean)
        if not key:
            continue

        if key in existing_map:
            # Word already exists: add any new wrong variants
            cur = existing_map[key]
            cur_wrongs = set(cur['wrong_variants'])
            for wr in wrongs:
                cap_wr = tr_capitalize(wr)
                if cap_wr not in cur_wrongs and cap_wr.lower() != cur['correct'].lower():
                    cur['wrong_variants'].append(cap_wr)
                    cur_wrongs.add(cap_wr)
            merged_count += 1
        else:
            # New word: build rich entry
            meta = METADATA_LOOKUP.get(key, {})
            category = meta.get('category', 'Günlük Yaşam')
            meaning = parenthesis_meaning if parenthesis_meaning else meta.get('meaning', f'{tr_capitalize(correct_clean)} sözcüğünün doğru TDK kullanımı.')
            example = meta.get('example', f'{tr_capitalize(correct_clean)} doğru yazılışıyla cümlede kullanılır.')
            tip = meta.get('tip', f'Doğru yazımı: {tr_capitalize(correct_clean)}.')

            formatted_wrongs = []
            for wr in wrongs:
                cap_wr = tr_capitalize(wr)
                if cap_wr.lower() != correct_clean.lower() and cap_wr not in formatted_wrongs:
                    formatted_wrongs.append(cap_wr)

            if not formatted_wrongs:
                continue

            new_word = {
                'id': f'w{next_id_num}',
                'correct': tr_capitalize(correct_clean),
                'wrong_variants': formatted_wrongs,
                'category': category,
                'meaning': meaning,
                'example_sentence': example,
                'tip': tip
            }
            existing_words.append(new_word)
            existing_map[key] = new_word
            next_id_num += 1
            added_count += 1

    # Save to file with clean indentation
    with open(words_json_path, 'w', encoding='utf-8') as f:
        json.dump(existing_words, f, ensure_ascii=False, indent=2)

    print(f"İşlem Tamamlandı!")
    print(f"- Mevcut kelimelerle birleştirilen / güncellenen: {merged_count}")
    print(f"- Yeni eklenen kelimeler: {added_count}")
    print(f"- Toplam kelime havuzu: {len(existing_words)}")
    return len(existing_words)

DEFAULT_BATCH = '''    ablem / amblem,
    acaip / acayip,
    acenta / acente,
    acitasyon / ajitasyon (kışkırtma, duygu sömürüsü yapma),
    adele / adale,
    afaroz / aforoz (Hristiyanlıkta cemaatten kovma cezası, darılıp biriyle konuşmama, uzaklaştırma),
    afilli/ afili (gösterişli, çalımlı),
    ahçı/ aşçı,
    ahpap/ ahbap,
    akapunktur/ akupunktur (iğne batırılarak yapılan tedavi),
    alarım/ alarm,
    aliminyum – alimünyum/ alüminyum,
    allerji / alerji,
    alobora / alabora (geminin yan yatması),
    amartisör/ amortisör,
    ambülans / ambulans
    anbar / ambar
    anfi / amfi (basamaklı olarak yükselen büyük derslik),
    anotomi / anatomi,
    antiparantez / antrparantez,
    antreman/ antrenman,
    aparatif – aperatif / aperitif (ön içki),
    aporlor – hoporlör – opörler / hoparlör,
    aptes/ abdest,
    arabeks / arabesk,
    arefe / arife,
    artarda ⇒ art arda
    arozöz/ arazöz (yolları ve yol kenarlarındaki yeşillikleri sulamakta kullanılan araç),
    artiz – artis / artist,
    askari/ asgari (en az, en düşük),
    assubay / astsubay,
    asteymen / asteğmen
    asvalt / asfalt,
    aşentiyon – aşantiyon / eşantiyon,
    ahçı / aşçı
    aşofman – eşortman- / eşofman,
    ataç / ataş (tutturgaç),
    atelye/ atölye,
    ateşe / ataşe (elçilik uzmanı),
    avut/ aut (dış),
    Azerbeycan / Azerbaycan…

-B-

    barkot / barkod,
    barsak/ bağırsak,
    bazan / bazen
    bilader / birader,
    bilimum / bilumum,
    bilinç altı / bilinçaltı
    birfiil/ bilfiil,
    birhaber / bihaber,
    büsküvü / bisküvi
    boğa yılanı / boa yılanı,
    boy pos / boy bos,
    boğça – poaça – poça / poğaça,
    büsküüt- püsküüt – pisküüt – pisküvi – püsküvüt… / bisküvi…

-C-Ç-

    canbaz/ cambaz,
    candarma- cenderme/ jandarma,
    celatin / jelatin,
    ceryan / cereyan,
    ceton / jeton,
    cimnastik / jimnastik,
    ciyer / ciğer,
    çekinser / çekimser,
    çiflik / çiftlik,
    çinakop / çinekop,
    civa / cıva,
    çukulata- çukolata / çikolata…

-D-

    dekarasyon / dekorasyon,
    dekaratör / dekoratör,
    dersane / dershane,
    dinazor / dinozor,
    direk / direkt,
    döğmek / dövmek,
    döküman / doküman (belge),
    dökümanter / dokümanter (belgesel)…

-E-

    egzantrik-ekzantrik- egsantrik/ eksantrik (dış merkezli, ayrıksı),
    egzos- egsoz- eksoz-egzost- eksozt / egzoz,
    ensitü / enstitü,
    entellektüel / entelektüel,
    entrasan / enteresan,
    erezyon / erozyon (aşınma),
    eskirim / eskrim,
    espiri / espri,
    eşgal-eşkal / eşkâl (dıştan görünüş, biçim),
    evsane / efsane,
    ezzane / eczane…

-F-

    faliyet /faaliyet,
    fantazi / fantezi (değişik heves, değişik beğeni),
    fasülye/ fasulye,
    fermar/ fermuar,
    fesetmek/ feshetmek (bozmak, dağıtmak),
    fiat/ fiyat,
    filim/ film,
    fites/ vites,
    florasan/ floresan…

-G-

    gangaster/ gangster,
    gangren/ kangren,
    gardolap/ gardırop,
    gaste- gazte/ gazete,
    gravat/ kravat…

-H-

    halel (bozma, bozukluk) ⇒ helâl (dinin kurallarına aykırı olmayan, dinî bakımdan yasaklanmamış olan, haram karşıtı)
    hakkaten/ hakikaten,
    halisinasyon- halisünasyon / halüsinasyon (sanrı),
    haremlik selamlık/ harem selamlık,
    harfiyat/ hafriyat (kazı),
    herkez- herkeş/ herkes,
    heycan/ heyecan,
    Hıristiyan / Hristiyan…

-I-İ-

    ıskonto/ iskonto,
    Istanbul- İstambul / İstanbul,
    ıstırap/ ızdırap,
    istakoz / ıstakoz,
    ilizyon- ilüzyon/ illüzyon (yanılsama),
    inkilap / inkılap,
    insiyatif / inisiyatif (öncelik, üstünlük),
    istepne / stepne (yedek lastik),
    istihap hatti / istiap haddi (içine alma sınırı, sığdırma sınırı)
    izalasyon / izolasyon…

-K-

    karsör- karisör/ karoser,
    kakafoni/ kakofoni (ses uyumsuzluğu),
    kalemşör / kalemşor (kalem savaşçısı),
    kanpanya / kampanya,
    kaporo / kaparo,
    karegrafi- kareografi/ koreografi (figür ve anlatımların bütünü),
    karekter/ karakter,
    karnıbahar / karnabahar,
    kavonoz / kavanoz,
    katalok / katalog,
    kaysı / kayısı,
    kırahatane / kıraathane,
    kilot/ külot,
    kipri / kirpi,
    kiprik/ kirpik,
    kitlemek / kilitlemek,
    klavuz/ kılavuz,
    klüp / kulüp,
    kokreç- kokareç / kokoreç,
    kolanya / kolonya,
    kollej / kolej,
    kolleksiyon / koleksiyon,
    kollektif / kolektif,
    komidin / komodin (küçük dolap),
    kominist/ komünist,
    komünükasyon / komünikasyon (iletişim),
    konsansüs / konsensüs (uzlaşma),
    kontür- kontur / kontör,
    kopye / kopya,
    kurdela- kordale- kurdale / kurdele,
    küpür / kupür (giyside kesim),
    küvöz / kuvöz (yaşanak)…

-L-

    layik / laik,
    labaratuar- labaratuvar- laboratuar / laboratuvar,
    lağbo- lavobo / lavabo,
    laylon/ naylon…

-M-

    mahçup / mahcup,
    mahfolmak / mahvolmak,
    mahsuz- masus / mahsus,
    makina / makine,
    maktül / maktul (öldürülmüş),
    manüpülasyon / manipülasyon (yönlendirme, seçme),
    matamatik / matematik,
    mataryal / materyal,
    maydonoz / maydanoz,
    mefta / mevta (ölü, ölmüş kimse),
    megoloman- megolaman/ megaloman (kendini çok büyük gören kimse),
    melemen/ menemen,
    melhem / merhem,
    menapoz/ menopoz,
    menejer- menecer / menajer,
    mentalite / mantalite (anlayış),
    menüsküs / menisküs,
    meyva / meyve,
    miğde / mide,
    mokasen / makosen (kısa ökçeli, bağsız ayakkabı),
    motorsiklet/ motosiklet,
    mozayik/ mozaik,
    mönü/ menü (yemek listesi),
    muacir / muhacir,
    muaffak / muvaffak,
    muhattap / muhatap,
    mundar / murdar (kirli, pis),
    mustarip / muzdarip,
    muşanba / muşamba,
    muzur / muzır (zararlı),
    münübüs/ minibüs,
    müracat / müracaat,
    mürüvet- mürivet / mürüvvet (cömertlik, yiğitlik),
    müsayit/ müsait,
    müsbet/ müspet,
    müsvette / müsvedde,
    mütaakip / müteakip,
    mütahit/ müteahhit…

-N-

    nalet / lanet,
    naturel/ natürel (doğal),
    nergiz / nergis,
    nisbet/ nispet,
    nötür/ nötr (etkisiz)…

-O-Ö-

    oce/ oje,
    okşizen / oksijen,
    oparasyon / operasyon,
    opsayd / ofsayt,
    orjinal / orijinal,
    şok olmak / şoke olmak,
    öğe / öge,
    ötenazi/ ötanazi (ölme hakkı)…

-P-

    palyanço- palyoça / palyaço,
    panaroma/ panorama (genel görünüm),
    pantalon/ pantolon,
    parağraf/ paragraf,
    pardesü / pardösü,
    parelel / paralel,
    parende / perende (havada dönerek atılan takla),
    parlementer / parlamenter,
    parlemento / parlamento,
    payton / fayton,
    penbe/ pembe,
    peştemal / peştamal,
    pisiklet / bisiklet,
    proğram- prooram / program,
    proleterya/ proletarya (emekçi sınıfı),
    promasyon / promosyon (özendirme),
    provakatör / provokatör (kışkırtmacı),
    psikiyatrist/ psikiyatr…

-R-

    radyosyon/ radyasyon,
    rakkam / rakam,
    raslantı / rastlantı,
    rasgele / rastgele,
    restoran/ restoran,
    revanş/ rövanş,
    rezarvasyon / rezervasyon,
    riks/ risk.
    Roma rakamları / Romen rakamları,
    ropörtaj / röportaj…

-S-

    sada / seda: (ses),
    safa / sefa (gönül rahatlığı),
    sağnak/ sağanak,
    sandoviç- sandöviç- sandüviç/ sandviç,
    sarmısak / sarımsak,
    satlık / satılık,
    sellektör / selektör,
    seramoni / seremoni (tören),
    serbes/ serbest,
    seyehat/ seyahat,
    sezeryan/ sezaryen,
    silahşör/ silahşor,
    sohpet/ sohbet,
    soy kırımı/ soykırım,
    statyum / stadyum,
    su basmanı / subasman (oturmalık),
    subap- supab-sibop/ supap,
    sueter / süveter,
    südyen- sudyen / sütyen,
    sükûtuhayal/ sukutuhayal (hayal kırıklığı),
    süpriz- süprüz /sürpriz,
    sütüdyo / stüdyo…

-Ş-

    şanzuman/ şanzıman,
    şarter/ şalter,
    şarz / şarj,
    şayibe/ şaibe,
    şemşiye/ şemsiye,
    şevkat/ şefkat,
    şifai/ şifahi,
    şohben / şofben,
    şöför / şoför…

-T-

    tabiyat/ tabiat,
    tahüt/ taahhüt,
    taamüden-tamüden/ taammüden (kasten, tasarlayarak),
    tafsiye/ tavsiye,
    tahtarevalli/ tahterevalli,
    taktim / takdim,
    taktir/ takdir
    tastik / tasdik,
    tanpon/ tampon,
    tasfir/ tasvir,
    tasviye/ tasfiye (arıtma),
    taşaron/ taşeron (ikinci derecede müteahhit),
    teferuat/ teferruat,
    tekneloji / teknoloji,
    tekrardan/ tekrar,
    temize gitmek / temyize gitmek,
    tenbel/ tembel,
    tenbih/ tembih,
    tenefüs/ teneffüs,
    teravi- terevi/ teravih,
    tesbih/ tespih,
    tesbit / tespit,
    teşfik/ teşvik,
    tetanoz/ tetanos,
    tiskinmek/ tiksinmek,
    tiyo/ tüyo (gizli bilgi),
    tolorans/ tolerans,
    tos/ tost,
    traş/ tıraş,
    tribuşon- tirbüşon/ tirbuşon (burgu),
    türübün / tribün…

-U-Ü-

    ukte / ukde (yükümlülük, sorumluluk),
    ultrasyon/ ultrason (yansılanım),
    ultümaton- ültimatom/ ültimatom (bir devletin başka bir devlete verdiği nota),
    usûl / usul,
    utopya / ütopya,
    ünüforma / üniforma,
    ünvan/ unvan,
    üvertür/ uvertür (konser öncesi çalınan parça)…

-V-

    valeybol- veleybol/ voleybol,
    vehamet/ vahamet (güçlük, tehlikeli durum),
    vejeteryan/ vejetaryen (etyemez),
    vürüs/ virüs (parazit)…

-Y-

    yalnış/ yanlış
    yayınlamak/ yayımlamak,
    yımırta/ yumurta,
    yövmiye / yevmiye…

-Z-

    zenaat/ zanaat,
    zerafet / zarafet (zariflik),
    zınba / zımba….
'''

def main():
    base_dir = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    words_json_path = os.path.join(base_dir, 'assets', 'data', 'words.json')

    input_text = DEFAULT_BATCH
    if len(sys.argv) > 1:
        file_path = sys.argv[1]
        if os.path.exists(file_path):
            with open(file_path, 'r', encoding='utf-8') as f:
                input_text = f.read()

    parse_and_merge(input_text, words_json_path)

if __name__ == '__main__':
    main()
