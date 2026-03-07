"""
FTC Excel Schedule Parser
Reads FTC training schedule Excel, detects job code blocks via orange cells,
extracts course entries, and outputs machine-readable CSV.
"""
import argparse
import re
from pathlib import Path

import pandas as pd
from openpyxl import load_workbook

from config import (
    COURSE_TYPES,
    DAY_HEADERS,
    JOB_CODE_COLUMNS,
    ORANGE_COLORS,
    OUTPUT_COLUMNS,
)


def _get_cell_fill_hex(cell) -> str | None:
    """Get 6-char hex RGB of cell fill, or None if not a solid color."""
    if not cell or not cell.fill:
        return None
    for color in (cell.fill.fgColor, cell.fill.start_color):
        if color and color.rgb and isinstance(color.rgb, str):
            rgb = str(color.rgb).upper()
            if len(rgb) >= 6:
                # Handle AARRGGBB (8 chars) -> use RRGGBB
                return rgb[-6:] if len(rgb) == 6 else rgb[2:8]
    return None


def _is_orange_cell(cell) -> bool:
    """Check if cell has orange fill."""
    hex_val = _get_cell_fill_hex(cell)
    if not hex_val:
        return False
    hex_clean = hex_val.lstrip("0") if len(hex_val) == 6 else hex_val
    for orange in ORANGE_COLORS:
        if hex_val.upper() == orange.upper():
            return True
        if orange.upper() in hex_val.upper():
            return True
    return False


def _looks_like_job_code(val) -> bool:
    """Check if value matches job code pattern (e.g. 01308, 03905)."""
    if not val:
        return False
    s = str(val).strip()
    return bool(re.match(r"^\d{4,6}$", s))


def find_job_blocks(ws) -> list[tuple[int, str]]:
    """
    Find all job code blocks by scanning for orange-filled cells in JOB_CODE_COLUMNS.
    Fallback: if no orange found (e.g. theme colors), look for 4-6 digit job codes in cols 1-5.
    Returns list of (start_row, job_code).
    """
    blocks = []
    seen_rows = set()
    for row_idx in range(1, ws.max_row + 1):
        if row_idx in seen_rows:
            continue
        for col_idx in JOB_CODE_COLUMNS:
            if col_idx > ws.max_column:
                break
            cell = ws.cell(row=row_idx, column=col_idx)
            if _is_orange_cell(cell) and cell.value:
                job_code = str(cell.value).strip()
                if job_code and job_code.upper() not in ("GROUP", "GROUP STATUS"):
                    blocks.append((row_idx, job_code))
                    seen_rows.add(row_idx)
                break
    # Fallback: Excel theme colors may not have .rgb; try job-code pattern in cols 1-2 only
    # (cols 3+ may contain course numbers from the schedule grid)
    if not blocks:
        for row_idx in range(1, min(ws.max_row + 1, 500)):
            for col_idx in range(1, min(3, ws.max_column + 1)):
                cell = ws.cell(row=row_idx, column=col_idx)
                if cell.value and _looks_like_job_code(cell.value):
                    job_code = str(cell.value).strip()
                    blocks.append((row_idx, job_code))
                    break
    return blocks


def _find_day_header_row(ws, block_start_row: int, max_search: int = 20) -> int | None:
    """Find the row containing 'Monday' (day headers) within the block."""
    for r in range(block_start_row, min(block_start_row + max_search, ws.max_row + 1)):
        for c in range(1, ws.max_column + 1):
            val = ws.cell(row=r, column=c).value
            if val and "Monday" in str(val):
                return r
    return None


def _build_day_column_map(ws, header_row: int) -> list[tuple[int, int, str]]:
    """
    Build list of (week_index, day_index, day_name, col_index) for Mon-Fri only.
    Scans rightward from header row; day columns repeat Mon..Sun per week.
    """
    day_names = ["Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday", "Sunday"]
    weekday_names = day_names[:5]
    result = []
    week = 1
    col = 1
    seen_week_day = set()

    while col <= ws.max_column:
        cell_val = ws.cell(row=header_row, column=col).value
        if not cell_val:
            col += 1
            continue
        val_str = str(cell_val).strip()
        for i, day in enumerate(day_names):
            if day in val_str or val_str == day:
                if day in weekday_names:
                    key = (week, day)
                    if key not in seen_week_day:
                        seen_week_day.add(key)
                        result.append((week, weekday_names.index(day) + 1, day, col))
                if i == 6:
                    week += 1
                break
        col += 1

    return result


