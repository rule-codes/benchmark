# benchmark

Use this package to measure a workload with any instrument you can start and stop, and to reason about the results without committing to a storage format or a clock.

Class: atom.

Licence: AGPL 3.0 only, or the [commercial licence](https://rule.codes/licence), from €2,000 a year.

## Install

- `.package(url: "https://github.com/rule-codes/benchmark", branch: "main")`
- `.product(name: "Benchmark", package: "benchmark")`
- `.product(name: "Benchmark Clock", package: "benchmark")`, which needs `traits: ["Clock"]` on the `.package` line
- `.product(name: "Benchmark Suite", package: "benchmark")`, which needs `traits: ["Suite"]` on the `.package` line

Module `Benchmark` here has the same name as the one of google/swift-benchmark; to use both, write:

`.product(name: "Benchmark", package: "swift-benchmark", moduleAliases: ["Benchmark": "GoogleBenchmark"])`

Module `Tagged` here has the same name as the one of pointfreeco/swift-tagged; to use both, write:

`.product(name: "Tagged", package: "swift-tagged", moduleAliases: ["Tagged": "PointFreeTagged"])`

## Products

- `Benchmark` (library)
- `Benchmark Clock` (library)
- `Benchmark Suite` (library)

## Traits

- `Clock`
- `Suite`

## Platforms

- macOS 27
- iOS 27
- tvOS 27
- watchOS 27
- visionOS 27

## Interface

### Benchmark

- `Benchmark` (enum)
- `Benchmark.Baseline` (struct)
- `Benchmark.Batch` (enum)
- `Benchmark.Bound` (struct)
- `Benchmark.Bound.Limit` (enum)
- `Benchmark.Bound.Outcome` (struct)
- `Benchmark.Comparison` (enum)
- `Benchmark.Complexity` (enum)
- `Benchmark.Complexity.Class` (enum)
- `Benchmark.Complexity.Evidence` (struct)
- `Benchmark.Complexity.Evidence.Candidate` (struct)
- `Benchmark.Complexity.Exponent` (struct)
- `Benchmark.Complexity.Point` (struct)
- `Benchmark.Evaluation` (struct)
- `Benchmark.Execution` (enum)
- `Benchmark.Execution.Failure` (enum)
- `Benchmark.Failure` (enum)
- `Benchmark.History` (struct)
- `Benchmark.History.Entry` (struct)
- `Benchmark.Iteration` (struct)
- `Benchmark.Iteration.Phase` (enum)
- `Benchmark.Measurement` (struct)
- `Benchmark.Plan` (struct)
- `Benchmark.Plan.Bounded` (struct)
- `Benchmark.Plan.Error` (enum)
- `Benchmark.Probe` (struct)
- `Benchmark.Receipt` (struct)
- `Benchmark.Trend` (struct)
- `Benchmark.Trend.Direction` (enum)
- `Benchmark.Trend.Regression` (enum)
- `Benchmark.Workload` (struct)

### Benchmark_Clock

- `Benchmark.Clock` (enum)
- `Benchmark.Clock.Calibration` (struct)
- `Benchmark.Clock.Condition` (enum)
- `Benchmark.Clock.Observation` (struct)
- `Benchmark.Clock.Resolution` (struct)

### Benchmark_Suite

- `Benchmark.Callgrind` (enum)
- `Benchmark.Suite` (struct)
- `Benchmark.Suite.Counter` (enum)
- `Benchmark.Suite.Growth` (struct)
- `Benchmark.Suite.Growth.Amounts` (struct)
- `Benchmark.Suite.Marker` (enum)
- `Benchmark.Suite.Outcome` (struct)
- `Benchmark.Suite.Outline` (enum)
- `Benchmark.Suite.Package` (enum)
- `Benchmark.Suite.Package.Dependency` (struct)
- `Benchmark.Suite.Package.Library` (struct)
- `Benchmark.Suite.Platform` (enum)
- `Benchmark.Suite.Records` (struct)
