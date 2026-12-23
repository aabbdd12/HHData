* The paths start from your working folder: put the original files of the producer in the folder raw/
* Panama 2008, Encuesta de Niveles de Vida (ENV), Ministerio de Economía y Finanzas
* From the harmonized files of FAO RuLIS (2018) to two files: the households, and the persons (key: hhid)
version 17
set more off
use hhid region urban weight_hh hhsize pcexp hhexp foodexp totincome agrincome agr_wge nonagr_wge selfemp transfer int_rem poor agehead femhead maritalshead educhead flabor mlabor ownhome roomsno electricity runwater safewater toilet cellphone internet TLU_total dliv_prod ag_part psu using "raw/RuLIS DATA/Panama08/Data/hh_final.dta", clear

* --- the design
rename weight_hh weight
generate byte area = cond(urban == 1, 1, 2) if urban < .
label define area 1 "Urban" 2 "Rural"
label values area area
egen strata = group(region area)
egen long psu_ = group(strata psu)
drop psu
rename psu_ psu
label values region
label define reg_ 1 `"Bocas del Toro"'
label define reg_ 2 `"Coclé"', add
label define reg_ 3 `"Colón"', add
label define reg_ 4 `"Chiriquí"', add
label define reg_ 5 `"Darién"', add
label define reg_ 6 `"Herrera"', add
label define reg_ 7 `"Los Santos"', add
label define reg_ 8 `"Panamá"', add
label define reg_ 9 `"Veraguas"', add
label define reg_ 10 `"Kuna Yala"', add
label define reg_ 11 `"Emberá"', add
label define reg_ 12 `"Ngäbe-Buglé"', add
label values region reg_

* --- the standard of living
rename pcexp exppc
generate double pline = 1125.6
rename (hhexp foodexp totincome agrincome selfemp transfer int_rem agehead educhead maritalshead roomsno TLU_total) (exptot expfood inctot incfarm incself inctrans remit age educ marital rooms livestock)

* --- the head, the household, the codes
egen double incwage = rowtotal(agr_wge nonagr_wge), missing
drop agr_wge nonagr_wge
generate byte sex = femhead + 1
label define sex 1 "Male" 2 "Female"
label values sex sex
drop femhead
label define married 1 "Single" 2 "Married" 3 "Widowed, separated or other"
label values marital married
generate byte farm = 4 - ag_part
label define farm 1 "No farm income" 2 "Less than 30% of income" 3 "30% of income or more"
label values farm farm
drop ag_part
generate workers = flabor + mlabor
drop flabor mlabor
replace livestock = 0 if missing(livestock) & dliv_prod == 0   // no livestock: 0 unit, and not a missing value
drop dliv_prod
label define yesno 0 "No" 1 "Yes"
label values poor ownhome electricity runwater safewater toilet cellphone internet yesno
drop urban

* --- the names of the variables
label variable exppc "Expenditure per person, per year"
label variable hhid "Household number"
label variable region "Region"
label variable area "Area"
label variable strata "Stratum"
label variable psu "Primary sampling unit"
label variable weight "Sampling weight of the household"
label variable hhsize "Household size"
label variable exptot "Total expenditure of the household, per year"
label variable expfood "Food expenditure of the household, per year"
label variable inctot "Total income of the household, per year"
label variable incfarm "Income from farming"
label variable incwage "Wages"
label variable incself "Income from self-employment, not farming"
label variable inctrans "Transfers received"
label variable remit "Money received from abroad"
label variable farm "Weight of farming in the income"
label variable poor "Poor (national poverty line)"
label variable pline "National poverty line"
label variable age "Age of the head"
label variable sex "Sex of the head"
label variable marital "Marital status of the head"
label variable educ "Years of education of the head"
label variable workers "Members from 15 to 60 years old"
label variable ownhome "Owns the dwelling"
label variable rooms "Number of rooms"
label variable electricity "Has electricity"
label variable runwater "Has running water"
label variable safewater "Has safe drinking water"
label variable toilet "Has improved toilets"
label variable cellphone "Has a mobile phone"
label variable internet "Has an internet connection"
label variable livestock "Livestock, in tropical units"
quietly label dir
foreach s in `r(names)' {
    if !inlist("`s'", "reg_", "area", "yesno", "sex", "married", "farm") label drop `s'
}
order hhid region area strata psu weight hhsize exppc exptot expfood inctot incfarm incwage incself inctrans remit farm poor pline age sex marital educ workers ownhome rooms electricity runwater safewater toilet cellphone internet livestock
keep hhid region area strata psu weight hhsize exppc exptot expfood inctot incfarm incwage incself inctrans remit farm poor pline age sex marital educ workers ownhome rooms electricity runwater safewater toilet cellphone internet livestock
sort hhid
quietly compress
label data "Panama 2008, ENV: households"
svyset psu [pweight = weight], strata(strata) singleunit(centered)
save "data/panama_2008.dta", replace

* --- the persons
use hhid id_code age sex lit_pop tot_employment rtot_unemployment employees self_employment contr_family_workers industry1 industry10 NEET using "raw/RuLIS DATA/Panama08/Data/Individual_final.dta", clear
rename (id_code lit_pop tot_employment rtot_unemployment employees self_employment contr_family_workers industry1 industry10 NEET) (pid literate employed unemployed employee selfemp famwork sector industry neet)
foreach v of varlist literate employed unemployed employee selfemp famwork sector industry neet age sex {
    label values `v'
}
label drop _all
label define sex 1 "Male" 2 "Female"
label values sex sex
label define yesno 0 "No" 1 "Yes"
label values literate employed unemployed employee selfemp famwork neet yesno
label define sector 1 "Farming" 2 "Not farming" 3 "Not known"
label values sector sector
label define industry 1 "Farming and fishing" 2 "Mining" 3 "Manufacturing" 4 "Electricity, water" 5 "Construction" 6 "Trade" 7 "Transport, communication" 8 "Finance, real estate" 9 "Services" 10 "Not known"
label values industry industry
label variable pid "Number of the person in the household"
label variable age "Age"
label variable sex "Sex"
label variable literate "Can read and write"
label variable employed "Has a job"
label variable unemployed "Unemployed, wants to work"
label variable employee "Works for an employer"
label variable selfemp "Works for own account"
label variable famwork "Works for the family without pay"
label variable sector "Farming or not"
label variable industry "Industry"
label variable neet "No job, no school, no training"
label variable hhid "Household number (the key of the two files)"
merge m:1 hhid using "data/panama_2008.dta", keepusing(region area strata psu weight hhsize exppc poor pline) keep(match) nogenerate
order hhid pid region area strata psu weight hhsize exppc poor pline age sex literate employed unemployed employee selfemp famwork sector industry neet
sort hhid pid
quietly compress
label data "Panama 2008, ENV: persons"
svyset psu [pweight = weight], strata(strata) singleunit(centered)
save "data/panama_2008_ind.dta", replace