def _parse_course_lines(lines: list[str]) -> list[tuple[str, str, str]]:
    """
    Parse lines from a cell into list of (course_number, course_description, course_type).
    Uses course_type as anchor: when we see a known type, work backwards for description and number.
    """
    courses = []
    i = len(lines) - 1
    while i >= 0:
        line = lines[i].strip()
        if not line:
            i -= 1
            continue
        course_type = None
        for ct in COURSE_TYPES:
            if ct.lower() in line.lower() or line.lower() == ct.lower():
                course_type = ct
                break
        if not course_type:
            i -= 1
            continue
        desc_lines = []
        j = i - 1
        while j >= 0 and lines[j].strip():
            desc_lines.insert(0, lines[j].strip())
            j -= 1
        course_num = ""
        if desc_lines:
            last_desc = desc_lines[-1]
            if re.match(r"^[A-Za-z0-9-]+$", last_desc) and len(last_desc) <= 20:
                course_num = last_desc
                desc_lines = desc_lines[:-1]
            elif desc_lines:
                course_num = desc_lines[0] if re.match(r"^[A-Za-z0-9-]+$", desc_lines[0]) else ""
                if course_num and len(desc_lines) > 1:
                    desc_lines = desc_lines[1:]
            else:
                course_num = ""
        description = " ".join(desc_lines) if desc_lines else ""
        if not course_num and desc_lines:
            course_num = desc_lines[0][:50]
            description = " ".join(desc_lines[1:]) if len(desc_lines) > 1 else ""
        courses.insert(0, (course_num or "", description, course_type))
        i = j
    return courses


def parse_course_cell(cell_value) -> list[tuple[str, str, str]]:
    """
    Parse a cell value (possibly multi-line) into list of (course_number, course_description, course_type).
    """
    if not cell_value:
        return []
    text = str(cell_value).strip()
    if not text:
        return []
    lines = [ln.strip() for ln in text.splitlines() if ln.strip()]
    return _parse_course_lines(lines)


def _detect_base_flow_format(ws) -> bool:
    """Check if sheet uses Week 1/Week 2 column headers (no Monday/Tuesday)."""
    if ws.max_row < 2 or ws.max_column < 5:
        return False
    row1_vals = [str(ws.cell(row=1, column=c).value or "") for c in range(1, min(16, ws.max_column + 1))]
    has_week = any("Week" in v for v in row1_vals)
    has_monday = any("Monday" in v for v in row1_vals)
    return has_week and not has_monday


def _build_week_column_map(ws, header_row: int = 1) -> list[tuple[int, int, str, int]]:
    """
    Build (week, day_idx, day_name, col) for base_flow format.
    Row 1 has "Week 1", "Week 2" etc. Week column = Day 1, next 4 cols = Days 2-5.
    """
    day_names = ["Monday", "Tuesday", "Wednesday", "Thursday", "Friday"]
    result = []
    week = 1
    for col in range(1, ws.max_column + 1):
        val = ws.cell(row=header_row, column=col).value
        val_str = str(val).strip() if val else ""
        if re.match(r"Week\s*\d+", val_str, re.I):
            week = int(re.search(r"\d+", val_str).group())
            for d in range(5):
                c = col + d
                if c <= ws.max_column:
                    result.append((week, d + 1, day_names[d], c))
    return result


def _find_base_flow_job_code(ws) -> str:
    """Find job code in base_flow: look for JOB_CODE: or 5-digit in cols 1-5, rows 1-10."""
    for r in range(1, min(11, ws.max_row + 1)):
        for c in range(1, min(6, ws.max_column + 1)):
            val = ws.cell(row=r, column=c).value
            if not val:
                continue
            s = str(val).strip()
            m = re.search(r"JOB_CODE:\s*(\S+)", s, re.I)
            if m:
                return m.group(1).strip()
            if re.match(r"^\d{4,6}$", s):
                return s
    return "base_flow"


def _assign_course_num_desc(val1: str, val2: str) -> tuple[str, str]:
    """
    Assign two cell values to (course_number, course_description).
    Heuristic: course_number matches ^[A-Za-z0-9-]{1,20}$; else description.
    If both match number pattern, first = num, second = desc.
    """
    a = str(val1).strip() if val1 else ""
    b = str(val2).strip() if val2 else ""
    if not a and not b:
        return ("", "")
    num_pattern = re.compile(r"^[A-Za-z0-9-]{1,20}$")
    a_is_num = bool(num_pattern.match(a))
    b_is_num = bool(num_pattern.match(b))
    if a_is_num and not b_is_num:
        return (a, b)
    if b_is_num and not a_is_num:
        return (b, a)
    if a_is_num and b_is_num:
        return (a, b)
    return (a, b)


