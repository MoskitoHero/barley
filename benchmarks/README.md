# Benchmarks

These benchmarks compare Barley, Barley with cache and, on the collection, Barley with `many ... cache: true` on the comments (`barley_cache_many`) to:
- Alba
- AMS
- Blueprinter
- Grape::Entity
- Oj::Serializer (oj_serializers)
- Panko
- Rails
- Representable
- Turbostreamer

They run against:
- a collection of objects to serialize
- a single result

With these options:
- YJIT on/off (`NO_YJIT=1`)
- OJ Rails optimization on/off (`NO_OJ_OPTIMIZE_RAILS=1`)

## Results

Only the default configuration is shown. Set `NO_YJIT=1` and/or `NO_OJ_OPTIMIZE_RAILS=1` to run the other combinations.

### Collection - Ruby 3.4.4, YJIT enabled

```shell
bundle exec ruby collection.rb
```

```shell
ruby 3.4.4 (2025-05-14 revision a38531fd3f) +YJIT +PRISM [arm64-darwin23]
Warming up --------------------------------------
                    alba    97.000 i/100ms
alba_with_transformation    70.000 i/100ms
             alba_inline     2.000 i/100ms
                     ams     4.000 i/100ms
                  barley   140.000 i/100ms
            barley_cache   106.000 i/100ms
       barley_cache_many    18.000 i/100ms
             blueprinter    63.000 i/100ms
            grape_entity    19.000 i/100ms
          oj_serializers   177.000 i/100ms
                   panko   232.000 i/100ms
                   rails    34.000 i/100ms
           representable    15.000 i/100ms
           turbostreamer    99.000 i/100ms
Calculating -------------------------------------
                    alba      1.018k (± 7.5%) i/s  (982.76 μs/i) -      5.141k in   5.052383s
alba_with_transformation    687.977 (± 7.7%) i/s    (1.45 ms/i) -      3.500k in   5.087379s
             alba_inline     13.857 (±14.4%) i/s   (72.17 ms/i) -     70.000 in   5.051752s
                     ams     51.858 (± 7.7%) i/s   (19.28 ms/i) -    260.000 in   5.013668s
                  barley      1.302k (±10.7%) i/s  (768.26 μs/i) -      6.580k in   5.055164s
            barley_cache      1.037k (± 7.0%) i/s  (964.30 μs/i) -      5.194k in   5.008551s
       barley_cache_many    179.475 (± 8.4%) i/s    (5.57 ms/i) -    900.000 in   5.014636s
             blueprinter    665.312 (± 6.8%) i/s    (1.50 ms/i) -      3.339k in   5.018698s
            grape_entity    197.517 (± 8.6%) i/s    (5.06 ms/i) -      1.007k in   5.098301s
          oj_serializers      1.712k (± 8.1%) i/s  (584.03 μs/i) -      8.673k in   5.065261s
                   panko      2.191k (± 8.0%) i/s  (456.37 μs/i) -     11.136k in   5.082172s
                   rails    348.967 (± 8.6%) i/s    (2.87 ms/i) -      1.768k in   5.066385s
           representable    172.229 (± 7.0%) i/s    (5.81 ms/i) -    870.000 in   5.051402s
           turbostreamer    952.380 (± 7.9%) i/s    (1.05 ms/i) -      4.851k in   5.093556s

Comparison:
                   panko:     2191.2 i/s
          oj_serializers:     1712.3 i/s - 1.28x  slower
                  barley:     1301.6 i/s - 1.68x  slower
            barley_cache:     1037.0 i/s - 2.11x  slower
                    alba:     1017.5 i/s - 2.15x  slower
           turbostreamer:      952.4 i/s - 2.30x  slower
alba_with_transformation:      688.0 i/s - 3.18x  slower
             blueprinter:      665.3 i/s - 3.29x  slower
                   rails:      349.0 i/s - 6.28x  slower
            grape_entity:      197.5 i/s - 11.09x  slower
       barley_cache_many:      179.5 i/s - 12.21x  slower
           representable:      172.2 i/s - 12.72x  slower
                     ams:       51.9 i/s - 42.25x  slower
             alba_inline:       13.9 i/s - 158.13x  slower

Calculating -------------------------------------
                alba   657.961k memsize (     0.000  retained)
                         5.404k objects (     0.000  retained)
                         2.000  strings (     0.000  retained)
alba_with_transformation
                       657.901k memsize (     0.000  retained)
                         5.405k objects (     0.000  retained)
                         3.000  strings (     0.000  retained)
         alba_inline     2.677M memsize (     0.000  retained)
                        18.004k objects (     0.000  retained)
                        34.000  strings (     0.000  retained)
                 ams     4.716M memsize (     0.000  retained)
                        53.239k objects (     0.000  retained)
                         8.000  strings (     0.000  retained)
              barley   761.641k memsize (     0.000  retained)
                         7.203k objects (     0.000  retained)
                         2.000  strings (     0.000  retained)
        barley_cache   753.641k memsize (     0.000  retained)
                         6.503k objects (     0.000  retained)
                        50.000  strings (     0.000  retained)
   barley_cache_many     3.235M memsize (     0.000  retained)
                        35.103k objects (     0.000  retained)
                        50.000  strings (     0.000  retained)
         blueprinter   626.281k memsize (     0.000  retained)
                         5.307k objects (     0.000  retained)
                         2.000  strings (     0.000  retained)
        grape_entity     4.310M memsize (     0.000  retained)
                        46.907k objects (     0.000  retained)
                         7.000  strings (     0.000  retained)
      oj_serializers   593.641k memsize (     0.000  retained)
                         5.103k objects (     0.000  retained)
                         2.000  strings (     0.000  retained)
               panko   236.858k memsize (     0.000  retained)
                         2.905k objects (     0.000  retained)
                         2.000  strings (     0.000  retained)
               rails     2.734M memsize (     0.000  retained)
                        28.210k objects (     0.000  retained)
                         6.000  strings (     0.000  retained)
       representable     4.975M memsize (     0.000  retained)
                        32.421k objects (     0.000  retained)
                         3.000  strings (     0.000  retained)
       turbostreamer   641.800k memsize (     0.000  retained)
                         9.740k objects (     0.000  retained)
                        31.000  strings (     0.000  retained)

Comparison:
               panko:     236858 allocated
      oj_serializers:     593641 allocated - 2.51x more
         blueprinter:     626281 allocated - 2.64x more
       turbostreamer:     641800 allocated - 2.71x more
alba_with_transformation:     657901 allocated - 2.78x more
                alba:     657961 allocated - 2.78x more
        barley_cache:     753641 allocated - 3.18x more
              barley:     761641 allocated - 3.22x more
         alba_inline:    2676881 allocated - 11.30x more
               rails:    2734177 allocated - 11.54x more
   barley_cache_many:    3235241 allocated - 13.66x more
        grape_entity:    4309777 allocated - 18.20x more
                 ams:    4715841 allocated - 19.91x more
       representable:    4975281 allocated - 21.01x more
Gem versions:
active_model_serializers: 0.10.16
alba: 4.0.3
barley: 0.10.0
blueprinter: 1.3.0
grape-entity: 1.1.0
oj_serializers: 3.0.2
panko_serializer: 1.1.0
representable: 3.4.0
turbostreamer: 2.0.1
```

