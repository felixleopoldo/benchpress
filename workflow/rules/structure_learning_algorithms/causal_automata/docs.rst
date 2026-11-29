causal-automata :footcite:t:`yamagiwa2026causalautomata` learns a
`DAG <https://en.wikipedia.org/wiki/Directed_acyclic_graph>`__ from continuous
observational data using a synchronous
`cellular automaton <https://en.wikipedia.org/wiki/Cellular_automaton>`__
compiled in `JAX <https://docs.jax.dev/en/latest/>`__ /
`XLA <https://openxla.org/xla>`__ for
`CPU <https://en.wikipedia.org/wiki/Central_processing_unit>`__ or
`GPU <https://en.wikipedia.org/wiki/Graphics_processing_unit>`__.

This module wraps the ``causal-automata`` Python package from
`PyPI <https://pypi.org/project/causal-automata/>`__.

The default container runs on CPU; for NVIDIA GPUs, build
``causal_automata_gpu.def`` (or ``Dockerfile.gpu``) and run with
`Apptainer <https://apptainer.org/docs/user/latest/>`__ ``--nv``.

.. rubric:: Example

Config file: `causal_automata.json <https://github.com/felixleopoldo/benchpress/blob/master/workflow/rules/structure_learning_algorithms/causal_automata/causal_automata.json>`__

Command:

.. code:: bash

    snakemake --cores all --use-singularity --configfile workflow/rules/structure_learning_algorithms/causal_automata/causal_automata.json
