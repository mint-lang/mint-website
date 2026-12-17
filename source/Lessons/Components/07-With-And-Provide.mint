module Lessons {
  const COMPONENTS_WITH_AND_PROVIDE =
    {
      files:
        [
          {
            path: "Main.mint",
            solution: "",
            contents:
              <<~MINT
              type Theme {
                setMode : Function(String, Promise(Void)),
                mode : String
              }

              component Button {
                with theme : Theme

                style root {
                  border-radius: 3px;
                  padding: 10px;
                  border: 0;

                  case theme.mode {
                    "light" =>
                      background: #EEE;
                      color: #333;

                    =>
                      background: #333;
                      color: #FFF;
                  }
                }

                fun handleClick {
                  theme.setMode(
                    if theme.mode == "light" {
                      "dark"
                    } else {
                      "light"
                    })
                }

                fun render {
                  <button::root onClick={handleClick}>
                    "I'm a button! Click me to change the mode!"
                  </button>
                }
              }

              component Main {
                state mode : String = "light"

                fun render {
                  provide { theme: { setMode: -> mode, mode: mode } } {
                    <Button/>
                  }
                }
              }
              MINT
          }
        ],
      contents:
        <<#MARKDOWN(highlight)
        With `with` and `provide`, you can pass down values to the child components
        without using props.

        First, you need a type for the value:

        ```mint
        type Theme {
          setMode : Function(String, Promise(Void)),
          mode : String
        }
        ```

        Then a parent component provides a value by name to everything it renders,
        however deep:

        ```mint
        provide { theme: { setMode: -> mode, mode: mode } } {
          <Button/>
        }
        ```

        And finally, the child components read the value by its name and type:

        ```mint
        with theme : Theme
        ```

        All of it is type safe: if a component reads a value which nothing provides,
        it's an error when compiling.

        `with` works in functions of modules and stores too, see the
        [reference](/reference/with-and-provide) for more.
        MARKDOWN
    }
}
