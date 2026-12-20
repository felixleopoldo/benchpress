# Case I edge reassessment (Theorem 11 / Algorithms 5+6), see issue #169.
# Binary data only. Inserted as a single call between Phase III and Phase IV
# of tpc() in tpc.R; does not modify Phase I/II/III logic.

# Algorithm 6, step 1: M_XY, the substantive variables whose missingness
# indicator R_<var> is a common child of both x and y, using the pcalg
# arrowhead convention already established by tpc.cons.intern (a->b iff
# amat[a,b]==1 & amat[b,a]==0).
common_R_children <- function(amat, x, y, labels) {
    kids_x <- labels[amat[x, ] == 1 & amat[, x] == 0]
    kids_y <- labels[amat[y, ] == 1 & amat[, y] == 0]
    common <- intersect(kids_x, kids_y)
    common <- common[startsWith(common, "R_")]
    sub("^R_", "", common)
}

# BFS reachability on an undirected adjacency matrix, used by
# min_separator_substantive. Returns TRUE iff target is reachable from start.
bfs_reachable_amat <- function(start, target, adj, labels) {
    if (start == target) {
        return(TRUE)
    }
    visited <- setNames(rep(FALSE, length(labels)), labels)
    visited[start] <- TRUE
    queue <- start
    while (length(queue) > 0) {
        node <- queue[1]
        queue <- queue[-1]
        nbrs <- labels[adj[node, ] == 1]
        for (nb in nbrs) {
            if (nb == target) {
                return(TRUE)
            }
            if (!visited[nb]) {
                visited[nb] <- TRUE
                queue <- c(queue, nb)
            }
        }
    }
    FALSE
}

# Nodes reachable from `starts` by following only RESOLVED directed edges
# forward (a->b iff amat[a,b]==1 & amat[b,a]==0). Unresolved/circle edges are
# not followed, since we don't yet know their direction -- this is a
# deliberately conservative (under-approximate) descendant set: a node is
# only excluded by min_separator_substantive below if it is a CONFIRMED
# descendant, never merely a possible one.
definite_descendants <- function(amat, starts, labels) {
    amat <- amat[labels, labels, drop = FALSE]
    visited <- setNames(rep(FALSE, length(labels)), labels)
    visited[starts] <- TRUE
    queue <- starts
    result <- c()
    while (length(queue) > 0) {
        node <- queue[1]
        queue <- queue[-1]
        kids <- labels[amat[node, ] == 1 & amat[, node] == 0]
        for (k in kids) {
            if (!visited[k]) {
                visited[k] <- TRUE
                queue <- c(queue, k)
                result <- c(result, k)
            }
        }
    }
    result
}

