import pandas as pd 
import numpy as np
from pathlib import Path 
from datetime import datetime, time, timedelta

# Get the directory of the input roster
script_dir = Path(__file__).resolve().parent
input_dir = script_dir /"input-roster"

# Set date range for schedule
start_date = pd.to_datetime("2026-03-16")
end_date = pd.to_datetime("2026-03-27")

# Set shift time bounds
shift1_start = pd.to_datetime("06:00:00")
shift1_end = pd.to_datetime("14:30:00") #some courses go to 14:30, so allowing for some schedule padding
shift2_start = pd.to_datetime("14:00:00")
shift2_end = pd.to_datetime("22:30:00")

# Extract time component for bounds comparison (start/end from Excel are time-only).
shift1_start = shift1_start.time()
shift1_end = shift1_end.time()
shift2_start = shift2_start.time()
shift2_end = shift2_end.time()


def _is_time_outside_shift_bounds(t, shift):
    """Return True if time t is before the shift start or after the shift end.
    'Outside bounds' means the time does not fall within the expected shift window.
    Handles shift as int/float (e.g., 1.0, 2.0); defaults to shift 1 if missing/invalid."""
    if pd.isna(t):
        return False
    # Normalize to time if we got a datetime or string.
    if hasattr(t, "time"):
        t = t.time() if hasattr(t, "hour") else t
    elif isinstance(t, str):
        try:
            t = datetime.strptime(t.split(".")[0], "%H:%M:%S").time()
        except ValueError:
            return False
    shift_int = 1 if pd.isna(shift) or int(shift) not in (1, 2) else int(shift)
    start = shift1_start if shift_int == 1 else shift2_start
    end = shift1_end if shift_int == 1 else shift2_end
    return t < start or t > end


def _apply_am_pm_correction(t):
    """Apply ±12 hour correction to fix AM/PM mix-up.
    If time < 12:00:00: add 12 hours (e.g., 06:00 → 18:00, treat as PM).
    If time >= 12:00:00: subtract 12 hours (e.g., 22:00 → 10:00, treat as AM).
    Uses a reference date to handle overflow correctly."""
    if pd.isna(t):
        return t
    if hasattr(t, "time") and hasattr(t, "hour"):
        t = t.time()
    elif isinstance(t, str):
        try:
            t = datetime.strptime(t.split(".")[0], "%H:%M:%S").time()
        except ValueError:
            return t
    ref = datetime(2000, 1, 1)
    dt = datetime.combine(ref, t)
    noon = time(12, 0, 0)
    if t < noon:
        new_dt = dt + timedelta(hours=12)
    else:
        new_dt = dt - timedelta(hours=12)
    return new_dt.time()


# Load excel files into pandas dataframe
df1 = pd.read_excel(input_dir / "1_STUDENT_SCHEDULE_2025_1st.xlsx", sheet_name=0, skiprows=2)
df2 = pd.read_excel(input_dir / "1_STUDENT_SCHEDULE_2025_2nd.xlsx", sheet_name=0, skiprows=2)

# Normalize df2 columns to match df1 before concat
rename_map = {
    "PRGM": "Program",
    "Start Group": "Original Group",
    "Start Time:": "Start Time",
    "End Time:": "End Time",
}
df2 = df2.rename(columns=rename_map)

# Combine df1 and df2
df = pd.concat([df1, df2], ignore_index=True)
df.head(5)

#Clean df headers (replace spaces with underscores and make lowercase)
df.columns = df.columns.str.strip().str.lower().str.replace(" ", "_")

# Clean df BEMS id to an integer
df["bems"] = pd.to_numeric(df["bems"], errors="coerce").astype("Int64")

# Clean df "class" column to make lower case and remove leading spaces
df["class"] = df["class"].str.strip().str.lower()

# Show preview of the concatenated dataframe
print(df.head(5))

#Extract the prefix from original_group column
df["original_group_prefix"] = df["original_group"].str.split("-").str[0]

