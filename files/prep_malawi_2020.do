* The paths start from your working folder: put the original files of the producer in the folder raw/
* Malawi 2019/20, Fifth Integrated Household Survey (IHS5), National Statistical Office of Malawi
* From the original files of National Statistical Office of Malawi to two files: the households, and the persons (key: hhid)
* The files are those of the World Bank, catalog 3818 (https://microdata.worldbank.org/catalog/3818)
version 17
set more off
set type double
tempfile people house

* ===== the persons
use "raw/Malawi/used/hh_mod_b.dta", clear
merge 1:1 case_id PID using "raw/Malawi/used/hh_mod_c.dta", keep(master match) nogenerate
merge 1:1 case_id PID using "raw/Malawi/used/hh_mod_e.dta", keep(master match) nogenerate
rename (case_id PID hh_b03 hh_b05a) (hhid pid sex age)
generate byte head = hh_b04 == 1
recode hh_b24 (6=1) (1 2=2) (3 4 5=3) (else=.), generate(marital)
recode hh_c09 (1=1) (2=2) (3=3) (4 5=4) (6=5) (7 8 9=6) (else=.), generate(edlevel)
replace edlevel = 1 if hh_c06 == 2
generate byte literate = hh_c05_1 == 1 if hh_c05_1 < . & age >= 15
generate byte school = hh_c13 == 1 if hh_c06 < . & age >= 6
* the hours of the last 7 days: farm, livestock, fishing, business, casual work, wage work
egen _h = rowtotal(hh_e07a hh_e07b hh_e07c hh_e08 hh_e09 hh_e10 hh_e11)
generate byte employed = _h > 0 | hh_e14 == 1 if age >= 15
generate byte unemployed = employed == 0 & (hh_e17_1 == 1 | hh_e17_2 == 1) if age >= 15
* the main activity of the week; ganyu is casual paid work
generate byte employee = inlist(hh_e13_1a, 1, 5) if employed == 1 & hh_e13_1a < .
generate byte selfemp = hh_e13_1a == 2 if employed == 1 & hh_e13_1a < .
generate byte famwork = hh_e13_1a == 3 if employed == 1 & hh_e13_1a < .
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
use "raw/Malawi/used/ihs5_consumption_aggregate.dta", clear
rename case_id hhid
merge 1:1 hhid using `house', keep(master match) nogenerate
rename hhid case_id
merge 1:1 case_id using "raw/Malawi/used/hh_mod_f.dta", keep(master match) nogenerate
rename case_id hhid

* --- the design
drop area
rename (urban hh_wgt) (area weight)
egen psu = group(ea_id)
egen strata = group(district area)

* --- the standard of living, in the prices of April 2019
rename (rexpaggpc rexpagg rexp_cat01) (exppc exptot expfood)
generate deflator = price_indexL / 100

* --- the dwelling
generate byte ownhome = inlist(hh_f01, 1, 2) if hh_f01 < .
rename hh_f10 rooms
generate byte electricity = hh_f19 == 1 if hh_f19 < .
generate byte safewater = inlist(hh_f36, 1, 2, 3, 6, 7, 8, 9, 13, 15) if hh_f36 < .
generate byte toilet = inlist(hh_f41, 1, 2, 3, 6, 7, 9) if hh_f41 < .
generate byte cellphone = hh_f34 > 0 & hh_f34 < .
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
label define region 1 "North" 2 "Central" 3 "South"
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
capture label values rooms .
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
label variable region "Region"
label variable area "Area"
label variable strata "Stratum"
label variable psu "Primary sampling unit"
label variable weight "Sampling weight of the household"
label variable hhsize "Household size"
label variable exppc "Expenditure per person, per year, in the prices of April 2019"
label variable deflator "Price index of the place and the month (exppc is already divided by it)"
label variable exptot "Total consumption of the household, per year, in the prices of April 2019"
label variable expfood "Food expenditure of the household, per year, in the prices of April 2019"
label variable poor "Poor (national poverty line)"
label variable pline "National poverty line, per year"
label variable age "Age of the head"
label variable sex "Sex of the head"
label variable marital "Marital status of the head"
label variable edlevel "Level of education of the head"
label variable workers "Members from 15 to 60 years old"
label variable ownhome "Owns the dwelling"
label variable rooms "Number of rooms"
label variable electricity "Has electricity"
label variable safewater "Has safe drinking water (tap, borehole, protected well)"
label variable toilet "Has improved toilets"
label variable cellphone "A member has a mobile phone"
keep hhid region area strata psu weight hhsize exppc deflator exptot expfood poor pline age sex marital edlevel workers ownhome rooms electricity safewater toilet cellphone
order hhid region area strata psu weight hhsize exppc deflator exptot expfood poor pline age sex marital edlevel workers ownhome rooms electricity safewater toilet cellphone
sort hhid
quietly compress
label data "Malawi 2019/20, IHS5: households"
svyset psu [pweight = weight], strata(strata) singleunit(centered)
save "data/malawi_2020.dta", replace

* ===== the persons, with the place, the weight and the expenditure of the household
use `people', clear
merge m:1 hhid using "data/malawi_2020.dta", keepusing(region area strata psu weight hhsize exppc poor) keep(match) nogenerate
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
label define region 1 "North" 2 "Central" 3 "South"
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
label variable area "Area"
label variable strata "Stratum"
label variable psu "Primary sampling unit"
label variable weight "Sampling weight of the household"
label variable hhsize "Household size"
label variable exppc "Expenditure per person, per year, in the prices of April 2019"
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
label data "Malawi 2019/20, IHS5: persons"
svyset psu [pweight = weight], strata(strata) singleunit(centered)
save "data/malawi_2020_ind.dta", replace