# Algorithm 6, step 2: Z_XY, a minimal set d-separating x and y, restricted to
# substantive nodes only. No R-node can ever be an ancestor of a substantive
# variable (missingness-DAG assumption, R->V forbidden), so restricting the
# search to `substantive` loses nothing -- Theorem 11 states Z_XY subset V.
#
# x,y are NOT separated by any tested subset in the actual skeleton (that's
# why the edge survived), so this is computed fresh from the current
# estimated structure, not read from tskeleton's own sepset slot:
#   0. drop confirmed descendants of x or y (e.g. a Case II collider child):
#      moralizing/cutting over a descendant is not a valid d-separator -- a
#      path through a collider is already blocked unless you condition on
#      it, so including the collider as a cut candidate is wrong, not just
#      imprecise. Ancestors and nodes of unknown status are kept (safe to
#      over-include at this stage; Case I's validated fork-structure test
#      cases never hit this, since their separator is a genuine ancestor).
#   1. undirected adjacency restricted to substantive nodes
#   2. moralize (marry co-parents of each node, using the directed marks)
#   3. drop the x-y edge itself
#   4. min-vertex-cut between x and y (vertex-split max-flow trick)
min_separator_substantive <- function(amat, x, y, substantive) {
    # Exclude only CONFIRMED COMMON descendants (of both x AND y) -- a true
    # collider, which is never a valid separator. A node that is a
    # descendant of just one of x,y (e.g. a mediator on a genuine x->z->y
    # chain, simultaneously a descendant of x and an ANCESTOR of y) is a
    # perfectly legitimate separator and must not be excluded here -- using
    # the union instead of the intersection wrongly excluded exactly this
    # case (verified on the Tu et al. Fig 2.1 structure, missing_tu1b.csv:
    # Z_XY came back empty instead of {Z}).
    common_descendants <- intersect(
        definite_descendants(amat, x, substantive),
        definite_descendants(amat, y, substantive)
    )
    substantive <- setdiff(substantive, common_descendants)

    undirected <- (amat == 1 | t(amat) == 1)
    undirected <- undirected[substantive, substantive, drop = FALSE]
    diag(undirected) <- FALSE

    moral <- undirected
    for (child in substantive) {
        parents <- substantive[amat[substantive, child] == 1 & amat[child, substantive] == 0]
        if (length(parents) > 1) {
            pairs <- combn(parents, 2)
            for (i in seq_len(ncol(pairs))) {
                moral[pairs[1, i], pairs[2, i]] <- TRUE
                moral[pairs[2, i], pairs[1, i]] <- TRUE
            }
        }
    }
    moral[x, y] <- FALSE
    moral[y, x] <- FALSE

    others <- setdiff(substantive, c(x, y))
    if (length(others) == 0) {
        return(character(0))
    }
    if (!bfs_reachable_amat(x, y, moral, substantive)) {
        return(character(0))
    }

    # Vertex-split max-flow: each "other" node v becomes v_in -> v_out (capacity
    # 1), every original edge becomes two unit-capacity-free (effectively
    # infinite) directed edges between the appropriate in/out endpoints. A
    # min-vertex-cut between x and y is then a min s-t edge cut of this flow
    # network, restricted to the v_in->v_out edges that got cut.
    node_names <- c(x, y, paste0(others, "_in"), paste0(others, "_out"))
    idx <- setNames(seq_along(node_names), node_names)
    n <- length(node_names)
    cap <- matrix(0, n, n, dimnames = list(node_names, node_names))
    for (v in others) {
        cap[paste0(v, "_in"), paste0(v, "_out")] <- 1
    }
    endpoint_out <- function(nd) if (nd %in% c(x, y)) nd else paste0(nd, "_out")
    endpoint_in <- function(nd) if (nd %in% c(x, y)) nd else paste0(nd, "_in")
    BIG <- 1e6
    for (a in substantive) {
        for (b in substantive) {
            if (a != b && moral[a, b]) {
                cap[endpoint_out(a), endpoint_in(b)] <- BIG
                cap[endpoint_out(b), endpoint_in(a)] <- BIG
            }
        }
    }

    cut_in_nodes <- min_vertex_cut_maxflow(cap, x, y, node_names)
    sub("_in$", "", cut_in_nodes[endsWith(cut_in_nodes, "_in")])
}

# Edmonds-Karp max-flow/min-cut on a capacity matrix; returns the names of
# nodes on the source side of the min cut whose outgoing edge crosses it
# (i.e. the "_in" nodes identifying which original vertices were cut).
min_vertex_cut_maxflow <- function(cap, source, target, node_names) {
    n <- length(node_names)
    idx <- setNames(seq_len(n), node_names)
    residual <- cap

    bfs_path <- function() {
        parent <- rep(NA_integer_, n)
        visited <- rep(FALSE, n)
        visited[idx[source]] <- TRUE
        queue <- idx[source]
        while (length(queue) > 0) {
            u <- queue[1]; queue <- queue[-1]
            for (v in which(residual[u, ] > 0)) {
                if (!visited[v]) {
                    visited[v] <- TRUE
                    parent[v] <- u
                    if (v == idx[target]) {
                        return(parent)
                    }
                    queue <- c(queue, v)
                }
            }
        }
        NULL
    }

    repeat {
        parent <- bfs_path()
        if (is.null(parent)) break
        path_flow <- Inf
        v <- idx[target]
        while (v != idx[source]) {
            u <- parent[v]
            path_flow <- min(path_flow, residual[u, v])
            v <- u
        }
        v <- idx[target]
        while (v != idx[source]) {
            u <- parent[v]
            residual[u, v] <- residual[u, v] - path_flow
            residual[v, u] <- residual[v, u] + path_flow
            v <- u
        }
    }

    # nodes reachable from source in the residual graph = source side of cut
    reachable <- rep(FALSE, n)
    reachable[idx[source]] <- TRUE
    queue <- idx[source]
    while (length(queue) > 0) {
        u <- queue[1]; queue <- queue[-1]
        for (v in which(residual[u, ] > 0)) {
            if (!reachable[v]) {
                reachable[v] <- TRUE
                queue <- c(queue, v)
            }
        }
    }
    node_names[reachable & !(node_names %in% c(source, target))]
}

# Algorithm 5 (M-imputation + bootstrap + Rubin's rules version, per the
# calibration comparison in issue #169: literal single-imputation measured at
# 16-75% correct removal rate; this version at 88-94%).
#
# Builds `response ~ t1 * t2 * ...` (fully saturated interactions), rather
# than reformulate()'s default additive `+` join. An additive formula can
# induce spurious coefficients when the true CPT is OR-like/interactive
# across the conditioning terms (see issue #169 Motivation); saturating is
# the fix validated in the prototype (Y ~ X + Z1*Z2, generalized here to an
# arbitrary term list). Falls back to an intercept-only model if `terms` is
# empty.
saturated_formula <- function(response, terms) {
    rhs <- if (length(terms) == 0) "1" else paste(terms, collapse = " * ")
    as.formula(paste(response, "~", rhs))
}

