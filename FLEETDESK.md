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

`fleetdesk/server/docker-compose.yml` runs hbbs and hbbr with Docker. Copy the key
pair into `fleetdesk/server/data/` first, point the DNS name (no proxy) at the
machine and open 21115/tcp, 21116/tcp+udp and 21117/tcp.

## Distribution

The signed APK is published once as a private app on managed Google Play (FleetDesk
`/clients` → Apps → Play iframe, super admin) and installed by FleetDesk profiles like
any other app.
