Feature: Command capture
  Scenario: Fresh command capture
    When I run: cliprun echo hi
    Then the ledger should contain 1 entries
    And pbpaste should contain "```zsh"
    And pbpaste should contain "$ echo hi"
    And pbpaste should contain "hi"

  Scenario: Capturing stderr
    When I run: cliprun sh -c "echo err >&2"
    Then the ledger should contain 1 entries
    And pbpaste should contain "$ sh -c echo err >&2"
    And pbpaste should contain "2> err"

  Scenario: Appending multiple commands
    When I run: cliprun echo A
    When I run: cliprun --append echo B
    Then the ledger should contain 2 entries
    And pbpaste should contain "echo A"
    And pbpaste should contain "echo B"

  Scenario: Default cliprun truncates previous entries
    When I run: cliprun echo old
    When I run: cliprun echo new
    Then the ledger should contain 1 entries
    And pbpaste should contain "$ echo new"

  Scenario: Capturing exit code in ledger
    When I run: cliprun sh -c "exit 42"
    Then the ledger should contain 1 entries
    And pbpaste should contain "$ sh -c exit 42"
    And pbpaste should contain "[exit 42]"
