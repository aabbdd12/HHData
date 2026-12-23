* The paths start from your working folder: put the original files of the producer in the folder raw/
* Armenia 2008, Integrated Living Conditions Survey (ILCS), Armstat
* From the original files of Armstat to two files: the households, and the persons (key: hhid)
* The SPSS files of Armstat (https://armstat.am) were first saved in Stata format: same values, simple names
version 17
set more off
set type double
tempfile people house

* ===== the persons
use "raw/Armenia/stata/persons_2008.dta", clear
rename recno hhid
rename (a1_1 age memnum) (sex_ age_ pid)
generate byte sex = sex_
generate age = age_
generate byte head = a1_2 == 1
recode a1_5 (2=1) (1 5=2) (3 4=3) (else=.), generate(marital)
* the labels of the levels of education are wrong in this file: the codes are those of the next years
recode a1_9 (1 2=1) (3=2) (4=3) (5 8=4) (6 7=5) (9 10=6) (else=.), generate(edlevel)
generate byte school = e2_7 < .   // the question gives the level attended now
replace school = . if age < 6
generate byte literate = a1_9 != 1 if a1_9 < . & age >= 15
rename unemployed une_
generate byte employed = empj == 1 if lra == 1
generate byte unemployed = une_ == 1 if lra == 1
keep hhid pid head age sex marital edlevel literate school employed unemployed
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
use "raw/Armenia/stata/households_2008.dta", clear
rename recno hhid
merge 1:1 hhid using `house', keep(master match) nogenerate

* --- the design
* the head can be absent from the persons present: the file of the households has the age, the sex and the education of the head
replace age = headage if headage > 0 & headage < .
replace sex = headsex if inlist(headsex, 1, 2)
recode headeduc (1 2=1) (3=2) (4=3) (5 8=4) (6 7=5) (9 10=6) (else=.), generate(_e)
replace edlevel = _e if _e < .
recode headmerstatus (2=1) (1 5=2) (3 4=3) (else=.), generate(_m)
replace marital = _m if _m < .

generate byte region = marz
generate byte area = cond(settlement == 2, 2, 1)
egen strata = group(region area)
rename memnal hhsize   // the members present: with the weight, they give the population of Armstat

* --- the standard of living (the amounts of the file are per month)
rename ea adeq
generate exppc = 12 * conaggt7 / adeq   // here the total of the household
generate exptot = exppc * adeq
egen _f = rowtotal(fdpurch fdcons fdout)
generate expfood = 12 * _f
generate inctot = 12 * totincome
generate byte poor = inlist(pov, 2, 3) if pov < .
generate pline = 12 * 25276

* --- the sources of income
egen _incwage = rowtotal(y_1)
generate incwage = 12 * _incwage
egen _incself = rowtotal(y_2)
generate incself = 12 * _incself
egen _incfarm = rowtotal(y_10)
generate incfarm = 12 * _incfarm
egen _inctrans = rowtotal(y_3 y_4 y_5 y_6 y_7 y_8 y_9 y_15 y_17 y_22 y_16)
generate inctrans = 12 * _inctrans
egen _remit = rowtotal(y_16)
generate remit = 12 * _remit
generate double _s = incfarm / inctot if inctot > 0
generate byte farm = cond(incfarm <= 0 | missing(incfarm), 1, cond(_s < .3, 2, 3)) if inctot < .

* --- the dwelling
generate byte runwater = c11 == 1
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
label define region 1 "Yerevan" 2 "Aragatsotn" 3 "Ararat" 4 "Armavir" 5 "Gegharkunik" 6 "Lori" 7 "Kotayk" 8 "Shirak" 9 "Syunik" 10 "Vayots Dzor" 11 "Tavush"
capture label values hhid .
capture label values region .
capture label values area .
capture label values strata .
capture label values weight .
capture label values hhsize .
capture label values adeq .
capture label values exppc .
capture label values exptot .
capture label values expfood .
capture label values inctot .
capture label values incfarm .
capture label values incwage .
capture label values incself .
capture label values inctrans .
capture label values remit .
capture label values farm .
capture label values poor .
capture label values pline .
capture label values age .
capture label values sex .
capture label values marital .
capture label values edlevel .
capture label values workers .
capture label values runwater .
label values region region
label values area area
label values farm farm
label values sex sex
label values marital married
label values edlevel edlevel
label values poor runwater yesno
label variable hhid "Household number"
label variable region "Region"
label variable area "Area"
label variable strata "Stratum"
label variable weight "Sampling weight of the household"
label variable hhsize "Household size"
label variable adeq "Number of adult equivalents"
label variable exppc "Expenditure per adult equivalent, per year"
label variable exptot "Total consumption of the household, per year"
label variable expfood "Food expenditure of the household, per year"
label variable inctot "Total income of the household, per year"
label variable incfarm "Income from farming"
label variable incwage "Wages"
label variable incself "Income from self-employment, not farming"
label variable inctrans "Transfers received, the money from abroad included"
label variable remit "Money received from abroad"
label variable farm "Weight of farming in the income"
label variable poor "Poor (national poverty line)"
label variable pline "National poverty line, per year"
label variable age "Age of the head"
label variable sex "Sex of the head"
label variable marital "Marital status of the head"
label variable edlevel "Level of education of the head"
label variable workers "Members from 15 to 60 years old"
label variable runwater "Has running water in the dwelling"
keep hhid region area strata weight hhsize adeq exppc exptot expfood inctot incfarm incwage incself inctrans remit farm poor pline age sex marital edlevel workers runwater
order hhid region area strata weight hhsize adeq exppc exptot expfood inctot incfarm incwage incself inctrans remit farm poor pline age sex marital edlevel workers runwater
sort hhid
quietly compress
label data "Armenia 2008, ILCS: households"
svyset _n [pweight = weight], strata(strata) singleunit(centered)
save "data/armenia_2008.dta", replace

* ===== the persons, with the place, the weight and the expenditure of the household
use `people', clear
merge m:1 hhid using "data/armenia_2008.dta", keepusing(region area strata weight hhsize exppc poor) keep(match) nogenerate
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
label define region 1 "Yerevan" 2 "Aragatsotn" 3 "Ararat" 4 "Armavir" 5 "Gegharkunik" 6 "Lori" 7 "Kotayk" 8 "Shirak" 9 "Syunik" 10 "Vayots Dzor" 11 "Tavush"
capture label values hhid .
capture label values pid .
capture label values region .
capture label values area .
capture label values strata .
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
label values region region
label values area area
label values sex sex
label values marital married
label values edlevel edlevel
label values poor literate school employed unemployed yesno
label variable hhid "Household number (the key of the two files)"
label variable pid "Number of the person in the household"
label variable region "Region"
label variable area "Area"
label variable strata "Stratum"
label variable weight "Sampling weight of the household"
label variable hhsize "Household size"
label variable exppc "Expenditure per adult equivalent, per year"
label variable poor "Poor (national poverty line)"
label variable age "Age"
label variable sex "Sex"
label variable marital "Marital status"
label variable edlevel "Level of education completed"
label variable literate "Can read and write"
label variable school "Goes to school or university"
label variable employed "Has a job"
label variable unemployed "Unemployed, wants to work"
keep hhid pid region area strata weight hhsize exppc poor age sex marital edlevel literate school employed unemployed
order hhid pid region area strata weight hhsize exppc poor age sex marital edlevel literate school employed unemployed
sort hhid pid
quietly compress
label data "Armenia 2008, ILCS: persons"
svyset hhid [pweight = weight], strata(strata) singleunit(centered)
save "data/armenia_2008_ind.dta", replace
