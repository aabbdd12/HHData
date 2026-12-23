* The paths start from your working folder: put the original files of the producer in the folder raw/
* Burkina Faso 2014, Enquête Multisectorielle Continue (EMC), INSD
* From the original files of INSD to two files: the households, and the persons (key: hhid)
* The files are those of the World Bank, catalog 2538 (https://microdata.worldbank.org/catalog/2538)
version 17
set more off
set type double
tempfile people house

* ===== the persons
use "raw/BurkinaFaso/used/p1_individu.dta", clear
merge 1:1 zd menage numind using "raw/BurkinaFaso/used/p1_emploi.dta", keepusing(W01 W02 W03 W06 W12a W23) keep(master match) nogenerate
generate double hhid = zd * 1000 + menage
rename (numind B4) (pid age)
generate byte head = B5 == 1
generate byte sex = B2 if inlist(B2, 1, 2)
recode B6 (4=1) (1 2 3=2) (5 6=3) (else=.), generate(marital)
recode B14 (1 2=1) (3=2) (4=3) (5=4) (6=5) (7=6) (else=.), generate(edlevel)
replace edlevel = . if age < 6
generate byte literate = B11 == 1 if inlist(B11, 1, 2) & age >= 15
generate byte school = B15A == 1 if inlist(B15A, 1, 2) & age >= 6
* a job in the last seven days, or a job kept during an absence. The housework does not count
generate byte employed = W01 == 3 | inrange(W02, 1, 6) | W03 == 1 if inlist(W01, 1, 2, 3) & age >= 6
generate byte unemployed = employed == 0 & W06 == 1 if employed < .
generate byte employee = inrange(W23, 1, 5) if employed == 1 & W23 < 99
generate byte selfemp = inrange(W23, 6, 8) if employed == 1 & W23 < 99
generate byte famwork = W23 == 10 if employed == 1 & W23 < 99
recode W12a (1 2=1) (3=2) (4=3) (5=4) (6=5) (7=6) (9=7) (10 11=8) (8 12/17=9) (else=.), generate(industry)
replace industry = . if employed != 1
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
* the money and the goods received from other households
tempfile gifts phone shock
use "raw/BurkinaFaso/used/p2_transfert_recu.dta", clear
capture destring T12, replace force
generate inctrans = T12
generate remit = T12 if inlist(T10, 5, 6) | inrange(T10, 8, 12)
collapse (sum) inctrans remit, by(hhid)
save `gifts'
use "raw/BurkinaFaso/used/p4_education.dta", clear
generate double hhid = zd * 1000 + menage
generate byte cellphone = ET26 == 1 if inlist(ET26, 1, 2)
collapse (max) cellphone, by(hhid)
save `phone'
use "raw/BurkinaFaso/used/p3_chocs.dta", clear
generate double hhid = zd * 1000 + menage
generate byte shocks = CS1 == 1 if inlist(CS1, 1, 2)
collapse (max) shocks, by(hhid)
save `shock'
use "raw/BurkinaFaso/used/p1_logement.dta", clear
generate double hhid = zd * 1000 + menage
keep hhid L03 L08 L09 L12 L15 L18
merge 1:1 hhid using `house', keep(master match) nogenerate
save `house', replace

* the file of the welfare, made by the INSD
use "raw/BurkinaFaso/used/welfare.dta", clear
foreach f in house gifts phone shock {
    merge 1:1 hhid using ``f'', keep(master match) nogenerate
}

* --- the design
rename (milieu strate grappe hhweight) (area strata psu weight)

* --- the standard of living
rename pcexp exppc
rename (deptotnd dalim zref deflateur) (exptot expfood pline deflator)
generate byte poor = exppc < pline
replace inctrans = 0 if missing(inctrans)
replace remit = 0 if missing(remit)

* --- the head
replace age = hage
replace sex = hgender
recode hmstat (1=1) (2 3 6=2) (4 5=3), generate(_m)
replace marital = _m
replace edlevel = heduc

* --- the dwelling
generate byte ownhome = inlist(L15, 1, 2) if inrange(L15, 1, 7)
rename L03 rooms
replace rooms = . if rooms > 50 | rooms < 1
generate byte electricity = inlist(L08, 3, 4, 5) if inrange(L08, 1, 10)
generate byte runwater = inlist(L09, 7, 8) if inrange(L09, 1, 10)
generate byte safewater = inrange(L09, 4, 9) if inrange(L09, 1, 10)
generate byte toilet = inrange(L12, 1, 5) if inrange(L12, 1, 9)
generate byte internet = L18 == 1 if inlist(L18, 1, 2)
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
label define region 1 "Hauts-Bassins" 2 "Boucle du Mouhoun" 3 "Sahel" 4 "Est" 5 "Sud-Ouest" 6 "Centre-Nord" 7 "Centre-Ouest" 8 "Plateau-Central" 9 "Nord" 10 "Centre-Est" 11 "Centre" 12 "Cascades" 13 "Centre-Sud"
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
capture label values inctrans .
capture label values remit .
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
capture label values safewater .
capture label values toilet .
capture label values cellphone .
capture label values internet .
capture label values shocks .
label values region region
label values area area
label values sex sex
label values marital married
label values edlevel edlevel
label values poor ownhome electricity runwater safewater toilet cellphone internet shocks yesno
label variable hhid "Household number"
label variable region "Region"
label variable area "Area"
label variable strata "Stratum"
label variable psu "Primary sampling unit"
label variable weight "Sampling weight of the household"
label variable hhsize "Household size"
label variable exppc "Expenditure per person, in the prices of Ouagadougou, per year"
label variable deflator "Price index of the place (exppc is already divided by it)"
label variable exptot "Total consumption of the household, per year"
label variable expfood "Food expenditure of the household, per year"
label variable inctrans "Received from other households, per year"
label variable remit "Received from abroad, per year"
label variable poor "Poor (national poverty line)"
label variable pline "National poverty line, per year"
label variable age "Age of the head"
label variable sex "Sex of the head"
label variable marital "Marital status of the head"
label variable edlevel "Level of school reached by the head"
label variable workers "Members from 15 to 60 years old"
label variable ownhome "Owns the dwelling"
label variable rooms "Number of rooms"
label variable electricity "Light from the grid, the sun or a generator"
label variable runwater "Has running water in the dwelling"
label variable safewater "Drinks water from a tap or a borehole"
label variable toilet "Has improved toilets"
label variable cellphone "A member has a mobile phone"
label variable internet "Has an internet connection"
label variable shocks "Suffered a shock in the year"
keep hhid region area strata psu weight hhsize exppc deflator exptot expfood inctrans remit poor pline age sex marital edlevel workers ownhome rooms electricity runwater safewater toilet cellphone internet shocks
order hhid region area strata psu weight hhsize exppc deflator exptot expfood inctrans remit poor pline age sex marital edlevel workers ownhome rooms electricity runwater safewater toilet cellphone internet shocks
sort hhid
quietly compress
label data "Burkina Faso 2014, EMC: households"
svyset psu [pweight = weight], strata(strata) singleunit(centered)
save "data/burkina_faso_2014.dta", replace

* ===== the persons, with the place, the weight and the expenditure of the household
use `people', clear
merge m:1 hhid using "data/burkina_faso_2014.dta", keepusing(region area strata psu weight hhsize exppc poor) keep(match) nogenerate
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
label define region 1 "Hauts-Bassins" 2 "Boucle du Mouhoun" 3 "Sahel" 4 "Est" 5 "Sud-Ouest" 6 "Centre-Nord" 7 "Centre-Ouest" 8 "Plateau-Central" 9 "Nord" 10 "Centre-Est" 11 "Centre" 12 "Cascades" 13 "Centre-Sud"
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
label variable psu "Primary sampling unit"
label variable weight "Sampling weight of the household"
label variable hhsize "Household size"
label variable exppc "Expenditure per person, in the prices of Ouagadougou, per year"
label variable poor "Poor (national poverty line)"
label variable age "Age"
label variable sex "Sex"
label variable marital "Marital status"
label variable edlevel "Level of school reached"
label variable literate "Can read and write"
label variable school "Goes to school or university"
label variable employed "Has a job"
label variable unemployed "Unemployed, wants to work"
label variable employee "Works for an employer"
label variable selfemp "Works for own account"
label variable famwork "Works for the family without pay"
label variable sector "Farming or not"
label variable industry "Industry"
keep hhid pid region area strata psu weight hhsize exppc poor age sex marital edlevel literate school employed unemployed employee selfemp famwork sector industry
order hhid pid region area strata psu weight hhsize exppc poor age sex marital edlevel literate school employed unemployed employee selfemp famwork sector industry
sort hhid pid
quietly compress
label data "Burkina Faso 2014, EMC: persons"
svyset psu [pweight = weight], strata(strata) singleunit(centered)
save "data/burkina_faso_2014_ind.dta", replace
