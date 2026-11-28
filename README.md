# Open Line

RomiToy Games’in iPhone için geliştirdiği, Türkçe ve İngilizce oynanan gerçek zamanlı mesajlaşma oyunu. Hem Türkçe hem İngilizce sürümlerde uygulama adı ve simgesi **Open Line**’dır. Bir yabancı yardım istemek için telefonuna yazar. İki cevaptan birini seçersin. Karakter kendi işine dönünce sohbet durur ve yeni mesaj geldiğinde bildirim alırsın. Menüye dönmek veya telefonu kilitlemek hikâyenin saatini durdurmaz.

| Hat | Oyuncunun rolü | Erişim |
| --- | --- | --- |
| Masa 7 / Table 7 | Yanlış numaraya yazan Atacan’a ilk buluşmasında yardım eder. | Ücretsiz. Üç perde, iki ödüllü reklam geçişi ve üç final. |
| Kuzey Sırtı / North Ridge | Tipide mahsur kalan Emre’ye uydu hattından ulaşır ve kayıp araştırmacı Defne’nin izini sürer. | Tek seferlik Tam Erişim. Üç final. |

Tam Erişim, kilitli hikâyeleri açar, reklamları kaldırır ve aktif beklemeleri istenirse sıradaki mesaja kadar geçmeyi sağlar. Ücretsiz oyuncu, son mesajı ulaştıktan sonra ödüllü reklamla yeni tur başlatabilir. Geçmiş kararlar tur boyunca saklanır.

## Bilgisayarda başlama

Proje kökünde Python 3 ve Node.js ile çalıştır:

```sh
python scripts/validate_story.py
node --test scripts/test_story_routes.cjs
python scripts/build_story_player.py
```

Son komut iki çevrimdışı HTML dosyası üretir. `tools/story_player.html` oynanabilir sürümdür. `tools/screen_review.html` belirli bir sahneyi beklemeden açar, öğelere revizyon notu iliştirir ve notları Markdown olarak indirir. Görsel değişikliği uyguladıktan sonra önizlemeleri aynı komutla yeniden üret. Tarayıcıda reklam ve satın alma akışları simüle edilir.

Chrome ve Node tarafından erişilebilen `playwright` paketi varsa `node scripts/test_screen_review.cjs` ile iki dilde ekranları, not kaydını, dışa aktarmayı ve okunmamış mesaja dönüşü doğrula. Paket ayrı bir yerde kuruluysa `PLAYWRIGHT_PATH` ortam değişkenine paket dizinini ver.

## Kodda nereden başlanır?

| Görev | İlk bakılacak kaynak |
| --- | --- |
| Hat ekleme, erişim, karakter isimleri, tema, final rozetleri | [Hikâye kataloğu](OpenLine/Resources/Story/catalog.json) |
| Diyalog, dallanma, bekleme süreleri | [Hikâye klasörleri](OpenLine/Resources/Story). Her hatta `manifest.json` ve üç perde dosyası bulunur. |
| Sohbeti başlatma, seçim işleme, zaman çizelgesi, kayıt | [LineDirectory](OpenLine/Engine/LineDirectory.swift), [StoryEngine](OpenLine/Engine/StoryEngine.swift), [SaveStore](OpenLine/Engine/SaveStore.swift) |
| Menü, sohbet, cevaplar ve ayarlar | [SwiftUI ekranları](OpenLine/Views) ve [tema](OpenLine/Theme/AppTheme.swift) |
| Bildirim ve Dynamic Island | [Bildirim planlayıcı](OpenLine/Engine/NotificationCoordinator.swift), [etkinlik yöneticisi](OpenLine/Engine/LiveActivityManager.swift), [ortak veri modeli](Shared/OpenLineActivityAttributes.swift), [widget görünümü](OpenLineWidgets/OpenLineLiveActivity.swift) |
| Tematik sesler, ortam ambiyansı ve CoreHaptics | [SoundEngine](OpenLine/Audio/SoundEngine.swift), [HapticEngine](OpenLine/Audio/HapticEngine.swift) ve [ücretsiz CC0 ses kaynakları](assets/free/LICENSES.md) |
| Satın alma, geri yükleme ve ödüllü reklam | [MonetizationManager](OpenLine/Engine/MonetizationManager.swift) ve [satın alma ekranları](OpenLine/Views/MonetizationViews.swift) |
| Tarayıcı karşılığı | [Önizleme kaynakları](scripts). Senaryo verileri iOS ile ortaktır. Tarayıcı motoru `preview_story.js`, arayüzü `preview_ui.js`, inceleme sahneleri `screen_review.js` içindedir. |

## iOS geliştirme

Minimum hedef iOS 17. macOS üzerinde XcodeGen ile proje kökünde `xcodegen generate` çalıştır, üretilen `OpenLine.xcodeproj` dosyasını aç ve `OpenLine` şemasını bir iPhone simülatöründe seç. Hedefler, kaynaklar, paketler ve simge adları [project.yml](project.yml) içinde tanımlıdır. XCTest senaryoları [OpenLineTests](OpenLineTests/StoryEngineTests.swift) altındadır. Kilit ekranı bildirimi, Dynamic Island ve sistemin ana ekran simgesi seçimi için cihaz testi gerekir.

Dağıtım akışı [iOS TestFlight CI](.github/workflows/ios-testflight.yml) içindedir. Uygun bir `main` push’u veya manuel tetikleme, imzalama ayarlarıyla TestFlight yüklemesine kadar ilerleyebilir. Bilgisayar önizlemesi ve yukarıdaki yerel kontroller bağımsız çalışır.

Yerel geliştirme çalışma alanında `AGENTS.md`, sürüm durumu, tasarım kararları, hikâye yazımı ve görev bazında ayrıntılı belgelere yönlendirir.
