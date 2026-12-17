module News {
  const WITH_AND_PROVIDE =
    {
      title: "With and Provide",
      subtitle: "Mint 0.30.0 Released",
      time: Time.utc(2026, 12, 17),
      author: "Szikszai Gusztáv",
      contents:
        defer {
          let introExample =
            <SimpleIde
              orientation="vertical"
              editorHeight="500px"
              previewHeight="100px"
              contents={
                <<~MINT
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
                MINT
              }
            />

          let loggerExample =
            <SimpleIde
              orientation="vertical"
              editorHeight="450px"
              previewHeight="450px"
              contents={
                <<~MINT
                type Config {
                  baseUrl : String
                }

                type Logger {
                  log : Function(String, String)
                }

                module Api {
                  fun get (path : String) : String {
                    with config : Config, logger : Logger {
                      logger.log("GET " + path)
                      config.baseUrl + path
                    }
                  }
                }

                module Users {
                  fun load (id : String) : String {
                    Api.get("/users/" + id)
                  }
                }

                component Page {
                  fun handleClick (event : Html.Event) : String {
                    Users.load("1")
                  }

                  fun render : Html {
                    <button onClick={handleClick}>"Load user"</button>
                  }
                }

                component Main {
                  fun render : Html {
                    // Try adding `logger: { log: Debug.log }` here.
                    provide { config: { baseUrl: "https://example.com" } } {
                      <Page/>
                    }
                  }
                }
                MINT
              }
            />

          let moduleExample =
            <SimpleIde
              orientation="vertical"
              editorHeight="400px"
              previewHeight="60px"
              contents={
                <<~MINT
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
                MINT
              }
            />

          let openExample =
            <SimpleIde
              orientation="vertical"
              editorHeight="500px"
              previewHeight="120px"
              contents={
                <<~MINT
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
                MINT
              }
            />

          let nextOrderExample =
            <SimpleIde
              orientation="vertical"
              editorHeight="400px"
              previewHeight="80px"
              contents={
                <<~MINT
                component Main {
                  state previous : String = "-"
                  state current : String = "Home"

                  fun open (page : String) : Promise(Void) {
                    // `previous` gets the page before the change.
                    next { current: page, previous: current }
                  }

                  fun render : Html {
                    <div>
                      <button onClick={() { open("Album") }}>"Album"</button>
                      <button onClick={() { open("Artist") }}>"Artist"</button>
                      <p>"Current: \#{current}, previous: \#{previous}"</p>
                    </div>
                  }
                }
                MINT
              }
            />

          <<#MARKDOWN(highlight)
  Mint is a type-safe programming language for writing single page
  applications. In this post, we will take a look at what's new in the release
  `0.30.0` (and in `0.29.0`, which didn't get a post of its own).

  The big change in this release is `with` and `provide`, which replace
  contexts. Mint also runs on Windows now, re-renders less, and reports
  warnings.

  ## With and Provide

  Contexts (added in `0.27.0`) passed values down the component tree, but they
  only worked in components and every context needed a default value, because
  there was no way to know whether something provides it.

  `with` and `provide` replace them. `provide` gives values by name to everything
  that runs inside it, and `with` reads them, in components, module functions,
  stores and tests:

  #{introExample}

  Every value is checked when compiling: if something reads a value which
  nothing provides, the error shows the whole path to it. Here `Main` provides
  `config` but not `logger`, which `Api.get` reads three calls down:

  #{loggerExample}

  Because module functions can read values too, it is easy to swap a dependency
  in tests:

  #{moduleExample}

  ```mint
  suite "Users" {
    test "builds the URL from the provided base" {
      provide { api: { baseUrl: "https://test" } } {
        Users.url("1") == "https://test/users/1"
      }
    }
  }
  ```

  Functions can be passed around which get their values where they are called,
  not where they are written. Here a dialog is opened by a button, but rendered
  (and given its values) by the host:

  #{openExample}

  Values can also have defaults and a component can provide values to its
  children. Read all about it in the [reference](/reference/with-and-provide).

  ### Migrating from contexts

  Contexts are removed, so code using them needs a small change: the `context`
  block of the type goes away (or becomes a default), `context` in components
  becomes `with`, and `provide` moves from a component member into `render`:

  ```mint
  // Before
  type Theme {
    mode : String
  } context {
    mode: "light"
  }

  component Button {
    context theme : Theme
    ...
  }

  component Main {
    provide Theme {
      mode: "dark"
    }

    fun render : Html {
      <Button/>
    }
  }

  // After
  type Theme {
    mode : String
  }

  component Button {
    with theme : Theme
    ...
  }

  component Main {
    fun render : Html {
      provide { theme: { mode: "dark" } } {
        <Button/>
      }
    }
  }
  ```

  ## Windows Support

  Mint now builds and runs on Windows, and the releases include a Windows binary
  next to the Linux and macOS ones.

  ## Fewer Re-Renders

  Before this release, a component rendered again every time its parent did.
  Now it only renders again when one of its properties changed, compared by
  value. Anonymous functions count as equal when they are the same code and
  capture equal values, so passing `(event : Html.Event) { ... }` to a component
  doesn't make it render again either.

  ## Next Reads the Old Values

  All values in a `next` are now computed before any state changes, like in a
  record update. Before, a value reading a state set earlier in the same `next`
  got the new value:

  #{nextOrderExample}

  Before this release, `previous` would show the same page as `current`.

  ## Warnings

  `mint lint` (and the language server) now reports warnings, which don't fail
  the build:

  - locale keys which are not used anywhere
  - attributes which are given the same value as their default

  ## Other Changes

  - `children` are flattened into a single array at runtime.
  - The formatter outdents the contents of `@highlight` and `@format` directives.
  - Labelled and unlabelled arguments can be mixed in a call.
  - Variants can have the same name as modules, stores and providers.
  - Many smaller fixes in the type checker, the formatter and CSS compiling.
  - Mint now needs Crystal `1.21` to build from source.

  ---

  These were just the highlights of the releases, make sure to read the full
  release notes:
  [`0.29.0`](https://github.com/mint-lang/mint/releases/tag/0.29.0) and
  [`0.30.0`](https://github.com/mint-lang/mint/releases/tag/0.30.0)
          MARKDOWN
        }
    }
}
