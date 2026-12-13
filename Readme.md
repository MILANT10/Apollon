# <img src="Images/plugin_icon.svg" width="32"> Apollon for Godot

Apollon is a plugin for Godot that lets you create shareable URLs for assets in your project and send them through chat applications. Opening a link directly launches Godot on the linked asset in the appropriate tab.

## Disclaimer

This plugin is inspired by the [Hermes plugin](https://github.com/jorgenpt/Hermes) for Unreal Engine. The concept and purpose are the same, but Apollon was written from scratch and no code from Hermes was copied.

## Setup

Apollon requires **Godot 4.4** or later.

1. Download the plugin from `plugin > apollon`.
2. Place the `apollon` folder inside `res://addons`.
3. Enable the plugin in **Project → Project Settings → Plugins**. Apollon will then configure itself automatically.

> **Multi-project note:** By default, Apollon registers the path of the last project you opened to handle links when Godot is closed. If you open `Project A` and then `Project B` (both with Apollon enabled), `Project B` becomes the active target. Opening a link from `Project A` will then try to open it in `Project B`, resulting in a missing file error. This behavior may change in a future version.

Apollon registers the `godot:///` protocol on your OS and supports both **Linux** and **Windows**.

### HTTPS Redirection (Recommended for Discord)

By default, HTTPS redirection is disabled, so generated links look like `godot:///your_scene.tscn`. Some chat apps like Discord don't allow clicking custom protocol links.

To make links clickable everywhere:

1. Go to **Editor → Editor Settings**.
2. Toggle **Advanced Settings** in the top-right corner.
3. Find the **Apollon** section.
4. Enable **Use Https Redirect**.
5. _(Optional)_ Set **Redirect Url**. By default, it uses the page hosted on this GitHub repository, which simply redirects to your `godot:///` link. You can also self-host your own redirection page.

## Usage

Once Apollon is set up, right-click any asset in the FileSystem dock and select **"Copy Apollon link"**:

[<img src="Images/demo.png" width="50%">](Images/demo.png)

## License

This project is licensed under the [MIT License](LICENSE-MIT) — Copyright (c) 2026 Milan TURCANO.