#job_code mapping
job_code_mapping = {
    "300":"30005",
    "301":"30104",
    "302":"30204",
    "303":"30304",
    "306":"30605",
    "316":"31606",
    "341":"34107",
    "548":"54808",
    "583":"58303",
    "591":"59106",
    "911":"91104",
    "013":"01308",
    "039":"03905",
    "971":"97110_AMT",
    "971QA":"97110_AMTI_QA",
    "C34":"C3406",
    "C36":"C3606",
    "590QA":"QA",
    "590":"QA",
    "514QA":"QA",
    "514":"QA",
    "518QA":"QA",
    "518":"QA",
    "520QA":"QA",
    "520":"QA",
    "QA":"QA"
    }

# Map to job_code for df_schedule
df["job_code"] = df["original_group_prefix"].map(job_code_mapping)
print(df["job_code"].head(5))

# Filter by date range
df["date"] = pd.to_datetime(df["date"],errors="coerce")
df_filtered = df[(df["date"] >= start_date) & (df["date"] <= end_date)].copy()
#print(df_filtered["date"].head(5))

# Flag rows without a course number instead of removing them
df_filtered["flag_course_number"] = (
    df_filtered["course_number"].isna()
    | (df_filtered["course_number"].astype(str).str.strip() == "")
    | (df_filtered["course_number"].astype(str).str.upper() == "N/A")
).astype(int)


# Drop rows with missing dates
df_filtered = df_filtered.dropna(subset=["date"])

# Add a column for whether a course is fully scheduled (room, date, time, course number assigned)
df_filtered["is_fully_scheduled"] = (df_filtered["course_number"].notna() & df_filtered["date"].notna() & df_filtered["room_number"].notna() & df_filtered["start_time"].notna() & df_filtered["bems"].notna()
).astype(int)

# Add a column for whether a course is partially scheduled (no room assignment)
df_filtered["is_partially_scheduled"] = (df_filtered["course_number"].notna() & df_filtered["date"].notna() & df_filtered["room_number"].isna() & df_filtered["start_time"].notna() & df_filtered["bems"].notna()
).astype(int)

# Add a column for is_on_hold (Class = "See manager for update", "see break room for assignment" etc.)
df_filtered["is_on_hold"] = df_filtered["class"].str.contains("see manager|see | see break room|special").astype(int)

# Add a column for is_web_based (Class = "web" or "wb")
df_filtered["is_web_based"] = df_filtered["class"].str.contains("web|wb").astype(int)

# Priority: on_hold > web_based > assigned (fully) > pending (partial) > unknown
conditions = [
    df_filtered["is_on_hold"] == 1,
    df_filtered["is_web_based"] == 1,
    df_filtered["is_fully_scheduled"] == 1,
    df_filtered["is_partially_scheduled"] == 1,
    df_filtered["class"].str.contains("do not schedule",na=False)
    ]
choices = [
    "on_hold",
    "web_based",
    "assigned",
    "pending",
    "do not schedule"
]
df_filtered["student_status"] = np.select(
    conditions,
    choices,
    default="not assigned",
)
print(df_filtered["student_status"].head(5))


# Calculate scheduled efficiency (avg number of hours in class per student)


# Add a column that compares capacity to room capacity

# Add a column for the number of students assigned to each course iteration

# Count unique BEMS IDs per course (same date, room, time, course_number)
df_filtered["_start_time_str"] = df_filtered["start_time"].astype(str)

df_filtered["number_students"] = df_filtered.groupby(
    ["course_number", "date", "_start_time_str"]
)["bems"].transform("nunique")

# Calculate the duration of each course
# Python's datetime.time doesn't support subtraction, so we combine date + time into full datetimes.
# Step 1: Build start datetime by concatenating date (e.g. "2026-03-16") + " " + time (e.g. "09:00:00").
df_filtered["_start_dt"] = pd.to_datetime(
    df_filtered["date"].astype(str) + " " + df_filtered["start_time"].astype(str),
    errors="coerce",
)
# Step 2: Build end datetime the same way.
df_filtered["_end_dt"] = pd.to_datetime(
    df_filtered["date"].astype(str) + " " + df_filtered["end_time"].astype(str),
    errors="coerce",
)
# Step 3: Subtract start from end to get duration as a timedelta (e.g. 2 hours 30 minutes).
df_filtered["duration"] = df_filtered["_end_dt"] - df_filtered["_start_dt"]