# Joint imputation for |Zm| > 1, per Algorithm 5 as literally written in the
# paper: "Estimate P(Zm | X,Y,Zo)" is a single JOINT distribution over the
# whole Zm vector, not separate univariate models fit one variable at a
# time. A one-at-a-time approach hits a circular-dependency problem the
# moment a row is missing on more than one Zm variable simultaneously (that
# row's imputation model for Z1 would need Z3 as a predictor, but Z3 is
# *also* NA for that exact row) -- fitting the joint sidesteps this
# entirely, since no Zm variable is ever used as a predictor for another.
#
# All predictors here are binary (this codebase's documented scope), so a
# saturated multinomial model over the joint Zm combination is mathematically
# identical to stratifying complete rows by exact predictor value and
# sampling from the empirical joint proportions within each stratum (same
# equivalence already relied on elsewhere between saturated logistic
# regression and per-stratum proportions) -- implemented this way to avoid
# a new model-fitting dependency.
#
# CAVEAT verified empirically (not in this repo's test suite, |Z|=1
# everywhere there): the imputation itself is correct (checked directly on
# a small hand-built dataset -- it reproduces the exact value consistent
# with whichever Zm variable is already observed per row), but the FINAL
# test formula in reassess_edge_rubin (`y ~ x * Z`) is saturated and scales
# as 2^|Z|. Once |Z| >= 2 this can hit complete/quasi-separation in one of
# the resulting cells (observed: coefficient diverging to ~-16 with SE
# ~4600, washing out a true, strong effect) -- a general property of
# saturated binary models with sparse cells, not a flaw in this imputation
# step. Mitigating that (e.g. a less-than-fully-saturated test formula once
# |Z| is large, or a bias-reduced fitting method) is out of scope here.
joint_impute_Zm <- function(d, cc, Zm, predictors) {
    combo_key <- function(df, cols) do.call(paste, c(as.list(df[, cols, drop = FALSE]), sep = "_"))

    pool_by_stratum <- split(combo_key(cc, Zm), combo_key(cc, predictors))

    missing_any <- !complete.cases(d[, Zm, drop = FALSE])
    for (i in which(missing_any)) {
        key <- combo_key(d[i, , drop = FALSE], predictors)
        pool <- pool_by_stratum[[key]]
        if (is.null(pool) || length(pool) == 0) {
            next # no complete-case data for this exact stratum; leave as NA
        }

        observed <- !is.na(d[i, Zm])
        if (any(observed)) {
            pool_vals <- do.call(rbind, strsplit(pool, "_"))
            target <- as.numeric(d[i, Zm][observed])
            consistent <- apply(pool_vals[, observed, drop = FALSE], 1, function(r) all(as.numeric(r) == target))
            pool <- pool[consistent]
            if (length(pool) == 0) {
                next
            }
        }

        draw <- as.numeric(strsplit(sample(pool, 1), "_")[[1]])
        d[i, Zm[!observed]] <- draw[!observed]
    }
    d
}

