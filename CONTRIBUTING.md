# Contributing

Contributions and forks are welcome. Code, comments and documentation are in English. The interface is in Brazilian Portuguese.

## Bugs and suggestions

Open an issue saying what you did, what you expected and what happened. For a problem in a reupload, include the text from the program's window.

**Remove your cookie, API key and access token from anything you paste.** Nobody needs them to help you.

## Code

- The Go program is in `cmd/` and `internal/`, and the plugin is in `plugin/`.
- Run `gofmt`, `go vet ./...` and `go test ./...` before opening a pull request.
- `plugin_tests/` has one of each object the plugin looks for IDs in, to try it by hand.
- The top of `internal/app/progress/progress.go` and `cmd/assetreuploader/router_test.go` explain how the plugin sends IDs in chunks.
- Contributions are released under the GPL-3.0, like the rest of the project.