Caching only pays off when serializing costs more than reading the cache store. Here the objects are tiny, so on the collection `barley_cache` and `barley_cache_many` are slower than plain `barley` (a `MemoryStore` read costs about 2 µs per entry).

### Single resource - Ruby 3.4.4, YJIT enabled

```shell
bundle exec ruby single_resource.rb
```

```shell
ruby 3.4.4 (2025-05-14 revision a38531fd3f) +YJIT +PRISM [arm64-darwin23]
Warming up --------------------------------------
                alba     4.941k i/100ms
         alba_inline   170.000 i/100ms
                 ams     3.451k i/100ms
              barley     5.583k i/100ms
        barley_cache    24.202k i/100ms
         blueprinter     4.761k i/100ms
        grape_entity     3.232k i/100ms
            jbuilder     4.625k i/100ms
      oj_serializers     5.555k i/100ms
               panko     5.476k i/100ms
               rails    28.417k i/100ms
       representable     3.415k i/100ms
       turbostreamer     4.772k i/100ms
Calculating -------------------------------------
                alba     47.436k (± 7.2%) i/s   (21.08 μs/i) -    242.109k in   5.103864s
         alba_inline    826.341 (±20.0%) i/s    (1.21 ms/i) -      4.250k in   5.143157s
                 ams     34.257k (± 7.5%) i/s   (29.19 μs/i) -    172.550k in   5.036946s
              barley     52.877k (± 6.8%) i/s   (18.91 μs/i) -    267.984k in   5.068081s
        barley_cache    235.663k (± 6.6%) i/s    (4.24 μs/i) -      1.186M in   5.032170s
         blueprinter     45.314k (± 6.8%) i/s   (22.07 μs/i) -    228.528k in   5.043253s
        grape_entity     34.616k (± 6.3%) i/s   (28.89 μs/i) -    174.528k in   5.041898s
            jbuilder     46.102k (± 5.7%) i/s   (21.69 μs/i) -    231.250k in   5.016011s
      oj_serializers     54.394k (± 6.9%) i/s   (18.38 μs/i) -    272.195k in   5.004181s
               panko     55.414k (± 7.3%) i/s   (18.05 μs/i) -    279.276k in   5.039783s
               rails    303.428k (± 7.0%) i/s    (3.30 μs/i) -      1.535M in   5.057271s
       representable     36.932k (± 7.4%) i/s   (27.08 μs/i) -    187.825k in   5.085690s
       turbostreamer     48.084k (± 8.2%) i/s   (20.80 μs/i) -    243.372k in   5.061385s

Comparison:
         rails:   303428.1 i/s
  barley_cache:   235663.3 i/s - 1.29x  slower
         panko:    55414.3 i/s - 5.48x  slower
oj_serializers:    54393.5 i/s - 5.58x  slower
        barley:    52876.8 i/s - 5.74x  slower
 turbostreamer:    48084.1 i/s - 6.31x  slower
          alba:    47436.4 i/s - 6.40x  slower
      jbuilder:    46102.4 i/s - 6.58x  slower
   blueprinter:    45313.6 i/s - 6.70x  slower
 representable:    36932.1 i/s - 8.22x  slower
  grape_entity:    34615.5 i/s - 8.77x  slower
           ams:    34256.9 i/s - 8.86x  slower
   alba_inline:      826.3 i/s - 367.19x  slower

Calculating -------------------------------------
                alba    10.000k memsize (   480.000  retained)
                       132.000  objects (     6.000  retained)
                         6.000  strings (     0.000  retained)
         alba_inline    30.664k memsize (   480.000  retained)
                       258.000  objects (     6.000  retained)
                        38.000  strings (     0.000  retained)
                 ams    15.856k memsize (   480.000  retained)
                       199.000  objects (     6.000  retained)
                         6.000  strings (     0.000  retained)
              barley     9.280k memsize (   480.000  retained)
                       131.000  objects (     6.000  retained)
                         6.000  strings (     0.000  retained)
        barley_cache     2.760k memsize (     0.000  retained)
                        31.000  objects (     0.000  retained)
                        16.000  strings (     0.000  retained)
         blueprinter    10.000k memsize (   480.000  retained)
                       134.000  objects (     6.000  retained)
                         6.000  strings (     0.000  retained)
        grape_entity    15.240k memsize (   480.000  retained)
                       199.000  objects (     6.000  retained)
                        10.000  strings (     0.000  retained)
            jbuilder    11.120k memsize (   480.000  retained)
                       143.000  objects (     6.000  retained)
                         6.000  strings (     0.000  retained)
      oj_serializers     9.040k memsize (   480.000  retained)
                       128.000  objects (     6.000  retained)
                         6.000  strings (     0.000  retained)
               panko     8.440k memsize (   480.000  retained)
                       124.000  objects (     6.000  retained)
                         6.000  strings (     0.000  retained)
               rails     3.240k memsize (     0.000  retained)
                        31.000  objects (     0.000  retained)
                         2.000  strings (     0.000  retained)
       representable    14.328k memsize (   480.000  retained)
                       163.000  objects (     6.000  retained)
                         6.000  strings (     0.000  retained)
       turbostreamer    10.248k memsize (   480.000  retained)
                       152.000  objects (     6.000  retained)
                        12.000  strings (     0.000  retained)

Comparison:
        barley_cache:       2760 allocated
               rails:       3240 allocated - 1.17x more
               panko:       8440 allocated - 3.06x more
      oj_serializers:       9040 allocated - 3.28x more
              barley:       9280 allocated - 3.36x more
                alba:      10000 allocated - 3.62x more
         blueprinter:      10000 allocated - 3.62x more
       turbostreamer:      10248 allocated - 3.71x more
            jbuilder:      11120 allocated - 4.03x more
       representable:      14328 allocated - 5.19x more
        grape_entity:      15240 allocated - 5.52x more
                 ams:      15856 allocated - 5.74x more
         alba_inline:      30664 allocated - 11.11x more
```

## Checking Barley for regressions

The scripts above compare Barley to other serializers and need many gems. To check that a change did not slow Barley down, or allocate more, run from the repository root, with no extra gem:

```shell
bundle exec ruby benchmarks/regression.rb          # the working copy only
bundle exec ruby benchmarks/regression.rb main     # the working copy against the `lib` of a git revision (`main`, a SHA, a tag)
```

It times three scenarios: `plain`, `cached` (`cache: true`) and `context` (`with_context`). Example, the working copy against `main` (Ruby 3.4.4, YJIT enabled), after caching the context `Struct` class:

```shell
                  us/call      allocations
plain       3.51 ->  3.49       48 ->   48  (-0.6% time)
cached      7.63 ->  7.85       69 ->   69  (+2.8% time)
context     6.62 ->  5.05       91 ->   71  (-23.8% time)
```
