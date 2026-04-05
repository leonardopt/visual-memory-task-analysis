"""
Anonymise raw data for public release.

Code kept for transparency, but it cannot be run without the original raw data, which is not included in this repo.

Replaces prolific_participant_id, worker_id, and jatos_id with a single
sequential participant_id (1–N), randomly shuffled so order carries no info.
The mapping is saved locally (not committed) for internal reference.
"""

import csv
import random
from pathlib import Path

INPUT = Path("YOUR_NON_ANONYMISED_DATA.csv") # update this with the raw data
OUTPUT = Path("../data/responses.csv")
MAPPING = Path("../data/participant_id_mapping.csv")  # keep local, never commit

random.seed(42)

# build mapping from prolific_participant_id -> sequential participant_id
with open(INPUT, newline="") as f:
    reader = csv.DictReader(f)
    prolific_ids = sorted({row["prolific_participant_id"] for row in reader})

random.shuffle(prolific_ids)
id_map = {pid: i + 1 for i, pid in enumerate(prolific_ids)}

# now we can write the anonymised data, replacing PII columns with participant_id
PII_COLS = {"prolific_participant_id", "worker_id", "jatos_id"}

with open(INPUT, newline="") as f_in, open(OUTPUT, "w", newline="") as f_out:
    reader = csv.DictReader(f_in)
    new_fields = ["participant_id"] + [c for c in reader.fieldnames if c not in PII_COLS]
    writer = csv.DictWriter(f_out, fieldnames=new_fields)
    writer.writeheader()
    for row in reader:
        new_row = {k: v for k, v in row.items() if k not in PII_COLS}
        new_row["participant_id"] = id_map[row["prolific_participant_id"]]
        writer.writerow(new_row)

# save the mapping for internal reference, but do NOT commit this file to version control
with open(MAPPING, "w", newline="") as f:
    writer = csv.writer(f)
    writer.writerow(["prolific_participant_id", "participant_id"])
    for pid, anon_id in sorted(id_map.items(), key=lambda x: x[1]):
        writer.writerow([pid, anon_id])

print(f"Done. {len(id_map)} participants anonymised -> {OUTPUT}")
print(f"Mapping saved to {MAPPING} (do NOT commit this file)")
