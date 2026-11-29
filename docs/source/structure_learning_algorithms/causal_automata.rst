


:og:description: JAX-accelerated cellular automaton engine for causal discovery over continuous observational data.
:og:image:alt: Benchpress logo
:og:sitename: Benchpress causal discovery platform
:og:title: Causal Automata (causal-automata)
 
.. meta::
    :title: Causal Automata (causal-automata)
    :description: JAX-accelerated cellular automaton engine for causal discovery over continuous observational data.


.. _causal_automata: 

Causal Automata (causal-automata)
*********************************



.. list-table:: 

   * - Module name
     - `causal_automata <https://github.com/felixleopoldo/benchpress/tree/master/workflow/rules/structure_learning_algorithms/causal_automata>`__
   * - Package
     - `causal-automata <https://pypi.org/project/causal-automata/>`__
   * - Version
     - 0.3.6
   * - Language
     - `Python <https://www.python.org/>`__
   * - Docs
     - `here <https://github.com/kazuyamagiwa/causal-automata>`__
   * - Paper
     - :footcite:t:`yamagiwa2026causalautomata`
   * - Graph type
     - `DAG <https://en.wikipedia.org/wiki/Directed_acyclic_graph>`__
   * - MCMC
     - No
   * - Edge constraints
     - No
   * - Data type
     - C
   * - Data missingness
     - 
   * - Intervention type
     - 
   * - Docker 
     - `ghcr.io/kazuyamagiwa/causal_automata:0.3.6 <https://github.com/kazuyamagiwa/benchpress/pkgs/container/causal_automata>`__



Causal Automata
---------------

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


.. rubric:: Example JSON


.. code-block:: json


    [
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

.. footbibliography::
