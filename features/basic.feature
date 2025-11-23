Feature: Smoke test
  Scenario: Basic file
    Given a file "a.txt" containing:
      """
      Hello world
      """
    When I run: clipfiles a.txt
    Then the ledger should contain 1 entries
    And pbpaste should contain "Hello world"
