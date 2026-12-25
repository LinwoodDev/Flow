---
title: "Käännä sovellus itse"
---

1. Asenna Git ja tiedostossa `app/pubspec.yaml` määritetty Flutter-versio.
2. Kloonaa lähdekoodivarasto ja siirry hakemistoon `app`.
3. Käännä sovellus Flutterilla.
   * `flutter build apk --flavor production`
   * `flutter build appbundle --flavor production`
   * `flutter build web --wasm --release --no-web-resources-cdn`
   * `flutter build linux --flavor production`
   * `flutter build windows --flavor production`
   * `flutter build macos --release`
   * `flutter build ios --release --no-codesign`
4. Käännetyt tiedostot ovat hakemistossa `app/build/`.

## Kääntäminen ilman verkkoyhteyttä

Yhteinen paketointityökalu erottaa riippuvuuksien valmistelun verkossa ja kääntämisen paikallisia riippuvuuksia käyttäen omiksi vaiheikseen. Suorita seuraavat komennot lähdekoodivaraston juurihakemistossa.

```sh
# Network access is needed, including for an initial release build.
dart pub get -C tools --enforce-lockfile
dart tools/build_offline.dart prepare --platform linux --flavor production

# Disable networking, keeping loopback available for local build tools.
dart tools/build_offline.dart build --platform linux
```

Asenna määritetty Flutter SDK:n versio ja kohdealustan omat työkalut.

| `--platform` | Käännösympäristö | Lisävaatimukset | Tulosteet hakemistossa `app/build/` |
| --- | --- | --- | --- |
| `android` | Linux, Windows tai macOS | Java ja Android SDK, jonka lisenssit on hyväksytty | `app/outputs/flutter-apk/app-<flavor>-release.apk` |
| `linux` | Linux | CMake, Ninja, Clang sekä GTK:n, libsecretin ja libjsoncpp:n kehityskirjastot | `linux/<arch>/<flavor>/release/bundle/` |
| `windows` | Windows | Visual Studion Flutter-työpöytäsovellusten käännöstyökalut, mukaan lukien ATL | `windows/<arch>/<flavor>/runner/Release/` |
| `macos` | macOS | Xcode ja projektin työkalut Apple-alustojen riippuvuuksien hallintaan | `macos/Build/Products/Release/flow.app` |
| `ios` | macOS | Xcode ja projektin työkalut Apple-alustojen riippuvuuksien hallintaan | `ios/iphoneos/Runner.app` (allekirjoittamaton) |
| `web` | Linux, Windows tai macOS | Flutterin verkkosovellusten työkaluketju | `web/`, sisältää myös verkkoyhteydetöntä käyttöä varten luodun service workerin |

Jos `--platform` jätetään pois, oletuksena on käännöskoneen käyttöjärjestelmä. Sovellusversion oletus on `production`. Käytä yöversioissa valintaa `--flavor nightly`. Käännöskomento muistaa valmistellun sovellusversion, arkkitehtuurit ja valinnan `--dart-define=KEY=VALUE` lisäarvot.
Jos muutat niitä, lukitustiedostoja tai käännösasetuksia, tee valmistelut uudelleen.
Käännöskomento hyväksyy myös valinnat `--analyze-size` ja `--code-size-directory`.

Android-versio sisältää oletuksena arkkitehtuurit ARMv7, ARM64 ja x86_64. Saat pienemmän paketin valinnalla `--target-platform android-arm64`. Linuxissa ja Windowsissa oletuksena on käännöskoneen arkkitehtuuri. Linuxissa voi myös määrittää vastaavan kohteen erikseen esimerkiksi valinnalla `--target-platform linux-arm64`. macOS:ssä valmistellaan sekä Intel- että Apple Silicon -kohteet. iOS-versio käännetään ARM64-laitteille ilman koodin allekirjoitusta.

Riippuvuudet tallennetaan hakemistoon `.offline-build/<platform>`. Niihin kuuluvat erillinen Pub-välimuisti, Androidin Gradle-välimuisti sekä ladattujen alustakohtaisten SQLite-kirjastojen kopiot tiivisteineen. Puhtaassa käännöksessä ladatut SQLite-tiedostot palautetaan ja käännöstulokset luodaan uudelleen. Voit vaihtaa välimuistin sijaintia lisäämällä molempiin komentoihin valinnan `--cache-dir /path/to/cache`.

