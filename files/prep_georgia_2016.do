* The paths start from your working folder: put the original files of the producer in the folder raw/
* Georgia 2016, Integrated Household Survey (IHS), Geostat
* From the original files of Geostat to two files: the households, and the persons (key: hhid)
* The SPSS files of Geostat (https://www.geostat.ge) were first saved in Stata format: same values
version 17
set more off
set type double
tempfile people house

* ===== the persons
use "raw/Georgia/stata/tblshinda02_2016.dta", clear
rename (uid memberno) (hhid pid)
generate byte head = relations == 1
generate byte sex = 3 - gender
recode maritalstatus (3=1) (1 2=2) (4 5 6=3) (else=.), generate(marital)
recode education (1 2=1) (3=2) (4=3) (5=4) (6 7 8=5) (9 10 11=6) (else=.), generate(edlevel)
generate byte literate = education != 1 if education < . & age >= 15
generate byte school = inlist(educationtype, 2, 3, 4, 5) if educationtype != 9 & age >= 6   // the kindergarten is left out
preserve
use "raw/Georgia/stata/tbl_ec_stat_05_2016.dta", clear
rename (uid memberno momusave_sul daqmomusave tvitdasaqm) (hhid pid employed employee selfemp)
generate byte unemployed = aqt == 1 & employed != 1
keep hhid pid employed unemployed employee selfemp
tempfile jobs
save `jobs'
restore
merge 1:1 hhid pid using `jobs', keep(master match) nogenerate
keep hhid pid head age sex marital edlevel literate school employed unemployed employee selfemp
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
use "raw/Georgia/stata/sysschedule_2016.dta", clear
foreach t in familysize tblexpenditures tblincomes tblshinda01 {
    merge 1:1 uid using "raw/Georgia/stata/`t'_2016.dta", keep(master match) nogenerate
}
* what the household has: one row per object in the original files
preserve
use "raw/Georgia/stata/tblshinda01_comfort_2016.dta", clear
generate byte electricity = comfort == 3
generate byte internet = comfort == 8
collapse (max) electricity internet, by(uid)
tempfile a b
save `a'
use "raw/Georgia/stata/tblshinda01_subjects_2016.dta", clear
generate byte cellphone = subject == 23 & quantity > 0 & quantity < .
collapse (max) cellphone, by(uid)
save `b'
restore
merge 1:1 uid using `a', keep(master match) nogenerate
merge 1:1 uid using `b', keep(master match) nogenerate
foreach v in electricity internet cellphone {
    replace `v' = 0 if missing(`v')
}
rename uid hhid
merge 1:1 hhid using `house', keep(master match) nogenerate

* --- the design: one row per household and per quarter. The same household can be in several quarters
egen byte quarter = group(quartno)
rename diaryid psu
recode regno (0=1) (1=2) (2=3) (3=4) (5=5) (7=6) (8=7) (9=8) (10 13=9) (11=10), generate(region)
rename urbanorrural area
egen strata = group(region area)
generate weight = weights / 4   // the weights of the four quarters give four times the population
rename familysize hhsize

* --- the standard of living (the amounts of the file are per month)
rename ed_skale_0_8 adeq   // the scale used by Geostat for poverty
generate exppc = 12 * mtlianimoxmareba_eqadscale_08
generate exptot = 12 * mtlianimoxmareba_
generate expfood = 12 * sursati__sasmeli__tambaqo
generate inctot = 12 * shemosavalisul
* the official line is not published in laris: this one gives the published poverty rate (22.0%) with this file
generate pline = 1823
generate byte poor = exppc < pline if exppc < .

* --- the sources of income
generate incwage = 12 * shemdaq
generate incself = 12 * shemtvitdasaqm
generate incfarm = 12 * shem_sof
generate remit = 12 * ucxoetidan
generate inctrans = 12 * (pensstipdaxm + ucxoetidan + axloblebisagan)
generate double _s = incfarm / inctot if inctot > 0
generate byte farm = cond(incfarm <= 0 | missing(incfarm), 1, cond(_s < .3, 2, 3)) if inctot < .

* --- the dwelling
generate byte ownhome = inlist(ownerofhome, 1, 3) if ownerofhome < 98
rename howmanyrooms rooms
generate byte runwater = watersource == 1 if watersource < .
generate byte toilet = inlist(typeoftoilet, 1, 2, 3) if typeoftoilet < .
generate land = cond(missing(wholeland), 0, wholeland)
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
label define region 1 "Kakheti" 2 "Tbilisi" 3 "Shida Kartli" 4 "Kvemo Kartli" 5 "Samtskhe-Javakheti" 6 "Adjara" 7 "Guria" 8 "Samegrelo-Zemo Svaneti" 9 "Imereti, Racha-Lechkhumi" 10 "Mtskheta-Mtianeti"
capture label values hhid .
capture label values quarter .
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
capture label values ownhome .
capture label values rooms .
capture label values electricity .
capture label values runwater .
capture label values toilet .
capture label values cellphone .
capture label values internet .
capture label values land .
label values region region
label values area area
label values farm farm
label values sex sex
label values marital married
label values edlevel edlevel
label values poor ownhome electricity runwater toilet cellphone internet yesno
label variable hhid "Household number"
label variable quarter "Quarter of the interview"
label variable region "Region"
label variable area "Area"
label variable strata "Stratum"
label variable psu "Household over the four quarters (DiaryID)"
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
label variable poor "Poor (line that gives the published rate)"
label variable pline "Poverty line that gives the published rate, per year"
label variable age "Age of the head"
label variable sex "Sex of the head"
label variable marital "Marital status of the head"
label variable edlevel "Level of education of the head"
label variable workers "Members from 15 to 60 years old"
label variable ownhome "Owns the dwelling"
label variable rooms "Number of rooms"
label variable electricity "Has electricity"
label variable runwater "Has running water in the dwelling"
label variable toilet "Has a flush toilet"
label variable cellphone "Has a mobile phone"
label variable internet "Has an internet connection"
label variable land "Land used for farming, in hectares"
keep hhid quarter region area strata psu weight hhsize adeq exppc exptot expfood inctot incfarm incwage incself inctrans remit farm poor pline age sex marital edlevel workers ownhome rooms electricity runwater toilet cellphone internet land
order hhid quarter region area strata psu weight hhsize adeq exppc exptot expfood inctot incfarm incwage incself inctrans remit farm poor pline age sex marital edlevel workers ownhome rooms electricity runwater toilet cellphone internet land
sort hhid
quietly compress
label data "Georgia 2016, IHS: households"
svyset psu [pweight = weight], strata(strata) singleunit(centered)
save "data/georgia_2016.dta", replace

* ===== the persons, with the place, the weight and the expenditure of the household
use `people', clear
merge m:1 hhid using "data/georgia_2016.dta", keepusing(region area strata psu weight hhsize exppc poor) keep(match) nogenerate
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
label define region 1 "Kakheti" 2 "Tbilisi" 3 "Shida Kartli" 4 "Kvemo Kartli" 5 "Samtskhe-Javakheti" 6 "Adjara" 7 "Guria" 8 "Samegrelo-Zemo Svaneti" 9 "Imereti, Racha-Lechkhumi" 10 "Mtskheta-Mtianeti"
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
label values region region
label values area area
label values sex sex
label values marital married
label values edlevel edlevel
label values poor literate school employed unemployed employee selfemp yesno
label variable hhid "Household number (the key of the two files)"
label variable pid "Number of the person in the household"
label variable region "Region"
label variable area "Area"
label variable strata "Stratum"
label variable psu "Household over the four quarters (DiaryID)"
label variable weight "Sampling weight of the household"
label variable hhsize "Household size"
label variable exppc "Expenditure per adult equivalent, per year"
label variable poor "Poor (line that gives the published rate)"
label variable age "Age"
label variable sex "Sex"
label variable marital "Marital status"
label variable edlevel "Level of education completed"
label variable literate "Can read and write"
label variable school "Goes to school or university"
label variable employed "Has a job"
label variable unemployed "Unemployed, wants to work"
label variable employee "Works for an employer"
label variable selfemp "Works for own account"
keep hhid pid region area strata psu weight hhsize exppc poor age sex marital edlevel literate school employed unemployed employee selfemp
order hhid pid region area strata psu weight hhsize exppc poor age sex marital edlevel literate school employed unemployed employee selfemp
sort hhid pid
quietly compress
label data "Georgia 2016, IHS: persons"
svyset psu [pweight = weight], strata(strata) singleunit(centered)
save "data/georgia_2016_ind.dta", replace
