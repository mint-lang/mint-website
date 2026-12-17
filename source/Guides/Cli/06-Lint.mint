module Guides {
  const CLI_LINT =
    <<#MARKDOWN(highlight)
    # Lint

    The `lint` command reports syntax and type checking errors and warnings for
    the projects files. The exit code is `1` if there are errors or `0` if there
    are no errors (warnings don't change the exit code).

    Warnings are reported for:

    - locale keys which are not used anywhere
    - attributes which are given the same value as their default

    ```bash
    ➔ mint lint
    Mint - Linting
    ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
    No errors or warnings detected.
    ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
    All done in 169.133ms!
    ```

    ## JSON output

    It's possible to generate an array of errors and warnings as JSON using
    the `--json` flag.

    ## Help

    ```bash
    ➔ mint lint --help
    Usage:
      mint lint [flags...] [arg...]

    Lints the project for syntax and type errors.

    Flags:
      --help  # Displays help for the current command.
      --json  # Output errors in a JSON format.
    ```
    MARKDOWN
}
