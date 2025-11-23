Feature: Session lifecycle
  Scenario: Fresh session overwrites old ledger
    Given a file "a.txt" containing:
      """
      A
      """
    When I run: clipfiles --fresh a.txt
    Then the ledger should contain 1 entries
    And pbpaste should contain "FILE BUNDLE (1 entries)"

  Scenario: Append mode preserves existing ledger
    Given a file "a.txt" containing:
      """
      A
      """
    Given a file "b.txt" containing:
      """
      B
      """
    When I run: clipfiles a.txt
    When I run: clipfiles --append b.txt
    Then the ledger should contain 2 entries
    And pbpaste should contain "FILE BUNDLE (2 entries)"
