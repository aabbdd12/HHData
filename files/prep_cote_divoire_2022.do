* The paths start from your working folder: put the original files of the producer in the folder raw/
* Côte d'Ivoire 2021/22, Enquête Harmonisée sur les Conditions de Vie des Ménages (EHCVM), ANStat
* From the original files of ANStat to two files: the households, and the persons (key: hhid)
* The files are those of the World Bank, catalog 6273 (https://microdata.worldbank.org/catalog/6273)
version 17
set more off
set type double
tempfile people house

* ===== the persons
use "raw/EHCVM/civ2021/ehcvm_individu_civ2021.dta", clear
keep if resid == 1   // the members who live in the household
rename numind pid
rename sexe sex
generate byte head = lien == 1
recode mstat (1=1) (2 3 4=2) (5 6 7=3) (else=.), generate(marital)
recode educ_hi (1 2=1) (3=2) (4 5=3) (6=4) (7=5) (8 9=6) (else=.), generate(edlevel)
generate byte literate = alfa == 1 if alfa < . & age >= 15
generate byte school = scol == 1 if scol < . & age >= 6
* the family workers have worked in the week: they are employed
generate byte employed = inlist(activ7j, 1, 2, 3) if inrange(activ7j, 1, 5) & age >= 15
generate byte unemployed = activ7j == 4 if inrange(activ7j, 1, 5) & age >= 15
* the main job of the last 12 months
generate byte employee = inrange(csp, 1, 5) if employed == 1 & csp < .
generate byte selfemp = inlist(csp, 9, 10) if employed == 1 & csp < .
generate byte famwork = csp == 8 if employed == 1 & csp < .
recode branch (1 2=1) (3=2) (4=3) (5=5) (6=6) (8=7) (7 9 10 11=9) (else=.), generate(industry)
replace industry = . if employed != 1
generate byte sector = cond(industry == 1, 1, 2) if industry < .
egen wages = rowtotal(salaire salaire_sec)
rename (telpor internet) (phone net)
keep hhid pid head wages phone net age sex marital edlevel literate school employed unemployed employee selfemp famwork sector industry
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
use hhid wages phone net using `people', clear
collapse (sum) incwage = wages (max) cellphone = phone internet = net, by(hhid)
merge 1:1 hhid using `house', nogenerate
save `house', replace
use "raw/EHCVM/civ2021/ehcvm_menage_civ2021.dta", clear
keep hhid logem eauboi_ss elec_ac elec_ua toilet superf grosrum petitrum porc lapin volail sh_*
merge 1:1 hhid using `house', keep(match using) nogenerate
save `house', replace

* the file of the welfare
use "raw/EHCVM/civ2021/ehcvm_welfare_civ2021.dta", clear
merge 1:1 hhid using `house', keep(master match) nogenerate

* --- the design
rename (milieu grappe hhweight) (area psu weight)
egen strata = group(region area)

* --- the standard of living
rename pcexp exppc
rename (dtot dali zref) (exptot expfood pline)
generate deflator = def_spa * def_temp
generate byte poor = exppc < pline

* --- the head
replace age = hage if hage < .
replace sex = hgender if inlist(hgender, 1, 2)
recode hmstat (1=1) (2 3 4=2) (5 6 7=3) (else=.), generate(_m)
replace marital = _m if _m < .
recode heduc (1 2=1) (3=2) (4 5=3) (6=4) (7=5) (8 9=6) (else=.), generate(_e)
replace edlevel = _e if _e < .

* --- the dwelling and the goods
generate byte ownhome = inlist(logem, 1, 2) if inrange(logem, 1, 4)
generate byte electricity = elec_ac == 1 | elec_ua == 1
rename (eauboi_ss superf) (safewater land)
foreach v of varlist safewater toilet land grosrum petitrum porc lapin volail {
    replace `v' = 0 if missing(`v')
}
drop land   // one household in nine has an impossible area
generate livestock = .7 * grosrum + .1 * petitrum + .2 * porc + .01 * (lapin + volail)
egen byte shocks = rowmax(sh_*)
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
label define region 1 "Abidjan" 2 "Haut-Sassandra" 3 "Poro" 4 "Gbêkê" 5 "Indénié-Djuablin" 6 "Tonkpi" 7 "Yamoussoukro" 8 "Gontougo" 9 "San-Pédro" 10 "Kabadougou" 11 "N'Zi" 12 "Marahoué" 13 "Sud-Comoé" 14 "Worodougou" 15 "Lôh-Djiboua" 16 "Agnéby-Tiassa" 17 "Gôh" 18 "Cavally" 19 "Bafing" 20 "Bagoué" 21 "Bélier" 22 "Béré" 23 "Bounkani" 24 "Folon" 25 "Gbôklé" 26 "Grands-Ponts" 27 "Guémon" 28 "Hambol" 29 "Iffou" 30 "La Mé" 31 "Nawa" 32 "Tchologo" 33 "Moronou"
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
capture label values incwage .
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
capture label values livestock .
capture label values shocks .
label values region region
label values area area
label values sex sex
label values marital married
label values edlevel edlevel
label values poor ownhome electricity safewater toilet cellphone internet shocks yesno
label variable hhid "Household number"
label variable region "Region"
label variable area "Area"
label variable strata "Stratum"
label variable psu "Primary sampling unit"
label variable weight "Sampling weight of the household"
label variable hhsize "Household size"
label variable exppc "Expenditure per person, in the prices of one place and one month, per year"
label variable deflator "Price index of the place and the month (exppc is already divided by it)"
label variable exptot "Total consumption of the household, per year"
label variable expfood "Food expenditure of the household, per year"
label variable incwage "Wages of the members, per year"
label variable poor "Poor (national poverty line)"
label variable pline "National poverty line, per year"
label variable age "Age of the head"
label variable sex "Sex of the head"
label variable marital "Marital status of the head"
label variable edlevel "Level of education of the head"
label variable workers "Members from 15 to 60 years old"
label variable ownhome "Owns the dwelling"
label variable electricity "Has electricity: the grid, the sun or a generator"
label variable safewater "Has safe drinking water in the dry season"
label variable toilet "Has improved toilets"
label variable cellphone "A member has a mobile phone"
label variable internet "A member uses the internet"
label variable livestock "Livestock, in tropical units"
label variable shocks "Suffered a shock in the year"
keep hhid region area strata psu weight hhsize exppc deflator exptot expfood incwage poor pline age sex marital edlevel workers ownhome electricity safewater toilet cellphone internet livestock shocks
order hhid region area strata psu weight hhsize exppc deflator exptot expfood incwage poor pline age sex marital edlevel workers ownhome electricity safewater toilet cellphone internet livestock shocks
sort hhid
quietly compress
label data "Côte d'Ivoire 2021/22, EHCVM: households"
svyset psu [pweight = weight], strata(strata) singleunit(centered)
save "data/cote_divoire_2022.dta", replace

* ===== the persons, with the place, the weight and the expenditure of the household
use `people', clear
merge m:1 hhid using "data/cote_divoire_2022.dta", keepusing(region area strata psu weight hhsize exppc poor) keep(match) nogenerate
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
label define region 1 "Abidjan" 2 "Haut-Sassandra" 3 "Poro" 4 "Gbêkê" 5 "Indénié-Djuablin" 6 "Tonkpi" 7 "Yamoussoukro" 8 "Gontougo" 9 "San-Pédro" 10 "Kabadougou" 11 "N'Zi" 12 "Marahoué" 13 "Sud-Comoé" 14 "Worodougou" 15 "Lôh-Djiboua" 16 "Agnéby-Tiassa" 17 "Gôh" 18 "Cavally" 19 "Bafing" 20 "Bagoué" 21 "Bélier" 22 "Béré" 23 "Bounkani" 24 "Folon" 25 "Gbôklé" 26 "Grands-Ponts" 27 "Guémon" 28 "Hambol" 29 "Iffou" 30 "La Mé" 31 "Nawa" 32 "Tchologo" 33 "Moronou"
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
label variable exppc "Expenditure per person, in the prices of one place and one month, per year"
label variable poor "Poor (national poverty line)"
label variable age "Age"
label variable sex "Sex"
label variable marital "Marital status"
label variable edlevel "Level of education completed"
label variable literate "Can read and write"
label variable school "Went to school this year"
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
label data "Côte d'Ivoire 2021/22, EHCVM: persons"
svyset psu [pweight = weight], strata(strata) singleunit(centered)
save "data/cote_divoire_2022_ind.dta", replace
