# Calibration check for caseII_reassess_edges(), ported from the validated
# prototype (/Users/felix/dev/permc_collider_demo/test_caseII_algorithm8.R,
# see issue #171). Not exhaustive (R=60 reps here for a quick sanity run,
# vs. R=200 in the prototype) -- just confirms the production code, wired
# through caseII_identify + reassess_edge_rubin exactly as tpc.R calls it,
# reproduces the same qualitative result: naive complete-case testing is
# badly biased under the null, and the correction brings it back near
# alpha, on all 4 identification scenarios in test_caseII_reassess.R.
# Run from this directory with: Rscript test_caseII_reassess_calibration.R

source("../R/caseI_reassess.R")
source("../R/caseII_reassess.R")

amat_from_edges <- function(edges, nodes) {
    amat <- matrix(0, length(nodes), length(nodes), dimnames = list(nodes, nodes))
    for (i in seq_len(nrow(edges))) {
        amat[edges$from[i], edges$to[i]] <- 1
    }
    amat
}

# Strong-CPT style matching the paper's own simulation setup (eq. 3) and the
# validated prototype: P(child=1 | parents) ~0.05/~0.90 depending on the
# relevant parent condition.
p_lo <- 0.05
p_hi <- 0.90

simulate_case <- function(n, beta_xy, scenario) {
    X <- rbinom(n, 1, 0.5)
    pY <- if (beta_xy > 0) ifelse(X == 1, p_hi, p_lo) else 0.5
    Y <- rbinom(n, 1, pY)
    W <- rbinom(n, 1, ifelse(X == 1 | Y == 1, p_hi, p_lo))

    if (scenario == "direct") {
        R_Y <- rbinom(n, 1, ifelse(W == 1, p_lo, p_hi))
        Y_obs <- ifelse(R_Y == 1, Y, NA)
        return(data.frame(X = X, Y = Y_obs, W = W))
    } else if (scenario == "clean") {
        K <- rbinom(n, 1, ifelse(W == 1, p_hi, p_lo))
    } else if (scenario == "branched_indep") {
        S <- rbinom(n, 1, 0.5)
        K <- rbinom(n, 1, ifelse(W == 1 | S == 1, p_hi, p_lo))
    } else if (scenario == "branched_confounded") {
        S <- rbinom(n, 1, ifelse(X == 1, p_hi, p_lo))
        K <- rbinom(n, 1, ifelse(W == 1 | S == 1, p_hi, p_lo))
    } else stop("unknown scenario")

    R_Y <- rbinom(n, 1, ifelse(K == 1, p_lo, p_hi))
    Y_obs <- ifelse(R_Y == 1, Y, NA)
    data.frame(X = X, Y = Y_obs, W = W)
}

scenario_amat <- function(scenario) {
    switch(scenario,
        direct = amat_from_edges(
            data.frame(from = c("X", "Y", "W"), to = c("W", "W", "R_Y")),
            c("X", "Y", "W", "R_Y")),
        clean = amat_from_edges(
            data.frame(from = c("X", "Y", "W", "K"), to = c("W", "W", "K", "R_Y")),
            c("X", "Y", "W", "K", "R_Y")),
        branched_indep = amat_from_edges(
            data.frame(from = c("X", "Y", "W", "S", "K"), to = c("W", "W", "K", "K", "R_Y")),
            c("X", "Y", "W", "K", "S", "R_Y")),
        branched_confounded = amat_from_edges(
            data.frame(from = c("X", "Y", "W", "X", "S", "K"), to = c("W", "W", "K", "S", "K", "R_Y")),
            c("X", "Y", "W", "K", "S", "R_Y")),
        stop("unknown scenario"))
}

# Full production path: amat (with the X-Y edge present, as if it survived
# Phase III) -> caseII_reassess_edges() -> is the edge still there?
run_check <- function(scenario, beta_xy, R, alpha = 0.05, n = 1000) {
    set.seed(42)
    amat <- scenario_amat(scenario)
    nodes <- rownames(amat)
    amat["X", "Y"] <- 1
    amat["Y", "X"] <- 1

    kept <- numeric(R)
    for (r in seq_len(R)) {
        d <- simulate_case(n, beta_xy, scenario)
        result <- caseII_reassess_edges(amat, d, nodes, alpha, M = 20, boot = TRUE)
        kept[r] <- result$amat["X", "Y"] == 1
    }
    cat(sprintf("%-20s beta=%.2f  edge_kept_rate=%.3f  [%s]\n",
                scenario, beta_xy, mean(kept),
                if (beta_xy == 0) "target ~alpha (should mostly REMOVE)" else "target ~1 (should mostly KEEP)"))
}

cat("NULL (beta_xy=0): edge is spurious, naive testing keeps it ~100% of the time,\n")
cat("target after correction: kept rate close to alpha=0.05\n\n")
for (scenario in c("direct", "clean", "branched_indep", "branched_confounded")) {
    run_check(scenario, beta_xy = 0, R = 60)
}

cat("\nPOWER (beta_xy=0.6): edge is real, target: kept rate close to 1\n\n")
for (scenario in c("direct", "clean", "branched_indep", "branched_confounded")) {
    run_check(scenario, beta_xy = 0.6, R = 60)
}
