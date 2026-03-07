"""
Configuration for FTC Excel Schedule Parser.
Adjust these values if your Excel structure or styling differs.
"""

# Column index(es) to scan for job_code (1-based: A=1, B=2, ..., E=5)
# Image showed job_code in column A; plan said E. Scan A through J to handle both.
JOB_CODE_COLUMN = 5  # Primary (column E) - kept for backward compat
JOB_CODE_COLUMNS = list(range(1, 11))  # Scan columns A through J for orange cells

# Hex color values that indicate a job code cell (orange highlight)
# Add variations if your file uses different orange shades
# Excel theme "Orange, Accent 2" etc. may resolve to different RGB
ORANGE_COLORS = [
    "F79646",   # User's Excel orange (R247 G150 B70)
    "FFFF00",   # Yellow (base_flow job title/code fallback)
    "FFA500",   # Standard orange
    "FF8C00",   # Dark orange
    "FFB347",   # Pastel orange
    "FF7F50",   # Coral
    "FFA07A",   # Light salmon
    "FFD700",   # Gold (sometimes used for highlights)
    "E26B0A",   # Excel orange accent (from FFE26B0A)
    "ED7D31",   # Excel orange accent variant
    "F4B183",   # Light orange
]

# Known course_type values for boundary detection when parsing multi-line cells
COURSE_TYPES = [
    "Classroom",
    "Make-up",
    "Makeup",
    "Virtual",
    "Online",
    "Lab",
    "Hands-on",
]

# Day headers in the schedule grid (order matters for column detection)
DAY_HEADERS = [
    "Monday",
    "Tuesday",
    "Wednesday",
    "Thursday",
    "Friday",
    "Saturday",
    "Sunday",
]

# Weekday names for course_date_day (Mon-Fri only for course_day_from_start)
WEEKDAYS = ["Monday", "Tuesday", "Wednesday", "Thursday", "Friday"]

# Output CSV column order
OUTPUT_COLUMNS = [
    "job_code",
    "course_number",
    "course_description",
    "course_date_week",
    "course_date_day",
    "course_day_from_start",
    "course_type",
]
