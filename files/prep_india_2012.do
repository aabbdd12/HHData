* The paths start from your working folder: put the original files of the producer in the folder raw/
* India 2011/12, India Human Development Survey II (IHDS II), NCAER and University of Maryland
* From the harmonized files of FAO RuLIS (2018) to two files: the households, and the persons (key: hhid)
version 17
set more off
use hhid region urban weight_hh hhsize pcexp hhexp foodexp totincome agrincome agr_wge nonagr_wge selfemp transfer int_rem poor agehead femhead maritalshead educhead flabor mlabor cellphone agricultural_land TLU_total dliv_prod ag_part using "raw/RuLIS DATA/India12/Data/hh_final.dta", clear

* --- the design
rename weight_hh weight
generate byte area = cond(urban == 1, 1, 2) if urban < .
label define area 1 "Urban" 2 "Rural"
label values area area
egen strata = group(region area)
label values region
label define reg_ 1 `"Jammu and Kashmir"'
label define reg_ 2 `"Himachal Pradesh"', add
label define reg_ 3 `"Punjab"', add
label define reg_ 4 `"Chandigarh"', add
label define reg_ 5 `"Uttarakhand"', add
label define reg_ 6 `"Haryana"', add
label define reg_ 7 `"Delhi"', add
label define reg_ 8 `"Rajasthan"', add
label define reg_ 9 `"Uttar Pradesh"', add
label define reg_ 10 `"Bihar"', add
label define reg_ 11 `"Sikkim"', add
label define reg_ 12 `"Arunachal Pradesh"', add
label define reg_ 13 `"Nagaland"', add
label define reg_ 14 `"Manipur"', add
label define reg_ 15 `"Mizoram"', add
label define reg_ 16 `"Tripura"', add
label define reg_ 17 `"Meghalaya"', add
label define reg_ 18 `"Assam"', add
label define reg_ 19 `"West Bengal"', add
label define reg_ 20 `"Jharkhand"', add
label define reg_ 21 `"Odisha"', add
label define reg_ 22 `"Chhattisgarh"', add
label define reg_ 23 `"Madhya Pradesh"', add
label define reg_ 24 `"Gujarat"', add
label define reg_ 25 `"Daman and Diu"', add
label define reg_ 26 `"Dadra and Nagar Haveli"', add
label define reg_ 27 `"Maharashtra"', add
label define reg_ 28 `"Andhra Pradesh"', add
label define reg_ 29 `"Karnataka"', add
label define reg_ 30 `"Goa"', add
label define reg_ 32 `"Kerala"', add
label define reg_ 33 `"Tamil Nadu"', add
label define reg_ 34 `"Puducherry"', add
label values region reg_

* --- the standard of living
rename pcexp exppc
rename (hhexp foodexp totincome agrincome selfemp transfer int_rem agehead educhead maritalshead TLU_total agricultural_land) (exptot expfood inctot incfarm incself inctrans remit age educ marital livestock land)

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
label values poor cellphone yesno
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
label variable age "Age of the head"
label variable sex "Sex of the head"
label variable marital "Marital status of the head"
label variable educ "Years of education of the head"
label variable workers "Members from 15 to 60 years old"
label variable cellphone "Has a mobile phone"
label variable land "Farm land, in hectares"
label variable livestock "Livestock, in tropical units"
quietly label dir
foreach s in `r(names)' {
    if !inlist("`s'", "reg_", "area", "yesno", "sex", "married", "farm") label drop `s'
}
order hhid region area strata weight hhsize exppc exptot expfood inctot incfarm incwage incself inctrans remit farm poor age sex marital educ workers cellphone land livestock
keep hhid region area strata weight hhsize exppc exptot expfood inctot incfarm incwage incself inctrans remit farm poor age sex marital educ workers cellphone land livestock
sort hhid
quietly compress
label data "India 2011/12, IHDS II: households"
svyset _n [pweight = weight], strata(strata) singleunit(centered)
save "data/india_2012.dta", replace

* --- the persons
use hhid id_code age sex lit_pop tot_employment employees self_employment industry1 industry10 NEET using "raw/RuLIS DATA/India12/Data/Individual_final.dta", clear
rename (id_code lit_pop tot_employment employees self_employment industry1 industry10 NEET) (pid literate employed employee selfemp sector industry neet)
foreach v of varlist literate employed employee selfemp sector industry neet age sex {
    label values `v'
}
label drop _all
label define sex 1 "Male" 2 "Female"
label values sex sex
label define yesno 0 "No" 1 "Yes"
label values literate employed employee selfemp neet yesno
label define sector 1 "Farming" 2 "Not farming" 3 "Not known"
label values sector sector
label define industry 1 "Farming and fishing" 2 "Mining" 3 "Manufacturing" 4 "Electricity, water" 5 "Construction" 6 "Trade" 7 "Transport, communication" 8 "Finance, real estate" 9 "Services" 10 "Not known"
label values industry industry
label variable pid "Number of the person in the household"
label variable age "Age"
label variable sex "Sex"
label variable literate "Can read and write"
label variable employed "Has a job"
label variable employee "Works for an employer"
label variable selfemp "Works for own account"
label variable sector "Farming or not"
label variable industry "Industry"
label variable neet "No job, no school, no training"
label variable hhid "Household number (the key of the two files)"
merge m:1 hhid using "data/india_2012.dta", keepusing(region area strata weight hhsize exppc poor) keep(match) nogenerate
order hhid pid region area strata weight hhsize exppc poor age sex literate employed employee selfemp sector industry neet
sort hhid pid
quietly compress
label data "India 2011/12, IHDS II: persons"
svyset hhid [pweight = weight], strata(strata) singleunit(centered)
save "data/india_2012_ind.dta", replace
