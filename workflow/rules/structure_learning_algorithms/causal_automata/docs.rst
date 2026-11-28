causal-automata :footcite:t:`yamagiwa2026causalautomata` learns a
`DAG <https://en.wikipedia.org/wiki/Directed_acyclic_graph>`__ with a
synchronous `cellular automaton <https://en.wikipedia.org/wiki/Cellular_automaton>`__
compiled in `JAX <https://docs.jax.dev/en/latest/overview.html>`__ /
`XLA <https://openxla.org/xla>`__ for
`CPU <https://en.wikipedia.org/wiki/Central_processing_unit>`__ or
`GPU <https://en.wikipedia.org/wiki/Graphics_processing_unit>`__.

This module wraps :class:`causal_automata.CausalAutomaton` (preferred) and
falls back to :func:`causal_automata.run` when an explicit
``skeleton_threshold`` is set. Continuous data are column-standardized.
With ``threshold_death`` / ``threshold_birth`` / ``skeleton_threshold`` set to
``null``, `Fisher z <https://en.wikipedia.org/wiki/Fisher_transformation>`__
thresholds are calibrated from ``n_samples`` and ``alpha`` (default ``0.01``).

Default container (CPU JAX, multi-arch ``amd64``/``arm64``)::

    docker://ghcr.io/kazuyamagiwa/causal_automata:0.3.6

For NVIDIA GPUs, build ``causal_automata_gpu.def`` (preferred) or
``Dockerfile.gpu`` and run with
`Apptainer <https://apptainer.org/docs/user/latest/>`__ ``--nv``
(do not pass ``Dockerfile.gpu`` directly to ``apptainer build``).

.. rubric:: Example

.. code:: json

    "causal_automata": [
      {
        "id": "causal_automata",
        "ticks": 100,
        "k": null,
        "learning_rate": 0.1,
        "threshold_death": null,
        "threshold_birth": null,
        "skeleton_threshold": null,
        "alpha": 0.01,
        "multihop": false,
        "fuzzy": false,
        "timeout": null
      }
    ]

.. code:: bash

    snakemake --cores all --use-singularity \
      --configfile workflow/rules/structure_learning_algorithms/causal_automata/causal_automata.json
