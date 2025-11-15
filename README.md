# Fuel Burner

A minimalist iOS app to log fuel fill-ups and track overall fuel consumption.

## Features
- Add, edit, delete fuel entries (liters, odometer, date)
- Overall consumption card with L/100km or MPG
- Date range filter
- Settings with unit preference
- CSV backup: export and import (import replaces all entries)
- Reset App with Face ID confirmation (wipes Core Data and preferences)
- Thoughtful mobile UX: keyboard toolbars, tap/scroll to dismiss keyboard, edit sheet with medium/large detents

## Requirements
- iOS 16+
- Xcode 15+

## Getting Started
1. Open the project in Xcode.
2. Make sure the scheme targets your iOS device/simulator.
3. Build & run.

### Permissions
Add the following to your app Info.plist if not already present:
- Privacy - Face ID Usage Description (NSFaceIDUsageDescription)
  - Example: "We use Face ID to confirm destructive actions like resetting data."

## Data Model
- Core Data entity: `FuelEntry`
  - `liters`: Double
  - `odometerKm`: Double
  - `date`: Date

## Usage
- Add an entry: enter liters, odometer, date → Add Entry
- Edit: swipe a row → Edit
- Delete: swipe a row → Delete, or use Delete in the edit sheet
- Filter: toggle Filter by Date Range, choose Start/End dates
- Settings: tap the gear icon on the title row

## Calculation Details
The overall L/100km is computed from per-segment values and averaged:
- Segments are built from consecutive odometer readings (sorted ascending internally)
- For the very first record we assume a starting odometer of 0
- Per-segment formula: `L/100km = (fuelUsed / distance) × 100`
  - First segment: `distance = first.odometer - 0`, `fuelUsed = first.liters`
  - Subsequent segments: `distance = next.odometer - current.odometer`, `fuelUsed = next.liters`
- Overall displayed value = arithmetic mean of all segment values
- Unit switching to MPG uses `MPG = 235.214583 / (L/100km)`

## CSV Backup
- Export to CSV: Settings → Export Backup
- Import CSV: Settings → Import Backup (Replace All)
- Import dismisses Settings, then shows the system file picker

### CSV Format
Header row is required:
```
liters,odometerKm,date
```
Rows:
```
<liters>,<odometerKm>,<ISO8601 date>
```
Example:
```
liters,odometerKm,date
45.300000,123456.000000,2025-11-15T20:00:00Z
50.000000,123950.000000,2025-11-30T18:15:00Z
```
Notes:
- Dates must be ISO 8601 (e.g., `2025-11-15T20:00:00Z`)
- Decimals must use a dot (`.`)
- Import replaces all existing entries

## Troubleshooting
- Import picker doesn’t appear: the app dismisses the Settings sheet before presenting the picker; try again if interrupted by other system sheets.
- CSV doesn’t import: ensure the header is present and the date format is ISO 8601; remove any byte-order mark (BOM) if present.
- Reset requires Face ID availability; an alert is shown if unavailable or authentication fails.

## Roadmap
- Optional calculation modes (trip-total vs. segment-average)
- iCloud Drive auto-backups
- Charts for consumption over time

## License
MIT
