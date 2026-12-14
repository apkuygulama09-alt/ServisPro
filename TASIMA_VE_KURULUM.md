# Servis Pro Kafe/Restoran - Taşıma ve Kurulum

Bu klasör uygulamanın taşınabilir kaynak yedeğidir. Uygulama sürümü `1.2.1+4`, Android paket kimliği `com.servispro.app` ve Firebase proje kimliği `servis-pro-e0adb` olarak korunmuştur.

## Yedekte bulunan önemli bileşenler

- Flutter kaynak kodu ve platform projeleri
- Firebase, Firestore ve Storage yapılandırmaları
- Cloud Functions kaynak kodu ve bağımlılık kilit dosyası
- Google Play güncellemeleri için yeni üretim yükleme anahtarı ve PEM sertifikası
- Hazır Google Play AAB dosyası
- Hazır web yayın çıktısı
- Testler ve otomatik kalite iş akışı

## Yeni bilgisayarda gerekli programlar

1. Flutter SDK
2. Android Studio, Android SDK ve JDK 17
3. Cloud Functions üzerinde çalışılacaksa Node.js 22, pnpm ve Firebase CLI

## Projeyi çalıştırma

ZIP dosyasını kısa ve yazma izni olan bir klasöre çıkartın. Örnek: `C:\Projects\servis_pro_kafe_restoran`.

`android\local.properties` bilgisayara özel SDK yolları içerdiği için yedeğe konulmamıştır. Flutter ilk çalıştırmada bu dosyayı yeni bilgisayarın yollarıyla yeniden oluşturur. macOS veya Linux kullanılıyorsa gerekirse `chmod +x android/gradlew` komutunu bir kez çalıştırın.

Proje klasöründe sırasıyla çalıştırın:

```powershell
flutter doctor
flutter pub get
flutter analyze
flutter test
flutter run
```

Google Play AAB oluşturmak için:

```powershell
flutter build appbundle --release
```

Oluşan dosya: `build\app\outputs\bundle\release\app-release.aab`

Web sürümünü oluşturmak için:

```powershell
flutter build web --release
```

Functions bağımlılıklarını kurmak için:

```powershell
Set-Location functions
pnpm install --frozen-lockfile
Set-Location ..
```

Firebase üzerinde işlem yapmadan önce doğru Google hesabıyla giriş yapın:

```powershell
firebase login
firebase use servis-pro-e0adb
```

## Kritik güvenlik bilgisi

`android\keystore\servis-pro-upload-2026.jks` ve `android\key.properties` birlikte Google Play'e mevcut uygulamanın güncellemesini göndermek için gereklidir. `android\keystore\servis-pro-upload-certificate.pem` dosyası Google Play yükleme anahtarı sıfırlama kaydı için oluşturulmuş ortak sertifikadır. Yeni yükleme anahtarının SHA-1 parmak izi `CE:EA:14:65:A3:11:EB:4B:03:2E:84:93:63:C1:A8:79:92:20:D1:BA` değeridir. Bu dosyaları kaybederseniz veya farklı anahtarla değiştirirseniz yeni güncelleme imzalama süreci bozulabilir. ZIP dosyasını herkese açık bir yere yüklemeyin.

Firebase kullanıcı oturumu ve Google Play Console yetkisi güvenlik nedeniyle ZIP içine konulmaz. Yeni bilgisayarda yetkili Google hesabıyla yeniden giriş yapılmalıdır.

## Korunan teknik kimlikler

Paket adı, Firebase proje adı ve mevcut QR alan adı kullanıcıya gösterilen marka değildir. Var olan Google Play uygulaması, kullanıcı hesapları, veriler ve QR bağlantıları çalışmaya devam etsin diye değiştirilmemiştir.
