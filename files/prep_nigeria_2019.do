* The paths start from your working folder: put the original files of the producer in the folder raw/
* Nigeria 2018/19, Nigerian Living Standards Survey (NLSS), National Bureau of Statistics
* From the original files of National Bureau of Statistics to two files: the households, and the persons (key: hhid)
* The files are those of the World Bank, catalog 3827 (https://microdata.worldbank.org/catalog/3827)
version 17
set more off
set type double
tempfile people house

* ===== the persons
use "raw/Nigeria/used/sect1_roster.dta", clear
merge 1:1 hhid indiv using "raw/Nigeria/used/sect2_education.dta", keep(master match) nogenerate
merge 1:1 hhid indiv using "raw/Nigeria/used/sect4a1_labour.dta", keep(master match) nogenerate
rename (indiv s01q02 s01q04a) (pid sex age)
generate byte head = s01q03 == 1
recode s01q07 (7=1) (1 2 3=2) (4 5 6=3) (else=.), generate(marital)
recode s02q07 (0/3 11/15 51 52 61=1) (16 21 22=2) (23 24 25 33=3) (26 27 28=4) (31 34 35 41 321 322 411 412=5) (43 421/424=6) (else=.), generate(edlevel)
replace edlevel = 1 if s02q05 == 2
generate byte literate = s02q04 == 1 | s02q04b == 1 if (s02q04 < . | s02q04b < .) & age >= 15
generate byte school = s02q12 == 1 if s02q05 < . & age >= 6
generate byte employed = s04aq04 == 1 | s04aq06 == 1 | s04aq09 == 1 | inlist(s04aq11, 1, 2) | s04aq17 == 1 if age >= 15 & s04aq04 < .
generate byte unemployed = employed == 0 & s04aq21 == 1 if employed < .
generate byte employee = s04aq04 == 1 if employed == 1
generate byte selfemp = s04aq09 == 1 & s04aq04 != 1 if employed == 1
generate byte famwork = s04aq06 == 1 & s04aq04 != 1 & s04aq09 != 1 if employed == 1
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
use "raw/Nigeria/used/sect10_assets.dta", clear
generate byte cellphone = inlist(asset_cd, 3321, 3322) & s10q01 == 1
collapse (max) cellphone, by(hhid)
merge 1:1 hhid using `house', nogenerate
save `house', replace
use "raw/Nigeria/used/totcons.dta", clear
drop if state == 8   // Borno: only the safe areas were visited; the published rate leaves this state out
merge 1:1 hhid using `house', keep(master match) nogenerate
merge 1:1 hhid using "raw/Nigeria/used/sect14_housing.dta", keep(master match) nogenerate

* --- the design: every state is a stratum
egen psu = group(state lga ea)
generate strata = state
rename (state sector wt_final) (region area weight)

* --- the standard of living: in the average prices of the country
rename totcons_adj exppc
rename reg_def deflator
generate exptot = totcons_pc * hhsize
egen _f = rowtotal(food_*)
generate expfood = _f
generate pline = 137430   // the national line of the National Bureau of Statistics
generate byte poor = exppc < pline

* --- the dwelling
generate byte ownhome = s14q03 == 1 if s14q03 < .
generate byte electricity = s14q19 == 1 if s14q19 < .
generate _w = cond(s14q31 == 1, s14q32, s14q27)   // the dry season
generate byte safewater = inlist(_w, 1, 2, 3, 4, 5, 6) | inlist(_w, 8, 10, 14, 15, 16) if _w < .
generate byte toilet = inlist(s14q40, 1, 2, 3, 6, 7, 9) if s14q40 < .
* --- the names and the codes of the variables
label drop _all
label define area 1 "Urban" 2 "Rural"
label define sex 1 "Male" 2 "Female"
label define married 1 "Single" 2 "Married" 3 "Widowed, separated or other"
label define edlevel 1 "Primary not completed" 2 "Primary" 3 "Lower secondary" 4 "Upper secondary" 5 "Vocational or technical" 6 "University"
label define farm 1 "No farm income" 2 "Less than 30% of income" 3 "30% of income or more"
label define yesno 0 "No" 1 "Yes"
label define sector 1 "Farming" 2 "Not farming" 3 "Not known"
label define industry 1 "Farming and fishing" 2 "Mining" 3 "Manufacturing" 4 "Electricity, water" 5 "Construction" 6 "Trade" 7 "Transport, communication" 8 "Finance, real estate" 9 "Services" 10 "Not known"
label define region 1 "Abia" 2 "Adamawa" 3 "Akwa Ibom" 4 "Anambra" 5 "Bauchi" 6 "Bayelsa" 7 "Benue" 9 "Cross River" 10 "Delta" 11 "Ebonyi" 12 "Edo" 13 "Ekiti" 14 "Enugu" 15 "Gombe" 16 "Imo" 17 "Jigawa" 18 "Kaduna" 19 "Kano" 20 "Katsina" 21 "Kebbi" 22 "Kogi" 23 "Kwara" 24 "Lagos" 25 "Nasarawa" 26 "Niger" 27 "Ogun" 28 "Ondo" 29 "Osun" 30 "Oyo" 31 "Plateau" 32 "Rivers" 33 "Sokoto" 34 "Taraba" 35 "Yobe" 36 "Zamfara" 37 "FCT"
capture label values hhid .
capture label values region .
capture label values area .
capture label values strata .
capture label values psu .
capture label values weight .
capture label values hhsize .
capture label values exppc .
capture label values deflator .
capture label values exptot .
capture label values expfood .
capture label values poor .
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
capture label values cellphone .
label values region region
label values area area
label values sex sex
label values marital married
label values edlevel edlevel
label values poor ownhome electricity safewater toilet cellphone yesno
label variable hhid "Household number"
label variable region "State"
label variable area "Area"
label variable strata "Stratum"
label variable psu "Primary sampling unit"
label variable weight "Sampling weight of the household"
label variable hhsize "Household size"
label variable exppc "Expenditure per person, per year, in the average prices of the country"
label variable deflator "Price index of the place and the month (exppc is already divided by it)"
label variable exptot "Total consumption of the household, per year"
label variable expfood "Food expenditure of the household, per year"
label variable poor "Poor (national poverty line)"
label variable pline "National poverty line, per year"
label variable age "Age of the head"
label variable sex "Sex of the head"
label variable marital "Marital status of the head"
label variable edlevel "Level of education of the head"
label variable workers "Members from 15 to 60 years old"
label variable ownhome "Owns the dwelling"
label variable electricity "Has electricity"
label variable safewater "Has safe drinking water (tap, borehole, protected well)"
label variable toilet "Has improved toilets"
label variable cellphone "A member has a mobile phone"
keep hhid region area strata psu weight hhsize exppc deflator exptot expfood poor pline age sex marital edlevel workers ownhome electricity safewater toilet cellphone
order hhid region area strata psu weight hhsize exppc deflator exptot expfood poor pline age sex marital edlevel workers ownhome electricity safewater toilet cellphone
sort hhid
quietly compress
label data "Nigeria 2018/19, NLSS: households"
svyset psu [pweight = weight], strata(strata) singleunit(centered)
save "data/nigeria_2019.dta", replace

* ===== the persons, with the place, the weight and the expenditure of the household
use `people', clear
merge m:1 hhid using "data/nigeria_2019.dta", keepusing(region area strata psu weight hhsize exppc poor) keep(match) nogenerate
* --- the names and the codes of the variables
label drop _all
label define area 1 "Urban" 2 "Rural"
label define sex 1 "Male" 2 "Female"
label define married 1 "Single" 2 "Married" 3 "Widowed, separated or other"
label define edlevel 1 "Primary not completed" 2 "Primary" 3 "Lower secondary" 4 "Upper secondary" 5 "Vocational or technical" 6 "University"
label define farm 1 "No farm income" 2 "Less than 30% of income" 3 "30% of income or more"
label define yesno 0 "No" 1 "Yes"
label define sector 1 "Farming" 2 "Not farming" 3 "Not known"
label define industry 1 "Farming and fishing" 2 "Mining" 3 "Manufacturing" 4 "Electricity, water" 5 "Construction" 6 "Trade" 7 "Transport, communication" 8 "Finance, real estate" 9 "Services" 10 "Not known"
label define region 1 "Abia" 2 "Adamawa" 3 "Akwa Ibom" 4 "Anambra" 5 "Bauchi" 6 "Bayelsa" 7 "Benue" 9 "Cross River" 10 "Delta" 11 "Ebonyi" 12 "Edo" 13 "Ekiti" 14 "Enugu" 15 "Gombe" 16 "Imo" 17 "Jigawa" 18 "Kaduna" 19 "Kano" 20 "Katsina" 21 "Kebbi" 22 "Kogi" 23 "Kwara" 24 "Lagos" 25 "Nasarawa" 26 "Niger" 27 "Ogun" 28 "Ondo" 29 "Osun" 30 "Oyo" 31 "Plateau" 32 "Rivers" 33 "Sokoto" 34 "Taraba" 35 "Yobe" 36 "Zamfara" 37 "FCT"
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
label variable region "State"
label variable area "Area"
label variable strata "Stratum"
label variable psu "Primary sampling unit"
label variable weight "Sampling weight of the household"
label variable hhsize "Household size"
label variable exppc "Expenditure per person, per year, in the average prices of the country"
label variable poor "Poor (national poverty line)"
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
label data "Nigeria 2018/19, NLSS: persons"
svyset psu [pweight = weight], strata(strata) singleunit(centered)
save "data/nigeria_2019_ind.dta", replace
