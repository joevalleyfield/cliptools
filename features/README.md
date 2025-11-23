## Behavior-Driven Tests (features/)

`cliptools` ships with a lightweight, Cucumber-style BDD test harness entirely in shell.  
Feature files live under `features/`, and each one exercises the tool from the outside-in.

### Structure

```
features/
  runner.sh        # test runner
  steps.sh         # step definitions
  basic.feature    # sample feature
  support/
    env.sh         # test environment setup
```

### Running Tests

Run the full suite:

```zsh
./features/runner.sh
```

Run a specific feature:

```zsh
./features/runner.sh features/basic.feature
```

Run multiple:

```zsh
./features/runner.sh features/basic.feature features/cliprun.feature
```

You can also invoke it from inside the directory:

```zsh
cd features
./runner.sh basic.feature
```

### Writing New Tests

Feature files are plain Gherkin:

```gherkin
Feature: Basic file capture

  Scenario: Capturing a single file
    Given a file "a.txt" containing:
      """
      Hello world
      """
    When I run: clipfiles a.txt
    Then the ledger should contain 1 entries
    And pbpaste should contain "Hello world"
```

Steps are implemented in `steps.sh` using straightforward shell patterns—no external dependencies, no Python wrappers, no Cucumber runtime. Tests run exactly the same commands users will, which keeps everything honest.

### Why This Works

- Shell semantics are preserved perfectly  
- Failures show exact whitespace via `'literal'` formatting  
- Block parsing is robust and indentation-tolerant  
- Each scenario becomes a durable contract for tool behavior  
- Test cycle stays fast and easy to extend  