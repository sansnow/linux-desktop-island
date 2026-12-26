# Working on Pico Island

* Start with a scoped search and the affected component. Use short log excerpts and Qt item grabs of the affected widget. Reserve full desktop screenshots for compositor or placement issues.
* For Python changes run `python3 -B -m unittest discover -s tests`. For telemetry cache behavior alone use `python3 -B tests/test_monitor_perf.py`. Both work without displaying a window.
* Run `tests/smoke.sh` in Plasma Wayland for integrated QML changes. It uses a temporary home and synthetic clipboard. Avoid running other window probes at the same time. Investigate the first failing step before repeating the suite.
* For sampler benchmarks include child CPU time, separate first discovery from recurring samples and allow the four-second discovery interval to elapse. Compare like views on the same hardware. Report traced allocations separately from process RSS.
