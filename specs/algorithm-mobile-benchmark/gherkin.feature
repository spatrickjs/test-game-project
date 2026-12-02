Feature: Mobile epidemiology algorithm benchmark
  Compare the game's simulation models for SOP 2 in a standalone Android build.

  Scenario: Choose between the game and the benchmark
    Given Godot has a normal Android export preset and a benchmark export preset
    When the researcher exports and opens an APK from each preset
    Then the normal APK opens the game
    And the benchmark APK opens the benchmark scene
    And neither export requires changing the project's main scene

  Scenario: Launch the benchmark on the Android emulator
    Given the release-mode benchmark APK is installed on an Android virtual device on Linux
    When the researcher opens the APK
    Then the benchmark starts automatically in its dedicated Godot scene
    And the gameplay scene, animations, and gameplay UI stay unloaded
    And the benchmark reports its progress and results in Logcat

  Scenario: Use the default presets
    Given the researcher selects no custom presets
    When the benchmark starts
    Then it uses the built-in field and run presets

  Scenario: Edit the field and run settings independently
    Given a field .tres preset defines the grid size, planted plot count, crop ID, disease ID, and infected plot coordinates
    And a separate run .tres preset defines the model, warm-up count, timed repetition count, and seed lists for both phases
    When the researcher changes only a simulation seed in the run preset
    Then the benchmark uses the new seed with the same starting field
    And the field's initial infection count comes from its infected plot coordinates

  Scenario: Load a custom starting field preset
    Given the researcher selects a valid field .tres preset and a run preset
    When the benchmark prepares the scenario
    Then it builds and validates the starting FieldGridState in memory before timing begins
    And the same field preset produces the same starting field across models and simulation seeds
    And it takes the model, repetition counts, and seeds from the run preset

  Scenario Outline: Stop when a custom field is invalid
    Given the researcher selects a field .tres preset with <problem>
    When the benchmark loads and validates the preset and prepares the starting field
    Then it reports the problem in Logcat
    And the custom run stops before timing starts

    Examples:
      | problem                                |
      | a resource that fails to load         |
      | more planted plots than grid cells     |
      | an infected coordinate on an empty plot |

  Scenario Outline: Compare the three models at each default field size
    Given a fully planted <size> field with one compatible crop and disease
    And the starting infections follow the <layout> layout
    And the simulation uses the same crop and disease definitions for all three models
    When the benchmark runs spatial SIR, spatial SEIR, and stochastic CA-SIR under the same field conditions
    Then each model completes 10 warm-up turns and 100 timed single-turn repetitions
    And each turn starts from a fresh copy of the initial field
    And each measured interval covers one call to SimulationController.process_turn()
    And fixture setup, field copying by the harness, seed setup, and logging occur outside the measured interval
    And the results identify the model, grid size, and initial infection layout
    And the results report the median and 95th-percentile turn times for each model

    Examples:
      | size    | layout                                                    |
      | 9×9     | one fully infectious central plot                         |
      | 9×9     | 5% fully infectious plots rounded to a whole plot count   |
      | 18×18   | one fully infectious central plot                         |
      | 18×18   | 5% fully infectious plots rounded to a whole plot count   |
      | 36×36   | one fully infectious central plot                         |
      | 36×36   | 5% fully infectious plots rounded to a whole plot count   |
      | 100×100 | one fully infectious central plot                         |
      | 100×100 | 5% fully infectious plots rounded to a whole plot count   |

  Scenario: Reproduce default stochastic CA-SIR runs
    Given the benchmark uses the default run preset and a fixed starting layout with whole-plot states
    When the benchmark runs stochastic CA-SIR
    Then it uses seeds 1000 through 1009 for warm-up and 2000 through 2099 for timed repetitions
    And replaying the same starting state with the same seed produces the same resulting field state

  Scenario: Record process memory in a separate run
    Given the researcher starts a memory measurement for a benchmark configuration
    When the benchmark records startup and fixture memory and repeats simulation turns for 30 seconds
    Then the report records process proportional set size after startup and after fixture setup
    And it records samples about once per second during the repeated turns
    And it reports the actual sampling cadence and the highest observed sample

  Scenario: Save the CSV results to the project folder
    Given the APK has saved the session results in Android-writable storage
    When the researcher collects the results on the host
    Then the collector saves runs.csv, timings.csv, and memory.csv under ./benchmarks/DD-MM-YYYY-HH-MM-SS/ relative to the project root
    And each CSV uses the headers from its template
    And runs.csv contains one row per run ID with device and environment details
    And timings.csv contains one row per timed repetition with elapsed time in microseconds
    And memory.csv contains one row per sample with elapsed time in milliseconds and process PSS in KiB
    And all three files use run ID to link results to the run details
    And timing and memory rows use scenario ID to match field and model settings where applicable
    And fields that do not apply are left blank
    And CSV writes occur outside the timed intervals

  Scenario: Review expected model behavior
    Given a review field with one fully infectious plot and susceptible neighbors
    When the researcher runs the model validation scenarios
    Then spatial SIR can make neighbors infectious on the first turn and reduces the initial infectious fraction when removal is enabled
    And spatial SEIR exposes newly affected neighbors before some of their exposed fraction becomes infectious on a later turn
    And stochastic CA-SIR provides outcomes across multiple fixed seeds for comparison
    And expert feedback on local spread, transitions, and removal is recorded separately from performance results

  Scenario: Report the scope of emulator results
    Given performance measurements were collected on an Android virtual device on Linux
    When the researcher reports the benchmark results
    Then runs.csv records the Linux host CPU model and RAM and the virtual device's allocated cores and RAM
    And runs.csv records the Android version, CPU architecture, Godot version, and virtual device profile
    And the report labels the measurements as exploratory results for that environment

  Scenario: Record hardware details for a physical phone
    Given the benchmark runs on a physical Android phone
    When the researcher collects the results
    Then runs.csv records the phone model, chipset, and RAM
    And the Linux host and virtual device columns are blank
