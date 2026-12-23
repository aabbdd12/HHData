* ==================================================================
* Surname, Name - Essay
* Question : ...
* Data     : name of the survey, country, year, source
* Programs : Stata 17 or later, DASP 3.10
* To run it: put this file and the data files in one folder,
*            write the folder in line 14, then run the whole file.
* ==================================================================
version 17
clear all
set more off

* The folder, and the survey: change these two lines
cd "C:/essay"
global survey "benin_2022"

capture log close
log using "essay.log", replace text

* ------------------------------------------------------------------
* 1. The data
* ------------------------------------------------------------------
use "$survey.dta", clear
describe
svyset                      // the sampling design is already declared

* The check: this rate must be the one of the card of the survey
* (if the card gives no poverty rate, remove the next line)
imean poor, hsize(hhsize)

* The variables you create: say what each one is
* ...

* ------------------------------------------------------------------
* 2. The results: one comment before each table and each figure
* ------------------------------------------------------------------
* Table 1. (title)
* ...

* Table 2. (title)
* ...

* Figure 1. (title)
* ...
* graph export "figure1.png", replace width(2000)

* ------------------------------------------------------------------
* 3. Is the main result solid? The same work with another choice
* ------------------------------------------------------------------
* Table 3. (title)
* ...

log close
