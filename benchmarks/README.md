# Benchmarks

These benchmarks compare Barley and Barley with cache to:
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
                    alba    90.000 i/100ms
alba_with_transformation    63.000 i/100ms
             alba_inline     2.000 i/100ms
                     ams     5.000 i/100ms
                  barley    96.000 i/100ms
            barley_cache    98.000 i/100ms
             blueprinter    65.000 i/100ms
            grape_entity    20.000 i/100ms
          oj_serializers   178.000 i/100ms
                   panko   231.000 i/100ms
                   rails    33.000 i/100ms
           representable    17.000 i/100ms
           turbostreamer   100.000 i/100ms
Calculating -------------------------------------
                    alba      1.014k (± 8.5%) i/s  (986.03 μs/i) -      5.130k in   5.058315s
alba_with_transformation    698.945 (± 7.4%) i/s    (1.43 ms/i) -      3.528k in   5.047610s
             alba_inline     13.903 (±14.4%) i/s   (71.92 ms/i) -     72.000 in   5.178567s
                     ams     51.164 (± 7.8%) i/s   (19.55 ms/i) -    260.000 in   5.081731s
                  barley    939.042 (± 7.7%) i/s    (1.06 ms/i) -      4.704k in   5.009361s
            barley_cache      1.013k (± 8.1%) i/s  (986.68 μs/i) -      5.096k in   5.028122s
             blueprinter    669.783 (± 7.5%) i/s    (1.49 ms/i) -      3.380k in   5.046409s
            grape_entity    198.578 (± 8.1%) i/s    (5.04 ms/i) -      1.000k in   5.035795s
          oj_serializers      1.677k (± 8.0%) i/s  (596.41 μs/i) -      8.544k in   5.095731s
                   panko      2.127k (± 7.9%) i/s  (470.12 μs/i) -     10.857k in   5.104109s
                   rails    310.014 (± 9.4%) i/s    (3.23 ms/i) -      1.551k in   5.003001s
           representable    155.079 (±10.3%) i/s    (6.45 ms/i) -    782.000 in   5.042598s
           turbostreamer    870.327 (± 8.8%) i/s    (1.15 ms/i) -      4.400k in   5.055570s

Comparison:
                   panko:     2127.1 i/s
          oj_serializers:     1676.7 i/s - 1.27x  slower
                    alba:     1014.2 i/s - 2.10x  slower
            barley_cache:     1013.5 i/s - 2.10x  slower
                  barley:      939.0 i/s - 2.27x  slower
           turbostreamer:      870.3 i/s - 2.44x  slower
alba_with_transformation:      698.9 i/s - 3.04x  slower
             blueprinter:      669.8 i/s - 3.18x  slower
                   rails:      310.0 i/s - 6.86x  slower
            grape_entity:      198.6 i/s - 10.71x  slower
           representable:      155.1 i/s - 13.72x  slower
                     ams:       51.2 i/s - 41.57x  slower
             alba_inline:       13.9 i/s - 152.99x  slower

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
              barley   633.641k memsize (     0.000  retained)
                         5.603k objects (     0.000  retained)
                         2.000  strings (     0.000  retained)
        barley_cache   809.641k memsize (     0.000  retained)
                         7.003k objects (     0.000  retained)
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
              barley:     633641 allocated - 2.68x more
       turbostreamer:     641800 allocated - 2.71x more
alba_with_transformation:     657901 allocated - 2.78x more
                alba:     657961 allocated - 2.78x more
        barley_cache:     809641 allocated - 3.42x more
         alba_inline:    2676881 allocated - 11.30x more
               rails:    2734177 allocated - 11.54x more
        grape_entity:    4309777 allocated - 18.20x more
                 ams:    4715841 allocated - 19.91x more
       representable:    4975281 allocated - 21.01x more
