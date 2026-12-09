# Case II edge reassessment (Theorem 11 / Algorithms 6+8), see issue #171.
# Binary data only. Inserted as a single call right after
# caseI_reassess_edges() between Phase III and Phase IV of tpc() in tpc.R;
# operates only on edges that survived Case I, matching the paper's
# "Algorithm 8 runs on edges not identified by Algorithm 7 [Case I
# identification]" ordering. Does not modify Phase I/II/III logic, nor
# caseI_reassess_edges() itself.
#
# Relies on helpers already defined in caseI_reassess.R (sourced before this
# file in script.R): min_separator_substantive, saturated_formula,
# reassess_edge_rubin.

# Algorithm 8, step 1 (revised): W_XY, the substantive (non-R) nodes
# adjacent to BOTH x and y -- plain adjacency, NOT restricted to confirmed
# v-structure colliders. caseII_identify is only ever called on an (x,y)
# pair that IS adjacent (caseII_reassess_edges already filters to that),
# which makes every such triple x-W-y SHIELDED by definition -- and
# standard v-structure detection explicitly skips shielded triples (see
# tpc_cons_intern.R: "only those where candidate parents are not
# neighbours"). So a confirmed collider arrowhead at W can never exist
# here even when W genuinely is one; requiring it would make Case II
# structurally unable to fire on exactly the edges it exists to fix.
# Direction is recovered implicitly in step 2 below instead, via the
# "v-structure free path" requirement, not by checking marks at this step.
common_neighbors_substantive <- function(amat, x, y, labels) {
    undirected <- (amat == 1 | t(amat) == 1)
    common <- intersect(labels[undirected[x, ] == 1], labels[undirected[y, ] == 1])
    common[!startsWith(common, "R_")]
}

# Algorithm 8, step 2: nodes reachable from `starts` (W_XY) via a path in
# the skeleton with `exclude` (i.e. {x,y}) removed entirely -- not just as
# endpoints -- that is free of confirmed v-structures (the paper's own
# phrasing: a "v-structure free path"). An unresolved (circle) edge never
# blocks, since its direction isn't known yet -- only a CONFIRMED collider
# blocks: entering a node via one confirmed parent edge and trying to
# continue via a DIFFERENT confirmed parent edge of that same node (the
# standard d-separation "unconditioned collider blocks a path" rule). A
# node with an unrelated, unused extra parent is still fine to pass THROUGH
# via its normal child edge (e.g. K -> R_Y, not touching K's other parent
# S) -- we're simply never allowed to step onto or through that other
# parent-edge.
undirected_reachable_excluding <- function(amat, starts, exclude, labels) {
    keep <- setdiff(labels, exclude)
    amat_k <- amat[keep, keep, drop = FALSE]
    undirected <- (amat_k == 1 | t(amat_k) == 1)
    is_parent <- function(p, c) amat_k[p, c] == 1 & amat_k[c, p] == 0  # confirmed p -> c

    starts <- intersect(starts, keep)
    visited <- setNames(rep(FALSE, length(keep)), keep)
    visited[starts] <- TRUE
    queue_node <- starts
    queue_from <- rep(NA_character_, length(starts))
    result <- character(0)

    while (length(queue_node) > 0) {
        node <- queue_node[1]
        from <- queue_from[1]
        queue_node <- queue_node[-1]
        queue_from <- queue_from[-1]

        entered_via_parent_edge <- !is.na(from) && is_parent(from, node)

        nbrs <- keep[undirected[node, ] == 1]
        for (nb in nbrs) {
            if (visited[nb]) next
            zigzag <- entered_via_parent_edge && is_parent(nb, node)
            if (zigzag) next  # forbidden: both converging edges of a collider

            visited[nb] <- TRUE
            result <- c(result, nb)
            queue_node <- c(queue_node, nb)
            queue_from <- c(queue_from, node)
        }
    }
    result
}

