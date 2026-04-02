# Minimal Movie & TV Tracker

A clean, pink-themed Flutter app for personal tracking of movies, TV shows, and episode progress.

## What It Does

- Track movies and TV shows with status:
  - Planned
  - Watching
  - Completed
- Track episodes per TV season and automatically update show progress.
- Search and add titles from OMDb.
- Keep a local offline library (stored as JSON in `SharedPreferences`).

## What It Does Not Include

- Ratings
- Reviews
- Comments
- Social features
- Sharing
- Community recommendations

## Run

Install packages:

```bash
flutter pub get
```

Run:

```bash
flutter run
```

This project now defaults to your OMDb key (`447ba65b`).
You can override it when needed:

```bash
flutter run --dart-define=OMDB_API_KEY=YOUR_OMDB_API_KEY
```

## App Structure

- `Home`: recently tracked and continue watching.
- `Search`: find movies/TV and add to library.
- `Library`: Planned, Watching, Completed sections.
- `Details`: status controls + episode checklist for TV shows.
