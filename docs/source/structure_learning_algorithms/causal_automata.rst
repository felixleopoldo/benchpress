


:og:description: JAX-accelerated cellular automaton engine for causal discovery over continuous observational data.
:og:image:alt: Benchpress logo
:og:sitename: Benchpress causal discovery platform
:og:title: Causal Automata (causal-automata)
 
.. meta::
    :title: Causal Automata (causal-automata)
    :description: JAX-accelerated cellular automaton engine for causal discovery over continuous observational data.


.. _causal_automata: 

Causal Automata (causal-automata) 
**********************************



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
     - 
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
-------------------


This module wraps the ``causal-automata`` Python package from
`PyPI <https://pypi.org/project/causal-automata/>`__.
causal-automata learns a
`DAG <https://en.wikipedia.org/wiki/Directed_acyclic_graph>`__ from continuous
observational data using a synchronous
`cellular automaton <https://en.wikipedia.org/wiki/Cellular_automaton>`__
compiled in `JAX <https://docs.jax.dev/en/latest/>`__ /
`XLA <https://openxla.org/xla>`__ for
`CPU <https://en.wikipedia.org/wiki/Central_processing_unit>`__ or
`GPU <https://en.wikipedia.org/wiki/Graphics_processing_unit>`__.

The default container runs on CPU; for NVIDIA GPUs, build
``causal_automata_gpu.def`` (or ``Dockerfile.gpu``) and run with
`Apptainer <https://apptainer.org/docs/user/latest/>`__ ``--nv``.

.. rubric:: Example

Config file: `causal_automata.json <https://github.com/felixleopoldo/benchpress/blob/master/workflow/rules/structure_learning_algorithms/causal_automata/causal_automata.json>`__

Command:

.. code:: bash

    snakemake --cores all --use-singularity --configfile workflow/rules/structure_learning_algorithms/causal_automata/causal_automata.json

.. rubric:: Comparison with `NOTEARS <https://arxiv.org/abs/1803.01422>`__ (GPU vs CPU)

This comparison runs ``causal-automata`` on
`GPU <https://en.wikipedia.org/wiki/Graphics_processing_unit>`__ under
Apptainer ``--nv``, and linear NOTEARS via
`gCastle <https://github.com/huawei-noah/trustworthyAI/tree/master/gcastle>`__
on `CPU <https://en.wikipedia.org/wiki/Central_processing_unit>`__.
The grid is `ER <https://en.wikipedia.org/wiki/Erd%C5%91s%E2%80%93R%C3%A9nyi_model>`__
+ `power-law <https://en.wikipedia.org/wiki/Scale-free_network>`__ graphs,
``p`` in ``{20,50,80,100}``, ``d=4``, ``n=1000``, seeds ``1..10``.

Config file: ``workflow/rules/structure_learning_algorithms/causal_automata/causal_automata_vs_notears.json``

Use the GPU container for ``causal-automata`` (``causal_automata_gpu.def``).
Linear NOTEARS stays on the CPU gCastle image.

Command:

.. code:: bash

    snakemake --cores 1 --resources gpu=1 --use-singularity \
      --singularity-args="--nv" \
      --configfile workflow/rules/structure_learning_algorithms/causal_automata/causal_automata_vs_notears.json

:numref:`catime20`, :numref:`caf120` and :numref:`catpr20` show timings, pattern
`F1 <https://en.wikipedia.org/wiki/F-score>`__, and FP/P vs. TP/P for
``causal_automata`` and ``notears_linear`` on 20-variable graphs (10 seeds each
for ER and power-law). :numref:`catime80`, :numref:`caf180` and :numref:`catpr80`
show the same for 80-variable graphs.

On an `NVIDIA A10 <https://www.nvidia.com/en-us/data-center/products/a10-gpu/>`__
(``causal-automata`` on GPU; linear NOTEARS on CPU; figures from seed-level
CSVs), mean wall time was about **41×** lower for ``causal-automata`` at
near-parity pattern F1 (≈0.75 vs ≈0.77). Reported times exclude JAX warmup.

.. raw:: html

    <style>
    table.figure-table, table.figure-table tr, table.figure-table td,
    table.figure-table tr:nth-child(2n-1) td {
        background-color: white !important;
        border: none !important;
    }
    </style>

.. list-table::
    :class: figure-table
    :widths: 50 50

    * - .. figure:: ../../../workflow/rules/structure_learning_algorithms/causal_automata/images/time_p20.png
              :width: 320
              :alt: Timings, 20 variables
              :name: catime20

              Timings, 20 variables.
      - .. figure:: ../../../workflow/rules/structure_learning_algorithms/causal_automata/images/time_p80.png
              :width: 320
              :alt: Timings, 80 variables
              :name: catime80

              Timings, 80 variables.

.. list-table::
    :class: figure-table
    :widths: 50 50

    * - .. figure:: ../../../workflow/rules/structure_learning_algorithms/causal_automata/images/f1_pattern_p20.png
              :width: 320
              :alt: F1, 20 variables
              :name: caf120

              F1 (pattern), 20 variables.
      - .. figure:: ../../../workflow/rules/structure_learning_algorithms/causal_automata/images/f1_pattern_p80.png
              :width: 320
              :alt: F1, 80 variables
              :name: caf180

              F1 (pattern), 80 variables.

