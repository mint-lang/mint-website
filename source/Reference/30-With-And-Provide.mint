module References {
  const WITH_AND_PROVIDE =
    <<#MARKDOWN(highlight)
    # With and Provide

    `with` and `provide` pass values to code further down without passing them
    through every function and component in between. A theme, the base URL of an
    API or a form a field belongs to are good examples: many places need them, but
    the code in between has nothing to do with them.

    - `with` reads a value by its name: `with theme : Theme`.
    - `provide` gives values to everything it wraps: `provide { theme: dark } { ... }`.

    Values are checked when compiling: if something reads a value which nothing
    provides, or provides it with the wrong type, it is an error, not a crash at
    runtime.

    Here is a complete example:

    ```mint
    type Theme {
      background : String,
      color : String
    }

    component Button {
      with theme : Theme

      property label : String

      style root {
        background: \#{theme.background};
        color: \#{theme.color};
        border: 0;
      }

      fun render : Html {
        <button::root>label</button>
      }
    }

    component Toolbar {
      fun render : Html {
        <div>
          <Button label="Save"/>
          <Button label="Cancel"/>
        </div>
      }
    }

    component Main {
      state dark : Bool = false

      get theme : Theme {
        if dark {
          { background: "#333", color: "#FFF" }
        } else {
          { background: "#EEE", color: "#333" }
        }
      }

      fun render : Html {
        provide { theme: theme } {
          <div onClick={() { next { dark: !dark } }}><Toolbar/></div>
        }
      }
    }
    ```

    `Toolbar` doesn't know about the theme at all, but the buttons inside it get
    the one `Main` provides.

    ## Reading values

    In a component, `with` can be a member, which makes the value available
    everywhere in the component like a property:

    ```mint
    component Button {
      with theme : Theme

      fun render : Html {
        <button>theme.color</button>
      }
    }
    ```

    Anywhere else (in functions of modules, stores, providers or components) `with`
    is a block, the value is available inside it:

    ```mint
    fun url (id : String) : String {
      with api : Api {
        api.baseUrl + "/users/" + id
      }
    }
    ```

    A block can read more values at once:

    ```mint
    with api : Api, logger : Logger {
      ...
    }
    ```

    The type of a value can't have type variables (`Maybe(a)`), and every place
    which reads a value with the same name must read it with the same type.

    ## Providing values

    `provide` is an expression: it gives values to everything that runs inside its
    body, the functions it calls and the components it renders, however deep:

    ```mint
    provide { api: { baseUrl: "https://example.com/api" }, logger: logger } {
      <App/>
    }
    ```

    It can be used anywhere an expression can, in `render` functions, event
    handlers, module functions and tests. A `provide` must give values which
    something inside it reads, so providing an unused value is an error.

    ## Values in modules and tests

    A module function which reads a value needs it from every caller, so the
    callers either provide it or read it themselves and pass the need up. This
    makes it easy to swap a dependency in tests:

    ```mint
    type Api {
      baseUrl : String
    }

    module Users {
      fun url (id : String) : String {
        with api : Api {
          api.baseUrl + "/users/" + id
        }
      }
    }

    component Main {
      fun render : Html {
        provide { api: { baseUrl: "https://example.com/api" } } {
          <a href={Users.url("1")}>"Profile"</a>
        }
      }
    }
    ```

    ```mint
    suite "Users" {
      test "builds the URL from the provided base" {
        provide { api: { baseUrl: "https://test" } } {
          Users.url("1") == "https://test/users/1"
        }
      }
    }
    ```

    When nothing provides a value, the error shows the whole path to the place
    that reads it, from the entry point down:

    ```
    The value "logger" is needed here but nothing provides it:

      Main.render
      → <Page/>
      → Page.handleClick
      → Users.load
      → Http.get
      → with logger : Logger
    ```

    ## Default values

    A value can have a default, which is used where nothing provides it:

    ```mint
    type Theme {
      background : String,
      color : String
    }

    module Themes {
      const LIGHT = { background: "#EEE", color: "#333" }
    }

    component Button {
      with theme : Theme = Themes.LIGHT

      fun render : Html {
        <button style="color: \#{theme.color}">"Click me!"</button>
      }
    }

    component Main {
      fun render : Html {
        <Button/>
      }
    }
    ```

    The default is used where nothing provides the value, so it can only use
    constants, functions and types of modules, stores and providers, not the
    properties or states of the component. If one place gives a value a default,
    every place that reads it must give the same one.

    ## Changing values

    When a provided value changes, the components reading it render again.
    Constants of a component which use the value follow it, but states only take
    their initial value from it:

    ```mint
    type Theme {
      color : String
    }

    component Label {
      with theme : Theme

      // Follows the provided value when it changes.
      const COLOR = theme.color

      // Only takes the provided value when the component mounts.
      state initial : String = theme.color

      fun render : Html {
        <span>"\#{COLOR} (started as \#{initial})"</span>
      }
    }

    component Main {
      state color : String = "red"

      fun render : Html {
        provide { theme: { color: color } } {
          <button onClick={() { next { color: "blue" } }}><Label/></button>
        }
      }
    }
    ```

    Clicking the button shows `blue (started as red)`.

    ## Providing to children

    A component can provide values to the content it gets as children, which lets
    the content talk to its parent without wiring them together:

    ```mint
    type Form {
      get : Function(String, String)
    }

    component Field {
      with form : Form

      property name : String

      fun render : Html {
        <input name={name} value={form.get(name)}/>
      }
    }

    component Form {
      property children : Array(Html) = []

      fun get (name : String) : String {
        "value of \#{name}"
      }

      fun render : Html {
        provide { form: { get: get } } {
          <form>children</form>
        }
      }
    }

    component Main {
      fun render : Html {
        <Form>
          <Field name="email"/>
          <Field name="password"/>
        </Form>
      }
    }
    ```

    ## Providing the same value again

    A `provide` can give a value which is already provided further up. Inside it,
    reading the value gives the innermost one, like a variable shadowing another.
    This makes it possible to decorate a value:

    ```mint
    module Log {
      fun line (message : String) : String {
        with prefix : String {
          prefix + message
        }
      }

      fun nested (message : String) : String {
        with prefix : String {
          provide { prefix: prefix + "  " } {
            line(message)
          }
        }
      }
    }

    component Main {
      fun render : Html {
        provide { prefix: "> " } {
          <pre>
            Log.line("start")
            Log.nested("step")
          </pre>
        }
      }
    }
    ```

    To read the outer value inside such a `provide`, save it to a variable first
    (`let outer = prefix`).

    ## Functions as values

    An anonymous function gets the values it reads where it is written:

    ```mint
    provide { item: "apple" } {
      // The function reads "apple" whenever it is called.
      Array.map(["a", "b"], (name : String) { <Label/> })
    }
    ```

    Sometimes a function should get the values where it is called instead, for
    example a dialog which is opened in one place but rendered in another. A
    function type marked with `with *` is open: whoever calls the function
    provides the values it reads:

    ```mint
    component Label {
      with item : String

      fun render : Html {
        <span>item</span>
      }
    }

    store Dialogs {
      state renders : Array(Function(Html) with *) = []

      fun open (render : Function(Html) with *) : Promise(Void) {
        next { renders: Array.push(renders, render) }
      }
    }

    component DialogHost {
      connect Dialogs exposing { renders }

      fun render : Html {
        <div>
          for view of renders {
            provide { item: "from the host" } {
              view()
            }
          }
        </div>
      }
    }

    component Main {
      fun render : Html {
        <div>
          <button onClick={(event : Html.Event) { Dialogs.open(() { <Label/> }) }}>
            "Open"
          </button>

          <DialogHost/>
        </div>
      }
    }
    ```

    An open type can also list the values its caller gives, then the function must
    provide everything else itself:

    ```mint
    component Label {
      with item : String
      with tone : String

      fun render : Html {
        <span class={tone}>item</span>
      }
    }

    module Fields {
      fun field (render : Function(Html) with { tone : String }) : Html {
        provide { tone: "quiet" } {
          <div>render()</div>
        }
      }
    }

    component Main {
      fun render : Html {
        Fields.field(
          () {
            provide { item: "apple" } {
              <Label/>
            }
          })
      }
    }
    ```

    Parameters, properties, states and fields are only open when their type says
    so, all other functions are closed.

    MARKDOWN
}
