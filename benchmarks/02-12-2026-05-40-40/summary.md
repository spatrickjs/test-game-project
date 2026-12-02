# Mobile algorithm benchmark

## Peak observed workload PSS by algorithm

Each cell shows the highest sampled process PSS across the two infection layouts for that grid size. Values include Godot and reflect scenarios run sequentially in the same Android process.

| Algorithm | 9×9 (MiB) | 18×18 (MiB) | 36×36 (MiB) |
|---|---:|---:|---:|
| SPATIAL_SIR | 152.44 | 154.48 | 162.97 |
| SPATIAL_SEIR | 152.42 | 154.48 | 162.98 |
| STOCHASTIC_CA_SIR | 152.44 | 154.48 | 163.01 |

The memory pass collected 540 workload samples and 18 fixture baselines. Startup PSS was 165.74 MiB.

The emulator ran with 6 CPU cores and 4096 MiB of RAM. The timing metadata was corrected to record those runtime values.

## TIMING run 7585789ad9586a0df5111a95a9dbc164

Complete

Exploratory emulator measurements.


### SPATIAL_SIR 9×9, 81 planted, 1 initially infectious

Scenario ID: `f95711c0c6b8d015e3fc0e441fe1c79d6dcc246088bce72a1fa6f0b2d5fbd237`

- 100 turns, median 6359.5 µs, p95 7248 µs.

### SPATIAL_SEIR 9×9, 81 planted, 1 initially infectious

Scenario ID: `e0a92eb9ae17019c66e28f6c23ce9a46be095d1553d0b47c01739c0157e41bfa`

- 100 turns, median 6380 µs, p95 7315 µs.

### STOCHASTIC_CA_SIR 9×9, 81 planted, 1 initially infectious

Scenario ID: `b2e6ade1c22279ecbaed0c26bdccf4a86d234029ae0117831d2dc97fe5ba6685`

- 100 turns, median 6886 µs, p95 7665 µs.

### SPATIAL_SIR 9×9, 81 planted, 4 initially infectious

Scenario ID: `526d25feaf73d6285da6d82afbe47ce3f53f8c222daf5d28e5efe8ed06d8fb82`

- 100 turns, median 6548.5 µs, p95 7356 µs.

### SPATIAL_SEIR 9×9, 81 planted, 4 initially infectious

Scenario ID: `2edf3b7c4c9076348f1e75322532f2a29c1e8ef6e00ce679972eb175d9aa4111`

- 100 turns, median 6594.5 µs, p95 7437 µs.

### STOCHASTIC_CA_SIR 9×9, 81 planted, 4 initially infectious

Scenario ID: `68835d1308f5dbe36c2fccc36b2ae7c30c100d771434ab8c17c6e98e32a8c548`

- 100 turns, median 6849.5 µs, p95 7967 µs.

### SPATIAL_SIR 18×18, 324 planted, 1 initially infectious

Scenario ID: `0e24a7cba20e102eca8843968addee14338d30644dbbac1bf02baee5c43e1c99`

- 100 turns, median 24161 µs, p95 27377 µs.

### SPATIAL_SEIR 18×18, 324 planted, 1 initially infectious

Scenario ID: `23c8d25ce797952663b93c0cf4af476ef0e2af4e4d0e112c5180c74d7bdc3810`

- 100 turns, median 22569 µs, p95 23217 µs.

### STOCHASTIC_CA_SIR 18×18, 324 planted, 1 initially infectious

Scenario ID: `abf503ac40b8f88ed32842a45ded874b8e77c4375e013ce9b42fa1de588544fb`

- 100 turns, median 23342 µs, p95 24043 µs.

### SPATIAL_SIR 18×18, 324 planted, 16 initially infectious

Scenario ID: `df332fcc2419001b241d30c236afa720bce2f96824649987beb6e960947fddee`

- 100 turns, median 23266 µs, p95 25349 µs.

### SPATIAL_SEIR 18×18, 324 planted, 16 initially infectious

Scenario ID: `e1120378065c71f2c481b8c63e9a653044e84376adbea666a45fd83cfe47d0fd`

- 100 turns, median 22780 µs, p95 23488 µs.

### STOCHASTIC_CA_SIR 18×18, 324 planted, 16 initially infectious

Scenario ID: `2d23dc492e1c0cd2a84d3f463058429e69b1b7e971269bfd8d43c369ef186433`

- 100 turns, median 23899 µs, p95 24733 µs.

### SPATIAL_SIR 36×36, 1296 planted, 1 initially infectious

