import pandas as pd 
from pathlib import Path 

# Get the directory of the input roster
script_dir = Path(__file__).resolve().parent
input_dir = script_dir /"input-roster"

# Set date range for schedule
start_date = pd.to_datetime("2026-03-16")
end_date = pd.to_datetime("2026-03-27")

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

# Add a column for student status (hold, assigned, pending, web-based) ####need to clean data to make lower case here

import numpy as np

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

# Designate columns for schedule dataframe
cols_for_schedule = ["course_number","class","date", "start_time", "room_number", "bems", "job_code","number_students", "shift","student_status"]

#If you need to troubleshoot the output
# Designate columns for schedule dataframe
#cols_for_schedule = ["course_number","class","date", "start_time", "room_number", "bems", "job_code","number_students", "shift","flag_course_number","student_status","is_on_hold","is_web_based","is_fully_scheduled","is_partially_scheduled"]


# Create df for course schedule (one row per course, time, room, bems_id)
df_schedule = df_filtered[cols_for_schedule].copy()

# Write to a CSV sheet
start_str = start_date.strftime("%Y%m%d")
end_str = end_date.strftime("%Y%m%d")
output_path = script_dir / "output-schedule" / f"schedule_{start_str}_{end_str}.csv"
df_schedule.to_csv(output_path, index=False)