.. list-table::
    :class: figure-table
    :widths: 50 50

    * - .. figure:: ../../../workflow/rules/structure_learning_algorithms/causal_automata/images/tprfpr_pattern_p20.png
              :width: 320
              :alt: FP/P vs. TP/P, 20 variables
              :name: catpr20

              FP/P vs. TP/P, 20 variables.
      - .. figure:: ../../../workflow/rules/structure_learning_algorithms/causal_automata/images/tprfpr_pattern_p80.png
              :width: 320
              :alt: FP/P vs. TP/P, 80 variables
              :name: catpr80

              FP/P vs. TP/P, 80 variables.

.. rubric:: Comparison with GPU gCastle methods

Config file: ``workflow/rules/structure_learning_algorithms/causal_automata/causal_automata_vs_gcastle_gpu.json``
(``causal-automata`` vs `GOLEM <https://arxiv.org/abs/2006.10201>`__, nonlinear
`NOTEARS-MLP <https://arxiv.org/abs/1909.13189>`__,
`MCSL <https://arxiv.org/abs/1910.08527>`__, and
`GraNDAG <https://arxiv.org/abs/1906.02226>`__ on GPU; same grid as above).

Command:

.. code:: bash

    snakemake --cores 1 --resources gpu=1 --use-singularity \
      --singularity-args="--nv" \
      --configfile workflow/rules/structure_learning_algorithms/causal_automata/causal_automata_vs_gcastle_gpu.json

:numref:`cagputime20`, :numref:`cagpuf120` and :numref:`cagputpr20` show timings,
pattern F1, and `TPR <https://en.wikipedia.org/wiki/Sensitivity_and_specificity>`__
vs. `FPR <https://en.wikipedia.org/wiki/False_positive_rate>`__ for the GPU suite
on 20-variable graphs. :numref:`cagputime80`, :numref:`cagpuf180` and
:numref:`cagputpr80` show the same for 80-variable graphs.

Same-device NVIDIA A10 run under Apptainer ``--nv``. Mean wall time was about
**619×** lower than GPU NOTEARS-MLP (≈0.85 s vs ≈525 s; pattern F1 ≈0.75 vs ≈0.57)
and about **417×** lower than GPU GOLEM (F1 ≈0.75 vs ≈0.46). Reported times
exclude JAX warmup. GraNDAG/MCSL are mainly speed context on this linear
Gaussian `SEM <https://en.wikipedia.org/wiki/Structural_equation_modeling>`__.

.. list-table::
    :class: figure-table
    :widths: 50 50

    * - .. figure:: ../../../workflow/rules/structure_learning_algorithms/causal_automata/images/gpu_time_p20.png
              :width: 320
              :alt: GPU suite timings, 20 variables
              :name: cagputime20

              GPU suite timings, 20 variables (log scale).
      - .. figure:: ../../../workflow/rules/structure_learning_algorithms/causal_automata/images/gpu_time_p80.png
              :width: 320
              :alt: GPU suite timings, 80 variables
              :name: cagputime80

              GPU suite timings, 80 variables (log scale).

.. list-table::
    :class: figure-table
    :widths: 50 50

    * - .. figure:: ../../../workflow/rules/structure_learning_algorithms/causal_automata/images/gpu_f1_pattern_p20.png
              :width: 320
              :alt: GPU suite F1, 20 variables
              :name: cagpuf120

              F1 (pattern), GPU suite, 20 variables.
      - .. figure:: ../../../workflow/rules/structure_learning_algorithms/causal_automata/images/gpu_f1_pattern_p80.png
              :width: 320
              :alt: GPU suite F1, 80 variables
              :name: cagpuf180

              F1 (pattern), GPU suite, 80 variables.

.. list-table::
    :class: figure-table
    :widths: 50 50

    * - .. figure:: ../../../workflow/rules/structure_learning_algorithms/causal_automata/images/gpu_tprfpr_pattern_p20.png
              :width: 320
              :alt: GPU suite TPR vs FPR, 20 variables
              :name: cagputpr20

              TPR vs FPR (pattern), GPU suite, 20 variables.
      - .. figure:: ../../../workflow/rules/structure_learning_algorithms/causal_automata/images/gpu_tprfpr_pattern_p80.png
              :width: 320
              :alt: GPU suite TPR vs FPR, 80 variables
              :name: cagputpr80

              TPR vs FPR (pattern), GPU suite, 80 variables.


.. rubric:: Some fields described 
* ``alpha`` Two-sided significance for Fisher z calibration when death, birth, and skeleton thresholds are null (default 0.01). 
* ``fuzzy`` Keep continuous edge weights during ticks; binarize only at the end. 
* ``k`` Conditioning-set size for death/birth partial correlations. null uses the package default from the sample size. 
* ``learning_rate`` Elevation learning rate. 
* ``multihop`` Enable 2-hop gravity pulls. 
* ``skeleton_threshold`` Absolute correlation threshold for the initial undirected skeleton. null uses the package default aligned with the calibrated birth threshold. 
* ``threshold_birth`` Partial-correlation threshold for edge birth. null = 1.2 times the calibrated death threshold. 
* ``threshold_death`` Partial-correlation threshold for edge death. null = Fisher z from sample size and alpha. 
* ``ticks`` Number of synchronous cellular automaton ticks. 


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
