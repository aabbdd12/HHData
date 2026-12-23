* The paths start from your working folder: put the original files of the producer in the folder raw/
* Peru 2010, Encuesta Nacional de Hogares (ENAHO), Instituto Nacional de Estadística e Informática (INEI)
* From the harmonized files of FAO RuLIS (2018) to two files: the households, and the persons (key: hhid)
version 17
set more off
use hhid region urban weight_hh hhsize pcexp hhexp foodexp totincome agrincome agr_wge nonagr_wge selfemp transfer int_rem poor agehead femhead maritalshead educhead flabor mlabor ownhome roomsno electricity runwater safewater toilet cellphone internet agricultural_land TLU_total dliv_prod ag_part using "raw/RuLIS DATA/Peru10/Data/hh_final.dta", clear

* --- the design
rename weight_hh weight
generate byte area = cond(urban == 1, 1, 2) if urban < .
label define area 1 "Urban" 2 "Rural"
label values area area
egen strata = group(region area)
label values region
label define reg_ 1 `"North coast"'
label define reg_ 2 `"Central coast"', add
label define reg_ 3 `"South coast"', add
label define reg_ 4 `"North highlands"', add
label define reg_ 5 `"Central highlands"', add
label define reg_ 6 `"South highlands"', add
label define reg_ 7 `"Jungle"', add
label define reg_ 8 `"Metropolitan Lima"', add
label values region reg_

* --- the standard of living
rename pcexp exppc
replace poor = . if missing(exppc)   // no expenditure: not known, and not "not poor"
* the line changes with the region and the area; found from the data: the limit between the poor and the others
generate double pline = .
replace pline = 2487 if region == 1 & urban == 0
replace pline = 3152 if region == 1 & urban == 1
replace pline = 2490 if region == 2 & urban == 0
replace pline = 3150 if region == 2 & urban == 1
replace pline = 2509 if region == 3 & urban == 0
replace pline = 3148 if region == 3 & urban == 1
replace pline = 2293 if region == 4 & urban == 0
replace pline = 2315 if region == 4 & urban == 1
replace pline = 2294 if region == 5 & urban == 0
replace pline = 2716 if region == 5 & urban == 1
replace pline = 2294 if region == 6 & urban == 0
replace pline = 2713 if region == 6 & urban == 1
replace pline = 2304 if region == 7 & urban == 0
replace pline = 2909 if region == 7 & urban == 1
replace pline = 4029 if region == 8 & urban == 1
rename (hhexp foodexp totincome agrincome selfemp transfer int_rem agehead educhead maritalshead roomsno TLU_total agricultural_land) (exptot expfood inctot incfarm incself inctrans remit age educ marital rooms livestock land)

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
label variable land "Farm land, in hectares"
label variable livestock "Livestock, in tropical units"
quietly label dir
foreach s in `r(names)' {
    if !inlist("`s'", "reg_", "area", "yesno", "sex", "married", "farm") label drop `s'
}
order hhid region area strata weight hhsize exppc exptot expfood inctot incfarm incwage incself inctrans remit farm poor pline age sex marital educ workers ownhome rooms electricity runwater safewater toilet cellphone internet land livestock
keep hhid region area strata weight hhsize exppc exptot expfood inctot incfarm incwage incself inctrans remit farm poor pline age sex marital educ workers ownhome rooms electricity runwater safewater toilet cellphone internet land livestock
sort hhid
quietly compress
label data "Peru 2010, ENAHO: households"
svyset _n [pweight = weight], strata(strata) singleunit(centered)
save "data/peru_2010.dta", replace

* --- the persons
use hhid id_code age sex lit_pop tot_employment rtot_unemployment employees self_employment contr_family_workers industry1 industry10 NEET using "raw/RuLIS DATA/Peru10/Data/Individual_final.dta", clear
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
merge m:1 hhid using "data/peru_2010.dta", keepusing(region area strata weight hhsize exppc poor pline) keep(match) nogenerate
order hhid pid region area strata weight hhsize exppc poor pline age sex literate employed unemployed employee selfemp famwork sector industry neet
sort hhid pid
quietly compress
label data "Peru 2010, ENAHO: persons"
svyset hhid [pweight = weight], strata(strata) singleunit(centered)
save "data/peru_2010_ind.dta", replace
