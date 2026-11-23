# Sources

Every figure cited in the paper, with where it came from. `key_figures.csv`
holds the same information in machine-readable form, including a
`verification_status` column. See `METHODS.md` for how the dataset was
constructed, what is reproducible from source, and what was compiled by hand.

## Academic literature

- Autor, David H., David Dorn, and Gordon H. Hanson. 2013. "The China Syndrome: Local Labor Market Effects of Import Competition in the United States." *American Economic Review* 103 (6): 2121–68.
- Bayer, Patrick, Fernando Ferreira, and Robert McMillan. 2007. "A Unified Framework for Measuring Preferences for Schools and Neighborhoods." *Journal of Political Economy* 115 (4): 588–638.
- Desmond, Matthew. 2016. *Evicted: Poverty and Profit in the American City.* New York: Crown.
- Hirschman, Albert O. 1970. *Exit, Voice, and Loyalty: Responses to Decline in Firms, Organizations, and States.* Cambridge, MA: Harvard University Press.
- Tiebout, Charles M. 1956. "A Pure Theory of Local Expenditures." *Journal of Political Economy* 64 (5): 416–24.

## Research reports and evaluations

- Federal Reserve Bank of Cleveland. 2018. Cleveland retrospective, Industrial Heartland Series, in *Rust and Renewal: Retrospectives on Cleveland, Cincinnati, and Pittsburgh*, February 21.
  <https://www.clevelandfed.org/collections/press-releases/2018/pr-20180221-industrial-heartland>
- Fee, Kyle D. 2021. "Missed Connections in Cleveland: The Disconnect Between Job Access and Employment." Federal Reserve Bank of Cleveland, Community Development Reports, August 11. DOI 10.26509/frbc-cd-20210811.
  <https://clevelandfed.org/publications/cd-reports/2021/db-20210811-missed-connections-cleveland-disconnect-between-job-access-employment>
- Ford, Frank. 2018. *Housing Market Recovery in Cuyahoga County: Race and Geography Still Matter.* Western Reserve Land Conservancy, July 30.
  <https://wrlandconservancy.org/articles/2018/07/30/2018housingmarketstudy>
- Hexter, Kathryn W., Candi Clouse, Nick Downer, and Liam Robinson. 2017. *Greater University Circle Initiative: Year 6 Evaluation Report.* Maxine Goodman Levin College of Urban Affairs, Cleveland State University, for the Cleveland Foundation, May.
  <https://core.ac.uk/download/216950625.pdf>
- Theodos, Brett, Eric Hangen, Jay Dev, and Sierra Latham. 2017. *Commercial Investment in Detroit: Summary Findings.* Washington, DC: Urban Institute, September.
  <https://www.urban.org/research/publication/commercial-investment-detroit>

## Survey data

- Detroit Metropolitan Area Communities Study. 2017. "Detroiters' Views on Transportation and Mobility." University of Michigan. Winter 2017 wave, n = 444.
  <https://detroitsurvey.umich.edu/wp-content/uploads/2019/09/W2-Transportation-F.pdf>

## Federal statistics

- Federal Reserve Bank of St. Louis, FRED. All Employees: Manufacturing, seasonally adjusted.
  - Cleveland–Elyria MSA, series CLEV439MFG: <https://fred.stlouisfed.org/data/CLEV439MFG>
  - Detroit–Warren–Dearborn MSA, series DETR826MFG: <https://fred.stlouisfed.org/data/DETR826MFG>
  - Both series are used on the same seasonally adjusted basis. The
    non-seasonally-adjusted variants end in `MFGN` and should not be mixed
    with these.
  - `manufacturing_employment.csv` holds the January observation for each
    year, which is the convention the figure uses and states. Note that the
    January value is not necessarily the year's high: Detroit's highest
    reading since 2010 is 262,461 in December 2018, while January 2019 reads
    256,434. The paper quotes the December 2018 peak.
  - Series coverage as of this check: Cleveland runs through December 2024;
    Detroit through October 2026.
- U.S. Census Bureau, decennial census and American Community Survey.

## Journalism

- Axios Detroit. 2025. "Poverty, a critical issue in Detroit's mayoral race, is on the rise." September 19.
  <https://www.axios.com/local/detroit/2025/09/19/income-poverty-mayoral-race-election-economy>
- BridgeDetroit. 2021. "As Detroit's population keeps falling, how did we get here?"
  <https://www.bridgedetroit.com/as-detroits-population-keeps-falling-how-did-we-get-here/>
- Center for Community Solutions. 2026. "New Census data on poverty in Cleveland." February 2.
  <https://www.communitysolutions.com/resources/new-census-data-poverty-cleveland-2024>
- Spectrum News 1. 2024. "Cleveland residents without cars rely on RTA." February 18.
  <https://spectrumnews1.com/oh/columbus/news/2024/02/12/cleveland-no-car-rta-gcrta>
- WDET. 2020. "Detroit's 'Live Midtown' Relocation Incentive Program Revisited 10 Years Later." March 6.
  <https://wdet.org/2020/03/06/detroits-live-midtown-relocation-incentive-program-revisited-10-years-later/>

## Outstanding verification

Three figures in `key_figures.csv` are not yet confirmed against a primary source:

1. Cleveland city population for 1970 and 2020. Taken from a compilation of
   decennial census figures; pull directly from census.gov.
2. Cleveland share of households without a vehicle. Currently a journalistic
   "about a quarter." The exact figure is in ACS table B08201.
3. Detroit city population for 2010 and 2020. Reported in BridgeDetroit citing
   the decennial census; confirm at source.

Two further items to check before final submission:

- A Year 7 evaluation of the Greater University Circle Initiative exists. The
  figures here come from Year 6.
- Anna Clark's full report on Live Midtown for Detour Detroit contains
  participant and spending figures not captured here; the WDET piece quotes it
  secondhand.
