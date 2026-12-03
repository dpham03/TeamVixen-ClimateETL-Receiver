import sys
from pathlib import Path
import pandas as pd

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "src"))

from refresh_storms import transform_storms, COLUMNS

# Create sample NOAA records
df = pd.DataFrame(index=range(6), columns=COLUMNS)

df["STATE"] = "TEXAS"
df["STATE_FIPS"] = 48
df["CZ_TYPE"] = "C"
df["CZ_FIPS"] = 1
df["CZ_TIMEZONE"] = "CST-6"
df["BEGIN_DATE_TIME"] = "01-Jan-20 12:00:00"
df["END_DATE_TIME"] = "01-Jan-20 13:00:00"

df["DAMAGE_PROPERTY"] = ["25K", "1.5M", "2B", "125", "0", ""]
df["BEGIN_LAT"] = [30, 95, -95, 90, -90, 0]
df["BEGIN_LON"] = [-97, 185, -185, 180, -180, 0]

# Run the builders' actual transformation
result = transform_storms(df)

# Check monetary damage
assert result["damage_property_usd"].iloc[:5].tolist() == [
    25000, 1500000, 2000000000, 125, 0
]
assert pd.isna(result["damage_property_usd"].iloc[5])
print("Damage conversion: PASS")

# Check invalid coordinates
assert result["begin_lat"].iloc[1:3].isna().all()
assert result["begin_lon"].iloc[1:3].isna().all()
assert result["begin_lat"].iloc[0] == 30
assert result["begin_lon"].iloc[0] == -97
print("Coordinate validation: PASS")

# Check county FIPS
assert (result["county_fips"] == "48001").all()
print("County FIPS conversion: PASS")