Pidä välimuisti, työkopio, `tools/.dart_tool` ja työkalun riippuvuudet samalla tietokoneella vaiheiden välillä. Flutterin ja alustakohtaisten kehityspakettien osat sekä työkalujen välimuistit säilyvät asennuspaikoissaan. Apple-alustoilla kääntäminen edellyttää myös valmisteltuja CocoaPods- tai Swift-pakettiriippuvuuksia. Suorita Dart-komentosarja suoraan esimerkin mukaisesti, jotta Dart ei selvitä työkalun riippuvuuksia automaattisesti verkkoyhteydettömässä vaiheessa.

Ilman verkkoyhteyttä käännettäessä käytetään Pubin valintoja `--offline --enforce-lockfile` ja Gradlen offline-tilaa.
Käännös epäonnistuu, jos valmisteltuja syötteitä puuttuu tai niitä on muutettu. Voit havaita kehityspakettien tai alustakohtaisten käännöstyökalujen odottamattomat verkkopyynnöt poistamalla verkkoyhteydet käytöstä mutta sallimalla paikallisen silmukkayhteyden. CI toimii näin Android-, Linux- ja verkkoversioissa. Windows- ja Apple-versioissa riippuvuudet selvitetään ilman verkkoyhteyttä ennalta valmistelluista alustakohtaisten työkalujen välimuisteista.

CI käyttää UTC-aikaa ja Git-muutoksen aikaleimaa sekä työkalulla tehtävissä käännöksissä että suorassa paketoinnissa. Windowsin ja Linuxin ARM64-suorittimet käyttävät määritettyä Flutterin Git-tunnistetta, jos alustakohtaista SDK-arkistoa ei ole saatavilla. Muut suorittimet käyttävät vakaan SDK-version arkistoa. MSIX-paketointi käyttää samoja valmisteltuja riippuvuuksia kuin Windows-version kääntäminen.
Julkaisuversioiden käännökset saavat valmistua, vaikka uusi ajo lisättäisiin jonoon.

## Toistettavat käännökset

Käytä riippumattomissa vertailuissa kiinteää lähdekoodin aikaleimaa ja allekirjoittamattomia tuotoksia.

```sh
dart tools/build_offline.dart prepare --platform linux --flavor production --unsigned
dart tools/build_offline.dart verify --platform linux
```

`verify` vertaa kahta ilman verkkoyhteyttä puhtaalta pohjalta käännettyä julkaisuversiota ja niiden siirrettäviä arkistoja.
Raportit kirjoitetaan hakemistoon `.offline-build/<platform>/reproducibility/`. Jos eroja löytyy, tarkistus epäonnistuu. Valinnan `SOURCE_DATE_EPOCH` (tai `--source-date-epoch`) oletusarvo on Git-muutoksen aikaleima. Aseta arvo erikseen, jos lähdekoodiarkistosta puuttuu Git-historia.

Julkaisun ZIP- ja tar.gz-tiedostoissa sisältö on lajiteltu ja aikaleimat ovat kiinteät. Käyttöoikeudet ja symboliset linkit säilytetään. Android tukee valintaa `--unsigned` ilman allekirjoitusavainta. Myös macOS:ssä allekirjoituksen voi poistaa käytöstä. Allekirjoitus, asennusohjelmat, sovelluskauppojen paketit ja SQLite-projektin toimittamat binääritiedostot on tarkistettava erikseen. Onnistunut vertailu koskee vain kyseisellä koneella samasta työkopiosta tehtyjä kahta käännöstä.

## Verkkoversion lataaminen ilman verkkoyhteyttä

Työkalu luo jokaisen verkkoversion käännöksen jälkeen sovelluksen hallitseman service workerin. Se tallentaa välimuistiin paikalliset hahmontimet ja sovelluksen resurssit, myös SQLiten Wasm-tiedostot.
Jos käännät Flutter-verkkoversion käsin, luo service worker ennen käyttöönottoa.

```sh
dart pub get -C tools --enforce-lockfile
cd app
flutter build web --wasm --release --no-web-resources-cdn
dart ../tools/build_web_service_worker.dart
```

Kun käännät verkkosovelluksen yöversion, kopioi ensin hakemiston `app/web_nightly/` sisältö hakemiston `app/web/` päälle ja käytä valintaa `--dart-define=flavor=nightly`. Docker ja verkkoversion julkaisutyönkulku tekevät tämän automaattisesti. Kun sivu on kerran ladattu onnistuneesti HTTPS:n tai localhostin kautta service workereita tukevassa selaimessa, sen voi ladata myös ilman verkkoyhteyttä.