Scenario ID: `7467fb07781c04d29e109a086b00a42611342534ad15781dccbd338fc97e3aac`

- 100 turns, median 94147 µs, p95 96561 µs.

### SPATIAL_SEIR 36×36, 1296 planted, 1 initially infectious

Scenario ID: `53bd040613f923ce24adac70cbb3e8370686178419e59238d54ceedbabfdc79b`

- 100 turns, median 93425 µs, p95 94613 µs.

### STOCHASTIC_CA_SIR 36×36, 1296 planted, 1 initially infectious

Scenario ID: `1dae693664e94fa3dca4201acbda0c70ee3434c2ef4b2ab8e0943a27f5fcddc4`

- 100 turns, median 96515.5 µs, p95 97964 µs.

### SPATIAL_SIR 36×36, 1296 planted, 65 initially infectious

Scenario ID: `c4b7557af4041408d44570aeaaeb2c9698f6df47327d569f5508d5976d1b8b44`

- 100 turns, median 95204.5 µs, p95 97369 µs.

### SPATIAL_SEIR 36×36, 1296 planted, 65 initially infectious

Scenario ID: `032c31b8beb01e41dd7b78620f68021240b9737df93d2b340790e40b64d8aae0`

- 100 turns, median 94972.5 µs, p95 96082 µs.

### STOCHASTIC_CA_SIR 36×36, 1296 planted, 65 initially infectious

Scenario ID: `4e3113c24c0f9d4f2207f1c2c50f707ff1d6b82f53ec87b146eed6f55b0181fc`

- 100 turns, median 99658.5 µs, p95 100610 µs.

## MEMORY run ab7deaafea47807325f017af8097f16c

Complete

Exploratory emulator measurements.

Startup baseline PSS: 169719 KiB.
Highest observed process PSS: 169719 KiB.
PSS includes Godot. Spikes between samples may be missed.

### SPATIAL_SIR 9×9, 81 planted, 1 initially infectious

Scenario ID: `f95711c0c6b8d015e3fc0e441fe1c79d6dcc246088bce72a1fa6f0b2d5fbd237`

- Fixture baseline PSS 162155 KiB.
- 30 workload samples, peak observed PSS 156103 KiB.
- Sample intervals averaged 1000 ms (range 966–1036 ms).

### SPATIAL_SEIR 9×9, 81 planted, 1 initially infectious

Scenario ID: `e0a92eb9ae17019c66e28f6c23ce9a46be095d1553d0b47c01739c0157e41bfa`

- Fixture baseline PSS 155770 KiB.
- 30 workload samples, peak observed PSS 156046 KiB.
- Sample intervals averaged 1001 ms (range 958–1048 ms).

### STOCHASTIC_CA_SIR 9×9, 81 planted, 1 initially infectious

Scenario ID: `b2e6ade1c22279ecbaed0c26bdccf4a86d234029ae0117831d2dc97fe5ba6685`

- Fixture baseline PSS 156050 KiB.
- 30 workload samples, peak observed PSS 156070 KiB.
- Sample intervals averaged 1000 ms (range 960–1021 ms).

### SPATIAL_SIR 9×9, 81 planted, 4 initially infectious

Scenario ID: `526d25feaf73d6285da6d82afbe47ce3f53f8c222daf5d28e5efe8ed06d8fb82`

- Fixture baseline PSS 155834 KiB.
- 30 workload samples, peak observed PSS 156078 KiB.
- Sample intervals averaged 1001 ms (range 952–1048 ms).

### SPATIAL_SEIR 9×9, 81 planted, 4 initially infectious

Scenario ID: `2edf3b7c4c9076348f1e75322532f2a29c1e8ef6e00ce679972eb175d9aa4111`

- Fixture baseline PSS 155814 KiB.
- 30 workload samples, peak observed PSS 156082 KiB.
- Sample intervals averaged 1000 ms (range 962–1027 ms).

### STOCHASTIC_CA_SIR 9×9, 81 planted, 4 initially infectious

Scenario ID: `68835d1308f5dbe36c2fccc36b2ae7c30c100d771434ab8c17c6e98e32a8c548`

- Fixture baseline PSS 156086 KiB.
- 30 workload samples, peak observed PSS 156096 KiB.
- Sample intervals averaged 1000 ms (range 958–1024 ms).

### SPATIAL_SIR 18×18, 324 planted, 1 initially infectious

Scenario ID: `0e24a7cba20e102eca8843968addee14338d30644dbbac1bf02baee5c43e1c99`

