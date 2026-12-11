---
name: tdd
description: >
  Test-driven development: agree the behaviour as tests, then implement until they
  pass. Use for any code change: new feature, bug fix, PR feedback, refactor.
---

Tests define the interface. Agree them with the user before writing logic.

## Loop

1. List the behaviours: normal path, edges, errors.
2. Write tests that call the code the way a user would.
3. Show the user the tests. Awkward tests mean an awkward interface; fix it now.
4. Run them. Each fails for the expected reason, not a typo or broken setup.
5. Implement until green. Change the logic, not the tests. If a test is wrong, say so
   and agree the change.
6. Refactor, run the full suite.

Commit each step: see `informative-commit-messages`.

## Scenarios

- **Greenfield:** write the usage first (import, call, result), then the tests. Show
  them before implementing.
- **PR feedback:** each request becomes a behaviour and a test that fails before the
  change. Naming or docs requests need no new test.
- **Bug fix:** a failing test that reproduces it first. Can't reproduce, don't fix
  yet.
- **Behaviour change:** update the existing tests first; that diff is the spec.
- **Refactor:** tests don't change. If one must, it's a behaviour change.
- **Untested code:** pin down current behaviour around the part you're changing, then
  proceed.
- **Data and models:** small hand-written inputs with known outputs; check invariants.
  For models, recover known parameters from seeded synthetic data. Test the data
  behind a plot, not the plot.
- **Spikes:** no tests. Start the loop once the code is worth keeping.
