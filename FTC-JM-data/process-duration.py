"""
FTC Duration Excel Combiner
Reads Excel sheets with the same table structure, prompts user to select
which tabs to ignore, combines data, and adds a source_sheet column.
"""
import argparse
from datetime import datetime
from pathlib import Path

import pandas as pd


def get_sheet_names(path: Path) -> list[str]:
    """Return list of sheet names in the workbook."""
    with pd.ExcelFile(path) as xl:
        return xl.sheet_names


def parse_exclude_input(raw: str, sheet_names: list[str]) -> set[str]:
    """
    Parse user input like "3, 4, Summary" into a set of sheet names to exclude.
    Supports 1-based indices and literal sheet names.
    """
    exclude = set()
    if not raw or not raw.strip():
        return exclude
    name_lower = {s.lower(): s for s in sheet_names}
    for token in raw.split(","):
        token = token.strip()
        if not token:
            continue
        if token.isdigit():
            idx = int(token)
            if 1 <= idx <= len(sheet_names):
                exclude.add(sheet_names[idx - 1])
        else:
            # Match by name (case-insensitive)
            matched = name_lower.get(token.lower())
            if matched:
                exclude.add(matched)
    return exclude


def load_sheets(
    path: Path,
    exclude: set[str],
    source_column: str = "source_sheet",
) -> pd.DataFrame:
    """Read non-excluded sheets, add source column, concatenate."""
    sheet_names = get_sheet_names(path)
    sheets_to_read = [s for s in sheet_names if s not in exclude]
    if not sheets_to_read:
        raise ValueError("No sheets to read after exclusions")

    all_sheets = pd.read_excel(path, sheet_name=sheets_to_read, header=0)
    dfs = []
    for name, df in all_sheets.items():
        if df.empty:
            continue
        df = df.copy()
        df[source_column] = name
        dfs.append(df)

    if not dfs:
        raise ValueError("All selected sheets were empty")
    return pd.concat(dfs, ignore_index=True)


def main():
    parser = argparse.ArgumentParser(
        description="Combine Excel sheets into one CSV with source_sheet column"
    )
    parser.add_argument(
        "--input",
        type=Path,
        default=None,
        help="Input Excel file (default: first .xlsx in input/)",
    )
    parser.add_argument(
        "--output",
        type=Path,
        default=None,
        help="Output CSV path (default: output/{stem}_duration_{timestamp}.csv)",
    )
    parser.add_argument(
        "--column-name",
        type=str,
        default="source_sheet",
        help="Name of column for sheet source (default: source_sheet)",
    )
    parser.add_argument(
        "--exclude",
        type=str,
        default=None,
        help="Comma-separated sheet names or 1-based indices to ignore (skips prompt)",
    )
    parser.add_argument(
        "--deduplicate",
        action="store_true",
        help="Remove duplicate course_# rows, keeping the one with highest duration",
    )
    args = parser.parse_args()

    project_root = Path(__file__).resolve().parent
    input_dir = project_root / "input"
    output_dir = project_root / "output"
    input_dir.mkdir(exist_ok=True)
    output_dir.mkdir(exist_ok=True)

    if args.input:
        filepath = args.input
    else:
        candidates = list(input_dir.glob("*.xlsx")) + list(input_dir.glob("*.xls"))
        if not candidates:
            print(f"Place your Excel file in: {input_dir}")
            return
        filepath = candidates[0]

    if not filepath.exists():
        print(f"File not found: {filepath}")
        return

    sheet_names = get_sheet_names(filepath)
    if not sheet_names:
        print("Workbook has no sheets")
        return

    if args.exclude is not None:
        exclude = parse_exclude_input(args.exclude, sheet_names)
    else:
        print("Sheets in workbook:")
        for i, name in enumerate(sheet_names, start=1):
            print(f"  [{i}] {name}")
        raw = input("\nEnter sheet names or numbers to ignore (comma-separated, or press Enter for none): ")
        exclude = parse_exclude_input(raw, sheet_names)

    try:
        df = load_sheets(filepath, exclude, args.column_name)
        # Filter out gap and makeup courses
        mask = df["COURSE TITLE"].astype(str).str.lower().str.contains("gap|makeup",regex=True)
        df = df[~mask]
        
        # Column headers: spaces -> underscores, lowercase
        df.columns = [str(c).replace(" ", "_").lower() for c in df.columns]

        # Optional: deduplicate by course_#, keeping highest duration
        if args.deduplicate:
            first_sort = "course_#"
            second_sort = "duration"
            if first_sort in df.columns and second_sort in df.columns:
                # Normalize course_# for reliable deduplication (unify int/float/str)
                df[first_sort] = df[first_sort].astype(str).str.strip()
                df[first_sort] = df[first_sort].str.replace(r"\.0$", "", regex=True)
                # Drop rows with empty/invalid course_#
                df = df[~df[first_sort].str.lower().isin(["", "nan", "none"])]
                df[second_sort] = pd.to_numeric(df[second_sort], errors="coerce")
                df = df.sort_values(by=[first_sort, second_sort], ascending=[True, False], na_position="last")
                df = df.drop_duplicates(subset=[first_sort], keep="first")
                df = df.reset_index(drop=True)

    except ValueError as e:
        print(f"Error: {e}")
        return

    if args.output:
        output_path = args.output
    else:
        timestamp = datetime.now().strftime("%Y%m%d_%H%M%S")
        output_path = output_dir / f"{filepath.stem}_duration_{timestamp}.csv"

    output_path.parent.mkdir(parents=True, exist_ok=True)
    df.to_csv(output_path, index=False)
    print(f"Combined {len(df)} rows from {len(df[args.column_name].unique())} sheet(s) -> {output_path}")


if __name__ == "__main__":
    main()
