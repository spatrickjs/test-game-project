# Mobile algorithm benchmark

## 100×100 results

The expanded default matrix completed all 24 scenarios with 2,400 timed turns,
24 fixture memory baselines, one startup baseline, and 720 workload PSS samples.
The 100×100 scenarios each planted 10,000 plots. One layout started with one
infectious plot near the center. The other started with 500 distributed infections.

| Algorithm | Initially infectious | Median (ms) | p95 (ms) | Peak workload PSS (MiB) |
|---|---:|---:|---:|---:|
| SPATIAL_SIR | 1 | 780.90 | 835.68 | 225.80 |
| SPATIAL_SEIR | 1 | 805.51 | 901.79 | 226.63 |
| STOCHASTIC_CA_SIR | 1 | 790.39 | 813.07 | 226.62 |
| SPATIAL_SIR | 500 | 789.52 | 834.68 | 226.59 |
| SPATIAL_SEIR | 500 | 786.77 | 814.97 | 224.94 |
| STOCHASTIC_CA_SIR | 500 | 840.16 | 867.33 | 226.63 |

Both Godot 4.7 release passes used the Android 17 x86_64 emulator
`Medium_Phone_API_37.0` with six CPU cores and 4,096 MiB RAM. The host ran the
Godot test suite during part of the timing pass. Memory collection restarted
after an interruption and completed in one pass. These are exploratory emulator
measurements. Peak PSS is the highest sample of the entire benchmark process
during each 30-second workload.

## TIMING run 70efb8c39079ce4f39ca474c22c9f580

Complete

Exploratory emulator measurements.


### SPATIAL_SIR 9×9, 81 planted, 1 initially infectious

Scenario ID: `f95711c0c6b8d015e3fc0e441fe1c79d6dcc246088bce72a1fa6f0b2d5fbd237`

- 100 turns, median 8222.5 µs, p95 10444 µs.

### SPATIAL_SEIR 9×9, 81 planted, 1 initially infectious

Scenario ID: `e0a92eb9ae17019c66e28f6c23ce9a46be095d1553d0b47c01739c0157e41bfa`

- 100 turns, median 7665 µs, p95 9744 µs.

### STOCHASTIC_CA_SIR 9×9, 81 planted, 1 initially infectious

Scenario ID: `b2e6ade1c22279ecbaed0c26bdccf4a86d234029ae0117831d2dc97fe5ba6685`

- 100 turns, median 10217 µs, p95 12021 µs.

### SPATIAL_SIR 9×9, 81 planted, 4 initially infectious

Scenario ID: `526d25feaf73d6285da6d82afbe47ce3f53f8c222daf5d28e5efe8ed06d8fb82`

- 100 turns, median 9582 µs, p95 13817 µs.

### SPATIAL_SEIR 9×9, 81 planted, 4 initially infectious

Scenario ID: `2edf3b7c4c9076348f1e75322532f2a29c1e8ef6e00ce679972eb175d9aa4111`

- 100 turns, median 9800.5 µs, p95 13007 µs.

### STOCHASTIC_CA_SIR 9×9, 81 planted, 4 initially infectious

Scenario ID: `68835d1308f5dbe36c2fccc36b2ae7c30c100d771434ab8c17c6e98e32a8c548`

- 100 turns, median 11823.5 µs, p95 19471 µs.

### SPATIAL_SIR 18×18, 324 planted, 1 initially infectious

Scenario ID: `0e24a7cba20e102eca8843968addee14338d30644dbbac1bf02baee5c43e1c99`

- 100 turns, median 36247.5 µs, p95 47240 µs.

### SPATIAL_SEIR 18×18, 324 planted, 1 initially infectious

Scenario ID: `23c8d25ce797952663b93c0cf4af476ef0e2af4e4d0e112c5180c74d7bdc3810`

- 100 turns, median 24614 µs, p95 27729 µs.

### STOCHASTIC_CA_SIR 18×18, 324 planted, 1 initially infectious

Scenario ID: `abf503ac40b8f88ed32842a45ded874b8e77c4375e013ce9b42fa1de588544fb`

- 100 turns, median 27947.5 µs, p95 33900 µs.

### SPATIAL_SIR 18×18, 324 planted, 16 initially infectious

Scenario ID: `df332fcc2419001b241d30c236afa720bce2f96824649987beb6e960947fddee`

- 100 turns, median 24981.5 µs, p95 29803 µs.

### SPATIAL_SEIR 18×18, 324 planted, 16 initially infectious

