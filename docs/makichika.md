# Windows release procedure

Use Node 24 and the committed npm lockfile. Run npm ci and npm audit --omit=dev. Review upstream master before merging. Never point electron-updater at Tiger's installer, as it would replace this launcher. Use the fork's Windows build and release steps instead of the upstream deployment scripts.

## Client changes

Keep the Steam files and user profile out of Git. Regenerate views/js/private.template from the PrivateSpace source with client_install.generate('__DEVICE_KEY__','__GAME_LOCALE__'). Do not copy any installed script. Check both device placeholders and the single language placeholder. Bump revision in custom-menu.js for any menu or content change. Bump the package and lockfile version for every public installer. The current checked base is Tiger v2.1.2, patch 35.

The patch comes from the official GitHub release. Compare the SHA-256 of the entire archive and each of the 17 mapped files with the checked release. Never extract user-controlled paths. The original channel checks for newer releases with the same layout. If paths or the launcher protocol change, update the mapping and requalify both channels. The custom channel always pins the tested archive. Update its digest, release, manifest and compatible menu as a unit.

## Verification and release

Run node scripts/test-switch.js PATH_TO_OFFICIAL_ZIP PATH_TO_ORIGINAL_MENU_BACKUPS on Windows. The backup folder must contain the clean index.html and gamemodes-script.js files. The test only reads these files. Test a new profile and an existing installation with the game closed. Confirm initial selection, no writes on selection, both switches, repair, cancellation recovery, local edits, disabled paks, offline mode, Discord callback and live Lifeline on a separate machine. Test a real upgrade from the previous release before declaring upgrade compatibility.

Run npm run build on Windows. Check dist/win-unpacked/resources/app-update.yml and compare the packaged app.asar files with the approved sources. Stage a draft release on the fork tagged v followed by the package version. Upload only the Windows installer, matching .blockmap, latest.yml and SHA256SUMS.txt. Verify SHA-512 against latest.yml and SHA-256 against the release assets. Publish the release and verify the public latest release. Pushing code by itself does not distribute an update.

## Recovery and privacy

Recovery uses a journal next to bootlegger.json and a local original menu backup in %LOCALAPPDATA%/PrivateSpace/frontend-backup. Never share desktop.json, installed private.js, launcher settings or authorization logs. Keep the backup until you have returned to Tiger. If an install stops, close the game and repeat Install Patch in the same folder. The installer will stop on unknown menu edits. Keep a separate copy of those edits before restoring files.

The current bridge is local only. Do not expose it on the Internet. Remote social service requirements include authenticated TLS, server-verified identities, authorization for every room and message, message size and rate limits, text-only rendering and no remote commands or arbitrary downloads. Validate these controls independently before enabling remote social features.
