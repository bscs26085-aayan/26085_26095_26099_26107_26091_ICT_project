# Gridlock project status

Updated: 2026-12-14

## Current state

- Gridlock is a Flutter app that builds for Android and runs in a browser with the same screens.
- The Home screen has the original green feature card, a **Report a jam** button, and a **Find a route** button.
- Report a jam, Traffic observation, and Survey forms are implemented. Android saves records on the device; the web build saves locally and syncs with the Python API when it is running.
- Jam reports can include GPS coordinates. The hotspot map uses OpenStreetMap tiles and plots reports that have coordinates.
- The Dashboard summarizes report counts, worst roads, peak hours, causes, survey impact, and suggested fixes from submitted data.
- Home shows the total jam report count and the count of reports with GPS coordinates in its Hotspots card.
- The supplied Gridlock logo is used in the Home header and web favicon/PWA icons.
- The route planner lets a user choose a start and destination, then compares route estimates using reported jam locations. Estimates are not live traffic predictions.
- The Python FastAPI service stores web data in `backend/gridlock.db`. It is intended for local development and has no user accounts or production security configuration.
- `run_web.ps1` starts the API and Flutter's web server on the local computer. `README.md` has the launch steps.
- `Start Gridlock.bat` and `Stop Gridlock.bat` provide a background launcher for Windows. Start builds Flutter's static web output, serves it with Python, opens a browser, records the processes it starts, and uses another web port if 7357 is occupied. The services stop when Windows shuts down.

## Verification

- `flutter analyze` was run during web development; rerun after any later code edits.
- The web app has been opened in Chrome. Home and Dashboard render, and the OSM hotspot map tiles load.
- The jam report form opens and its browser location permission behavior was inspected without granting access to the computer's location.
- The Android debug APK was built earlier at `build/app/outputs/flutter-apk/app-debug.apk`.
- This project folder is not yet a Git repository. The APK is a 197 MB debug build; `build/` is ignored, so publish a final APK as a GitHub Release asset rather than a regular Git file.

## Limits and next steps

- Local web sharing works only while the Python API is running on the same computer. Public multi-user access needs a hosted API/database and authentication.
- Keep `backend/gridlock.db` and the Python virtual environment out of Git. The database may contain local or sample records; an ignore rule now excludes it.
- For an accurate route, the service currently estimates travel time from routing data and user reports; it does not receive a live traffic feed.
- On the report screen, allow location in browser settings if you want GPS coordinates to fill automatically.