Scenario ID: `e1120378065c71f2c481b8c63e9a653044e84376adbea666a45fd83cfe47d0fd`

- 100 turns, median 24246.5 µs, p95 27218 µs.

### STOCHASTIC_CA_SIR 18×18, 324 planted, 16 initially infectious

Scenario ID: `2d23dc492e1c0cd2a84d3f463058429e69b1b7e971269bfd8d43c369ef186433`

- 100 turns, median 26555 µs, p95 33256 µs.

### SPATIAL_SIR 36×36, 1296 planted, 1 initially infectious

Scenario ID: `7467fb07781c04d29e109a086b00a42611342534ad15781dccbd338fc97e3aac`

- 100 turns, median 103278 µs, p95 113358 µs.

### SPATIAL_SEIR 36×36, 1296 planted, 1 initially infectious

Scenario ID: `53bd040613f923ce24adac70cbb3e8370686178419e59238d54ceedbabfdc79b`

- 100 turns, median 101906 µs, p95 107889 µs.

### STOCHASTIC_CA_SIR 36×36, 1296 planted, 1 initially infectious

Scenario ID: `1dae693664e94fa3dca4201acbda0c70ee3434c2ef4b2ab8e0943a27f5fcddc4`

- 100 turns, median 105160 µs, p95 112876 µs.

### SPATIAL_SIR 36×36, 1296 planted, 65 initially infectious

Scenario ID: `c4b7557af4041408d44570aeaaeb2c9698f6df47327d569f5508d5976d1b8b44`

- 100 turns, median 103204 µs, p95 110996 µs.

### SPATIAL_SEIR 36×36, 1296 planted, 65 initially infectious

Scenario ID: `032c31b8beb01e41dd7b78620f68021240b9737df93d2b340790e40b64d8aae0`

- 100 turns, median 112696 µs, p95 152573 µs.

### STOCHASTIC_CA_SIR 36×36, 1296 planted, 65 initially infectious

Scenario ID: `4e3113c24c0f9d4f2207f1c2c50f707ff1d6b82f53ec87b146eed6f55b0181fc`

- 100 turns, median 105388 µs, p95 115162 µs.

### SPATIAL_SIR 100×100, 10000 planted, 1 initially infectious

Scenario ID: `67a3d47b580637b1e56a2466092800dee30ec382e32f70c120d69c43a5a9799e`

- 100 turns, median 780904 µs, p95 835684 µs.

### SPATIAL_SEIR 100×100, 10000 planted, 1 initially infectious

Scenario ID: `6c06029ba522a83e902ad0a912ad6184e84e2953ec408ba86e7e233f49e84f46`

- 100 turns, median 805510 µs, p95 901790 µs.

### STOCHASTIC_CA_SIR 100×100, 10000 planted, 1 initially infectious

Scenario ID: `29aceda0b1ba6369a01248580977a90c2e41ad71a2df7055848d549772624e5c`

- 100 turns, median 790386 µs, p95 813065 µs.

### SPATIAL_SIR 100×100, 10000 planted, 500 initially infectious

Scenario ID: `feb4a9edea476c17a49ce9a6348ce110046d0d603cd74d78e0d3b8781089504c`

- 100 turns, median 789519 µs, p95 834679 µs.

### SPATIAL_SEIR 100×100, 10000 planted, 500 initially infectious

Scenario ID: `9b1fb1f9ae5a6f2a12d6509f74cb6e5e1a2834d1c9c4435d69ad1c2c8ceff94b`

- 100 turns, median 786770 µs, p95 814968 µs.

### STOCHASTIC_CA_SIR 100×100, 10000 planted, 500 initially infectious

Scenario ID: `e3682436f71947848eb2ff9392e3791cdca48bb1967ec226ecad69abe62e8c9d`

- 100 turns, median 840160 µs, p95 867329 µs.

## MEMORY run f6be6e7673b5d2d8ab5f1656458ccc9c

Complete

Exploratory emulator measurements.

Startup baseline PSS: 167777 KiB.
Highest observed process PSS: 232072 KiB.
PSS includes Godot. Spikes between samples may be missed.

### SPATIAL_SIR 9×9, 81 planted, 1 initially infectious

Scenario ID: `f95711c0c6b8d015e3fc0e441fe1c79d6dcc246088bce72a1fa6f0b2d5fbd237`

- Fixture baseline PSS 160288 KiB.
- 30 workload samples, peak observed PSS 155451 KiB.
- Sample intervals averaged 1001 ms (range 967–1041 ms).

### SPATIAL_SEIR 9×9, 81 planted, 1 initially infectious