# Step 4: Convert duration to hours for the 8.5-hour check. Duration > 8.5 often indicates AM/PM mix-up in source data.
df_filtered["duration_hours"] = df_filtered["duration"].dt.total_seconds() / 3600
bad_mask = df_filtered["duration_hours"] > 8.5

# Step 5: For rows with duration > 8.5, check if start or end time is outside shift bounds. If so, apply ±12 hour correction.
# "Outside bounds" = time is before shift start or after shift end (e.g., 22:00 in shift 1, or 06:00 in shift 2).
# Add 12 if time < noon (treat as PM); subtract 12 if time >= noon (treat as AM). Then recalculate duration.
for idx in df_filtered.index[bad_mask]:
    row = df_filtered.loc[idx]
    shift_val = row.get("shift", 1)
    start_t = row["start_time"]
    end_t = row["end_time"]
    corrected_start = start_t
    corrected_end = end_t
    # Check start_time: if outside shift bounds, apply AM/PM correction.
    if _is_time_outside_shift_bounds(start_t, shift_val):
        corrected_start = _apply_am_pm_correction(start_t)
    # Check end_time: if outside shift bounds, apply AM/PM correction.
    if _is_time_outside_shift_bounds(end_t, shift_val):
        corrected_end = _apply_am_pm_correction(end_t)
    # Only update if we applied a correction (values changed).
    if corrected_start != start_t or corrected_end != end_t:
        df_filtered.at[idx, "start_time"] = corrected_start
        df_filtered.at[idx, "end_time"] = corrected_end
        # Rebuild datetimes and recalculate duration for this row.
        d = row["date"]
        df_filtered.at[idx, "_start_dt"] = pd.to_datetime(
            str(d)[:10] + " " + str(corrected_start).split(".")[0],
            errors="coerce",
        )
        df_filtered.at[idx, "_end_dt"] = pd.to_datetime(
            str(d)[:10] + " " + str(corrected_end).split(".")[0],
            errors="coerce",
        )
        new_dur = df_filtered.at[idx, "_end_dt"] - df_filtered.at[idx, "_start_dt"]
        df_filtered.at[idx, "duration"] = new_dur
        df_filtered.at[idx, "duration_hours"] = new_dur.total_seconds() / 3600

# Step 6: Drop the temporary datetime columns; we only need the duration result.
df_filtered = df_filtered.drop(columns=["_start_dt", "_end_dt"])

# Step 7: Replace timedelta duration with float hours for clearer display. Keep "duration" as the hours column.
df_filtered["duration"] = df_filtered["duration_hours"]
df_filtered = df_filtered.drop(columns=["duration_hours"])

# Step 7b: Force duration 8.5 hours to 8.0 hours (standardize full-shift courses).
df_filtered.loc[df_filtered["duration"] == 8.5, "duration"] = 8.0

# Step 8: Flag rows that still have duration > 8.5 hours after correction (or were not corrected).
df_filtered["flag_badTime"] = (df_filtered["duration"] > 8.5).astype(int)

print(df_filtered["duration"].head(5))

# Designate columns for schedule dataframe (includes flag_badTime and duration in hours).
cols_for_schedule = [
    "course_number", "class", "date", "start_time", "end_time", "duration",
    "room_number", "bems", "job_code", "number_students", "shift", "student_status",
]

#If you need to troubleshoot the output
# Designate columns for schedule dataframe
#cols_for_schedule = ["course_number","class","date", "start_time", "room_number", "bems", "job_code","number_students", "shift","flag_course_number","student_status","is_on_hold","is_web_based","is_fully_scheduled","is_partially_scheduled","flag_badTime"]


# Create df for course schedule (one row per course, time, room, bems_id)
df_schedule = df_filtered[cols_for_schedule].copy()

# %% Section 1b: Write two week view of schedule to a CSV sheet
start_str = start_date.strftime("%Y%m%d")
end_str = end_date.strftime("%Y%m%d")
output_path = script_dir / "output-schedule" / f"schedule_{start_str}_{end_str}.csv"
df_schedule.to_csv(output_path, index=False)

