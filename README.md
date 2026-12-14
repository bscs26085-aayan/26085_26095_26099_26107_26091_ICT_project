# Gridlock

ICT project team repository: `26085_26095_26099_26107_26091_ICT_project`

Gridlock is a Flutter app that also runs in a browser. The Flutter/Dart UI keeps the same design across mobile and web. A small Python FastAPI service stores shared data in SQLite.

## Run the web app on Windows

From this project folder, run:

```powershell
 powershell -ExecutionPolicy Bypass -File .\run_web.ps1
```

The first start creates a Python virtual environment and installs the API packages. Leave the terminal open, then visit **http://127.0.0.1:7357** in a browser. The API documentation is at **http://127.0.0.1:8000/docs**. Data is stored in `backend/gridlock.db`.

To use Gridlock without leaving a terminal open, double-click **Start Gridlock.bat** in this folder. It builds the Flutter web app, starts the Python API if needed, serves the built web files in a hidden background window, and opens Gridlock in your browser. It stays available until Windows shuts down. Double-click **Stop Gridlock.bat** when you want to stop the background app sooner. Logs are written under `backend/logs/` if startup needs troubleshooting.

The web app uses the Python API when it is reachable. If the API is temporarily unavailable, new submissions are kept in the browser and queued for upload when the connection returns. Jam reports, observations, and survey answers are shared through the local API database.

## Run the Android app

```powershell
flutter run
```

Android currently keeps data on that device. The Python API sync is enabled in the web build; Android cloud sync is a later connection step.

## API endpoints

- `GET /api/health`
- `GET` and `POST /api/jam-reports`
- `GET` and `POST /api/observations`
- `GET` and `POST /api/surveys`
- `GET /api/dashboard`

The API is configured for local development and does not include sign-in. Do not expose it publicly until authentication, validation, and deployment settings are added. OSM/OSRM network services are used for map tiles and route directions; route estimates are not live traffic data.

## Logo and GitHub files

The Gridlock logo is in `assets/brand/gridlock_logo.jpeg` and is also used as the web favicon. Source code and project configuration belong in Git. Generated files in `build/`, the local Python environment, logs, and `backend/gridlock.db` are ignored; the database can contain local or demonstration records.

The current debug APK is generated at `build/app/outputs/flutter-apk/app-debug.apk`. Build artifacts are ignored by Git, so attach a finished APK to a GitHub Release if you want to share it. The debug APK is large; a release build can be generated separately for distribution.
