## 2026-12-15

- Control pour iOS déclare l’usage de l’appareil photo et de la photothèque par les composants de lecture de codes QR pour corriger les deux erreurs Transporter 90683. La compilation vérifie ces deux descriptions dans l’archive.

## 2026-12-14

- Xcode cible ARM64 sur le simulateur Apple Silicon pour lier le moteur de Control. Le guide précise les dépendances et les parcours à vérifier sur iPhone.
- FleetDesk Assistance Control sur iPhone reprend la connexion par ID, la demande d’accord, les commandes de session et le clavier du technicien. Le pavé numérique se ferme en touchant hors du champ.
- Le projet iOS utilise l’identité FleetDesk et exige la configuration du serveur à la compilation. GitHub Actions peut produire une archive Xcode sans signature ni publication.
- Le guide décrit la signature iOS et les essais sur iPhone. Un script prépare les bibliothèques pour le simulateur Apple Silicon, séparément de la version pour appareil physique.
- La compilation sépare les outils macOS des bibliothèques iOS et indique à Clang la cible du simulateur pour CoreAudio.
- Les dépendances natives ciblent iOS 15 et la compilation du simulateur distingue la bibliothèque de chiffrement du Mac de celle de l’iPhone. Le workflow compile pour iPhone depuis un Mac Intel.
- FleetDesk Assistance pour Android propose le partage en lecture seule ou le contrôle à distance, vérifie les autorisations et demande une confirmation locale pour chaque session.
- FleetDesk Assistance Control pour Android permet au technicien de saisir l’ID du téléphone et de rejoindre la session depuis son propre smartphone.
- La compilation produit deux APK signés distincts. Seule l’application cliente conserve l’identifiant utilisé dans les profils FleetDesk.
- Les compilations Android sans variante conservent leurs noms d’APK. Le guide décrit l’installation de chaque application et les essais sur deux téléphones.
- Les APK écartent les autorisations de caméra et de microphone ajoutées par les dépendances partagées.
- Le démarrage et le statut des accès sont explicites, y compris sur petit écran avec le texte agrandi. Les messages du moteur reprennent le nom de l’application sans changer l’ID existant.
- Control affiche l’ID du technicien pendant l’attente de l’accord, sans demander de mot de passe. Les messages d’attente et de fin sont en français.
- Un appui dans Control produit un seul geste distant et le clavier laisse le champ de saisie du téléphone visible.
- La notification ramène à la session et la liaison au service Android est libérée après chaque arrêt.
- Le clavier de Control se ferme quand la session s’arrête pendant une saisie, pour laisser le message de fin accessible.
- Le démarrage de l’encodeur ne fait plus expirer la première image d’un écran Android immobile.
- Les boutons pour accepter ou refuser une demande utilisent du texte blanc sur fond contrasté, y compris dans l’ancien avertissement Android.
