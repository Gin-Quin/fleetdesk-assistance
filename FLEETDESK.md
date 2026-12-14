# FleetDesk Assistance pour Android et iPhone

Les deux applications utilisent le même serveur FleetDesk. Elles peuvent cohabiter sur un téléphone Android. Sur iPhone, seul le rôle de technicien est disponible.

| Application | Destination | Identifiant | Artefact GitHub Actions |
| --- | --- | --- | --- |
| FleetDesk Assistance | Téléphones des clients | `fr.telcomentreprises.fleetdesk.assistance` | `fleetdesk-assistance-apk` |
| FleetDesk Assistance Control | Android des techniciens | `fr.telcomentreprises.fleetdesk.assistance.control` | `fleetdesk-assistance-control-apk` |
| FleetDesk Assistance Control | iPhone des techniciens (iOS 15 ou ultérieur) | `fr.telcomentreprises.fleetdesk.assistance.control` | `fleetdesk-assistance-control-ios-unsigned` |

## Installer sur Android

1. Dans GitHub Actions, lancer **FleetDesk Assistance Android** sur la branche à tester. Télécharger les deux artefacts du même run et les décompresser.
2. **Profil client** — conserver la fiche privée FleetDesk Assistance existante dans Managed Google Play. Une fois la mise à jour privée approuvée et publiée, le profil qui demande déjà l’application installe cette version selon sa politique de mise à jour. Pour un nouveau profil, ajouter FleetDesk Assistance dans les applications du profil et enregistrer. Compiler un APK seul ne change pas la version servie par Play.
3. **Technicien** — transférer uniquement l’APK Control sur le smartphone interne et l’ouvrir avec l’installateur Android, si la politique de l’appareil le permet. Pour un appareil de test relié en USB, utiliser `adb install -r chemin/vers/control.apk`. Ne pas affecter Control aux profils clients. L’application ne vérifie pas le rôle de la console MDM. Réserver la distribution aux techniciens habilités.
4. **Essai avant publication** — installer l’APK Assistance sur un téléphone de test autorisé. Une mise à jour directe exige la même signature que la version installée. Une installation manuelle peut restreindre l’accès au service d’accessibilité selon la version Android et la politique de l’appareil. Privilégier la distribution gérée pour le contrôle.

## Préparer Control pour iPhone

Dans GitHub Actions, **FleetDesk Assistance Control iOS** compile l’application pour iPhone et produit une archive Xcode non signée. Le workflow ne publie rien. Le fichier `.xcarchive.zip` est destiné à la personne chargée de la signature. Il ne s’installe pas directement sur un iPhone.

Pour un essai sur appareil, ouvrir `flutter/ios/Runner.xcworkspace` sur un Mac après la compilation locale, sélectionner l’équipe Apple dans **Runner → Signing & Capabilities** et lancer le projet sur un iPhone de test autorisé. Pour distribuer la version à des techniciens via TestFlight, signer et exporter une archive avec l’équipe Apple propriétaire de l’identifiant. Réserver la distribution aux techniciens habilités. Control ne vérifie pas le rôle de la console MDM.

### Compilation locale sur Mac Apple Silicon

Utiliser Xcode avec le SDK iOS, CocoaPods, Rust, Flutter 3.24.5 et le commit de vcpkg indiqué dans `.github/workflows/fleetdesk-ios.yml`. Installer `nasm` et `yasm`. Pour le simulateur, vérifier aussi que `jq` est disponible (`brew install jq` si nécessaire). Initialiser les sous-modules et extraire à la racine l’artefact `bridge-artifact` de la même révision. La version Flutter de ce dépôt nécessite le correctif `.github/patches/flutter_3.24.4_dropdown_menu_enableFilter.diff` appliqué une fois au SDK Flutter.

Définir `VCPKG_ROOT` vers le répertoire de vcpkg et exporter les deux variables du dépôt `FLEETDESK_RENDEZVOUS_SERVER` et `FLEETDESK_RS_PUB_KEY`. La compilation iOS refuse une configuration absente ou vide. Depuis la racine du dépôt, pour un iPhone physique, exécuter les commandes suivantes.

```sh
rustup target add aarch64-apple-ios
"$VCPKG_ROOT/vcpkg" install --classic --triplet arm64-ios --overlay-triplets="$PWD/res/vcpkg-triplets" \
  --overlay-ports="$PWD/res/vcpkg" aom libvpx libyuv opus ffmpeg
IPHONEOS_DEPLOYMENT_TARGET=15.0 cargo build --locked --features flutter,hwcodec --release --target aarch64-apple-ios --lib
cd flutter
flutter test test/assistance_test.dart
flutter build ipa --release --no-codesign
```

