Feature: Command capture
  Scenario: Fresh command capture
    When I run: cliprun echo hi
    Then the ledger should contain 2 entries
    And pbpaste should contain "BEGIN CMD"
    And pbpaste should contain "hi"

  Scenario: Capturing stderr
    When I run: cliprun sh -c "echo err >&2"
    Then the ledger should contain 2 entries
    And pbpaste should contain "STDERR"
    And pbpaste should contain "err"

  Scenario: Appending multiple commands
    When I run: cliprun echo A
    When I run: cliprun --append echo B
    Then the ledger should contain 4 entries
    And pbpaste should contain "echo A"
    And pbpaste should contain "echo B"
