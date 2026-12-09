# Standalone test for caseII_reassess.R's Algorithm 8 identification logic,
# ported from the validated prototype
# (/Users/felix/dev/permc_collider_demo/test_caseII_algorithm8.R, see issue
# #171). Run from this directory with: Rscript test_caseII_reassess.R
#
# No testthat/test infra exists elsewhere in this repo for R modules, so this
# is a plain script with manual assertions, matching test_caseI_reassess.R's
# style.

source("../R/caseI_reassess.R")
source("../R/caseII_reassess.R")

amat_from_edges <- function(edges, nodes) {
    amat <- matrix(0, length(nodes), length(nodes), dimnames = list(nodes, nodes))
    for (i in seq_len(nrow(edges))) {
        amat[edges$from[i], edges$to[i]] <- 1
    }
    amat
}

# Both directions set -- an unresolved/circle mark, as Phase III leaves any
# edge it couldn't orient (in particular every edge of a SHIELDED triple,
# which v-structure detection always skips).
unresolve <- function(amat, pairs) {
    for (p in pairs) {
        amat[p[1], p[2]] <- 1
        amat[p[2], p[1]] <- 1
    }
    amat
}

run_case <- function(label, edges, nodes, x, y, expected_N, expected_W = NULL) {
    amat <- amat_from_edges(edges, nodes)
    substantive <- nodes[!startsWith(nodes, "R_")]

    id <- caseII_identify(amat, x, y, substantive, nodes)

    cat(sprintf("--- %s ---\n", label))
    cat("W_XY:", paste(id$W_XY, collapse = ","), "\n")
    cat("M_XY:", paste(id$M_XY, collapse = ","), "\n")
    cat("Z_XY:", paste(id$Z_XY, collapse = ","), "\n")
    cat("N_XY:", paste(id$N_XY, collapse = ","), "\n")
    ok <- setequal(id$N_XY, expected_N)
    cat("Expected N_XY:", paste(expected_N, collapse = ","), "->", if (ok) "MATCH" else "MISMATCH!!", "\n")
    if (!ok) stop(sprintf("Case '%s' failed: expected N_XY=%s, got %s",
                           label, paste(expected_N, collapse = ","), paste(id$N_XY, collapse = ",")))

    if (!is.null(expected_W)) {
        ok_w <- setequal(id$W_XY, expected_W)
        cat("Expected W_XY:", paste(expected_W, collapse = ","), "->", if (ok_w) "MATCH" else "MISMATCH!!", "\n")
        if (!ok_w) stop(sprintf("Case '%s' failed: expected W_XY=%s, got %s",
                                 label, paste(expected_W, collapse = ","), paste(id$W_XY, collapse = ",")))
    }
    cat("\n")
}

# Case 1: direct Missing-W/Missing-Y (paper's Fig 4a). X,Y -> W (collider),
# W -> R_Y directly, no chain. N_XY = {Y}: Y's own missingness is active.
nodes1 <- c("X", "Y", "W", "R_Y")
edges1 <- data.frame(from = c("X", "Y", "W"), to = c("W", "W", "R_Y"))
run_case("Case 1: direct Missing-W (Fig 4a)", edges1, nodes1, "X", "Y", c("Y"))

# Case 2: clean chain. X,Y -> W -> K -> R_Y (K's only parent is W).
nodes2 <- c("X", "Y", "W", "K", "R_Y")
edges2 <- data.frame(from = c("X", "Y", "W", "K"), to = c("W", "W", "K", "R_Y"))
run_case("Case 2: clean chain (W->K->R_Y)", edges2, nodes2, "X", "Y", c("Y"))

# Case 3: branched, independent extra parent. X,Y -> W -> K <- S -> R_Y,
# with S exogenous (unrelated to X,Y). K is itself a collider (W,S), but the
# path W->K->R_Y never has to traverse the K<-S edge, so this still
# identifies correctly -- validated for calibration too (see issue #171).
nodes3 <- c("X", "Y", "W", "K", "S", "R_Y")
edges3 <- data.frame(from = c("X", "Y", "W", "S", "K"), to = c("W", "W", "K", "K", "R_Y"))
run_case("Case 3: branched, independent extra parent S", edges3, nodes3, "X", "Y", c("Y"))

# Case 4: branched, extra parent caused by X. Same structure as Case 3, but
# S <- X. Identification is purely graphical (doesn't know S's distribution),
# so this comes out the same as Case 3 -- the resulting reassessment's
# calibration under this specific confound was validated empirically
# (issue #171), not re-derived here.
nodes4 <- c("X", "Y", "W", "K", "S", "R_Y")
edges4 <- data.frame(from = c("X", "Y", "W", "X", "S", "K"), to = c("W", "W", "K", "S", "K", "R_Y"))
run_case("Case 4: branched, S caused by X", edges4, nodes4, "X", "Y", c("Y"))

# Case 5: sanity -- no v-structure collider on X,Y at all -> Unaffected.
nodes5 <- c("X", "Y", "Z1", "Z2")
edges5 <- data.frame(from = c("X", "Y"), to = c("Z1", "Z2"))
run_case("Case 5: no collider on X,Y (unaffected)", edges5, nodes5, "X", "Y", character(0))

