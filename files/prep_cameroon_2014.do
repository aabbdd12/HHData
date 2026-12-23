* The paths start from your working folder: put the original files of the producer in the folder raw/
* Cameroon 2014, Quatrième Enquête Camerounaise auprès des Ménages (ECAM 4), Institut National de la Statistique (INS)
* From the harmonized files of FAO RuLIS (2018) to two files: the households, and the persons (key: hhid)
version 17
set more off
use hhid region urban weight_hh hhsize pcexp hhexp foodexp poor agehead femhead maritalshead educhead flabor mlabor ownhome roomsno electricity runwater safewater toilet cellphone internet TLU_total dliv_prod psu using "raw/RuLIS DATA/Cameroon14/Data/hh_final.dta", clear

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
label define reg_ 1 `"Douala"'
label define reg_ 2 `"Yaoundé"', add
label define reg_ 3 `"Adamaoua"', add
label define reg_ 4 `"Centre"', add
label define reg_ 5 `"Est"', add
label define reg_ 6 `"Extrême-Nord"', add
label define reg_ 7 `"Littoral"', add
label define reg_ 8 `"Nord"', add
label define reg_ 9 `"Nord-Ouest"', add
label define reg_ 10 `"Ouest"', add
label define reg_ 11 `"Sud"', add
label define reg_ 12 `"Sud-Ouest"', add
label values region reg_

* --- the standard of living
rename pcexp exppc
generate double pline = 339715
rename (hhexp foodexp agehead educhead maritalshead roomsno TLU_total) (exptot expfood age educ marital rooms livestock)

* --- the head, the household, the codes
generate byte sex = femhead + 1
label define sex 1 "Male" 2 "Female"
label values sex sex
drop femhead
label define married 1 "Single" 2 "Married" 3 "Widowed, separated or other"
label values marital married
generate workers = flabor + mlabor
drop flabor mlabor
replace livestock = 0 if missing(livestock) & dliv_prod == 0   // no livestock: 0 unit, and not a missing value
drop dliv_prod
label define yesno 0 "No" 1 "Yes"
label values poor ownhome electricity runwater safewater toilet cellphone internet yesno
drop urban

* --- the names of the variables
label variable exppc "Expenditure per adult equivalent, per year"
label variable hhid "Household number"
label variable region "Region"
label variable area "Area"
label variable strata "Stratum"
label variable psu "Primary sampling unit"
label variable weight "Sampling weight of the household"
label variable hhsize "Household size"
label variable exptot "Total expenditure of the household, per year"
label variable expfood "Food expenditure of the household, per year"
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
order hhid region area strata psu weight hhsize exppc exptot expfood poor pline age sex marital educ workers ownhome rooms electricity runwater safewater toilet cellphone internet livestock
keep hhid region area strata psu weight hhsize exppc exptot expfood poor pline age sex marital educ workers ownhome rooms electricity runwater safewater toilet cellphone internet livestock
sort hhid
quietly compress
label data "Cameroon 2014, ECAM 4: households"
svyset psu [pweight = weight], strata(strata) singleunit(centered)
save "data/cameroon_2014.dta", replace

* --- the persons
use hhid id_code age sex lit_pop tot_employment employees self_employment contr_family_workers industry1 industry10 using "raw/RuLIS DATA/Cameroon14/Data/Individual_final.dta", clear
rename (id_code lit_pop tot_employment employees self_employment contr_family_workers industry1 industry10) (pid literate employed employee selfemp famwork sector industry)
foreach v of varlist literate employed employee selfemp famwork sector industry age sex {
    label values `v'
}
label drop _all
label define sex 1 "Male" 2 "Female"
label values sex sex
label define yesno 0 "No" 1 "Yes"
label values literate employed employee selfemp famwork yesno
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
label variable famwork "Works for the family without pay"
label variable sector "Farming or not"
label variable industry "Industry"
label variable hhid "Household number (the key of the two files)"
merge m:1 hhid using "data/cameroon_2014.dta", keepusing(region area strata psu weight hhsize exppc poor pline) keep(match) nogenerate
order hhid pid region area strata psu weight hhsize exppc poor pline age sex literate employed employee selfemp famwork sector industry
sort hhid pid
quietly compress
label data "Cameroon 2014, ECAM 4: persons"
svyset psu [pweight = weight], strata(strata) singleunit(centered)
save "data/cameroon_2014_ind.dta", replace
