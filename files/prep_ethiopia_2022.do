* The paths start from your working folder: put the original files of the producer in the folder raw/
* Ethiopia 2021/22, Ethiopian Socioeconomic Panel Survey (ESPS), Ethiopian Statistical Service
* From the original files of Ethiopian Statistical Service to two files: the households, and the persons (key: hhid)
* The files are those of the World Bank, catalog 6161 (https://microdata.worldbank.org/catalog/6161)
version 17
set more off
set type double
tempfile people house

* ===== the persons
use "raw/Ethiopia/used/sect1_hh_w5.dta", clear
drop if s1q05 == 2   // has left the household
merge 1:1 household_id individual_id using "raw/Ethiopia/used/sect2_hh_w5.dta", keep(master match) nogenerate
merge 1:1 household_id individual_id using "raw/Ethiopia/used/sect4_hh_w5.dta", keep(master match) nogenerate
rename (household_id individual_id s1q02 s1q03a) (hhid pid sex age)
generate byte head = s1q01 == 1
recode s1q09 (1=1) (2 3 7=2) (4 5 6=3) (else=.), generate(marital)
* the primary school has 8 grades
recode s2q06 (0/7 93/98=1) (8 9 21=2) (10 11 22 23=3) (12 24=4) (13/18 25/33=5) (19 20 34 35=6) (else=.), generate(edlevel)
replace edlevel = 1 if s2q04 == 2
generate byte literate = s2q03 == 1 if s2q03 < . & age >= 15
generate byte school = s2q07 == 1 if s2q04 < . & age >= 6
generate byte employed = s4q05 == 1 | s4q08 == 1 | s4q10 == 1 | s4q12 == 1 | s4q14 == 1 | s4q23 == 1 if age >= 15 & s4q05 < .
generate byte unemployed = employed == 0 & s4q24 == 1 if employed < .
generate byte employee = s4q10 == 1 | s4q12 == 1 if employed == 1
generate byte selfemp = s4q08 == 1 & employee == 0 if employed == 1
generate byte famwork = s4q05 == 1 & employee == 0 & selfemp == 0 if employed == 1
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
use "raw/Ethiopia/used/cons_agg_w5.dta", clear
merge 1:1 household_id using "raw/Ethiopia/used/sect10a_hh_w5.dta", keep(master match) nogenerate
rename household_id hhid
merge 1:1 hhid using `house', keep(master match) nogenerate

* --- the design
egen psu = group(ea_id)
egen strata = group(saq01 saq14)
recode saq14 (1=2) (2=1), generate(area)
rename (saq01 pw_w5 hh_size adulteq) (region weight hhsize adeq)

* --- the standard of living: the prices of 2022, the same for all regions
rename (spat_totcons_aeq total_cons_ann) (exppc exptot)
generate expfood = food_cons_ann + fafh_cons_ann
* no line is published with this survey: the national line of 2016 (7,184 birr per adult and per year)
* is brought to 2022 with the consumer price index (221.0 in 2016, 659.2 in 2022)
generate pline = round(7184 * 659.2 / 221.0)
generate byte poor = exppc < pline

* --- the dwelling
generate byte ownhome = s10aq02 == 1 if s10aq02 < .
rename s10aq06 rooms
generate byte electricity = inrange(s10aq34, 1, 4) if s10aq34 < .
generate _w = cond(s10aq26 == 1, s10aq27, s10aq21)   // the dry season
generate byte safewater = inlist(_w, 1, 2, 3, 4, 5, 6) | inlist(_w, 8, 10, 11, 12, 14) if _w < .
generate byte toilet = inlist(s10aq12, 1, 2, 3, 6, 9, 11, 13) if s10aq12 < .
generate byte cellphone = s10aq41 == 1 if s10aq41 < .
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
label define region 2 "Afar" 3 "Amhara" 4 "Oromia" 5 "Somali" 6 "Benishangul Gumuz" 7 "SNNP" 12 "Gambela" 13 "Harar" 14 "Addis Ababa" 15 "Dire Dawa"
capture label values hhid .
capture label values region .
capture label values area .
capture label values strata .
capture label values psu .
capture label values weight .
capture label values hhsize .
capture label values adeq .
capture label values exppc .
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
label variable adeq "Number of adult equivalents"
label variable exppc "Expenditure per adult equivalent, per year, in the prices of the whole country"
label variable exptot "Total consumption of the household, per year"
label variable expfood "Food expenditure of the household, per year"
label variable poor "Poor (national line of 2016, brought to 2022)"
label variable pline "National line of 2016 brought to 2022, per adult and per year"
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
label variable cellphone "A member has a phone"
keep hhid region area strata psu weight hhsize adeq exppc exptot expfood poor pline age sex marital edlevel workers ownhome rooms electricity safewater toilet cellphone
order hhid region area strata psu weight hhsize adeq exppc exptot expfood poor pline age sex marital edlevel workers ownhome rooms electricity safewater toilet cellphone
sort hhid
quietly compress
label data "Ethiopia 2021/22, ESPS: households"
svyset psu [pweight = weight], strata(strata) singleunit(centered)
save "data/ethiopia_2022.dta", replace

* ===== the persons, with the place, the weight and the expenditure of the household
use `people', clear
merge m:1 hhid using "data/ethiopia_2022.dta", keepusing(region area strata psu weight hhsize exppc poor) keep(match) nogenerate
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
label define region 2 "Afar" 3 "Amhara" 4 "Oromia" 5 "Somali" 6 "Benishangul Gumuz" 7 "SNNP" 12 "Gambela" 13 "Harar" 14 "Addis Ababa" 15 "Dire Dawa"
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
label variable exppc "Expenditure per adult equivalent, per year, in the prices of the whole country"
label variable poor "Poor (national line of 2016, brought to 2022)"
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
label data "Ethiopia 2021/22, ESPS: persons"
svyset psu [pweight = weight], strata(strata) singleunit(centered)
save "data/ethiopia_2022_ind.dta", replace