# Case 6: two v-structure colliders on X,Y (W1, W2), but only W2 has a path
# to an R-variable -- W1 must be filtered OUT of W_XY entirely, not passed
# downstream as an extra (irrelevant) imputation predictor.
nodes6 <- c("X", "Y", "W1", "W2", "R_Y")
edges6 <- data.frame(from = c("X", "Y", "X", "Y", "W2"), to = c("W1", "W1", "W2", "W2", "R_Y"))
run_case("Case 6: two colliders, only one relevant (W1 filtered out)",
         edges6, nodes6, "X", "Y", c("Y"), expected_W = c("W2"))

# Case 7: the realistic scenario that motivated this fix (issue #171). X,Y
# ARE adjacent (the spurious edge that survived Phase III, unresolved --
# matching real pipeline output), which makes the X-W-Y triple SHIELDED, so
# standard v-structure detection would never mark W's edges to X,Y as
# confirmed arrowheads -- only W->R_Y is confirmed (R-nodes are always
# oriented away from their substantive parent). Before this fix, W_XY
# required a confirmed collider mark here and always came back empty.
nodes7 <- c("X", "Y", "W", "R_Y")
amat7 <- matrix(0, 4, 4, dimnames = list(nodes7, nodes7))
amat7 <- unresolve(amat7, list(c("X", "Y"), c("X", "W"), c("Y", "W")))
amat7["W", "R_Y"] <- 1
id7 <- caseII_identify(amat7, "X", "Y", c("X", "Y", "W"), nodes7)
cat("--- Case 7: shielded triple (X,Y adjacent, W's edges unresolved) ---\n")
cat("W_XY:", paste(id7$W_XY, collapse = ","), "\n")
cat("Z_XY:", paste(id7$Z_XY, collapse = ","), "\n")
cat("N_XY:", paste(id7$N_XY, collapse = ","), "\n")
if (!setequal(id7$N_XY, c("Y"))) stop("Case 7 failed: expected N_XY={Y}, got ", paste(id7$N_XY, collapse = ","))
# Z_XY must NOT contain W: min_separator_substantive's graph-theoretic
# min-cut has no way to know W is a suspected collider when its edges to
# x,y are unresolved (not a confirmed descendant), so it can legitimately
# return {W} as "the" separator -- that must be stripped before use,
# since conditioning on it in the final test reintroduces the bias being
# corrected for. Confirmed on real pipeline data: leaving W in Z_XY
# collapsed the test's p-value to ~1e-8; stripping it gave ~0.55 on the
# identical dataset and identification (see issue #171).
if ("W" %in% id7$Z_XY) stop("Case 7 failed: Z_XY must not contain the identified collider W, got ", paste(id7$Z_XY, collapse = ","))
cat("Expected N_XY: Y, Z_XY excludes W -> MATCH\n\n")

# Case 8: Tu et al. Fig 2.1 (missing_tu1b.csv) -- X and Y have a genuine
# causal chain (X->Z->Y, Z a real mediator) AND, separately, a collider W
# (X->W<-Y, W->R_Y). Z is a descendant of x but an ANCESTOR of y, never a
# descendant of BOTH -- so it must stay a legitimate Z_XY candidate. Before
# this fix, min_separator_substantive excluded any node that was a
# confirmed descendant of EITHER x or y (the union), not just nodes that
# are a descendant of BOTH (the intersection, i.e. a true common
# descendant / collider) -- which silently dropped Z from Z_XY entirely
# (came back empty instead of {Z}).
nodes8 <- c("X", "Y", "Z", "W", "R_Y")
amat8 <- matrix(0, 5, 5, dimnames = list(nodes8, nodes8))
amat8["X", "Z"] <- 1
amat8["X", "W"] <- 1
amat8["Y", "W"] <- 1
amat8["Z", "Y"] <- 1
amat8["W", "R_Y"] <- 1
amat8 <- unresolve(amat8, list(c("X", "Y"))) # the spurious edge under test
id8 <- caseII_identify(amat8, "X", "Y", c("X", "Y", "Z", "W"), nodes8)
cat("--- Case 8: Tu et al. Fig 2.1 (mediator Z + collider W coexist) ---\n")
cat("W_XY:", paste(id8$W_XY, collapse = ","), "\n")
cat("Z_XY:", paste(id8$Z_XY, collapse = ","), "\n")
cat("N_XY:", paste(id8$N_XY, collapse = ","), "\n")
if (!setequal(id8$W_XY, c("W"))) stop("Case 8 failed: expected W_XY={W} (Z must be filtered out, no path to R_Y), got ", paste(id8$W_XY, collapse = ","))
if (!setequal(id8$Z_XY, c("Z"))) stop("Case 8 failed: expected Z_XY={Z} (a legitimate mediator, not a collider), got ", paste(id8$Z_XY, collapse = ","))
if (!setequal(id8$N_XY, c("Y"))) stop("Case 8 failed: expected N_XY={Y}, got ", paste(id8$N_XY, collapse = ","))
cat("Expected W_XY={W}, Z_XY={Z}, N_XY={Y} -> MATCH\n\n")

cat("All cases passed.\n")