def _parse_base_flow_tables(ws) -> list[dict]:
    """
    Parse base_flow format: multiple tables per sheet, one per job code.
    Row above job_code = week/day headers. Job_code row = first data row.
    Each day column has 3 slots; each slot has 3 rows: course_number, course_description, course_type.
    Slot 1: job_code_row, job_code_row+1, job_code_row+2
    Slot 2: job_code_row+3, job_code_row+4, job_code_row+5
    Slot 3: job_code_row+6, job_code_row+7, job_code_row+8
    """
    blocks = find_job_blocks(ws)
    if not blocks:
        return []
    all_records = []
    for job_code_row, job_code in blocks:
        header_row = job_code_row - 1
        if header_row < 1:
            continue
        data_end = job_code_row + 8
        week_map = _build_week_column_map(ws, header_row)
        if not week_map:
            continue
        for week, day_idx, day_name, col in week_map:
            course_day_from_start = (week - 1) * 5 + day_idx
            for slot in range(3):
                num_row = job_code_row + slot * 3
                desc_row = job_code_row + slot * 3 + 1
                type_row = job_code_row + slot * 3 + 2
                if type_row > data_end:
                    break
                num_val = ws.cell(row=num_row, column=col).value
                desc_val = ws.cell(row=desc_row, column=col).value
                type_val = ws.cell(row=type_row, column=col).value
                course_num = str(num_val).strip() if num_val else ""
                course_desc = str(desc_val).strip() if desc_val else ""
                course_type = str(type_val).strip() if type_val else "Classroom"
                if not course_type or course_type not in COURSE_TYPES:
                    for ct in COURSE_TYPES:
                        if ct.lower() in (course_type or "").lower():
                            course_type = ct
                            break
                    else:
                        course_type = course_type or "Classroom"
                if not course_num and not course_desc:
                    continue
                all_records.append({
                    "job_code": job_code,
                    "course_number": course_num or "",
                    "course_description": course_desc or "",
                    "course_date_week": week,
                    "course_date_day": day_name,
                    "course_day_from_start": course_day_from_start,
                    "course_type": course_type,
                })
    return all_records


def _is_base_flow_format(ws) -> bool:
    """Check if sheet uses base_flow format (Week 1/2 in row 1, no Monday)."""
    for col in range(1, min(ws.max_column + 1, 30)):
        val = ws.cell(row=1, column=col).value
        if val and re.search(r"Week\s*\d+", str(val), re.I):
            return True
    return False


def parse_block_grid(ws, block_start_row: int, block_end_row: int, job_code: str) -> list[dict]:
    """
    Extract schedule grid for one job code block and return list of course records.
    """
    header_row = _find_day_header_row(ws, block_start_row)
    if not header_row:
        return []

    day_map = _build_day_column_map(ws, header_row)
    if not day_map:
        return []

    records = []
    data_start_row = header_row + 1

    for data_row in range(data_start_row, min(block_end_row, ws.max_row + 1)):
        for week, day_idx, day_name, col_idx in day_map:
            cell = ws.cell(row=data_row, column=col_idx)
            courses = parse_course_cell(cell.value)
            course_day_from_start = (week - 1) * 5 + day_idx
            for course_num, course_desc, course_type in courses:
                records.append({
                    "job_code": job_code,
                    "course_number": course_num,
                    "course_description": course_desc,
                    "course_date_week": week,
                    "course_date_day": day_name,
                    "course_day_from_start": course_day_from_start,
                    "course_type": course_type,
                })
    return records


def _is_base_flow_format(ws) -> bool:
    """Check if sheet uses Week 1/Week 2 column headers (no Monday)."""
    for col in range(1, min(ws.max_column + 1, 30)):
        val = ws.cell(row=1, column=col).value
        if val and re.match(r"Week\s*\d+", str(val), re.I):
            return True
    return False


def _debug_dump(ws) -> None:
    """Print diagnostic info: fill colors found, blocks, sample cells, parse results."""
    print("\n--- DEBUG: Cell fill colors (first 20 with fill) ---")
    count = 0
    for row in ws.iter_rows(min_row=1, max_row=min(100, ws.max_row), min_col=1, max_col=min(15, ws.max_column)):
        for cell in row:
            if count >= 20:
                break
            hex_val = _get_cell_fill_hex(cell)
            if hex_val and cell.value:
                print(f"  Row {cell.row} Col {cell.column}: hex={hex_val} value={repr(str(cell.value)[:50])}")
                count += 1
        if count >= 20:
            break
    if count == 0:
        print("  (No cells with fill color found - Excel may use theme colors)")
    print("\n--- DEBUG: Blocks found ---")
    blocks = find_job_blocks(ws)
    print(f"  Total blocks: {len(blocks)}")
    for i, (row, code) in enumerate(blocks[:3]):
        print(f"\n  Block {i+1}: row={row} job_code={code}")
        header_row = _find_day_header_row(ws, row)
        print(f"    header_row={header_row}")
        if not header_row:
            print("    >>> No 'Monday' found in next 20 rows - check day header format")
            continue
        day_map = _build_day_column_map(ws, header_row)
        print(f"    day_map entries: {len(day_map)}")
        if not day_map:
            print("    >>> No day columns found - check header row content")
            continue
        end_row = blocks[i + 1][0] - 1 if i + 1 < len(blocks) else ws.max_row
        data_start = header_row + 1
        data_rows = max(0, end_row - data_start + 1)
        print(f"    data rows: {data_start} to {end_row} ({data_rows} rows)")
        # Sample first few cells with content and show parse result
        cells_with_content = 0
        for dr in range(data_start, min(data_start + 5, end_row + 1)):
            for week, day_idx, day_name, col_idx in day_map[:3]:
                cell = ws.cell(row=dr, column=col_idx)
                if cell.value:
                    cells_with_content += 1
                    raw = str(cell.value)
                    parsed = parse_course_cell(cell.value)
                    print(f"    Cell r{dr} c{col_idx} ({day_name}): raw_len={len(raw)} lines={len(raw.splitlines())} parsed={len(parsed)} courses")
                    print(f"      raw (first 120 chars): {repr(raw[:120])}")
                    print(f"      parsed: {parsed}")
                    if cells_with_content >= 3:
                        break
            if cells_with_content >= 3:
                break
        if cells_with_content == 0:
            print("    >>> No cell content in first 5 data rows - check if data is in different columns/rows")