Pour le simulateur iPhone sur Apple Silicon, installer un runtime iOS dans Xcode, puis lancer depuis la racine du dépôt les commandes ci-dessous. Le script utilise le décodage logiciel et conserve les bibliothèques du simulateur dans un répertoire distinct. Il ne faut pas utiliser ces bibliothèques pour une archive destinée à un appareil physique.

```sh
rustup target add aarch64-apple-ios-sim
fleetdesk/ios/build-simulator.sh
open -a Simulator
xcrun simctl bootstatus booted
xcrun simctl install booted flutter/build/ios/iphonesimulator/Runner.app
xcrun simctl launch booted fr.telcomentreprises.fleetdesk.assistance.control
```

## Accompagner une personne

1. La personne choisit **Je veux partager mon écran** pour une observation, ou **Je veux donner le contrôle à distance** pour autoriser les gestes et la saisie.
2. Elle touche les lignes à autoriser. Les notifications permettent de retrouver la session. Pour le contrôle uniquement, elle active **FleetDesk Assistance (contrôle)** dans les services d’accessibilité. Android peut ouvrir la liste des services plutôt que la fiche précise. Elle valide la capture pour cette session et revient dans Assistance.
3. Lorsque les lignes sont vertes, elle touche le bouton principal. Elle donne au technicien l’ID affiché. La capture n’est pas envoyée au technicien avant l’acceptation.
4. Dans **FleetDesk Assistance Control**, le technicien saisit l’ID du téléphone et touche **Se connecter**. Son propre ID reste affiché pendant l’attente. La personne compare cet ID avec celui que lui communique le technicien et accepte ou refuse. Aucun mot de passe n’est à échanger. Refuser toute demande inattendue.
5. Pour terminer, toucher **Arrêter la session** depuis Assistance. La notification ramène à cette commande. La fermeture de la connexion par le technicien met aussi fin à la session. La capture doit être autorisée de nouveau à la prochaine utilisation.

## Vérifier sur deux appareils

Pour valider iOS, utiliser un iPhone comme poste du technicien et un téléphone Android de test comme appareil assisté. Vérifier que l’iPhone affiche directement « ID du téléphone » et son ID technicien. Toucher le fond de l’écran doit fermer le pavé numérique sans lancer de connexion. Comparer les ID avant d’accepter la session.

- Refuser la capture, vérifier que le démarrage reste impossible, puis réessayer.
- Après accord, laisser le téléphone immobile. Control doit afficher l’écran de session sans attendre le prochain geste. Quitter ensuite côté client pendant que le clavier de Control est ouvert et vérifier que le message de fin reste accessible.
- Activer l’accessibilité, ouvrir une session de contrôle et vérifier une saisie dans la calculatrice.
- Arrêter la session depuis Android et vérifier la déconnexion des deux côtés.
- Garder l’accessibilité active et démarrer un partage simple. Refuser une première demande, en accepter une seconde. Vérifier que les touches du technicien ne changent rien et que les actions locales sont visibles.
- Quitter depuis Control. Vérifier l’arrêt de la capture et la disparition de la notification. Répéter sur deux réseaux distincts.

## Fichiers existants à vérifier en cas de régression