Scenario ID: `e0a92eb9ae17019c66e28f6c23ce9a46be095d1553d0b47c01739c0157e41bfa`

- Fixture baseline PSS 137407 KiB.
- 30 workload samples, peak observed PSS 137526 KiB.
- Sample intervals averaged 1001 ms (range 971–1046 ms).

### STOCHASTIC_CA_SIR 9×9, 81 planted, 1 initially infectious

Scenario ID: `b2e6ade1c22279ecbaed0c26bdccf4a86d234029ae0117831d2dc97fe5ba6685`

- Fixture baseline PSS 137501 KiB.
- 30 workload samples, peak observed PSS 137547 KiB.
- Sample intervals averaged 1001 ms (range 960–1044 ms).

### SPATIAL_SIR 9×9, 81 planted, 4 initially infectious

Scenario ID: `526d25feaf73d6285da6d82afbe47ce3f53f8c222daf5d28e5efe8ed06d8fb82`

- Fixture baseline PSS 137351 KiB.
- 30 workload samples, peak observed PSS 137551 KiB.
- Sample intervals averaged 1000 ms (range 955–1048 ms).

### SPATIAL_SEIR 9×9, 81 planted, 4 initially infectious

Scenario ID: `2edf3b7c4c9076348f1e75322532f2a29c1e8ef6e00ce679972eb175d9aa4111`

- Fixture baseline PSS 137551 KiB.
- 30 workload samples, peak observed PSS 137551 KiB.
- Sample intervals averaged 1000 ms (range 973–1034 ms).

### STOCHASTIC_CA_SIR 9×9, 81 planted, 4 initially infectious

Scenario ID: `68835d1308f5dbe36c2fccc36b2ae7c30c100d771434ab8c17c6e98e32a8c548`

- Fixture baseline PSS 137403 KiB.
- 30 workload samples, peak observed PSS 137555 KiB.
- Sample intervals averaged 1002 ms (range 963–1043 ms).

### SPATIAL_SIR 18×18, 324 planted, 1 initially infectious

Scenario ID: `0e24a7cba20e102eca8843968addee14338d30644dbbac1bf02baee5c43e1c99`

- Fixture baseline PSS 137579 KiB.
- 30 workload samples, peak observed PSS 139639 KiB.
- Sample intervals averaged 1001 ms (range 965–1039 ms).

### SPATIAL_SEIR 18×18, 324 planted, 1 initially infectious

Scenario ID: `23c8d25ce797952663b93c0cf4af476ef0e2af4e4d0e112c5180c74d7bdc3810`

- Fixture baseline PSS 138423 KiB.
- 30 workload samples, peak observed PSS 139659 KiB.
- Sample intervals averaged 1002 ms (range 950–1041 ms).

### STOCHASTIC_CA_SIR 18×18, 324 planted, 1 initially infectious

Scenario ID: `abf503ac40b8f88ed32842a45ded874b8e77c4375e013ce9b42fa1de588544fb`

- Fixture baseline PSS 139047 KiB.
- 30 workload samples, peak observed PSS 139659 KiB.
- Sample intervals averaged 1001 ms (range 972–1041 ms).

### SPATIAL_SIR 18×18, 324 planted, 16 initially infectious

Scenario ID: `df332fcc2419001b241d30c236afa720bce2f96824649987beb6e960947fddee`

- Fixture baseline PSS 139627 KiB.
- 30 workload samples, peak observed PSS 139663 KiB.
- Sample intervals averaged 1000 ms (range 970–1038 ms).

### SPATIAL_SEIR 18×18, 324 planted, 16 initially infectious

Scenario ID: `e1120378065c71f2c481b8c63e9a653044e84376adbea666a45fd83cfe47d0fd`

- Fixture baseline PSS 138687 KiB.
- 30 workload samples, peak observed PSS 139643 KiB.
- Sample intervals averaged 1001 ms (range 973–1044 ms).

### STOCHASTIC_CA_SIR 18×18, 324 planted, 16 initially infectious

Scenario ID: `2d23dc492e1c0cd2a84d3f463058429e69b1b7e971269bfd8d43c369ef186433`

- Fixture baseline PSS 139595 KiB.
- 30 workload samples, peak observed PSS 139645 KiB.
- Sample intervals averaged 1000 ms (range 965–1037 ms).

### SPATIAL_SIR 36×36, 1296 planted, 1 initially infectious

Scenario ID: `7467fb07781c04d29e109a086b00a42611342534ad15781dccbd338fc97e3aac`

