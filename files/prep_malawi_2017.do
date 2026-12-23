* The paths start from your working folder: put the original files of the producer in the folder raw/
* Malawi 2016/17, Fourth Integrated Household Survey (IHS 4), National Statistical Office (NSO)
* From the harmonized files of FAO RuLIS (2018) to two files: the households, and the persons (key: hhid)
version 17
set more off
use hhid region urban weight_hh hhsize pcexp hhexp foodexp totincome agrincome agr_wge nonagr_wge selfemp transfer int_rem poor agehead femhead maritalshead educhead flabor mlabor ownhome roomsno electricity runwater safewater toilet cellphone agricultural_land credit ag_part psu using "raw/RuLIS DATA/Malawi17/data/hh_final.dta", clear

* --- the design
rename weight_hh weight
tostring hhid, replace format(%15.0f)
generate byte area = cond(urban == 1, 1, 2) if urban < .
label define area 1 "Urban" 2 "Rural"
label values area area
generate int strata = real(substr(hhid, 1, 3))   // the first three digits: the district, the stratum of the survey
egen long psu_ = group(strata psu)
drop psu
rename psu_ psu
label values region
label define reg_ 1 `"North"'
label define reg_ 2 `"Centre"', add
label define reg_ 3 `"South"', add
label values region reg_

* --- the standard of living
* pcexp of RuLIS is not per person here: the total expenditure is divided by the size
drop pcexp
generate double exppc = hhexp / hhsize
replace poor = poor / 100
generate double pline = 137428
rename (hhexp foodexp totincome agrincome selfemp transfer int_rem agehead educhead maritalshead roomsno agricultural_land) (exptot expfood inctot incfarm incself inctrans remit age educ marital rooms land)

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
label define yesno 0 "No" 1 "Yes"
label values poor ownhome electricity runwater safewater toilet cellphone yesno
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
label variable land "Farm land, in hectares"
label variable credit "Amount borrowed in the year"
quietly label dir
foreach s in `r(names)' {
    if !inlist("`s'", "reg_", "area", "yesno", "sex", "married", "farm") label drop `s'
}
order hhid region area strata psu weight hhsize exppc exptot expfood inctot incfarm incwage incself inctrans remit farm poor pline age sex marital educ workers ownhome rooms electricity runwater safewater toilet cellphone land credit
keep hhid region area strata psu weight hhsize exppc exptot expfood inctot incfarm incwage incself inctrans remit farm poor pline age sex marital educ workers ownhome rooms electricity runwater safewater toilet cellphone land credit
sort hhid
quietly compress
label data "Malawi 2016/17, IHS 4: households"
svyset psu [pweight = weight], strata(strata) singleunit(centered)
save "data/malawi_2017.dta", replace

* --- the persons
use hhid id_code age sex lit_pop tot_employment rtot_unemployment employees self_employment using "raw/RuLIS DATA/Malawi17/data/Individual_final.dta", clear
tostring hhid, replace format(%15.0f)
rename (id_code lit_pop tot_employment rtot_unemployment employees self_employment) (pid literate employed unemployed employee selfemp)
foreach v of varlist literate employed unemployed employee selfemp age sex {
    label values `v'
}
label drop _all
label define sex 1 "Male" 2 "Female"
label values sex sex
label define yesno 0 "No" 1 "Yes"
label values literate employed unemployed employee selfemp yesno
label variable pid "Number of the person in the household"
label variable age "Age"
label variable sex "Sex"
label variable literate "Can read and write"
label variable employed "Has a job"
label variable unemployed "Unemployed, wants to work"
label variable employee "Works for an employer"
label variable selfemp "Works for own account"
label variable hhid "Household number (the key of the two files)"
merge m:1 hhid using "data/malawi_2017.dta", keepusing(region area strata psu weight hhsize exppc poor pline) keep(match) nogenerate
order hhid pid region area strata psu weight hhsize exppc poor pline age sex literate employed unemployed employee selfemp
sort hhid pid
quietly compress
label data "Malawi 2016/17, IHS 4: persons"
svyset psu [pweight = weight], strata(strata) singleunit(centered)
save "data/malawi_2017_ind.dta", replace