Gem versions:
active_model_serializers: 0.10.16
alba: 4.0.3
barley: 0.9.0
blueprinter: 1.3.0
grape-entity: 1.1.0
oj_serializers: 3.0.2
panko_serializer: 1.1.0
representable: 3.4.0
turbostreamer: 2.0.1
```

### Single resource - Ruby 3.4.4, YJIT enabled

```shell
bundle exec ruby single_resource.rb
```

```shell
ruby 3.4.4 (2025-05-14 revision a38531fd3f) +YJIT +PRISM [arm64-darwin23]
Warming up --------------------------------------
                alba     4.977k i/100ms
         alba_inline   198.000 i/100ms
                 ams     3.332k i/100ms
              barley     4.895k i/100ms
        barley_cache    21.592k i/100ms
         blueprinter     4.723k i/100ms
        grape_entity     3.302k i/100ms
            jbuilder     4.657k i/100ms
      oj_serializers     5.593k i/100ms
               panko     4.990k i/100ms
               rails    27.208k i/100ms
       representable     3.453k i/100ms
       turbostreamer     4.885k i/100ms
Calculating -------------------------------------
                alba     47.630k (± 7.7%) i/s   (21.00 μs/i) -    238.896k in   5.015656s
         alba_inline    827.379 (±17.5%) i/s    (1.21 ms/i) -      4.158k in   5.025508s
                 ams     33.594k (± 8.8%) i/s   (29.77 μs/i) -    169.932k in   5.058367s
              barley     49.504k (± 8.0%) i/s   (20.20 μs/i) -    249.645k in   5.042952s
        barley_cache    210.959k (± 7.8%) i/s    (4.74 μs/i) -      1.058M in   5.015240s
         blueprinter     44.515k (± 8.4%) i/s   (22.46 μs/i) -    226.704k in   5.092804s
        grape_entity     33.524k (± 7.5%) i/s   (29.83 μs/i) -    168.402k in   5.023269s
            jbuilder     44.374k (± 7.9%) i/s   (22.54 μs/i) -    223.536k in   5.037551s
      oj_serializers     52.628k (± 8.0%) i/s   (19.00 μs/i) -    268.464k in   5.101165s
               panko     53.255k (± 8.0%) i/s   (18.78 μs/i) -    269.460k in   5.059781s
               rails    287.863k (± 8.1%) i/s    (3.47 μs/i) -      1.442M in   5.009403s
       representable     35.294k (± 7.3%) i/s   (28.33 μs/i) -    179.556k in   5.087385s
       turbostreamer     44.855k (± 8.5%) i/s   (22.29 μs/i) -    224.710k in   5.009736s

Comparison:
         rails:   287863.4 i/s
  barley_cache:   210958.6 i/s - 1.36x  slower
         panko:    53255.3 i/s - 5.41x  slower
oj_serializers:    52628.0 i/s - 5.47x  slower
        barley:    49503.7 i/s - 5.81x  slower
          alba:    47630.1 i/s - 6.04x  slower
 turbostreamer:    44854.7 i/s - 6.42x  slower
   blueprinter:    44514.6 i/s - 6.47x  slower
      jbuilder:    44373.9 i/s - 6.49x  slower
 representable:    35294.4 i/s - 8.16x  slower
           ams:    33594.2 i/s - 8.57x  slower
  grape_entity:    33524.4 i/s - 8.59x  slower
   alba_inline:      827.4 i/s - 347.92x  slower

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
              barley     9.440k memsize (   560.000  retained)
                       133.000  objects (     7.000  retained)
                         6.000  strings (     0.000  retained)
        barley_cache     3.320k memsize (     0.000  retained)
                        36.000  objects (     0.000  retained)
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
               rails:       3240 allocated
        barley_cache:       3320 allocated - 1.02x more
               panko:       8440 allocated - 2.60x more
      oj_serializers:       9040 allocated - 2.79x more
              barley:       9440 allocated - 2.91x more
                alba:      10000 allocated - 3.09x more
         blueprinter:      10000 allocated - 3.09x more
       turbostreamer:      10248 allocated - 3.16x more
            jbuilder:      11120 allocated - 3.43x more
       representable:      14328 allocated - 4.42x more
        grape_entity:      15240 allocated - 4.70x more
                 ams:      15856 allocated - 4.89x more
         alba_inline:      30664 allocated - 9.46x more
```

## Checking Barley for regressions

The scripts above compare Barley to other serializers and need many gems. To check that a change did not slow Barley down, or allocate more, run from the repository root, with no extra gem:

```shell
bundle exec ruby benchmarks/regression.rb          # the working copy only
bundle exec ruby benchmarks/regression.rb main     # the working copy against the `lib` of a git revision (`main`, a SHA, a tag)
```