# Zm: the active, partly-observed separator(s) (N_XY) to impute -- a vector,
# possibly length > 1 (see joint_impute_Zm above for why length > 1 is
# handled jointly rather than one variable at a time).
# Z: the full separating set (Zm subset Z); Zo = Z \ Zm is conditioned on
# directly, no imputation needed.
#
# extra_predictors: additional imputation-only covariates, never included in
# the final test formula. Needed by Case II (issue #171): its active
# variable can be x or y itself (unlike Case I, where Zm is always an
# ordinary Z-variable and both x,y are always valid predictors), and its
# correction requires conditioning the imputation on the identified collider
# W -- which must NOT appear in the final independence test, since W is a
# collider, not a legitimate separator. Default empty, so existing Case I
# call sites (predictors = c(x, y, Zo), Zm never x or y) are unaffected.
#
# extra_predictors can itself overlap Zm: caseII_identify's W_relevant (the
# node passed as extra_predictors) and N_XY (Zm) can both come back as the
# SAME variable -- e.g. when that node is simultaneously a common neighbor
# of x,y with its own R-indicator as a direct child, AND the only available
# graph-theoretic separator (so it's also swept into Z_XY before the
# W-stripping fix, then back out via the {x,y} intersect into N_XY).
# Using a variable as a predictor of itself crashes downstream (confirmed
# on a real cluster run: "subscript out of bounds" in predict.lm, from
# model.matrix silently dropping the duplicated response term) -- strip it
# here defensively, regardless of how the overlap arose upstream.
reassess_edge_rubin <- function(data, x, y, Z, Zm, alpha, M = 20, boot = TRUE,
                                 extra_predictors = character(0)) {
    Zo <- setdiff(Z, Zm)
    predictors <- unique(c(setdiff(c(x, y), Zm), Zo, setdiff(extra_predictors, Zm)))
    ests <- numeric(M)
    vars <- numeric(M)

    for (m in seq_len(M)) {
        d <- data
        if (boot) {
            d <- d[sample(nrow(d), nrow(d), replace = TRUE), ]
        }
        cc <- d[complete.cases(d[, c(x, y, Z, extra_predictors), drop = FALSE]), ]

        if (length(Zm) == 1) {
            # P(Zm | predictors) -- conditioning on Y too (not just X), when Y
            # is among the predictors, is essential: Zm is the active
            # separator precisely because its own missingness R_Zm is a
            # collider on X and Y, so the complete-case subsample used to fit
            # this model is itself collider-selected on both X and Y.
            imp_formula <- saturated_formula(Zm, predictors)
            imp_model <- glm(imp_formula, family = binomial, data = cc)

            missing_rows <- is.na(d[[Zm]])
            if (any(missing_rows)) {
                p_hat <- predict(imp_model, newdata = d[missing_rows, , drop = FALSE], type = "response")
                d[[Zm]][missing_rows] <- rbinom(sum(missing_rows), 1, p_hat)
            }
        } else {
            d <- joint_impute_Zm(d, cc, Zm, predictors)
        }

        test_formula <- saturated_formula(y, c(x, Z))
        fit <- glm(test_formula, family = binomial, data = d)
        # x is a plain numeric 0/1 column (not a factor), so its main-effect
        # coefficient name is exactly `x` -- no need to disambiguate against
        # interaction-term names like "x:Z" that a grep match could catch.
        ests[m] <- coef(fit)[x]
        vars[m] <- vcov(fit)[x, x]
    }

    Qbar <- mean(ests)
    Ubar <- mean(vars)
    B <- var(ests)
    Tvar <- Ubar + (1 + 1 / M) * B
    stat <- Qbar / sqrt(Tvar)
    pval <- 2 * pnorm(-abs(stat))

    list(remove = (pval > alpha), pval = pval)
}

# Entry point. Inserted in tpc.R between Phase III and Phase IV:
#   result <- caseI_reassess_edges(gIII, data, labels, alpha)
#   gIII <- result$amat
#
# Returns list(amat, marks): `amat` is a clean 0/1 adjacency matrix, safe to
# feed into as(., "graphNEL") for Phase IV. `marks` is diagnostic only, same
# shape as amat, with -1 at edges removed by this function specifically (0/1
# unused value in this codebase's binary amat convention) -- it is never fed
# back into graph construction.
caseI_reassess_edges <- function(amat, data, labels, alpha, M = 20, boot = TRUE) {
    substantive <- labels[!startsWith(labels, "R_")]
    marks <- matrix(0, nrow(amat), ncol(amat), dimnames = dimnames(amat))

    # flexCItwd (script.R) converts low-cardinality columns to factors before
    # handing them to indepTest; binCItest/disCItwd keep them as plain
    # numeric 0/1. Normalize to numeric 0/1 here so the glm-based imputation/
    # test below (which assumes a numeric predictor named exactly `x`/`y`/
    # `Zm`, not a factor's "x1"-style dummy coefficient name) behaves the
    # same regardless of which indepTest produced this data.frame.
    for (col in names(data)) {
        if (is.factor(data[[col]])) {
            data[[col]] <- as.numeric(as.character(data[[col]]))
        }
    }

    for (xi in seq_along(substantive)) {
        for (yi in seq_len(xi - 1)) {
            x <- substantive[xi]
            y <- substantive[yi]
            if (amat[x, y] == 0 && amat[y, x] == 0) {
                next # not adjacent, nothing to reassess
            }

            M_XY <- common_R_children(amat, x, y, labels)
            if (length(M_XY) == 0) {
                next
            }

            Z_XY <- min_separator_substantive(amat, x, y, substantive)
            N_XY <- intersect(M_XY, Z_XY)
            if (length(N_XY) == 0) {
                next
            }

            # All of N_XY is imputed jointly when |N_XY| > 1 (see
            # joint_impute_Zm in reassess_edge_rubin, matching Algorithm 5 as
            # literally written: P(Zm | X,Y,Zo) is a single joint
            # distribution over the whole Zm vector).
            decision <- reassess_edge_rubin(data, x, y, Z = Z_XY, Zm = N_XY,
                                             alpha = alpha, M = M, boot = boot)
            if (decision$remove) {
                amat[x, y] <- 0
                amat[y, x] <- 0
                marks[x, y] <- -1
                marks[y, x] <- -1
            }
        }
    }

    list(amat = amat, marks = marks)
}
