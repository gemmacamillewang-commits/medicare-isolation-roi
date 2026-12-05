************************************************************
* NHATS ROUND 1 — FULL CLEANED ANALYSIS DO-FILE
* Gemma Wang — SUBJECTIVE Isolation, Hospitalization & Falls
************************************************************

clear all
set more off
* Before running, set Stata's working directory to the folder that holds the NHATS .dta files

************************************************************
* 1. Load SP File (base)
************************************************************


use "NHATS_Round_1_SP_File.dta", clear

* Keep ONLY VARIABLE NEEDED  *** UPDATED: added subjective isolation items
keep spid r1dgender r1d2intvrage rl1dracehisp el1higstschl r1dnhatssppb ///
     hc1hosptstay hc1hosovrnht hc1fllsinmth hc1faleninyr hc1multifall ///
     hc1disescn1-hc1disescn10 ///
     pa1vistfrfam pa1clbmtgrac pa1attrelser pa1voltrwork ///
     hh1dhshldnum sn1dnumsn ///
     wb1truestme1 wb1truestme3 ///  life meaning / gave up improving life
     hc1depresan1 hc1depresan2 ///  little interest; down/depressed
     fl1noonetalk               ///  has no one to talk to

************************************************************
* 2. Merge with Tracker (survey weights --> very important!!)
************************************************************

merge 1:1 spid using "NHATS_Round_1_Tracker_File.dta"
keep if _merge == 3 
drop _merge

lookfor lonely alone isolate isol companion left out feel sad depression social

************************************************************
* 3. Survey Setup (survey weights)
************************************************************

svyset w1varunit [pw = w1trbswgt0], strata(w1varstrat)

************************************************************
* 4. Covariates: Demographics & Labeling
************************************************************

* Sex
label values r1dgender sexlbl

* Race/Ethnicity
label values rl1dracehisp racelbl

label define edulbl 1 "None" 2 "1-8" 3 "9-12" 4 "HS grad" 5 "Voc/Tech" 6 "Some college" 7 "AA" 8 "BA" 9 "MA/PhD"


************************************************************
* 5. Hospitalization Variables
************************************************************

* Any hospitalization: 1=yes, 2=no → 1/0 : BINARY --> LOGIT
gen hosp_any_clean = .
replace hosp_any_clean = 1 if hc1hosptstay == 1
replace hosp_any_clean = 0 if hc1hosptstay == 2

* Number of overnight stays --> continuous + overdispersion = NBREG
gen hosp_count_clean = hc1hosovrnht
replace hosp_count_clean = 0 if inlist(hosp_count_clean, -1,-7,-8,-9) /// this part makes negative values (e.g. "refused" or "idk") into 0 BECAUSE:
///hospital nights is only asked if you had a hospital stay
/// if you refused/didn't know hospital nights but did report a stay, coding "missing" would drop the case
/// coding 0 simply means "we don't count nights because they didn't provide the number"

replace hosp_count_clean = . if hosp_count_clean < 0
* If we do not know whether there was a stay, the count is unknown (not zero)
replace hosp_count_clean = . if missing(hosp_any_clean)

************************************************************
* 6. Fall Variables (1=yes, 0=no): BINARY
************************************************************

foreach v in hc1fllsinmth hc1faleninyr hc1multifall {
    gen `v'_clean = .
    replace `v'_clean = 1 if `v' == 1
    replace `v'_clean = 0 if `v' == 2
}

* Any fall in the past 12 months.
* HC17 (past 12 months) is only asked if there was no fall in the last month,
* so people who fell in the last month must be counted here too.
gen fall_year_any = .
replace fall_year_any = 1 if hc1fllsinmth == 1 | hc1faleninyr == 1
replace fall_year_any = 0 if hc1fllsinmth == 2 & hc1faleninyr == 2

************************************************************
* 7. Comorbidity Index (FIXED: 1=yes illness, 2=no)
************************************************************

foreach d of varlist hc1disescn1-hc1disescn10 {
    replace `d' = . if `d' < 0
    replace `d' = 1 if `d' == 1
    replace `d' = 0 if `d' == 2
}

egen comorbidity_index = rowtotal(hc1disescn1-hc1disescn10)

************************************************************
* 8. SUBJECTIVE Isolation Score (5-item scale; higher = more isolated)
************************************************************

* Remove negative codes (missing/DK/RF/etc.)
foreach v in wb1truestme1 wb1truestme3 hc1depresan1 hc1depresan2 fl1noonetalk {
    replace `v' = . if `v' < 0
}

* 1) No one to talk to  (1 = yes; other respondents are coded -1 inapplicable, so they add 0 to the score)
gen iso_noonetalk = .
replace iso_noonetalk = 1 if fl1noonetalk == 1
replace iso_noonetalk = 0 if fl1noonetalk == 2

* 2) Life has meaning and purpose
*    original: 1=AGREE A LOT, 2=AGREE A LITTLE, 3=DO NOT AGREE
*    higher = less meaning = more isolation
gen iso_meaning = .
replace iso_meaning = 0 if wb1truestme1 == 1 
replace iso_meaning = 1 if wb1truestme1 == 2
replace iso_meaning = 2 if wb1truestme1 == 3