- Fixture baseline PSS 156132 KiB.
- 30 workload samples, peak observed PSS 158168 KiB.
- Sample intervals averaged 1001 ms (range 956–1027 ms).

### SPATIAL_SEIR 18×18, 324 planted, 1 initially infectious

Scenario ID: `23c8d25ce797952663b93c0cf4af476ef0e2af4e4d0e112c5180c74d7bdc3810`

- Fixture baseline PSS 158016 KiB.
- 30 workload samples, peak observed PSS 158188 KiB.
- Sample intervals averaged 1001 ms (range 958–1019 ms).

### STOCHASTIC_CA_SIR 18×18, 324 planted, 1 initially infectious

Scenario ID: `abf503ac40b8f88ed32842a45ded874b8e77c4375e013ce9b42fa1de588544fb`

- Fixture baseline PSS 157744 KiB.
- 30 workload samples, peak observed PSS 158192 KiB.
- Sample intervals averaged 1001 ms (range 954–1028 ms).

### SPATIAL_SIR 18×18, 324 planted, 16 initially infectious

Scenario ID: `df332fcc2419001b241d30c236afa720bce2f96824649987beb6e960947fddee`

- Fixture baseline PSS 157772 KiB.
- 30 workload samples, peak observed PSS 158192 KiB.
- Sample intervals averaged 1000 ms (range 956–1029 ms).

### SPATIAL_SEIR 18×18, 324 planted, 16 initially infectious

Scenario ID: `e1120378065c71f2c481b8c63e9a653044e84376adbea666a45fd83cfe47d0fd`

- Fixture baseline PSS 157756 KiB.
- 30 workload samples, peak observed PSS 158188 KiB.
- Sample intervals averaged 1000 ms (range 954–1024 ms).

### STOCHASTIC_CA_SIR 18×18, 324 planted, 16 initially infectious

Scenario ID: `2d23dc492e1c0cd2a84d3f463058429e69b1b7e971269bfd8d43c369ef186433`

- Fixture baseline PSS 157316 KiB.
- 30 workload samples, peak observed PSS 158190 KiB.
- Sample intervals averaged 1000 ms (range 954–1018 ms).

### SPATIAL_SIR 36×36, 1296 planted, 1 initially infectious

Scenario ID: `7467fb07781c04d29e109a086b00a42611342534ad15781dccbd338fc97e3aac`

- Fixture baseline PSS 158390 KiB.
- 30 workload samples, peak observed PSS 166810 KiB.
- Sample intervals averaged 1000 ms (range 970–1033 ms).

### SPATIAL_SEIR 36×36, 1296 planted, 1 initially infectious

Scenario ID: `53bd040613f923ce24adac70cbb3e8370686178419e59238d54ceedbabfdc79b`

- Fixture baseline PSS 159986 KiB.
- 30 workload samples, peak observed PSS 166878 KiB.
- Sample intervals averaged 1001 ms (range 967–1037 ms).

### STOCHASTIC_CA_SIR 36×36, 1296 planted, 1 initially infectious

Scenario ID: `1dae693664e94fa3dca4201acbda0c70ee3434c2ef4b2ab8e0943a27f5fcddc4`

- Fixture baseline PSS 160086 KiB.
- 30 workload samples, peak observed PSS 166878 KiB.
- Sample intervals averaged 1001 ms (range 969–1037 ms).

### SPATIAL_SIR 36×36, 1296 planted, 65 initially infectious

Scenario ID: `c4b7557af4041408d44570aeaaeb2c9698f6df47327d569f5508d5976d1b8b44`

- Fixture baseline PSS 160130 KiB.
- 30 workload samples, peak observed PSS 166882 KiB.
- Sample intervals averaged 1000 ms (range 970–1032 ms).

### SPATIAL_SEIR 36×36, 1296 planted, 65 initially infectious

Scenario ID: `032c31b8beb01e41dd7b78620f68021240b9737df93d2b340790e40b64d8aae0`

- Fixture baseline PSS 160163 KiB.
- 30 workload samples, peak observed PSS 166887 KiB.
- Sample intervals averaged 1000 ms (range 968–1039 ms).

### STOCHASTIC_CA_SIR 36×36, 1296 planted, 65 initially infectious

Scenario ID: `4e3113c24c0f9d4f2207f1c2c50f707ff1d6b82f53ec87b146eed6f55b0181fc`

- Fixture baseline PSS 160323 KiB.
- 30 workload samples, peak observed PSS 166927 KiB.
- Sample intervals averaged 1001 ms (range 966–1034 ms).