def _get_worksheet(wb, sheet_spec):
    """Resolve sheet_spec (int index or str name) to worksheet."""
    if sheet_spec is None:
        return wb.active
    if isinstance(sheet_spec, int):
        return wb.worksheets[sheet_spec]
    # str: find by name
    for ws in wb.worksheets:
        if ws.title == sheet_spec:
            return ws
    raise ValueError(f"Sheet '{sheet_spec}' not found. Available: {[s.title for s in wb.worksheets]}")


def process_excel(filepath: Path, sheet=None, debug: bool = False) -> list[dict]:
    """Load Excel, find blocks, parse each block, return all records.
    sheet: None (active), int (0-based index), or str (sheet name).
    """
    # Use data_only=False for debug so we can read cell fills; True for values
    wb = load_workbook(filepath, read_only=False, data_only=not debug)

    if debug:
        print("\n--- DEBUG: Sheets in workbook ---")
        for i, ws in enumerate(wb.worksheets):
            print(f"  [{i}] {ws.title}")
        print("  Use --sheet <name or index> to select a specific tab.\n")

    ws = _get_worksheet(wb, sheet)

    if debug:
        _debug_dump(ws)

    blocks = find_job_blocks(ws)
    all_records = []

    if _detect_base_flow_format(ws):
        if blocks:
            all_records = _parse_base_flow_tables(ws)
        else:
            all_records = []
    elif blocks:
        for i, (start_row, job_code) in enumerate(blocks):
            end_row = blocks[i + 1][0] - 1 if i + 1 < len(blocks) else ws.max_row
            block_records = parse_block_grid(ws, start_row, end_row, job_code)
            all_records.extend(block_records)

    wb.close()
    return all_records


def main():
    parser = argparse.ArgumentParser(description="FTC Excel Schedule Parser")
    parser.add_argument("--dry-run", action="store_true", help="Print parsed data without writing CSV")
    parser.add_argument("--debug", action="store_true", help="Print diagnostic info (blocks, colors, sample cells)")
    parser.add_argument("--input", type=Path, default=None, help="Input Excel file (default: first in input/)")
    parser.add_argument("--sheet", default=None, help="Sheet to process: name or 0-based index (default: first sheet). Use --debug to list sheets.")
    args = parser.parse_args()

    project_root = Path(__file__).resolve().parent
    input_dir = project_root / "input"
    output_dir = project_root / "output"
    input_dir.mkdir(exist_ok=True)
    output_dir.mkdir(exist_ok=True)

    if args.input:
        input_files = [args.input]
    else:
        input_files = list(input_dir.glob("*.xlsx")) + list(input_dir.glob("*.xls"))

    if not input_files:
        print(f"Place your Excel file in: {input_dir}")
        return

    for filepath in input_files:
        if not filepath.exists():
            print(f"File not found: {filepath}")
            continue
        print(f"Processing {filepath.name}...")
        sheet_spec = int(args.sheet) if args.sheet and args.sheet.isdigit() else args.sheet
        records = process_excel(filepath, sheet=sheet_spec, debug=args.debug)
        print(f"  Parsed {len(records)} course records")

        if args.dry_run:
            for r in records[:20]:
                print(f"    {r}")
            if len(records) > 20:
                print(f"    ... and {len(records) - 20} more")
            continue

        df = pd.DataFrame(records, columns=OUTPUT_COLUMNS)
        output_path = output_dir / f"{filepath.stem}_schedule.csv"
        df.to_csv(output_path, index=False)
        print(f"  Output saved to {output_path}")


if __name__ == "__main__":
    main()
