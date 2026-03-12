"""
FTC Job Overlap Heat Map
Loads schedule CSV, computes shared course counts between job codes,
and renders a job-vs-job heat map.
"""
import argparse
from datetime import datetime
from pathlib import Path

import matplotlib.pyplot as plt
import numpy as np
import pandas as pd
import seaborn as sns


def load_latest_schedule(output_dir: Path) -> Path | None:
    """Find most recent *_schedule*.csv in output dir (excludes Scheduled_vs_Total_Duration, etc)."""
    files = list(output_dir.glob("*_schedule*.csv"))
    if not files:
        return None
    return max(files, key=lambda p: p.stat().st_mtime)


def _get_job_courses(df: pd.DataFrame) -> tuple[dict[str, set[str]], list[str]]:
    """Build job -> set of course_numbers. Returns (job_courses, sorted jobs)."""
    job_courses: dict[str, set[str]] = {}
    for _, row in df.iterrows():
        job = str(row["job_code"]).strip()
        course = str(row["course_number"]).strip()
        if not job or not course or course.upper() in ("N/A", "RTS/SOJT"):
            continue
        if job not in job_courses:
            job_courses[job] = set()
        job_courses[job].add(course)
    return job_courses, sorted(job_courses.keys())


def build_overlap_matrix(df: pd.DataFrame) -> tuple[pd.DataFrame, list[str]]:
    """
    Build NxN matrix of shared course counts between job codes.
    Returns (matrix, ordered list of job codes).
    """
    job_courses, jobs = _get_job_courses(df)
    matrix = pd.DataFrame(0.0, index=jobs, columns=jobs)
    for j1 in jobs:
        for j2 in jobs:
            matrix.loc[j1, j2] = len(job_courses[j1] & job_courses[j2])
    return matrix, jobs


def build_overlap_pct_matrix(df: pd.DataFrame) -> tuple[pd.DataFrame, list[str]]:
    """
    Build NxN matrix of overlap as % of total unique courses (shared / union * 100).
    Returns (matrix, ordered list of job codes).
    """
    job_courses, jobs = _get_job_courses(df)
    matrix = pd.DataFrame(0.0, index=jobs, columns=jobs)
    for j1 in jobs:
        for j2 in jobs:
            shared = len(job_courses[j1] & job_courses[j2])
            union = len(job_courses[j1] | job_courses[j2])
            pct = (shared / union * 100) if union > 0 else 0.0
            matrix.loc[j1, j2] = pct
    return matrix, jobs


def plot_course_time_slot(
    df: pd.DataFrame,
    output_dir: Path,
    no_show: bool,
    timestamp: str,
    top_n: int = 40,
) -> None:
    """Stacked horizontal bar: course vs preferred time slot (1, 2, 3)."""
    if "course_time_slot" not in df.columns:
        print("Skipping course_time_slot: column not found")
        return

    mask = (
        df["course_number"].notna()
        & (df["course_number"].astype(str).str.upper() != "N/A")
        & (df["course_number"].astype(str).str.upper() != "RTS/SOJT")
    )
    slot_vals = pd.to_numeric(df["course_time_slot"], errors="coerce")
    valid_slot = (slot_vals >= 1) & (slot_vals <= 3)
    sub = df.loc[mask & valid_slot, ["course_number", "course_time_slot"]].copy()
    sub["course_number"] = sub["course_number"].astype(str).str.strip()
    sub["course_time_slot"] = sub["course_time_slot"].astype(int)

    if sub.empty:
        print("No valid course_time_slot data")
        return

    pivot = sub.groupby(["course_number", "course_time_slot"]).size().unstack(fill_value=0)
    pivot = pivot.reindex(columns=[1, 2, 3], fill_value=0)
    pivot["_total"] = pivot.sum(axis=1)
    pivot = pivot.sort_values("_total", ascending=True).drop(columns=["_total"])
    pivot = pivot.tail(top_n)

    fig, ax = plt.subplots(figsize=(10, max(6, len(pivot) * 0.25)))
    pivot.plot.barh(
        ax=ax,
        stacked=True,
        color=["#2ecc71", "#3498db", "#e74c3c"],
        legend=True,
    )
    ax.set_xlabel("Count")
    ax.set_ylabel("Course")
    ax.set_title("Course vs Preferred Time Slot (1=first, 2=second, 3=third)")
    ax.legend(title="Slot", labels=["1 (first)", "2 (second)", "3 (third)"])
    plt.tight_layout()

    out_path = output_dir / f"course_time_slot_{timestamp}.png"
    fig.savefig(out_path, dpi=150, bbox_inches="tight")
    print(f"Course time slot chart saved to {out_path}")
    if no_show:
        plt.close()
    else:
        plt.show()


