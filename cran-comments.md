# Preparation for geoecu 0.5.0

This is a working draft. GitHub v0.5.0-rc1 uses the numeric R version
0.4.99.1. Do not upload that tarball as 0.5.0.

## Timing

The 0.4.2 submission on 2026-11-14 indicated a pause of several months.
February 2027 is the proposed review window, subject to current CRAN
policies, outstanding feedback and the release checks below.
[Previous comments](https://github.com/f-slg/geoecu/blob/0340190b59dd5defa0c121444a59bbb8b0903629/cran-comments.md)

## Changes from 0.4.2

This release extends the layer catalogue and readers, adds watershed
intersections with administrative units, and summarises flood susceptibility
and area-weighted rainfall. Rainfall coverage uses the full watershed,
including parts that fall outside the raster.

The CONALI data release datos-v0.3.0 is unchanged. Administrative layers
are verified and cached on first use. Thematic products retain their source
licences. External rasters and the detailed gallery inputs are not shipped.
Raster operations require terra from Suggests. Synthetic tests of rainfall
and coverage run without downloading observations or using a server.

## Final checks for the maintainer

- Review NEWS, DESCRIPTION, CITATION.cff, README, licences, data provenance
  and example installation instructions for the final version and date.
- Rebuild from a clean checkout with R CMD build and verify the source archive.
  Run R CMD check --as-cran on the final tarball, including the manual, on
  current R-devel. Include Windows, macOS and Linux. Review the current CRAN
  check page and explain any notes.
- Test both resolutions, missing and partial coverage, and the reverse
  dependency pobecu from CRAN. Verify the web gallery and repeat the FHIR
  integration script from the pobecu repository with both candidate builds.
- Replace this draft with results for the exact final archive before upload.
  Keep CRAN-SUBMISSION as the record of the last actual submission.
