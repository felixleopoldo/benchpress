TDIC runs temporal PC-style structure learning with conditional independence tests from ``micd``.

**``mgraph`` (boolean)**

- ``true``: For each substantive variable with missing values, add a binary indicator column ``R_<name>``, extend forbidden-edge constraints for those nodes, and estimate structure on the augmented set (missingness DAG / m-graph style).
- ``false``: Use only the substantive columns from the dataset CSV (no ``R_*`` nodes); ``forbEdges`` from edge constraints are left at the original size. Choose this when you want structure learning without explicit missingness-indicator variables.

This flag appears as a Snakemake wildcard and in output paths as ``mgraph={value}``.

**``caseI_reassess`` (boolean)**

- ``true``: Between Phase III and Phase IV, reassess surviving substantive edges for Case I missingness bias (Theorem 11 / Algorithms 5+6 in the accompanying paper): an edge X-Y can survive the skeleton phase even when spurious, if its only valid separating set includes a variable whose missingness indicator is a common child of X and Y (an "R-collider"). Where such an active separator is identified, the edge is reassessed via multiple imputation (M=20, bootstrap-resampled) combined with Rubin's rules, rather than the literal single-imputation procedure (which was found to be miscalibrated). Binary data only, and has no effect unless ``mgraph=true`` (no ``R_*`` nodes to detect otherwise).
- ``false`` (default): No change to existing behaviour.

This flag appears as a Snakemake wildcard and in output paths as ``caseI_reassess={value}``.

**``caseII_reassess`` (boolean)**

- ``true``: Immediately after ``caseI_reassess`` (if also enabled), reassess surviving substantive edges for Case II missingness bias (Theorem 11 / Algorithms 6+8): an edge X-Y can survive the skeleton phase even when spurious if X and Y have a direct common child (collider) W, and some descendant of W has missingness that induces complete-case selection bias on the collider. Where identified, the active variable (which may be X or Y itself, not just an intermediate separator variable as in Case I) is reassessed the same way as Case I -- multiple imputation (M=20, bootstrap-resampled) combined with Rubin's rules -- with W added as an extra imputation-only predictor, never included in the final independence test itself (conditioning on a collider there would reintroduce the bias being corrected for). Binary data only, and has no effect unless ``mgraph=true``.
- ``false`` (default): No change to existing behaviour.

This flag appears as a Snakemake wildcard and in output paths as ``caseII_reassess={value}``.