def plot_course_daily_scheduled(
    df: pd.DataFrame,
    output_dir: Path,
    no_show: bool,
    timestamp: str,
    top_n: int = 40,
) -> None:
    """Stacked horizontal bar: course vs daily_courses_scheduled (1, 2, 3)."""
    if "daily_courses_scheduled" not in df.columns:
        print("Skipping daily_courses_scheduled: column not found")
        return

    mask = (
        df["course_number"].notna()
        & (df["course_number"].astype(str).str.upper() != "N/A")
        & (df["course_number"].astype(str).str.upper() != "RTS/SOJT")
    )
    dcs_vals = pd.to_numeric(df["daily_courses_scheduled"], errors="coerce")
    valid_dcs = (dcs_vals >= 1) & (dcs_vals <= 3)
    sub = df.loc[mask & valid_dcs, ["course_number", "daily_courses_scheduled"]].copy()
    sub["course_number"] = sub["course_number"].astype(str).str.strip()
    sub["daily_courses_scheduled"] = sub["daily_courses_scheduled"].astype(int)

    if sub.empty:
        print("No valid daily_courses_scheduled data")
        return

    pivot = sub.groupby(["course_number", "daily_courses_scheduled"]).size().unstack(fill_value=0)
    pivot = pivot.reindex(columns=[1, 2, 3], fill_value=0)
    pivot["_total"] = pivot.sum(axis=1)
    pivot = pivot.sort_values("_total", ascending=True).drop(columns=["_total"])
    pivot = pivot.tail(top_n)

    pivot.columns = ["1 (alone)", "2 (with 1 other)", "3 (with 2 others)"]

    fig, ax = plt.subplots(figsize=(10, max(6, len(pivot) * 0.25)))
    pivot.plot.barh(
        ax=ax,
        stacked=True,
        color=["#95a5a6", "#f39c12", "#9b59b6"],
        legend=True,
    )
    ax.set_xlabel("Count")
    ax.set_ylabel("Course")
    ax.set_title("Course vs Daily Courses Scheduled (alone vs with others)")
    plt.tight_layout()

    out_path = output_dir / f"course_daily_scheduled_{timestamp}.png"
    fig.savefig(out_path, dpi=150, bbox_inches="tight")
    print(f"Course daily scheduled chart saved to {out_path}")
    if no_show:
        plt.close()
    else:
        plt.show()


