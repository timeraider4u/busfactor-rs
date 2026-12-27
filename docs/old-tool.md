# The old busfactor tool

busfactor-rs replaces the [Bus Factor Analyzer](https://github.com/SOM-Research/busfactor)
of SOM Research: a Python 2.7 GUI that reads a repository's history from a
MySQL database, which [Gitana](https://github.com/valeriocos/Gitana) fills
from git, and writes the JSON files and an HTML report that busfactor-rs still
writes. To compare the two, this repository ran the old tool in podman (clone,
Gitana import into MySQL, the GUI over X11) and used its output as the
[parity baselines](./contributing.md#parity-baselines). That setup and its
how-to, without the Rust code, are on the
[`legacy`](https://github.com/timeraider4u/busfactor-rs/tree/legacy) branch
and tag.

The old GUI: select the `repo_data.json` that Gitana exported, set the
primary developer knowledge (`1/D` by default), the secondary developer
knowledge proportion, the detail level and the metric, then click `Execute`:

![Old busfactor GUI](./old-busfactor-gui.png)

The report it then opens in the browser: a summary of the developers and file
extensions, the bus factor, the relevance of each developer, and the branches,
tags and directories below:

![Old busfactor report](./old-report.png)

## Old sources
Checked out next to the code for reference (git-ignored, clone them
yourself):

| Directory | Repository | Used for |
| --- | --- | --- |
| `busfactor/` | https://github.com/SOM-Research/busfactor | the metric (`bus_factor_metric.py`), GUI and viewer |
| `Gitana/` | https://github.com/valeriocos/Gitana | git import into MySQL and the `repo_data.json` export |
| `busfactor_demo/` | https://github.com/atlanmod/busfactor_demo | older demo with evaluation results |

What the old tool really does, quirks included, is in the
[migration plan](./migration-plan.md#what-the-old-tool-really-does);
[fixed mode](./fixed-mode.md) corrects those quirks.
