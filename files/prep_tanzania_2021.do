* The paths start from your working folder: put the original files of the producer in the folder raw/
* Tanzania 2020/21, National Panel Survey, wave 5 (NPS), National Bureau of Statistics
* From the original files of National Bureau of Statistics to two files: the households, and the persons (key: hhid)
* The files are those of the World Bank, catalog 5639 (https://microdata.worldbank.org/catalog/5639)
version 17
set more off
set type double
tempfile people house

* ===== the persons
use "raw/Tanzania/used/hh_sec_b.dta", clear
drop if hh_b09_1 == 2 & hh_b05 != 1   // has not lived there in the year
merge 1:1 y5_hhid indidy5 using "raw/Tanzania/used/hh_sec_c.dta", keep(master match) nogenerate
merge 1:1 y5_hhid indidy5 using "raw/Tanzania/used/hh_sec_e1.dta", keep(master match) nogenerate
rename (y5_hhid indidy5 hh_b02 hh_b04) (hhid pid sex age)
generate byte head = hh_b05 == 1
recode hh_b19 (6=1) (1 2 3=2) (4 5 7=3) (else=.), generate(marital)
recode hh_c07 (1 11/17=1) (18/23=2) (24 31=3) (32=4) (2 25 33 34=5) (41/45=6) (else=.), generate(edlevel)
replace edlevel = 1 if hh_c03 == 2
generate byte literate = hh_c02 != 5 if hh_c02 < . & age >= 15
generate byte school = hh_c11 == 1 if hh_c03 < . & age >= 6
generate byte employed = hh_e03 == 1 | hh_e05 == 1 | hh_e06a == 1 | hh_e07 == 1 | hh_e11 == 1 | hh_e13 == 1 if age >= 15 & hh_e03 < .
generate byte unemployed = employed == 0 & (hh_e19 == 1 | hh_e20 == 1) if employed < .
generate byte employee = hh_e03 == 1 if employed == 1
generate byte selfemp = hh_e05 == 1 & hh_e03 != 1 if employed == 1
generate byte famwork = (hh_e06a == 1 | hh_e07 == 1) & hh_e03 != 1 & hh_e05 != 1 if employed == 1
keep hhid pid head age sex marital edlevel literate school employed unemployed employee selfemp famwork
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
use "raw/Tanzania/used/hh_sec_m.dta", clear
generate byte cellphone = itemcode == 403 & hh_m00 == 1
collapse (max) cellphone, by(y5_hhid)
rename y5_hhid hhid
merge 1:1 hhid using `house', nogenerate
save `house', replace
use "raw/Tanzania/used/consumption_real_y5.dta", clear
merge 1:1 y5_hhid using "raw/Tanzania/used/hh_sec_i.dta", keep(master match) nogenerate
rename y5_hhid hhid
merge 1:1 hhid using `house', keep(master match) nogenerate

* --- the design
egen psu = group(cluster)
drop area
recode urban (1=2) (2=1), generate(area)
rename (hhweight adulteq) (weight adeq)

* --- the standard of living: per adult and per 28 days in the file, 13 times 28 days in the year; the prices of the survey
generate exppc = 13 * expmR_pae
rename expm exptot
generate expfood = foodIN + foodOUT
* no line is published with this survey: the line of the Household Budget Survey 2017/18 (49,320 shillings per adult and per month)
* is brought to 2021 with the consumer price index (181.2 in 2018, 200.7 in 2021)
generate pline = round(13 * 49320 * 200.7 / 181.2)
generate byte poor = exppc < pline

* --- the dwelling
generate byte ownhome = hh_i01 == 1 if hh_i01 < .
rename hh_i07_1 rooms
generate byte electricity = inlist(hh_i17, 1, 2, 8) if hh_i17 < .
generate _w = cond(hh_i29 < ., hh_i29, hh_i19)   // the dry season
generate byte safewater = inlist(_w, 1, 2, 3, 5, 7, 8) if _w < .
generate byte toilet = inrange(hh_i12, 3, 8) if hh_i12 < .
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
label define region 1 "Dodoma" 2 "Arusha" 3 "Kilimanjaro" 4 "Tanga" 5 "Morogoro" 6 "Pwani" 7 "Dar es Salaam" 8 "Lindi" 9 "Mtwara" 10 "Ruvuma" 11 "Iringa" 12 "Mbeya" 13 "Singida" 14 "Tabora" 15 "Rukwa" 16 "Kigoma" 17 "Shinyanga" 18 "Kagera" 19 "Mwanza" 20 "Mara" 21 "Manyara" 22 "Njombe" 23 "Katavi" 24 "Simiyu" 25 "Geita" 26 "Songwe" 51 "Kaskazini Unguja" 52 "Kusini Unguja" 53 "Mjini Magharibi Unguja" 54 "Kaskazini Pemba" 55 "Kusini Pemba"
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
capture label values expfood .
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
capture label values safewater .
capture label values toilet .
capture label values cellphone .
label values region region
label values area area
label values sex sex
label values marital married
label values edlevel edlevel
label values poor ownhome electricity safewater toilet cellphone yesno
label variable hhid "Household number"
label variable region "Region"
label variable area "Area"
label variable strata "Stratum"
label variable psu "Primary sampling unit"
label variable weight "Sampling weight of the household"
label variable hhsize "Household size"
label variable adeq "Number of adult equivalents"
label variable exppc "Expenditure per adult equivalent, per year, in the prices of the survey"
label variable exptot "Total consumption of the household, per year"
label variable expfood "Food expenditure of the household, per year"
label variable poor "Poor (line of 2017/18, brought to 2021)"
label variable pline "Line of 2017/18 brought to 2021, per adult and per year"
label variable age "Age of the head"
label variable sex "Sex of the head"
label variable marital "Marital status of the head"
label variable edlevel "Level of education of the head"
label variable workers "Members from 15 to 60 years old"
label variable ownhome "Owns the dwelling"
label variable rooms "Number of rooms"
label variable electricity "Has electricity"
label variable safewater "Has safe drinking water (tap, borehole, protected well)"
label variable toilet "Has improved toilets"
label variable cellphone "A member has a mobile phone"
keep hhid region area strata psu weight hhsize adeq exppc exptot expfood poor pline age sex marital edlevel workers ownhome rooms electricity safewater toilet cellphone
order hhid region area strata psu weight hhsize adeq exppc exptot expfood poor pline age sex marital edlevel workers ownhome rooms electricity safewater toilet cellphone
sort hhid
quietly compress
label data "Tanzania 2020/21, NPS: households"
svyset psu [pweight = weight], strata(strata) singleunit(centered)
save "data/tanzania_2021.dta", replace

* ===== the persons, with the place, the weight and the expenditure of the household
use `people', clear
merge m:1 hhid using "data/tanzania_2021.dta", keepusing(region area strata psu weight hhsize exppc poor) keep(match) nogenerate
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
label define region 1 "Dodoma" 2 "Arusha" 3 "Kilimanjaro" 4 "Tanga" 5 "Morogoro" 6 "Pwani" 7 "Dar es Salaam" 8 "Lindi" 9 "Mtwara" 10 "Ruvuma" 11 "Iringa" 12 "Mbeya" 13 "Singida" 14 "Tabora" 15 "Rukwa" 16 "Kigoma" 17 "Shinyanga" 18 "Kagera" 19 "Mwanza" 20 "Mara" 21 "Manyara" 22 "Njombe" 23 "Katavi" 24 "Simiyu" 25 "Geita" 26 "Songwe" 51 "Kaskazini Unguja" 52 "Kusini Unguja" 53 "Mjini Magharibi Unguja" 54 "Kaskazini Pemba" 55 "Kusini Pemba"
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
label values region region
label values area area
label values sex sex
label values marital married
label values edlevel edlevel
label values poor literate school employed unemployed employee selfemp famwork yesno
label variable hhid "Household number (the key of the two files)"
label variable pid "Number of the person in the household"
label variable region "Region"
label variable area "Area"
label variable strata "Stratum"
label variable psu "Primary sampling unit"
label variable weight "Sampling weight of the household"
label variable hhsize "Household size"
label variable exppc "Expenditure per adult equivalent, per year, in the prices of the survey"
label variable poor "Poor (line of 2017/18, brought to 2021)"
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
keep hhid pid region area strata psu weight hhsize exppc poor age sex marital edlevel literate school employed unemployed employee selfemp famwork
order hhid pid region area strata psu weight hhsize exppc poor age sex marital edlevel literate school employed unemployed employee selfemp famwork
sort hhid pid
quietly compress
label data "Tanzania 2020/21, NPS: persons"
svyset psu [pweight = weight], strata(strata) singleunit(centered)
save "data/tanzania_2021_ind.dta", replace