| Fichiers | Comportement modifié et raison |
| --- | --- |
| `flutter/ios/Runner.xcodeproj/project.pbxproj`, `Runner/Info.plist`, `Runner/Runner.entitlements`, `Runner/Assets.xcassets`, `Runner/Base.lproj/LaunchScreen.storyboard` | Donner à Control son identifiant, ses icônes et son écran de lancement, retirer les capacités inutiles et lier la bibliothèque correspondant à l’appareil ou au simulateur Apple Silicon. |
| `flutter/lib/main.dart`, `common.dart`, `mobile/pages/assistance_home.dart`, `models/native_model.dart` | Faire démarrer l’iPhone dans le rôle de technicien, afficher l’ID et traduire les messages avec le même nom. Sur Android, la variante installée continue de déterminer le rôle. |
| `flutter/lib/mobile/pages/assistance_ui.dart`, `remote_page.dart`, `flutter/test/assistance_test.dart` | Fermer le pavé numérique iOS en touchant hors du champ, tester ce geste et donner au technicien iPhone les mêmes commandes de session que sur Android. |
| `src/common.rs`, `.github/workflows/flutter-build.yml` | Fournir le serveur et sa clé dès la compilation iOS, refuser une configuration incomplète et appliquer les réglages de confidentialité de FleetDesk. |
| `res/vcpkg/libvpx/portfile.cmake` | Employer le SDK du simulateur pour le décodage vidéo simulé, en conservant le SDK iPhone pour les appareils physiques. |
| `.github/workflows/fleetdesk-android.yml`, `flutter/android/app/build.gradle` | Compiler et signer les deux applications sous des identifiants distincts, préserver la mise à jour des téléphones clients et vérifier les services de chaque APK. |
| `flutter/android/app/src/main/AndroidManifest.xml`, `res/values/strings.xml` | Séparer les services du client, retirer les accès inutiles et le démarrage automatique, afficher le nom et l’icône du bon produit dans Android. |
| `MainActivity.kt` | Relier la demande de capture à l’écran des autorisations, démarrer uniquement sur action explicite et libérer la liaison à la fin de chaque session. |
| `MainService.kt`, `InputService.kt` | Limiter les gestes et le clavier au contrôle autorisé, même avec l’accessibilité déjà active. Maintenir une notification identifiable et arrêter le partage dès le retrait de l’accord. |
| `libs/scrap/src/android/ffi.rs` | Conserver la première image de la capture le temps que l’encodeur démarre, pour qu’un écran immobile apparaisse sans attendre un geste. Chaque arrêt efface l’image en attente. |
| `ffi.kt`, `src/flutter_ffi.rs`, `src/common.rs` | Arrêter le service depuis Android même sans écran Flutter, imposer l’accord local et désactiver les fonctions hors assistance, y compris après mise à jour. |
| `flutter/lib/main.dart`, `models/native_model.dart` | Charger le bon accueil Android, éviter les gestes dupliqués côté Control et afficher les messages en français en conservant la configuration qui contient l’ID du téléphone. |
| `flutter/lib/models/server_model.dart` | Remplacer les anciennes fenêtres de connexion par une seule demande dans l’écran de session et arrêter le partage quand le technicien quitte. |
| `flutter/lib/common.dart`, `mobile/pages/remote_page.dart` | Montrer l’ID à comparer pendant l’attente et limiter les commandes distantes à celles du mode choisi sur Android. |
| `flutter/lib/mobile/pages/server_page.dart` | Rendre les boutons de l’ancien avertissement Android lisibles en blanc, y compris pendant le compte à rebours. La nouvelle demande d’assistance conserve sa propre confirmation. |
| `FLEETDESK.md` | Distinguer la distribution privée du client et l’installation interne de Control. |

## Code et distribution

Ce dépôt dérive de [RustDesk](https://github.com/rustdesk/rustdesk) sous AGPL-3.0 (voir `LICENCE`). Conserver les avis et mettre le code source correspondant à disposition avec les APK.

Le workflow définit `ORG_GRADLE_PROJECT_fleetdeskVariants=true` pour activer les variantes Flutter `assistance` et `control` pour arm64 et armv7. En local, définir la même variable avant de passer `--flavor assistance` ou `--flavor control` à Flutter. Sans cette variable, la compilation standard conserve les noms de fichiers historiques et produit le client. Le manifeste de la variante client est le seul à déclarer les services de partage et de contrôle. Le tag `fleetdesk-v*` ne publie que l’APK client dans GitHub Releases. Le workflow ne publie rien sur Play.

## Branches

- `master` mirrors `rustdesk/rustdesk` (`gh repo sync Gin-Quin/fleetdesk-assistance -b master`).
- `fleetdesk` (default) holds our changes; update it with `git merge master`.

## Build

Repository variables `FLEETDESK_RENDEZVOUS_SERVER` (server host name) and
`FLEETDESK_RS_PUB_KEY` (contents of the server's `id_ed25519.pub`), secrets
`ANDROID_SIGNING_KEY` (base64 keystore), `ANDROID_ALIAS`,
`ANDROID_KEY_STORE_PASSWORD`, `ANDROID_KEY_PASSWORD`. Run the workflow by hand
(artifact) or push a `fleetdesk-v*` tag (GitHub release). The workflow refuses to
build without the server settings, so no APK can point at the public RustDesk servers.

## Server

Production runs on the `mdm-db` VM (also FleetDesk's PostgreSQL), DNS
`assistance.telcomentreprises.fr` (Cloudflare, DNS only, no proxy), from RustDesk's
official packages `rustdesk-server-hbbs` / `rustdesk-server-hbbr` 1.1.16:

- key pair in `/var/lib/rustdesk-server/` (owner `rustdesk`, private key `600`),
  provisioned before the first start;
- systemd drop-ins `/etc/systemd/system/rustdesk-hbb{s,r}.service.d/fleetdesk.conf`:
  `User=rustdesk`, `NoNewPrivileges`, `ProtectSystem=strict`, and
  `hbbs -k _ -r assistance.telcomentreprises.fr:21117` / `hbbr -k _`
  (only clients holding our key);
- ufw: 21115/tcp, 21116/tcp+udp, 21117/tcp. Logs in `/var/log/rustdesk-server/`.

`fleetdesk/server/docker-compose.yml` is the equivalent with Docker, for another
host: copy the key pair into `fleetdesk/server/data/` (ignored by Git) first.

## Managed Google Play

La fiche privée FleetDesk Assistance est gérée depuis le compte développeur « Matthieu Gindre ». Elle est destinée aux entreprises FleetDesk `LC03hp4whl` (production) et `LC03ujqsb8` (staging).
