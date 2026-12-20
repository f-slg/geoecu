# geoecu 0.5.0

## Resubmission

This is a resubmission. In response to the review by Uwe Ligges on
20 December 2026, the relative link to README.en.md in README.md (a file
excluded from the package) has been replaced by its absolute URL on GitHub.
No other changes.

## Submission

This is a minor release of 'geoecu' (0.4.2 -> 0.5.0). The administrative
boundaries and their data release (`datos-v0.3.0`) are unchanged.

## Reason for requesting an exception to the update frequency

I apologise for this early update. Version 0.4.2 was published on 14 November
2026, and in that submission I wrote that no other update was planned for the
coming months. That submission also mentioned the El Niño alert. The situation
has since worsened, and I ask you to consider an exception.

Ecuador is going through a national emergency caused by El Niño. The risk
management authority (SNGR) declared a nationwide red alert on 29 August 2026
(Resolution SNGR-238-2026) and a 90-day state of national emergency on
13 December 2026. Its situation report 129 counted 105,089 people affected
by 6 December, and the ERFEN committee expects the event to remain active in
the first months of 2027.

This release adds the functions that this situation calls for:

* area of each province, canton and parish by flood susceptibility class
  (Ministry of Agriculture map, 2024);
* area-weighted rainfall by watershed, reporting how much of the watershed
  has data, so that partial coverage is not read as low rainfall;
* area of each watershed within each administrative unit.

They can help health and risk management teams to identify exposed
territories and to decide where to send limited resources while the emergency
lasts. Waiting until the usual interval has passed would make them available
after much of the rainy season. I will respect your decision if you prefer
that the update waits.

I do not plan further updates for at least six months, except for fixes
requested by CRAN.

Situation report 129 (SNGR, in Spanish):
https://www.gestionderiesgos.gob.ec/wp-content/uploads/2026/12/SitRep_No_129_Lluvias_29082026_al_06122026_19h00.pdf

## Test environments

* Local: Ubuntu 26.04, R 4.5.2, `R CMD check --as-cran --run-donttest` on the
  submitted tarball, including the PDF manual.
* GitHub Actions: Windows, macOS and Ubuntu (R release) and Ubuntu (R-devel).

## R CMD check results

0 errors | 0 warnings | 1 note

* Possibly invalid URL https://orcid.org/0000-0001-5077-1522 (403). The ORCID
  iD is valid; the site rejects automated requests.

## Reverse dependencies

'pobecu' (Suggests geoecu): version 0.4.0 from CRAN passes R CMD check with
geoecu 0.5.0. 'pobecu' 0.5.0, submitted at the same time, is already on CRAN.

## Notes for the reviewers

* Data are not shipped with the package. They are downloaded on first use,
  verified and cached with `tools::R_user_dir("geoecu", "cache")`. Examples and
  tests that need them are conditional, so checks do not require the internet.
* 'terra' is in Suggests and is only needed for raster layers.
* Documentation is in Spanish (Language: es); Title and Description are in
  English.