def main():
    parser = argparse.ArgumentParser(description="FTC Schedule Visualizations")
    parser.add_argument(
        "--input",
        type=Path,
        default=None,
        help="Input CSV (default: most recent *_schedule*.csv in output/)",
    )
    parser.add_argument(
        "--no-show",
        action="store_true",
        help="Skip plt.show() (for headless/scripted use)",
    )
    parser.add_argument(
        "--time-slot",
        action="store_true",
        help="Plot course vs time slot (stacked bars)",
    )
    parser.add_argument(
        "--daily-scheduled",
        action="store_true",
        help="Plot course vs daily_courses_scheduled (stacked bars)",
    )
    parser.add_argument(
        "--overlap-pct",
        action="store_true",
        help="Plot job overlap as percentage of total unique courses",
    )
    parser.add_argument(
        "--all",
        action="store_true",
        help="Run all: job overlap count + overlap %% + time slot + daily scheduled",
    )
    parser.add_argument(
        "--top",
        type=int,
        default=40,
        help="Top N courses for time-slot and daily-scheduled charts (default: 40)",
    )
    args = parser.parse_args()

    project_root = Path(__file__).resolve().parent
    output_dir = project_root / "output"
    output_dir.mkdir(exist_ok=True)

    if args.input:
        csv_path = args.input
    else:
        csv_path = load_latest_schedule(output_dir)

    if not csv_path or not csv_path.exists():
        print(f"No schedule CSV found. Place one in {output_dir} or use --input <path>")
        return

    df = pd.read_csv(csv_path)
    if "job_code" not in df.columns or "course_number" not in df.columns:
        print("CSV must have job_code and course_number columns")
        return

    timestamp = datetime.now().strftime("%Y%m%d_%H%M%S")
    run_job_overlap = (
        not args.time_slot and not args.daily_scheduled and not args.overlap_pct
    ) or args.all
    run_overlap_pct = args.overlap_pct or args.all
    run_time_slot = args.time_slot or args.all
    run_daily_scheduled = args.daily_scheduled or args.all

    if run_job_overlap:
        matrix, jobs = build_overlap_matrix(df)
        if jobs:
            # Mask upper triangle and diagonal (show only lower triangle, exclude self-overlap)
            mask = np.triu(np.ones_like(matrix.values, dtype=bool), k=0)
            matrix_display = matrix.where(~mask)
            # Blank labels for fully-masked row/column (01308 row, QA column)
            xticklabels = ["" if j == "QA" else j for j in jobs]
            yticklabels = ["" if j == "01308" else j for j in jobs]
            fig, ax = plt.subplots(figsize=(14, 12))
            sns.heatmap(
                matrix_display,
                annot=True,
                fmt=".0f",
                cmap="YlOrRd",
                vmin=0,
                vmax=float(matrix_display.max().max()),
                xticklabels=xticklabels,
                yticklabels=yticklabels,
                ax=ax,
                annot_kws={"fontsize": 12},
                cbar_kws={"label": "Shared courses", "shrink": 0.8},
            )
            ax.set_title("Job Code Overlap: Shared Course Counts", fontsize=16)
            ax.tick_params(axis="both", labelsize=11)
            plt.xticks(rotation=45, ha="right")
            plt.yticks(rotation=0)
            plt.tight_layout()
            out_path = output_dir / f"job_overlap_heatmap_{timestamp}.png"
            fig.savefig(out_path, dpi=150, bbox_inches="tight")
            matrix.to_csv(output_dir / f"job_overlap_heatmap_{timestamp}.csv", index=True)
            print(f"Job overlap heat map saved to {out_path}")
            if args.no_show:
                plt.close()
            else:
                plt.show()
        else:
            print("No valid job/course data found for overlap")

    if run_overlap_pct:
        matrix_pct, jobs = build_overlap_pct_matrix(df)
        if jobs:
            mask = np.triu(np.ones_like(matrix_pct.values, dtype=bool), k=0)
            matrix_pct_display = matrix_pct.where(~mask)
            xticklabels = ["" if j == "QA" else j for j in jobs]
            yticklabels = ["" if j == "01308" else j for j in jobs]
            fig, ax = plt.subplots(figsize=(14, 12))
            sns.heatmap(
                matrix_pct_display,
                annot=True,
                fmt=".0f",
                cmap="YlGnBu",
                vmin=0,
                vmax=100,
                xticklabels=xticklabels,
                yticklabels=yticklabels,
                ax=ax,
                annot_kws={"fontsize": 12},
                cbar_kws={"label": "Overlap (%)", "shrink": 0.8},
            )
            ax.set_title("Job Code Overlap: Shared Courses (% of Total Unique)", fontsize=16)
            ax.tick_params(axis="both", labelsize=11)
            plt.xticks(rotation=45, ha="right")
            plt.yticks(rotation=0)
            plt.tight_layout()
            out_path = output_dir / f"job_overlap_pct_heatmap_{timestamp}.png"
            fig.savefig(out_path, dpi=150, bbox_inches="tight")
            matrix_pct.to_csv(output_dir / f"job_overlap_pct_heatmap_{timestamp}.csv", index=True)
            print(f"Job overlap % heat map saved to {out_path}")
            if args.no_show:
                plt.close()
            else:
                plt.show()
        else:
            print("No valid job/course data found for overlap %")

    if run_time_slot:
        plot_course_time_slot(df, output_dir, args.no_show, timestamp, args.top)
    if run_daily_scheduled:
        plot_course_daily_scheduled(df, output_dir, args.no_show, timestamp, args.top)


if __name__ == "__main__":
    main()