# %% Section 2: Calculate scheduled efficiency (avg number of hours in class per student)

# Create a new dataframe for student efficiency that is build from the the unique BEMS IDs in the schedule dataframe
df_student_efficiency = pd.DataFrame(df_schedule["bems"].unique(), columns=["bems"])

# --- Duration totals per BEMS ---
# Each student (BEMS) gets their own sum. Use groupby("bems") so we sum per student, not the global total.

# Group 1: duration_Assigned
# Total hours per BEMS where student_status is "assigned" or "pending" (in-person courses).
# Filter schedule -> groupby bems -> sum duration -> merge into df_student_efficiency.
assigned = (
    df_schedule[df_schedule["student_status"].isin(["assigned", "pending"])]
    .groupby("bems")["duration"]
    .sum()
    .reset_index()
)
assigned = assigned.rename(columns={"duration": "duration_Assigned"})
df_student_efficiency = df_student_efficiency.merge(assigned, on="bems", how="left")
df_student_efficiency["duration_Assigned"] = df_student_efficiency["duration_Assigned"].fillna(0)

# Group 2: duration_Web
# Total hours per BEMS where student_status is "web_based" (online courses).
# Filter schedule -> groupby bems -> sum duration -> merge into df_student_efficiency.
web = (
    df_schedule[df_schedule["student_status"] == "web_based"]
    .groupby("bems")["duration"]
    .sum()
    .reset_index()
)
web = web.rename(columns={"duration": "duration_Web"})
df_student_efficiency = df_student_efficiency.merge(web, on="bems", how="left")
df_student_efficiency["duration_Web"] = df_student_efficiency["duration_Web"].fillna(0)

# Group 3: duration_Training - sum of assigned + web (all training hours per student).
df_student_efficiency["duration_Training"] = (
    df_student_efficiency["duration_Assigned"] + df_student_efficiency["duration_Web"]
)

# Group 4: duration_notAssigned - total hours per BEMS where student_status is "not assigned", "on_hold", or "do not schedule".
not_assigned = (
    df_schedule[
        df_schedule["student_status"].isin(["not assigned", "on_hold", "do not schedule"])
    ]
    .groupby("bems")["duration"]
    .sum()
    .reset_index()
)
not_assigned = not_assigned.rename(columns={"duration": "duration_notAssigned"})
df_student_efficiency = df_student_efficiency.merge(not_assigned, on="bems", how="left")
df_student_efficiency["duration_notAssigned"] = df_student_efficiency["duration_notAssigned"].fillna(0)


# --- Days and duration_Possible ---
# Group 5: Count unique days each BEMS appears (one per day, even if multiple courses that day). Then duration_Possible = days * 8.
days_per_bems = df_schedule.groupby("bems")["date"].nunique().reset_index()
days_per_bems = days_per_bems.rename(columns={"date": "days"})
print(days_per_bems.head(5))

# Merge into df_student_efficiency
df_student_efficiency = df_student_efficiency.merge(days_per_bems, on="bems", how="left")

# Then calculate duration_Possible (8 hours per day)
df_student_efficiency["duration_Possible"] = df_student_efficiency["days"] * 8

# --- Efficiency metrics ---
# Group 6: student_efficiency = duration_Assigned / duration_Possible (0–1 scale; % of possible hours used).
df_student_efficiency["student_efficiency"] = df_student_efficiency["duration_Assigned"] / df_student_efficiency["duration_Possible"]
df_student_efficiency["student_efficiency"] = df_student_efficiency["student_efficiency"].round(4)

# Calculate the total schedule efficiency (duration_Assigned / duration_Possible) and print
total_scheduleEfficiency = df_student_efficiency["duration_Assigned"].sum() / df_student_efficiency["duration_Possible"].sum()
total_scheduleEfficiency = total_scheduleEfficiency.round(4)
print(df_student_efficiency.head(5)[["bems","duration_Assigned","duration_Possible","student_efficiency"]])

#schedule_Web = 

#schedule_Training = 

print(f"Total schedule efficiency: {total_scheduleEfficiency}")