* 3) Gave up trying to improve life
*    original: 1=AGREE A LOT, 2=AGREE A LITTLE, 3=DO NOT AGREE
*    here, agreement = more isolation/hopeless → reverse so higher = more isolation
gen iso_gaveup = .
replace iso_gaveup = 2 if wb1truestme3 == 1
replace iso_gaveup = 1 if wb1truestme3 == 2
replace iso_gaveup = 0 if wb1truestme3 == 3

* 4–5) Depressive symptoms:
*    1=NOT AT ALL, 2=SEVERAL DAYS, 3=MORE THAN HALF, 4=NEARLY EVERY DAY
*    recode to 0–3 (higher = more depressed/isolated)
foreach v in hc1depresan1 hc1depresan2 {
    gen iso_`v' = .
    replace iso_`v' = 0 if `v' == 1
    replace iso_`v' = 1 if `v' == 2
    replace iso_`v' = 2 if `v' == 3
    replace iso_`v' = 3 if `v' == 4
}

* Total subjective isolation score
egen isolation_subj = rowtotal(iso_noonetalk iso_meaning iso_gaveup iso_hc1depresan1 iso_hc1depresan2)
							   
summarize isolation_subj, detail

* If all 5 components are missing, set score to missing (avoid artificial zeros)
egen iso_items_nonmiss = rownonmiss(iso_noonetalk iso_meaning iso_gaveup iso_hc1depresan1 iso_hc1depresan2)
replace isolation_subj = . if iso_items_nonmiss == 0
drop iso_items_nonmiss

label var isolation_subj "Subjective isolation score (5 items; higher=more isolated)"

************************************************************
* 9. Functional Limitation (correctly collapsed)
************************************************************

replace r1dnhatssppb = . if r1dnhatssppb < 0

gen func_limit_collapsed = .
replace func_limit_collapsed = 0 if r1dnhatssppb <= 3
replace func_limit_collapsed = 1 if inrange(r1dnhatssppb,4,7)
replace func_limit_collapsed = 2 if inrange(r1dnhatssppb,8,11)
replace func_limit_collapsed = 3 if r1dnhatssppb >= 12 & !missing(r1dnhatssppb)

* ===== FIX NEGATIVE VALUES IN CATEGORICAL VARIABLES =====
replace el1higstschl = . if el1higstschl < 0
replace rl1dracehisp = . if rl1dracehisp < 0
replace r1dgender    = . if r1dgender < 0
replace r1dnhatssppb = . if r1dnhatssppb < 0

************************************************
* Sample characteristics (NEW)
************************************************
capture log close
log using "isolation_models.log", replace text

svy: tab r1d2intvrage, percent

svy: tab r1dgender, percent

svy: tab rl1dracehisp, percent

************************************************************
* 10. Survey-Weighted Models
*     (now using SUBJECTIVE isolation: isolation_subj)
************************************************************
* ===========================================
* Helper code to print exact p-value
* ===========================================
capture program drop p_exact
program define p_exact
    syntax varname

    matrix M = r(table)
    local t = M[3,1]          // row 3: t-stat of coefficient
    local df = e(df_r)        // design df
    local p = 2 * ttail(`df', abs(`t'))

    display as text "   Exact p-value for " as result "`varlist' = " ///
        %12.10f `p'
end


* Negative binomial: number of hospital stays
svy: nbreg hosp_count_clean isolation_subj i.r1d2intvrage i.r1dgender i.rl1dracehisp /// mean is low; variance is higher
     i.el1higstschl comorbidity_index i.func_limit_collapsed

	 p_exact isolation_subj


* Logit: any hospitalization
svy: logit hosp_any_clean isolation_subj i.r1d2intvrage i.r1dgender i.rl1dracehisp ///
     i.el1higstschl comorbidity_index i.func_limit_collapsed

	 p_exact isolation_subj

	 
* Logit: Falls in month
svy: logit hc1fllsinmth_clean isolation_subj i.r1d2intvrage i.r1dgender i.rl1dracehisp ///
     i.el1higstschl comorbidity_index i.func_limit_collapsed

	 p_exact isolation_subj


* Logit: Falls in year
svy: logit fall_year_any isolation_subj i.r1d2intvrage i.r1dgender i.rl1dracehisp ///
     i.el1higstschl comorbidity_index i.func_limit_collapsed
	 
	 p_exact isolation_subj


* Multiple falls
svy: logit hc1multifall_clean isolation_subj i.r1d2intvrage i.r1dgender i.rl1dracehisp ///
     i.el1higstschl comorbidity_index i.func_limit_collapsed
	 
	 p_exact isolation_subj
	 
* NOTE: when we eventually applied these results, we kept only NBREG hospital stays and logit falls in the past year to eliminate double counting
	 

* Survey-weighted baselines used in the ROI model
svy: mean hosp_count_clean
svy: mean fall_year_any

************************************************************
* END
************************************************************

log close ///note, this just helps save the output to a file in the designated STATA file

summarize isolation_subj, detail


