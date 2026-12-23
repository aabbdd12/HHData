* The paths start from your working folder: put the original files of the producer in the folder raw/
* Uganda 2019/20, Uganda National Panel Survey, wave 8 (UNPS), Uganda Bureau of Statistics
* From the original files of Uganda Bureau of Statistics to two files: the households, and the persons (key: hhid)
* The files are those of the World Bank, catalog 3902 (https://microdata.worldbank.org/catalog/3902)
version 17
set more off
set type double
tempfile people house

* ===== the persons
* the household number is a long text (strL) in some files: it is made a normal text, for the merges
foreach f in gsec1 gsec2 gsec4 gsec8 gsec9 gsec10_1 gsec14 pov2019_20 {
    use "raw/Uganda/used/`f'.dta", clear
    quietly compress hhid
    quietly save "raw/Uganda/used/_`f'.dta", replace
}
use "raw/Uganda/used/_gsec2.dta", clear
keep if inlist(h2q7, 1, 2)   // the usual members, as in the file of the poverty
merge 1:1 hhid pid using "raw/Uganda/used/_gsec4.dta", keep(master match) nogenerate
merge 1:1 hhid pid using "raw/Uganda/used/_gsec8.dta", keep(master match) nogenerate
rename (h2q3 h2q8) (sex age)
generate byte head = h2q4 == 1
recode h2q10 (5=1) (1 2=2) (3 4=3) (else=.), generate(marital)
recode s4q07 (10/16=1) (17 21 22 31/33=2) (23 34 35=3) (36=4) (41 51=5) (61=6) (else=.), generate(edlevel)
replace edlevel = 1 if s4q05 == 1
generate byte literate = inlist(s4q04, 4, 5) if s4q04 < . & age >= 15
generate byte school = s4q05 == 3 if s4q05 < . & age >= 6
generate byte employed = s8q04 == 1 | s8q06 == 1 | s8q08 == 1 | s8q10 == 1 | s8q12 == 1 | s8q15 == 1 if age >= 15 & s8q04 < .
generate byte unemployed = employed == 0 & (s8q16 == 1 | s8q17 == 1) if employed < .
* the main job of the week
generate byte employee = s8q22 == 1 if employed == 1 & s8q22 < .
generate byte selfemp = inlist(s8q22, 2, 3) if employed == 1 & s8q22 < .
generate byte famwork = inlist(s8q22, 4, 6) if employed == 1 & s8q22 < .
generate _i = floor(h8q20b_oneDigit / 10000) if employed == 1
recode _i (1=1) (2=2) (3=3) (4 5=4) (6=5) (7=6) (8 10=7) (11 12=8) (9 13/21=9) (else=.), generate(industry)
generate byte sector = cond(industry == 1, 1, 2) if industry < .
keep hhid pid head age sex marital edlevel literate school employed unemployed employee selfemp famwork sector industry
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
use "raw/Uganda/used/_gsec14.dta", clear
generate byte _own = inlist(h14q03, 1, 4, 5)
generate byte cellphone = h14q02 == 16 & _own
generate byte internet = h14q02 == 18 & _own
collapse (max) cellphone internet, by(hhid)
merge 1:1 hhid using `house', nogenerate
save `house', replace
use "raw/Uganda/used/_gsec1.dta", clear
* the file has no number of the enumeration area: the parish is taken
egen psu = group(district s1aq03a s1aq04a), missing
keep hhid psu wgt
merge 1:1 hhid using "raw/Uganda/used/_pov2019_20.dta", keep(match) nogenerate
keep if welfare > 0 & welfare < .   // 12 households have no expenditure
merge 1:1 hhid using `house', keep(master match) nogenerate
merge 1:1 hhid using "raw/Uganda/used/_gsec9.dta", keep(master match) nogenerate
merge 1:1 hhid using "raw/Uganda/used/_gsec10_1.dta", keep(master match) nogenerate

* --- the design
egen strata = group(region urban)
recode urban (1=1) (0=2), generate(area)
rename (wgt hsize equiv) (weight hhsize adeq)

* --- the standard of living: per month in the file, in the prices of 2009/10
generate exppc = 12 * welfare
generate exptot = 12 * nrrexp30
generate pline = 12 * spline
rename poor_2020 poor

* --- the dwelling
generate byte ownhome = h9q02 == 10 if h9q02 < .
generate byte electricity = s10q01 == 1 | s10q06 == 1 if s10q01 < .
generate byte safewater = inrange(h9q07, 10, 15) | inlist(h9q07, 20, 21, 22) if h9q07 < .
generate byte toilet = inlist(h9q22, 11, 12, 13, 21, 22, 31) if h9q22 < .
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
label define region 1 "Central" 2 "Eastern" 3 "Northern" 4 "Western"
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
capture label values internet .
label values region region
label values area area
label values sex sex
label values marital married
label values edlevel edlevel
label values poor ownhome electricity safewater toilet cellphone internet yesno
label variable hhid "Household number"
label variable region "Region"
label variable area "Area"
label variable strata "Stratum"
label variable psu "Parish (the file has no enumeration area)"
label variable weight "Sampling weight of the household"
label variable hhsize "Household size"
label variable adeq "Number of adult equivalents"
label variable exppc "Expenditure per adult equivalent, per year, in the prices of 2009/10"
label variable exptot "Total consumption of the household, per year, in the prices of the survey"
label variable poor "Poor (national poverty line)"
label variable pline "National poverty line of the region, per adult and per year, in the prices of 2009/10"
label variable age "Age of the head"
label variable sex "Sex of the head"
label variable marital "Marital status of the head"
label variable edlevel "Level of education of the head"
label variable workers "Members from 15 to 60 years old"
label variable ownhome "Owns the dwelling"
label variable electricity "Has electricity: the grid or a generator"
label variable safewater "Has safe drinking water (tap, borehole, protected well)"
label variable toilet "Has improved toilets"
label variable cellphone "A member has a mobile phone"
label variable internet "Has an internet connection"
keep hhid region area strata psu weight hhsize adeq exppc exptot poor pline age sex marital edlevel workers ownhome electricity safewater toilet cellphone internet
order hhid region area strata psu weight hhsize adeq exppc exptot poor pline age sex marital edlevel workers ownhome electricity safewater toilet cellphone internet
sort hhid
quietly compress
label data "Uganda 2019/20, UNPS: households"
svyset psu [pweight = weight], strata(strata) singleunit(centered)
save "data/uganda_2020.dta", replace

* ===== the persons, with the place, the weight and the expenditure of the household
use `people', clear
merge m:1 hhid using "data/uganda_2020.dta", keepusing(region area strata psu weight hhsize exppc poor) keep(match) nogenerate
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
label define region 1 "Central" 2 "Eastern" 3 "Northern" 4 "Western"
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
capture label values sector .
capture label values industry .
label values region region
label values area area
label values sex sex
label values marital married
label values edlevel edlevel
label values sector sector
label values industry industry
label values poor literate school employed unemployed employee selfemp famwork yesno
label variable hhid "Household number (the key of the two files)"
label variable pid "Number of the person in the household"
label variable region "Region"
label variable area "Area"
label variable strata "Stratum"
label variable psu "Parish (the file has no enumeration area)"
label variable weight "Sampling weight of the household"
label variable hhsize "Household size"
label variable exppc "Expenditure per adult equivalent, per year, in the prices of 2009/10"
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
label variable sector "Farming or not"
label variable industry "Industry"
keep hhid pid region area strata psu weight hhsize exppc poor age sex marital edlevel literate school employed unemployed employee selfemp famwork sector industry
order hhid pid region area strata psu weight hhsize exppc poor age sex marital edlevel literate school employed unemployed employee selfemp famwork sector industry
sort hhid pid
quietly compress
label data "Uganda 2019/20, UNPS: persons"
svyset psu [pweight = weight], strata(strata) singleunit(centered)
save "data/uganda_2020_ind.dta", replace