# Algorithm 8 (Case II identification), steps 1-5. Z_XY reuses Case I's
# min_separator_substantive unchanged -- Theorem 11 states the same minimal
# separator computation applies to both cases. N_XY unions in {x,y}
# themselves (unlike Case I's N_XY = M_XY intersect Z_XY): Case II's active
# variable can be x or y's OWN missingness, not just an intermediate
# Z-variable.
#
# W_XY in the returned list is filtered down to only the colliders that
# actually have a path to the R-variable(s) backing the final N_XY --
# reachability is computed PER STARTING COLLIDER (not merged) so this
# provenance is available. An irrelevant v-structure collider of x,y with
# no connection to the active R at all must never be passed on as an extra
# imputation predictor downstream: it would only add sparsity (more cells
# in the saturated formula) for zero debiasing benefit.
caseII_identify <- function(amat, x, y, substantive, labels) {
    W_XY <- common_neighbors_substantive(amat, x, y, labels)
    if (length(W_XY) == 0) {
        return(list(W_XY = character(0), M_XY = character(0),
                    Z_XY = character(0), N_XY = character(0)))
    }

    reachable_per_w <- lapply(W_XY, function(w) {
        undirected_reachable_excluding(amat, w, c(x, y), labels)
    })
    names(reachable_per_w) <- W_XY

    reachable <- unique(unlist(reachable_per_w, use.names = FALSE))
    R_XY <- reachable[startsWith(reachable, "R_")]
    M_XY <- sub("^R_", "", R_XY)
    Z_XY <- min_separator_substantive(amat, x, y, substantive)
    N_XY <- intersect(M_XY, union(Z_XY, c(x, y)))

    relevant_R <- paste0("R_", N_XY)
    W_relevant <- W_XY[sapply(W_XY, function(w) any(relevant_R %in% reachable_per_w[[w]]))]

    # Z_XY must never contain a node just identified as a relevant collider.
    # min_separator_substantive doesn't know about W_XY at all, and when the
    # x-W-y triple is unresolved (the realistic case -- unconfirmed marks,
    # see common_neighbors_substantive above), W can legitimately come back
    # as the graph-theoretic min-cut separator (the only path between x,y)
    # even though it's exactly the collider the whole correction exists to
    # debias, not a genuine separator. Conditioning on it in the final test
    # formula would reintroduce that same bias (verified on real pipeline
    # data: the test's p-value collapsed to ~1e-8 with W left in Z_XY,
    # vs ~0.6 once stripped, for the identical dataset and identification).
    Z_XY <- setdiff(Z_XY, W_relevant)

    list(W_XY = W_relevant, M_XY = M_XY, Z_XY = Z_XY, N_XY = N_XY)
}

# Entry point. Inserted in tpc.R immediately after caseI_reassess_edges():
#   result <- caseII_reassess_edges(gIII, data, labels, alpha)
#   gIII <- result$amat
#
# Only evaluates edges still present in `amat` -- i.e. edges Case I has
# already removed are never reconsidered here, matching the paper's
# "Algorithm 8 runs on edges not identified by Algorithm 7" ordering, and
# the "only one case applies per edge" simplifying assumption (not solved
# more generally here, see issue #171 Open Questions).
#
# N_XY (x, y, and/or intermediate Z-variables, imputed jointly if more than
# one) is imputed via Case I's reassess_edge_rubin, with W_XY passed as
# extra_predictors: W is needed to
# correctly debias the imputation (it's the collider whose descendant's
# missingness caused the selection bias), but must never appear in the
# final test formula itself, since conditioning on a collider there would
# reintroduce exactly the bias being corrected for.
caseII_reassess_edges <- function(amat, data, labels, alpha, M = 20, boot = TRUE) {
    substantive <- labels[!startsWith(labels, "R_")]
    marks <- matrix(0, nrow(amat), ncol(amat), dimnames = dimnames(amat))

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

            id <- caseII_identify(amat, x, y, substantive, labels)
            if (length(id$N_XY) == 0) {
                next
            }

            # All of N_XY is imputed jointly when |N_XY| > 1 (see
            # joint_impute_Zm in caseI_reassess.R). Multiple W_XY colliders
            # are passed as extra predictors jointly -- that combination is
            # untested beyond the single-W scenarios validated in the
            # prototype (see issue #171 Open Questions).
            decision <- reassess_edge_rubin(data, x, y, Z = id$Z_XY, Zm = id$N_XY,
                                             alpha = alpha, M = M, boot = boot,
                                             extra_predictors = id$W_XY)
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
