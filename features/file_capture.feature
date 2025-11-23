Feature: File capture
  Scenario: Capturing a single file
    Given a file "a.txt" containing:
      """
      Hello world
      """
    When I run: clipfiles --relative a.txt
    Then the ledger should contain 1 entries
    And pbpaste should contain "BEGIN FILE: a.txt"

  Scenario: Appending a second file
    Given a file "a.txt" containing:
      """
      Hello world
      """
    Given a file "b.txt" containing:
      """
      Another file
      """
    When I run: clipfiles a.txt
    When I run: clipfiles --append b.txt
    Then the ledger should contain 2 entries
    And pbpaste should contain "a.txt"
    And pbpaste should contain "b.txt"
