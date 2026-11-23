import csv

ROWS = [
 ("Poverty rate", "30.6%", "2024 (ACS 5-year)", "City of Cleveland", "Center for Community Solutions 2026", "verified"),
 ("Poverty rate", "34.5%", "2023-24", "City of Detroit", "Axios Detroit 2025", "verified; different Census release from the Cleveland figure, not directly comparable"),
 ("Manufacturing employment", "212,080", "Jan 1990", "Cleveland-Elyria MSA", "FRED CLEV439MFG (BLS), seasonally adjusted", "verified"),
 ("Manufacturing employment", "197,360", "Jan 2000", "Cleveland-Elyria MSA", "FRED CLEV439MFG (BLS), seasonally adjusted", "verified"),
 ("Manufacturing employment", "115,230", "Jan 2010", "Cleveland-Elyria MSA", "FRED CLEV439MFG (BLS), seasonally adjusted", "verified"),
 ("Manufacturing employment", "118,720", "Jan 2024", "Cleveland-Elyria MSA", "FRED CLEV439MFG (BLS), seasonally adjusted", "verified; series runs through Dec 2024"),
 ("Manufacturing employment", "381,760", "Jan 2000", "Detroit-Warren-Dearborn MSA", "FRED DETR826MFG (BLS), seasonally adjusted", "verified"),
 ("Manufacturing employment", "177,540", "Jan 2010", "Detroit-Warren-Dearborn MSA", "FRED DETR826MFG (BLS), seasonally adjusted", "verified"),
 ("Manufacturing employment", "262,461", "Dec 2018", "Detroit-Warren-Dearborn MSA", "FRED DETR826MFG (BLS), seasonally adjusted", "verified; highest value since 2010"),
 ("Manufacturing employment", "256,434", "Jan 2019", "Detroit-Warren-Dearborn MSA", "FRED DETR826MFG (BLS), seasonally adjusted", "verified; January observation, not the peak"),
 ("Manufacturing employment", "235,450", "Oct 2026", "Detroit-Warren-Dearborn MSA", "FRED DETR826MFG (BLS), seasonally adjusted", "verified; final observation in the series"),
 ("Relative manufacturing decline", "-0.42 vs national -0.29", "2001-2010", "Cleveland MSA", "Federal Reserve Bank of Cleveland 2018, Industrial Heartland Series", "verified"),
 ("Housing value recovery", "31% of pre-crisis value", "2018", "Cleveland East Side", "Ford 2018, Western Reserve Land Conservancy", "verified"),
 ("Housing value recovery", "about 60%", "2018", "Cuyahoga eastern inner suburbs", "Ford 2018", "verified"),
 ("Housing value recovery", "near-full; no numeric figure given", "2018", "Cuyahoga outer and western suburbs", "Ford 2018", "verified that no figure is reported"),
 ("Blighted homes", "5,426 total; 83% in Cleveland East Side and East Cleveland", "2018", "Cuyahoga County", "Ford 2018", "verified"),
 ("Property tax delinquency", "$89m rising to $227m over eight years", "to 2018", "Cuyahoga County", "Ford 2018", "verified"),
 ("Minimum mortgage lenders will write", "$50,000", "2018", "Cuyahoga County", "Ford 2018", "verified"),
 ("City population", "750,903", "1970", "City of Cleveland", "U.S. decennial census", "NEEDS VERIFICATION against census.gov"),
 ("City population", "372,624", "2020", "City of Cleveland", "U.S. decennial census", "NEEDS VERIFICATION against census.gov"),
 ("City population", "713,777", "2010", "City of Detroit", "BridgeDetroit 2021, citing decennial census", "verified in source; confirm against census.gov"),
 ("City population", "639,111", "2020", "City of Detroit", "BridgeDetroit 2021, citing decennial census", "verified in source; confirm against census.gov"),
 ("Decline in Black population", "93,361", "2010-2020", "City of Detroit", "BridgeDetroit 2021", "verified in source"),
 ("Households without a vehicle", "about 25%", "2024", "City of Cleveland", "Spectrum News 1 2024, citing Census data", "JOURNALISTIC; pull exact figure from ACS table B08201"),
 ("Transit frequency", "about 15 min on busiest routes; 30-60 min elsewhere", "2024", "Greater Cleveland RTA", "Spectrum News 1 2024", "verified in source"),
 ("Job access and employment correlation", "-0.27 (national average +0.05 across 96 metros)", "2021", "Cleveland MSA", "Fee 2021, Federal Reserve Bank of Cleveland", "verified"),
 ("Employment rate, working-age men", "62.5% metro average; under 50% in five named neighborhoods", "2021", "Cleveland MSA", "Fee 2021", "verified"),
 ("Black-white dissimilarity index", "73; fifth-highest of 96 metros", "2021", "Cleveland MSA", "Fee 2021", "verified"),
 ("Greater Circle Living awards", "$4.4m to 368 employees", "to 2016", "Greater University Circle, Cleveland", "Hexter et al. 2017, Year 6 evaluation", "verified; a Year 7 evaluation exists and should be checked"),
 ("Greater Circle Living by employer", "Cleveland Clinic 140; University Hospitals 133; Case Western Reserve 76", "to 2016", "Greater University Circle, Cleveland", "Hexter et al. 2017", "verified"),
 ("Anchor employees living in target neighborhoods", "2,023 of main-campus employees, or 5.8%", "2016", "Greater University Circle, Cleveland", "Hexter et al. 2017", "verified"),
 ("Cleveland Clinic contracted workers living in target neighborhoods", "about 1,100 of 19,084, or 6%", "2016", "Greater University Circle, Cleveland", "Hexter et al. 2017", "verified"),
 ("Subsidised home purchases by neighborhood", "Buckeye-Shaker 41; Fairfax 28", "to 2016", "Greater University Circle, Cleveland", "Hexter et al. 2017", "verified"),
 ("Evergreen Cooperatives employment", "about 105 workers; average wage $26,118", "end of 2016", "Cleveland", "Hexter et al. 2017", "verified; evaluation narrative says 105, financial table says 99"),
 ("Share of tax subsidies", "57% to downtown and Midtown, holding 46% of the city's 245,000 jobs", "2013-2015", "City of Detroit", "Theodos, Hangen, Dev and Latham 2017, Urban Institute", "verified"),
 ("Share of lending to central business district", "53% conventional commercial and multifamily; 62% mission lending", "2013-2015", "City of Detroit", "Theodos et al. 2017", "verified"),
 ("Private commercial lending to downtown and Midtown", "21% of city total rising to 42%", "2004-2006 to 2013-2015", "City of Detroit", "Theodos et al. 2017", "verified"),
 ("Residents who neither own nor share a vehicle", "34%", "2017", "City of Detroit", "DMACS 2017, n=444", "verified"),
 ("Vehicle access by income", "45% of residents in households earning under $10,000", "2017", "City of Detroit", "DMACS 2017", "verified"),
 ("Vehicle access by education", "34% of residents without a high school diploma", "2017", "City of Detroit", "DMACS 2017", "verified"),
 ("Missed work or an appointment in the past month", "43% of carless residents vs 14% of car owners", "2017", "City of Detroit", "DMACS 2017", "verified"),
 ("Satisfaction with transportation options", "44% of carless residents vs 61% of car owners", "2017", "City of Detroit", "DMACS 2017", "verified"),
 ("Live Midtown launch and participating employers", "2011; Henry Ford Health, Detroit Medical Center, Wayne State University", "2011", "Midtown Detroit", "WDET 2020", "verified; read Anna Clark's full Detour Detroit report for spending and participant counts"),
]

with open("data/key_figures.csv", "w", newline="") as fh:
    w = csv.writer(fh)
    w.writerow(["claim", "value", "period", "geography", "source", "verification_status"])
    w.writerows(ROWS)

print("rows:", len(ROWS))
print("needing further verification:",
      sum(1 for r in ROWS if "NEEDS" in r[5] or "JOURNALISTIC" in r[5]))
