# Projected Medicare Savings from Reducing Subjective Isolation in Older Adults

How much could Medicare save if older adults felt less isolated? This project estimates the association between subjective isolation and two costly outcomes, hospital stays and falls, and projects what reducing isolation could be worth.

**Author:** Gemma Wang

> **Status:** This analysis is still being refined. This is the most current version of the code. Earlier results are being re-estimated after revisions to the outcome definitions and baselines.

## What's here

| File | What it does |
|---|---|
| `stata/isolation_models.do` | Builds a five-item subjective isolation score from NHATS Round 1 and fits survey-weighted regression models |
| `python/roi_calculations.ipynb` | Translates the model estimates into per-person savings and projects them over time |

## Methods

**Models (Stata).** Survey-weighted negative binomial regression for the number of hospital stays and logistic regression for any fall in the past 12 months, adjusting for age group, sex, race and ethnicity, education, comorbidities and physical function. The script also fits related models (any hospitalization, falls in the last month, multiple falls).

**Savings (Python).** The notebook applies a set of intervention scenarios, each defined by a change in isolation score and a per-person program cost, to estimate events avoided and savings. Only hospital stays and falls in the past 12 months are used, to limit double counting. It then runs:

- projections over 1, 3, 5 and 10 years with effect decay, medical inflation and discounting
- deterministic sensitivity analysis (plus or minus 20%)
- optimistic, moderate and conservative scenarios
- a Monte Carlo simulation of 10-year savings (2,000 draws, fixed random seed)

## Data

This project uses Round 1 public-use files from the [National Health and Aging Trends Study (NHATS)](https://www.nhats.org), available to registered users. **No data, input spreadsheets or results are included in this repository.** Please follow NHATS's data-use and citation terms.

## Running it

1. Place `NHATS_Round_1_SP_File.dta` and `NHATS_Round_1_Tracker_File.dta` in your Stata working directory and run `stata/isolation_models.do`.
2. Prepare an input workbook named `roi_inputs2.xlsx`:
   - `calculations` sheet: `outcome_name` (`hospital_stays`, `fall_last_year`), `model_type`, `beta`, `se`, `ci_low`, `ci_high`, `p_value`, `baseline_value`, `cost_per_event`
   - `Sheet2`: `intervention_name`, `delta_iso`, `program_cost_perperson`
   - `REVISED results` sheet: a header row and five intervention rows, with hospital results in columns A to E and falls results in columns G to K (`Intervention`, `Events Avoided`, `Savings ($)`, `Program Cost`, `Net ROI`), copied from the first cell's output
3. Open the notebook in Google Colab, run all cells and upload the workbook when prompted.

## Limitations

- The estimates come from a single survey round, so they describe associations and do not show that reducing isolation causes the savings.
- The Monte Carlo simulation varies the economic assumptions (decay, inflation, discount rate, growth) but not the regression estimates.
- Each outcome's net savings subtract the full program cost, so net figures for the two outcomes should not be added together.
