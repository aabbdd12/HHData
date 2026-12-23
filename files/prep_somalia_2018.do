* The paths start from your working folder: put the original files of the producer in the folder raw/
* Somalia 2017/18, Somali High Frequency Survey, wave 2 (SHFS), World Bank and Somali statistical authorities
* From the original files of World Bank and Somali statistical authorities to two files: the households, and the persons (key: hhid)
* The files are those of the World Bank, catalog 3181 (https://microdata.worldbank.org/catalog/3181)
version 17
set more off
set type double
tempfile people house

* ===== the persons
tempfile ids
use "raw/Somalia/used/hh.dta", clear
egen hhid = group(strata ea block hh)
keep strata ea block hh hhid
save `ids'
use "raw/Somalia/used/hhm.dta", clear
merge m:1 strata ea block hh using `ids', keep(match) nogenerate
rename hhmid pid
generate byte sex = 2 - gender if inlist(gender, 0, 1)
generate byte head = ishead == 1
recode hhm_mar_status (6=1) (1=2) (3 4 5=3) (else=.), generate(marital)
* the primary school has 8 grades
recode hhm_edu_level (0/7 17=1) (8 9=2) (10 11=3) (12=4) (16=5) (13/15=6) (else=.), generate(edlevel)
replace edlevel = 1 if hhm_edu_ever == 0
generate byte literate = literacy == 1 if literacy < . & age >= 15
generate byte school = hhm_edu_current == 1 if hhm_edu_current < . & age >= 6
generate byte employed = emp_7d == 1 if age >= 15 & age < .
generate byte unemployed = unemp_7d == 1 if age >= 15 & age < .
generate byte employee = emp_7d_paid == 1 if employed == 1
generate byte selfemp = emp_7d_busi == 1 & emp_7d_paid != 1 if employed == 1
generate byte famwork = (emp_7d_help == 1 | emp_7d_farm == 1) & emp_7d_paid != 1 & emp_7d_busi != 1 if employed == 1
keep hhid pid head age sex marital edlevel literate school employed unemployed employee selfemp famwork
save `people'

* ===== the households
* the head of the household, and the members from 15 to 60 years old
use `people', clear
generate byte work = age >= 15 & age <= 60
collapse (sum) workers = work, by(hhid)
save `house'
use hhid head age sex marital edlevel using `people', clear
keep if head == 1
bysort hhid: keep if _n == 1
drop head
merge 1:1 hhid using `house', nogenerate
save `house', replace
use "raw/Somalia/used/hh.dta", clear
egen hhid = group(strata ea block hh)
merge 1:1 hhid using `house', keep(master match) nogenerate

* --- the design
rename (reg_pess type ea) (region area psu)

* --- the standard of living: dollars of December 2017 per person and per day in the file
generate exppc = 365 * tc_imp
generate exptot = exppc * hhsize
generate pline = 365 * plinePPP
generate byte poor = exppc < pline
* a household has answered on a part of the products; the rest is estimated 100 times: the published rate is the mean of the 100 rates
rename poorPPP_prob poorprob

* --- the dwelling
generate byte ownhome = tenure == 1 if tenure < .
replace electricity = . if electricity >= .
generate byte safewater = inlist(drink_water, 1, 2, 3, 4, 5, 7, 9, 10) if drink_water < .
rename toilet _t
generate byte toilet = inlist(_t, 1, 2, 3, 6, 7, 9) if _t < .
generate byte internet = acc_int == 1 if acc_int < .
* --- the names and the codes of the variables
label drop _all
label define area 1 "Urban" 2 "Rural" 3 "Displaced persons" 4 "Nomads"
label define sex 1 "Male" 2 "Female"
label define married 1 "Single" 2 "Married" 3 "Widowed, separated or other"
label define edlevel 1 "Primary not completed" 2 "Primary" 3 "Lower secondary" 4 "Upper secondary" 5 "Vocational or technical" 6 "University"
label define farm 1 "No farm income" 2 "Less than 30% of income" 3 "30% of income or more"
label define yesno 0 "No" 1 "Yes"
label define sector 1 "Farming" 2 "Not farming" 3 "Not known"
label define industry 1 "Farming and fishing" 2 "Mining" 3 "Manufacturing" 4 "Electricity, water" 5 "Construction" 6 "Trade" 7 "Transport, communication" 8 "Finance, real estate" 9 "Services" 10 "Not known"
label define region 1 "Awdal" 2 "Bakool" 3 "Banadir" 4 "Bari" 5 "Bay" 6 "Galgaduug" 7 "Gedo" 8 "Hiran" 9 "Jubbada Dhexe" 10 "Jubbada Hoose" 11 "Mudug" 12 "Nugal" 13 "Sanaag" 14 "Shabeellaha Dhexe" 15 "Shabeellaha Hoose" 16 "Sool" 17 "Togdheer" 18 "Woqooyi Galbeed"
capture label values hhid .
capture label values region .
capture label values area .
capture label values strata .
capture label values psu .
capture label values weight .
capture label values hhsize .
capture label values exppc .
capture label values exptot .
capture label values poor .
capture label values poorprob .
capture label values pline .
capture label values age .
capture label values sex .
capture label values marital .
capture label values edlevel .
capture label values workers .
capture label values ownhome .
capture label values electricity .
capture label values safewater .
capture label values toilet .
capture label values internet .
label values region region
label values area area
label values sex sex
label values marital married
label values edlevel edlevel
label values poor ownhome electricity safewater toilet internet yesno
label variable hhid "Household number"
label variable region "Region"
label variable area "Urban, rural, displaced persons or nomads"
label variable strata "Stratum"
label variable psu "Primary sampling unit"
label variable weight "Sampling weight of the household"
label variable hhsize "Household size"
label variable exppc "Expenditure per person, per year, in dollars of December 2017"
label variable exptot "Total consumption of the household, per year, in dollars of December 2017"
label variable poor "Poor (1.90 dollars of 2011 per day)"
label variable poorprob "Probability of being poor: its mean is the published rate"
label variable pline "Line of 1.90 dollars of 2011 per day, per year, in dollars of December 2017"
label variable age "Age of the head"
label variable sex "Sex of the head"
label variable marital "Marital status of the head"
label variable edlevel "Level of education of the head"
label variable workers "Members from 15 to 60 years old"
label variable ownhome "Owns the dwelling"
label variable electricity "Has electricity"
label variable safewater "Has safe drinking water (tap, borehole, protected well)"
label variable toilet "Has improved toilets"
label variable internet "A member uses the internet"
keep hhid region area strata psu weight hhsize exppc exptot poor poorprob pline age sex marital edlevel workers ownhome electricity safewater toilet internet
order hhid region area strata psu weight hhsize exppc exptot poor poorprob pline age sex marital edlevel workers ownhome electricity safewater toilet internet
sort hhid
quietly compress
label data "Somalia 2017/18, SHFS: households"
svyset psu [pweight = weight], strata(strata) singleunit(centered)
save "data/somalia_2018.dta", replace

* ===== the persons, with the place, the weight and the expenditure of the household
use `people', clear
merge m:1 hhid using "data/somalia_2018.dta", keepusing(region area strata psu weight hhsize exppc poor) keep(match) nogenerate
* --- the names and the codes of the variables
label drop _all
label define area 1 "Urban" 2 "Rural" 3 "Displaced persons" 4 "Nomads"
label define sex 1 "Male" 2 "Female"
label define married 1 "Single" 2 "Married" 3 "Widowed, separated or other"
label define edlevel 1 "Primary not completed" 2 "Primary" 3 "Lower secondary" 4 "Upper secondary" 5 "Vocational or technical" 6 "University"
label define farm 1 "No farm income" 2 "Less than 30% of income" 3 "30% of income or more"
label define yesno 0 "No" 1 "Yes"
label define sector 1 "Farming" 2 "Not farming" 3 "Not known"
label define industry 1 "Farming and fishing" 2 "Mining" 3 "Manufacturing" 4 "Electricity, water" 5 "Construction" 6 "Trade" 7 "Transport, communication" 8 "Finance, real estate" 9 "Services" 10 "Not known"
label define region 1 "Awdal" 2 "Bakool" 3 "Banadir" 4 "Bari" 5 "Bay" 6 "Galgaduug" 7 "Gedo" 8 "Hiran" 9 "Jubbada Dhexe" 10 "Jubbada Hoose" 11 "Mudug" 12 "Nugal" 13 "Sanaag" 14 "Shabeellaha Dhexe" 15 "Shabeellaha Hoose" 16 "Sool" 17 "Togdheer" 18 "Woqooyi Galbeed"
capture label values hhid .
capture label values pid .
capture label values region .
capture label values area .
capture label values strata .
capture label values psu .
capture label values weight .
capture label values hhsize .
capture label values exppc .
capture label values poor .
capture label values age .
capture label values sex .
capture label values marital .
capture label values edlevel .
capture label values literate .
capture label values school .
capture label values employed .
capture label values unemployed .
capture label values employee .
capture label values selfemp .
capture label values famwork .
label values region region
label values area area
label values sex sex
label values marital married
label values edlevel edlevel
label values poor literate school employed unemployed employee selfemp famwork yesno
label variable hhid "Household number (the key of the two files)"
label variable pid "Number of the person in the household"
label variable region "Region"
label variable area "Urban, rural, displaced persons or nomads"
label variable strata "Stratum"
label variable psu "Primary sampling unit"
label variable weight "Sampling weight of the household"
label variable hhsize "Household size"
label variable exppc "Expenditure per person, per year, in dollars of December 2017"
label variable poor "Poor (1.90 dollars of 2011 per day)"
label variable age "Age"
label variable sex "Sex"
label variable marital "Marital status"
label variable edlevel "Level of education completed"
label variable literate "Can read and write (15 years and over)"
label variable school "Goes to school (6 years and over)"
label variable employed "Has worked in the last 7 days, or has a job (15 years and over)"
label variable unemployed "Has no job and looks for one (15 years and over)"
label variable employee "Works for an employer"
label variable selfemp "Has a business of one's own"
label variable famwork "Works on the farm or in the business of the household"
keep hhid pid region area strata psu weight hhsize exppc poor age sex marital edlevel literate school employed unemployed employee selfemp famwork
order hhid pid region area strata psu weight hhsize exppc poor age sex marital edlevel literate school employed unemployed employee selfemp famwork
sort hhid pid
quietly compress
label data "Somalia 2017/18, SHFS: persons"
svyset psu [pweight = weight], strata(strata) singleunit(centered)
save "data/somalia_2018_ind.dta", replace
