import pandas as pd 
from pathlib import Path

inuput_folder = Path("original-content")
output_folder = Path("csv-files")

output_folder.mkdir(parents=True, exist_ok=True)

for file in inuput_folder.glob("*.txt"):
    df = pd.read_csv(file, sep=",")

    output_file = output_folder / (file.stem + ".csv")
    df.to_csv(output_file, index=False)

print("All files converted successfully!")