"""
Duration Analysis
Loads a CSV file for duration/course analysis.
"""
import argparse
import seaborn as sns
import matplotlib.pyplot as plt
import numpy as np
from pathlib import Path

import pandas as pd


def load_csv(csv_path: Path) -> pd.DataFrame:
    """
    Load CSV into a DataFrame.

    Input:
        csv_path: Path to the CSV file
    Output:
        DataFrame with the loaded data
    """
    return pd.read_csv(csv_path)

def main():
    parser = argparse.ArgumentParser(
        description="Load CSV for duration analysis"
    )
    parser.add_argument(
        "--input",
        type=Path,
        default=None,
        help="Input CSV (default: first .csv in input/duration-analysis/)",
    )
    parser.add_argument(
        "--output",
        type=Path,
        default=None,
        help="Output CSV (default: output/duration-analysis.csv)",
    )
    args = parser.parse_args()

    project_root = Path(__file__).resolve().parent
    input_dir = project_root / "input" / "duration-analysis"
    output_dir = project_root / "output"
    input_dir.mkdir(parents=True, exist_ok=True)
    output_dir.mkdir(exist_ok=True)

    if args.input:
        csv_path = args.input
    else:
        candidates = list(input_dir.glob("*.csv"))
        if not candidates:
            print(f"Place your CSV file in: {input_dir} or use --input <path>")
            return
        csv_path = max(candidates, key=lambda p: p.stat().st_mtime)

    if not csv_path.exists():
        print(f"File not found: {csv_path}")
        return

    df = load_csv(csv_path)

    # Remove duplicate courses, but leave Gap/Makeup and RTS/SOJT rows (they can have duplicates)
    is_gap_stage = df["stage"].fillna("").str.lower().str.contains("gap|makeup", regex=True)
    is_rts_sojt = df["stage"].fillna("").str.lower().str.contains("rts/sojt", regex=False)
    is_exclude_from_dedup = is_gap_stage | is_rts_sojt
    df_to_dedup = df[~is_exclude_from_dedup].copy()
    df_to_keep = df[is_exclude_from_dedup].copy()
    df_to_dedup = df_to_dedup.sort_values(by=["job_code", "course_number", "duration"], ascending=[True, True, False])
    df_to_dedup = df_to_dedup.drop_duplicates(subset=["job_code", "course_number"], keep="first")
    df = pd.concat([df_to_dedup, df_to_keep], ignore_index=True)

    output_path = args.output if args.output else output_dir / "duration-analysis.csv"
    output_path.parent.mkdir(parents=True, exist_ok=True)
    df.to_csv(output_path, index=False)
    
    # sum duration by job code
    df["duration"]=pd.to_numeric(df["duration"], errors="coerce")
    totals = df.groupby("job_code")["duration"].sum().reset_index()
    totals.columns = ["job_code","total_duration"]

    #calculate the scheduled duration for each job code
    
    #Ensure course_date_week is numeric
    df["course_date_week"] = pd.to_numeric(df["course_date_week"], errors="coerce")

    #Max course_date_week per job code
    max_week = df.groupby("job_code")["course_date_week"].max()

    # Merge into totals dataframe
    totals["scheduled_duration"] = totals["job_code"].map(max_week) * 40

    # Split total_duration into Training vs Gap by stage
    is_gap = df["stage"].fillna("").str.lower().str.contains("gap|makeup", regex=True)
    training = df[~is_gap].groupby("job_code")["duration"].sum()
    gap = df[is_gap].groupby("job_code")["duration"].sum()
    totals["training"] = totals["job_code"].map(training).fillna(0)
    totals["gap"] = totals["job_code"].map(gap).fillna(0)

    # Prepare stacked values
    totals["unused"] = (totals["scheduled_duration"] - totals["total_duration"]).clip(lower=0)
    # Sort by scheduled_duration
    totals = totals.sort_values("scheduled_duration", ascending=True)
    job_codes = totals["job_code"].tolist()
    chart_title = "Scheduled vs Total Duration by Job Code"
    sns.set_theme(style="whitegrid")
    fig, ax = plt.subplots(figsize=(12, max(6, len(job_codes) * 0.3)))
    # Stack: Training (left), Gap (middle), Unused (right)
    ax.barh(job_codes, totals["training"].values, label="Training", color="#0039A6")
    ax.barh(job_codes, totals["gap"].values, left=totals["training"].values, label="Gap", color="#FF6B35")
    ax.barh(job_codes, totals["unused"].values, left=(totals["training"] + totals["gap"]).values, label="Unused", color="#C1D7FF")
    ax.set_xlabel("Duration (hours)")
    ax.set_ylabel("Job Code")
    ax.set_title(chart_title)
    ax.legend(bbox_to_anchor=(1.02, 1), loc="upper left")
    plt.tight_layout()
    plt.show()

    # Export chart data to CSV (filename from figure title)
    safe_filename = chart_title.replace(" ", "_").replace("/", "-").replace(":", "-")
    chart_data_path = output_dir / f"{safe_filename}.csv"
    totals.to_csv(chart_data_path, index=False)
    print(f"Chart data exported to {chart_data_path}")

    # print summary of output file
    print(totals)
    print(f"Exported {len(df)} rows to {output_path}")
    
    for col in df.columns:
        print(col)
    

if __name__ == "__main__":
    main()