* The paths start from your working folder: put the original files of the producer in the folder raw/
* Peru 2024, Encuesta Nacional de Hogares (ENAHO), INEI
* From the original files of INEI to two files: the households, and the persons (key: hhid)
* The files are the modules 01, 02, 03, 05 and 34 of the ENAHO (https://proyectos.inei.gob.pe/microdatos/)
version 17
set more off
set type double
tempfile people house

* ===== the persons
use "raw/Peru/used/enaho01-2024-200.dta", clear
keep if p204 == 1   // the members of the household
merge 1:1 conglome vivienda hogar codperso using "raw/Peru/used/enaho01a-2024-300.dta", keepusing(p301a p302 p306 p308a) keep(master match) nogenerate
merge 1:1 conglome vivienda hogar codperso using "raw/Peru/used/enaho01a-2024-500.dta", keepusing(ocu500 p506r4 p507) keep(master match) nogenerate
generate double hhid = real(conglome + vivienda + hogar)
generate pid = real(codperso)
generate byte head = p203 == 1
rename (p208a p207) (age sex)
recode p209 (6=1) (1 2=2) (3 4 5=3) (else=.), generate(marital)
recode p301a (1 2 3 12=1) (4 5=2) (6 7 9=4) (8=5) (10 11=6) (else=.), generate(edlevel)
* the question on reading is asked only to those who did not go beyond the primary school
generate byte literate = cond(p302 < ., p302 == 1, inrange(p301a, 4, 11)) if p301a < . & age >= 15
generate byte school = p306 == 1 & p308a != 1 if p306 < . & age >= 6 & real(mes) >= 4   // enrolled this year; the kindergarten is left out
* from January to March, the school year has not started: the question is not used
generate byte employed = ocu500 == 1 if inrange(ocu500, 1, 4)
generate byte unemployed = ocu500 == 2 if inrange(ocu500, 1, 4)
generate byte employee = inlist(p507, 3, 4, 6) if employed == 1 & p507 < .
generate byte selfemp = inlist(p507, 1, 2) if employed == 1 & p507 < .
generate byte famwork = p507 == 5 if employed == 1 & p507 < .
* the industry: the two first digits of the ISIC code, revision 4
generate _i = floor(p506r4 / 100) if employed == 1
recode _i (1/3=1) (5/9=2) (10/33=3) (35/39=4) (41/43=5) (45/47=6) (49/53 58/63=7) (64/68=8) (55/56 69/99=9) (else=.), generate(industry)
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
use "raw/Peru/used/sumaria-2024.dta", clear
merge 1:1 conglome vivienda hogar using "raw/Peru/used/enaho01-2024-100.dta", keepusing(p104 p105a p110 p110a1 p111a p1121 p1142 p1144) keep(master match) nogenerate
generate double hhid = real(conglome + vivienda + hogar)
merge 1:1 hhid using `house', keep(master match) nogenerate

* --- the design
generate byte region = dominio
generate byte area = cond(estrato >= 6, 2, 1)
egen strata = group(dominio estrato)
generate long psu = real(conglome)
rename (factor07 mieperho ld) (weight hhsize deflator)

* --- the standard of living
generate exptot = gashog2d
generate exppc = gashog2d / hhsize
egen expfood = rowtotal(gru11hd gru12hd1 gru12hd2 gru13hd1 gru13hd2 gru13hd3 gru14hd gru14hd1 gru14hd2 gru14hd3 gru14hd4 gru14hd5 g05hd g05hd1 g05hd2 ig06hd ig06hd1 ig06hd2 sg23 sig24 sg25 sig26 sg27 sig28)
generate inctot = inghog2d
generate byte poor = pobreza <= 2
generate pline = 12 * linea   // the line of the file is per month

* --- the sources of income
egen incwage = rowtotal(ingnethd pagesphd insedlhd paesechd)
egen incself = rowtotal(ingindhd ingauthd ingseihd isecauhd)
egen inctrans = rowtotal(ingtrahd ingtexhd)
rename ingtexhd remit

* --- the dwelling
generate byte ownhome = inlist(p105a, 2, 3, 4) if p105a < .
rename p104 rooms
generate byte electricity = p1121 == 1 if p1121 < .
generate byte runwater = p110 == 1 if p110 < .
generate byte safewater = p110a1 == 1 if p110 < .
generate byte toilet = inlist(p111a, 1, 2, 4) if p111a < .
generate byte cellphone = p1142 == 1 if p1142 < .
generate byte internet = p1144 == 1 if p1144 < .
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
label define region 1 "North coast" 2 "Central coast" 3 "South coast" 4 "North highlands" 5 "Central highlands" 6 "South highlands" 7 "Jungle" 8 "Metropolitan Lima"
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
capture label values inctot .
capture label values incwage .
capture label values incself .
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
label values region region
label values area area
label values sex sex
label values marital married
label values edlevel edlevel
label values poor ownhome electricity runwater safewater toilet cellphone internet yesno
label variable hhid "Household number"
label variable region "Region"
label variable area "Area"
label variable strata "Stratum"
label variable psu "Primary sampling unit"
label variable weight "Sampling weight of the household"
label variable hhsize "Household size"
label variable exppc "Expenditure per person, per year"
label variable deflator "Price index of the place (Lima = 1)"
label variable exptot "Total expenditure of the household, per year"
label variable expfood "Food expenditure of the household, per year"
label variable inctot "Total income of the household, per year"
label variable incwage "Wages"
label variable incself "Income from self-employment, farming included"
label variable inctrans "Transfers received, the money from abroad included"
label variable remit "Money received from abroad"
label variable poor "Poor (national poverty line)"
label variable pline "National poverty line, per year"
label variable age "Age of the head"
label variable sex "Sex of the head"
label variable marital "Marital status of the head"
label variable edlevel "Level of education of the head"
label variable workers "Members from 15 to 60 years old"
label variable ownhome "Owns the dwelling"
label variable rooms "Number of rooms"
label variable electricity "Has electricity"
label variable runwater "Has running water in the dwelling"
label variable safewater "The water is safe to drink, says the household"
label variable toilet "Has a toilet with a sewer or a septic tank"
label variable cellphone "Has a mobile phone"
label variable internet "Has an internet connection"
keep hhid region area strata psu weight hhsize exppc deflator exptot expfood inctot incwage incself inctrans remit poor pline age sex marital edlevel workers ownhome rooms electricity runwater safewater toilet cellphone internet
order hhid region area strata psu weight hhsize exppc deflator exptot expfood inctot incwage incself inctrans remit poor pline age sex marital edlevel workers ownhome rooms electricity runwater safewater toilet cellphone internet
sort hhid
quietly compress
label data "Peru 2024, ENAHO: households"
svyset psu [pweight = weight], strata(strata) singleunit(centered)
save "data/peru_2024.dta", replace

* ===== the persons, with the place, the weight and the expenditure of the household
use `people', clear
merge m:1 hhid using "data/peru_2024.dta", keepusing(region area strata psu weight hhsize exppc poor) keep(match) nogenerate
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
label define region 1 "North coast" 2 "Central coast" 3 "South coast" 4 "North highlands" 5 "Central highlands" 6 "South highlands" 7 "Jungle" 8 "Metropolitan Lima"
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
label variable exppc "Expenditure per person, per year"
label variable poor "Poor (national poverty line)"
label variable age "Age"
label variable sex "Sex"
label variable marital "Marital status"
label variable edlevel "Level of education completed"
label variable literate "Can read and write"
label variable school "Is enrolled in a school or a university"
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
label data "Peru 2024, ENAHO: persons"
svyset psu [pweight = weight], strata(strata) singleunit(centered)
save "data/peru_2024_ind.dta", replace
