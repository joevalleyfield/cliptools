Feature: Rendering the bundle
  Scenario: Rendering after fresh clipfiles
    Given a file "a.txt" containing:
      """
      Hello
      """
    When I run: clipfiles a.txt
    When I run: cliprender
    Then pbpaste should contain "FILE BUNDLE (1 entries)"

  Scenario: Rendering after append
    Given a file "a.txt" containing:
      """
      Hello
      """
    Given a file "b.txt" containing:
      """
      There
      """
    When I run: clipfiles a.txt
    When I run: clipfiles --append b.txt
    When I run: cliprender
    Then pbpaste should contain "FILE BUNDLE (2 entries)"
