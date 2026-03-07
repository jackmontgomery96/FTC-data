# FTC-JM Data Processing

Parses FTC training schedule Excel files into machine-readable CSV. Detects job code blocks via orange-highlighted cells, extracts course entries from the day-by-day grid, and outputs structured records for downstream use.

## Setup

```powershell
cd FTC-JM-data
python -m venv .venv
.\.venv\Scripts\Activate.ps1
pip install -r requirements.txt
```

## Usage

1. Place your Excel file (`.xlsx` or `.xls`) in the `input/` folder.
2. Run:
   ```powershell
   python process.py
   ```
3. Processed output appears in `output/` as `{filename}_schedule.csv`.

### Options

| Option | Description |
|--------|-------------|
| `--dry-run` | Print parsed records (first 20) without writing CSV. |
| `--debug` | Print diagnostic info: cell fill colors found, blocks detected, header row, day map, sample cells. Use when parsing returns 0 records. |
| `--input PATH` | Process a specific file instead of the first file in `input/`. |

Example:
```powershell
python process.py --dry-run
python process.py --input "C:\path\to\schedule.xlsx"
```

## Output Schema

| Column | Description |
|--------|-------------|
| job_code | From orange cell (e.g., "01308") |
| course_number | Numeric/alphanumeric code (e.g., "82461", "TR016112") |
| course_description | Full course name (e.g., "FTC Mandatory/Computer Accounts (Day 1)") |
| course_date_week | Week number within schedule (1, 2, 3, ...) |
| course_date_day | Day name (Monday, Tuesday, ...) |
| course_day_from_start | Sequential weekday from first Monday (1–5 = week 1, 6–10 = week 2, etc.) |
| course_type | "Classroom", "Make-up", "Virtual", etc. |

## Configuration

Edit `config.py` to adjust parsing for your Excel structure:

| Setting | Default | Description |
|---------|---------|-------------|
| `JOB_CODE_COLUMN` | 5 (E) | Column index for job code (orange cells) |
| `ORANGE_COLORS` | List of hex values | Fill colors that indicate a job code block |
| `COURSE_TYPES` | Classroom, Make-up, etc. | Known course types for multi-line cell parsing |
| `DAY_HEADERS` | Monday–Sunday | Day names used in the schedule header row |

If orange detection misses cells or course parsing misidentifies boundaries, add color hex values or course types to the config and re-run with `--dry-run` to validate.

## Structure

```
FTC-JM-data/
├── input/          # Drop Excel files here
├── output/         # Processed CSV output
├── config.py       # Parser configuration
├── process.py      # Main script
├── requirements.txt
└── README.md
```
