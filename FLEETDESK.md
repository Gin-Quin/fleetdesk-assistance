# FleetDesk Assistance

Fork of [RustDesk](https://github.com/rustdesk/rustdesk) used by the FleetDesk MDM
(TELCOM Entreprises) for attended remote support on company Android phones: the
person holding the phone starts screen sharing, and a technician views or controls
the screen.

RustDesk is licensed under the AGPL-3.0 (see `LICENCE`); this fork and its changes
are published under the same licence.

## Changes from RustDesk

- The app is bound to our self-hosted server: `FLEETDESK_RENDEZVOUS_SERVER` and
  `FLEETDESK_RS_PUB_KEY` are compiled in (`apply_fleetdesk_server` in
  `src/common.rs`) and cannot be changed in the app. RustDesk update checks are off:
  updates come from managed Google Play.
- Android app ID `fr.telcomentreprises.fleetdesk.assistance`, named
  « FleetDesk Assistance », so it never replaces the official RustDesk app.
- `.github/workflows/fleetdesk-android.yml` builds one signed APK (arm64 + armv7).
- Input control is offered as soon as screen sharing is ready without it (once per
  start of sharing; `showFleetDeskInputAlert` in `flutter/lib/models/server_model.dart`,
  also used by the « Contrôle de la saisie » toggle), and the accessibility settings open
  scrolled to « FleetDesk Assistance (contrôle) », highlighted (`highlightInputService` in
  `common.kt`). The service's own page cannot be opened: its intent requires a system
  permission.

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

## Distribution

Private app on managed Google Play, published from the Play Console developer
account « Matthieu Gindre » (package `fr.telcomentreprises.fleetdesk.assistance`),
restricted to the FleetDesk enterprises `LC03hp4whl` (production) and `LC03ujqsb8`
(staging). Upload each new signed APK as a production release there; FleetDesk
profiles install it like any other app. Technicians use the RustDesk desktop client
with ID server `assistance.telcomentreprises.fr` and the server's public key.
