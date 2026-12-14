# Contributing to FlowClip

Start with the [roadmap](https://github.com/gityeop/FlowClip/issues/6) or [beginner tasks](https://github.com/gityeop/FlowClip/labels/good%20first%20issue). Open a pull request against **gityeop/FlowClip → master**. The Xcode project still uses the upstream Maccy name.

## Reproduce a bug

Search [FlowClip issues](https://github.com/gityeop/FlowClip/issues) first. Include macOS and FlowClip versions, the destination app, and a short sequence of copies and pastes. For a queue problem, include the paste order, automatic splitting setting and separator. Use invented values and show expected and actual output. Report security issues [privately](SECURITY.md).

## Work locally

On macOS with Xcode installed, open the project and let Xcode resolve packages.

```sh
open Maccy.xcodeproj
```

Select the **Maccy** scheme and **My Mac**. Use a test account with disposable clipboard contents for clipboard tests. Run unit tests from the repository root with

```sh
xcodebuild test -project Maccy.xcodeproj -scheme Maccy -destination 'platform=macOS' -only-testing:MaccyTests
```

For queue changes, also try the [two-field example](README.md#try-it-with-two-fields) in a blank editor with Accessibility granted to the build you are testing. Record the order of the two outputs.

## Submit a change

Keep the diff focused. Link the issue and describe what changed, what you tested and anything still unverified. For documentation changes, preview the Markdown and check the links. No signing credentials or release build are needed for documentation.
