# Standalone test for caseI_reassess.R's Algorithm 6 identification logic
# (common_R_children + min_separator_substantive), ported from the validated
# prototype (/Users/felix/dev/permc_collider_demo/test_algorithm6_caseI.R,
# see issue #169). Run from this directory with: Rscript test_caseI_reassess.R
#
# No testthat/test infra exists elsewhere in this repo for R modules, so this
# is a plain script with manual assertions, matching the prototype's style.

source("../R/caseI_reassess.R")

# --- helper: build a pcalg-style directed amat from an edge list ---
amat_from_edges <- function(edges, nodes) {
    amat <- matrix(0, length(nodes), length(nodes), dimnames = list(nodes, nodes))
    for (i in seq_len(nrow(edges))) {
        amat[edges$from[i], edges$to[i]] <- 1
    }
    amat
}

run_case <- function(label, edges, nodes, x, y, expected_N) {
    amat <- amat_from_edges(edges, nodes)
    substantive <- nodes[!startsWith(nodes, "R_")]

    M_XY <- common_R_children(amat, x, y, nodes)
    Z_XY <- min_separator_substantive(amat, x, y, substantive)
    N_XY <- intersect(M_XY, Z_XY)

    cat(sprintf("--- %s ---\n", label))
    cat("M_XY:", paste(M_XY, collapse = ","), "\n")
    cat("Z_XY:", paste(Z_XY, collapse = ","), "\n")
    cat("N_XY:", paste(N_XY, collapse = ","), "\n")
    ok <- setequal(N_XY, expected_N)
    cat("Expected:", paste(expected_N, collapse = ","), "->", if (ok) "MATCH" else "MISMATCH!!", "\n\n")
    if (!ok) stop(sprintf("Case '%s' failed: expected N_XY=%s, got %s",
                           label, paste(expected_N, collapse = ","), paste(N_XY, collapse = ",")))
}

# Case 1: canonical Figure 1c. Z is a fork (Z->X, Z->Y) and its own indicator
# R_Z is a collider on X,Y (X->R_Z, Y->R_Z).
nodes1 <- c("X", "Y", "Z", "R_Z")
edges1 <- data.frame(from = c("Z", "Z", "X", "Y"), to = c("X", "Y", "R_Z", "R_Z"))
run_case("Case 1: canonical Figure 1c (single active trail)", edges1, nodes1, "X", "Y", c("Z"))

# Case 2: mixed. Z1 active fork+collider-owner; Z2 a separate, ordinary
# fully-observed confounder, unrelated to any missingness.
nodes2 <- c("X", "Y", "Z1", "R_Z1", "Z2")
edges2 <- data.frame(
    from = c("Z1", "Z1", "X", "Y", "Z2", "Z2"),
    to   = c("X", "Y", "R_Z1", "R_Z1", "X", "Y")
)
run_case("Case 2: active trail (Z1) + unrelated ordinary confounder (Z2)", edges2, nodes2, "X", "Y", c("Z1"))

# Case 3: mixed, but Z2 is also partly missing (has its own R_Z2), just not
# an active collider for X,Y.
nodes3 <- c("X", "Y", "Z1", "R_Z1", "Z2", "R_Z2", "W")
edges3 <- data.frame(
    from = c("Z1", "Z1", "X", "Y", "Z2", "Z2", "W", "W"),
    to   = c("X", "Y", "R_Z1", "R_Z1", "X", "Y", "Z2", "R_Z2")
)
run_case("Case 3: active trail (Z1) + partly-missing-but-inactive confounder (Z2)", edges3, nodes3, "X", "Y", c("Z1"))

# Case 4: two separate active trails (Z1 and Z3 each fork+collider-owners).
nodes4 <- c("X", "Y", "Z1", "R_Z1", "Z3", "R_Z3")
edges4 <- data.frame(
    from = c("Z1", "Z1", "X", "Y", "Z3", "Z3", "X", "Y"),
    to   = c("X", "Y", "R_Z1", "R_Z1", "X", "Y", "R_Z3", "R_Z3")
)
run_case("Case 4: two separate active trails (Z1, Z3)", edges4, nodes4, "X", "Y", c("Z1", "Z3"))

cat("All cases passed.\n")
