# Sanity check for reassess_edge_rubin's generalized reformulate()-based
# formulas against a hand-simulated Figure 1c structure (Z fork + R_Z
# collider), mirroring the prototype's binary BN simulation. Not a full
# calibration study (that's in the local prototype, test_mtdic_pipeline_
# algorithm6.R) -- just confirms the generalized glm/reformulate machinery
# produces a sane removal decision on an obviously-no-true-edge case and an
# obviously-true-edge case.
# Run from this directory with: Rscript test_reassess_edge_rubin.R

source("../R/caseI_reassess.R")

set.seed(1)
simulate_case <- function(n, true_edge_xy) {
    Z <- rbinom(n, 1, 0.5)
    X <- rbinom(n, 1, plogis(-0.3 + 1.2 * Z))
    Y <- rbinom(n, 1, plogis(-0.3 + 1.2 * Z + (if (true_edge_xy) 1.0 * X else 0)))
    # R_Z = 1 (observed) more likely when X=1 and Y=1 (collider pattern)
    pR <- plogis(-1.5 + 1.0 * X + 1.0 * Y)
    R_Z <- rbinom(n, 1, pR)
    Z_obs <- Z
    Z_obs[R_Z == 0] <- NA
    data.frame(X = X, Y = Y, Z = Z_obs)
}

run_check <- function(label, true_edge_xy, n = 8000) {
    d <- simulate_case(n, true_edge_xy)
    res <- reassess_edge_rubin(d, "X", "Y", Z = c("Z"), Zm = "Z", alpha = 0.05, M = 20, boot = TRUE)
    cat(sprintf("--- %s (true edge = %s) ---\n", label, true_edge_xy))
    cat(sprintf("pval = %.4f, remove = %s\n\n", res$pval, res$remove))
}

run_check("No true X-Y edge (should likely remove)", FALSE)
run_check("Genuine true X-Y edge (should likely keep)", TRUE)
