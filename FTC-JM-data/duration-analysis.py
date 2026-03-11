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

    # remove duplicate courses from consideration for duration analysis since durations are for the entire course not each day
    df = df.sort_values(by=["job_code","course_number","duration"],ascending=[True,True,False])
    df = df.drop_duplicates(subset=["job_code","course_number"],keep="first")
    df = df.reset_index(drop=True)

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

    #Merge into totals dataframe
    totals["scheduled_duration"] = totals["job_code"].map(max_week)*40

    # plot duration by job code
    # Prepare stacked values
    totals["used"] = totals["total_duration"]
    totals["unused"] = (totals["scheduled_duration"] - totals["total_duration"]).clip(lower=0)
    # Sort by scheduled_duration
    totals = totals.sort_values("scheduled_duration", ascending=True)
    job_codes = totals["job_code"].tolist()
    chart_title = "Scheduled vs Total Duration by Job Code"
    sns.set_theme(style="whitegrid")
    fig, ax = plt.subplots(figsize=(12, max(6, len(job_codes) * 0.3)))
    # Stack: used first (left), then unused
    ax.barh(job_codes, totals["used"].values, label="Used (training)", color="#0039A6")
    ax.barh(job_codes, totals["unused"].values, left=totals["used"].values, label="Unused", color="#C1D7FF")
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


if __name__ == "__main__":
    main()