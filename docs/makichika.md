# Windows release procedure

Use Node 24 and the committed npm lockfile. Run npm ci and npm audit --omit=dev. Review upstream master before merging. Never point electron-updater at Tiger's installer, as it would replace this launcher. Use the fork's Windows build and release steps instead of the upstream deployment scripts.

## Client changes

Keep the Steam files and user profile out of Git. Regenerate views/js/private.template from the PrivateSpace source with client_install.generate('__DEVICE_KEY__','__GAME_LOCALE__'). Do not copy any installed script. Check both device placeholders and the single language placeholder. Bump revision in custom-menu.js for any menu or content change. Bump the package and lockfile version for every public installer. The current checked base is Tiger v2.1.2, patch 35.

The patch comes from the official GitHub release. Compare the SHA-256 of the entire archive and each of the 17 mapped files with the checked release. Never extract user-controlled paths. The original channel checks for newer releases with the same layout. If paths or the launcher protocol change, update the mapping and requalify both channels. The custom channel always pins the tested archive. Update its digest, release, manifest and compatible menu as a unit.

## Verification and release

Run `node scripts/test-switch.js PATH_TO_OFFICIAL_ZIP PATH_TO_ORIGINAL_MENU_BACKUPS` and `node scripts/test-ready.js PATH_TO_ORIGINAL_MENU_BACKUPS` on Windows. Supply clean index.html, gamemodes-script.js, ship-selector.js, drafting-script.js, mode-selector.js and drafting-style.css from Steam build 3488541 plus startgame-script.js from Tiger patch 35 in a flat input folder. The tests read the inputs and write to temporary directories. Test a new profile and an existing installation with the game closed. Confirm initial selection, both switches, repair, cancellation recovery, local edits, disabled paks, offline mode, Discord callback and live Lifeline on a separate machine.

The Windows installer includes the files under fleet as extra resources. Keep their verified hashes in views/js/fleet-install.js in sync with the payload. The manifest in bootlegger.json identifies the files added to each installation. It excludes pre-existing identical files. Keep the UE4SS and Lua notices with the binaries. FleetLiveSolo.dll targets the pinned Windows x64 solo executable only. The enhanced AI module and server-side match logic remain on the host.

Run npm run build on Windows. Check dist/win-unpacked/resources/app-update.yml and compare the packaged app.asar files with the approved sources. Stage a draft release on the fork tagged v followed by the package version. Upload only the Windows installer, matching .blockmap, latest.yml and SHA256SUMS.txt. Verify SHA-512 against latest.yml and SHA-256 against the release assets. Publish the release and verify the public latest release. Pushing code by itself does not distribute an update.

## Recovery and privacy

Recovery uses a journal next to bootlegger.json and a local original menu backup in %LOCALAPPDATA%/PrivateSpace/frontend-backup. Never share desktop.json, installed private.js, launcher settings or authorization logs. Keep the backup until you have returned to Tiger. If an install stops, close the game and repeat Install Patch in the same folder. The installer will stop on unknown menu edits. Keep a separate copy of those edits before restoring files.

## Social preview

The online Windows client runs a private loopback adapter for the game session. It authenticates to the host over TLS 1.3 using a per-installation Ed25519 key. Profile names come from the normal launcher session and are unverified on the social server. This is separate from Discord OAuth. Do not copy social-v1.key to another PC.

A release build needs a local build/social.json with host, port and ca fields. The host is the operator's IPv4 address, port is 7786 and ca contains the public PEM certificate issued for the service name. This configuration is deliberately excluded from Git. Anyone with the installer can inspect the endpoint. Never include a private key. Changing the endpoint or renewing the certificate requires updating the distribution. Test the previous installed menu upgrade, both game patch channels and a client on another network before claiming external reachability.