- Fixture baseline PSS 139869 KiB.
- 30 workload samples, peak observed PSS 148217 KiB.
- Sample intervals averaged 1001 ms (range 954–1045 ms).

### SPATIAL_SEIR 36×36, 1296 planted, 1 initially infectious

Scenario ID: `53bd040613f923ce24adac70cbb3e8370686178419e59238d54ceedbabfdc79b`

- Fixture baseline PSS 141389 KiB.
- 30 workload samples, peak observed PSS 148245 KiB.
- Sample intervals averaged 1002 ms (range 958–1039 ms).

### STOCHASTIC_CA_SIR 36×36, 1296 planted, 1 initially infectious

Scenario ID: `1dae693664e94fa3dca4201acbda0c70ee3434c2ef4b2ab8e0943a27f5fcddc4`

- Fixture baseline PSS 141497 KiB.
- 30 workload samples, peak observed PSS 148197 KiB.
- Sample intervals averaged 1000 ms (range 979–1044 ms).

### SPATIAL_SIR 36×36, 1296 planted, 65 initially infectious

Scenario ID: `c4b7557af4041408d44570aeaaeb2c9698f6df47327d569f5508d5976d1b8b44`

- Fixture baseline PSS 141581 KiB.
- 30 workload samples, peak observed PSS 148329 KiB.
- Sample intervals averaged 1001 ms (range 976–1041 ms).

### SPATIAL_SEIR 36×36, 1296 planted, 65 initially infectious

Scenario ID: `032c31b8beb01e41dd7b78620f68021240b9737df93d2b340790e40b64d8aae0`

- Fixture baseline PSS 141712 KiB.
- 30 workload samples, peak observed PSS 148336 KiB.
- Sample intervals averaged 1001 ms (range 980–1036 ms).

### STOCHASTIC_CA_SIR 36×36, 1296 planted, 65 initially infectious

Scenario ID: `4e3113c24c0f9d4f2207f1c2c50f707ff1d6b82f53ec87b146eed6f55b0181fc`

- Fixture baseline PSS 141888 KiB.
- 30 workload samples, peak observed PSS 148336 KiB.
- Sample intervals averaged 1001 ms (range 974–1040 ms).

### SPATIAL_SIR 100×100, 10000 planted, 1 initially infectious

Scenario ID: `67a3d47b580637b1e56a2466092800dee30ec382e32f70c120d69c43a5a9799e`

- Fixture baseline PSS 161204 KiB.
- 30 workload samples, peak observed PSS 231220 KiB.
- Sample intervals averaged 1001 ms (range 962–1026 ms).

### SPATIAL_SEIR 100×100, 10000 planted, 1 initially infectious

Scenario ID: `6c06029ba522a83e902ad0a912ad6184e84e2953ec408ba86e7e233f49e84f46`

- Fixture baseline PSS 167428 KiB.
- 30 workload samples, peak observed PSS 232072 KiB.
- Sample intervals averaged 1002 ms (range 958–1025 ms).

### STOCHASTIC_CA_SIR 100×100, 10000 planted, 1 initially infectious

Scenario ID: `29aceda0b1ba6369a01248580977a90c2e41ad71a2df7055848d549772624e5c`

- Fixture baseline PSS 166938 KiB.
- 30 workload samples, peak observed PSS 232062 KiB.
- Sample intervals averaged 1001 ms (range 959–1023 ms).

### SPATIAL_SIR 100×100, 10000 planted, 500 initially infectious

Scenario ID: `feb4a9edea476c17a49ce9a6348ce110046d0d603cd74d78e0d3b8781089504c`

- Fixture baseline PSS 166798 KiB.
- 30 workload samples, peak observed PSS 232026 KiB.
- Sample intervals averaged 1001 ms (range 960–1018 ms).

### SPATIAL_SEIR 100×100, 10000 planted, 500 initially infectious

Scenario ID: `9b1fb1f9ae5a6f2a12d6509f74cb6e5e1a2834d1c9c4435d69ad1c2c8ceff94b`

- Fixture baseline PSS 167138 KiB.
- 30 workload samples, peak observed PSS 230334 KiB.
- Sample intervals averaged 1001 ms (range 959–1025 ms).

### STOCHASTIC_CA_SIR 100×100, 10000 planted, 500 initially infectious

Scenario ID: `e3682436f71947848eb2ff9392e3791cdca48bb1967ec226ecad69abe62e8c9d`

- Fixture baseline PSS 167670 KiB.
- 30 workload samples, peak observed PSS 232066 KiB.
- Sample intervals averaged 1001 ms (range 961–1026 ms).

