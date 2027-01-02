# WinEx Lockscreens

The lock screens and idle curtains for WinEx, a desktop layer for Windows 11.
Each folder here is one module: an animated full-screen curtain or locking door
that WinEx draws over your monitors when idle or locking.

Download WinEx from <https://onticentia.ai/dl/winex>.

Lock screens need WinEx 0.10.0 or newer. Open the **Lock screen** page of
WinEx's Settings: **Discover** is where you get them, one at a time, and
**Installed** is where you choose the one to use. To get everything you are
missing from the three official collections at once:

```powershell
winex --fetch
```

Nothing is fetched until you ask.

## What is in a module

A module is a folder of plain files:

- `module.txt`, a short manifest: the name, author, version, description
  and category, `kind=lockscreen`, and any options you can change.
- one pixel shader (`.hlsl`), which draws the curtain or locking doors.
- optionally one picture (`.png`, `.jpg`, `.jpeg`, `.bmp` or `.webp`),
  named by `picture=` in the manifest, which the shader can draw from.

A module holds no program code. The shader runs on the graphics card,
where it can draw but cannot read files, use the network or touch other
programs. When WinEx fetches a module it checks it before installing it,
and installs only text, shader and picture files.

A shader does run for every pixel on every frame while the curtain is
showing, so a heavy one can slow the animation frame rate.

## What being in this collection means

Every lock screen here was checked by the owner of this repository before
it was published. Nobody else publishes here.

Anyone can host a collection of their own (see below). Collections hosted
elsewhere are not checked by the owner of this one. WinEx applies the
same rules to their modules, but whether to trust what they draw is for
you to judge.

WinEx keeps where each module was installed from, and goes by that, not
by what a module says about itself. A module that did not come from the
official collections carries a mark on its card, **Not official**
or **Local**, with its source named. No other collection can replace a
lock screen you fetched from this one, even if it lists the same id and
the same author.

## Licence

You may copy these lock screens, change them, and make your own from them,
for any purpose. The only condition is credit in the code: keep the
copyright line from [LICENSE](LICENSE) in a comment in the files you
took, or beside them. No credit is needed anywhere else, such as in a
module's name or description. The full terms are the MIT licence in
[LICENSE](LICENSE).

That licence covers what is in this repository: the lock screens. It does
not cover WinEx itself. The program is not open source, and all rights
in it are reserved.

## Writing a lock screen

How modules are written, with everything a shader can use, is in
[MODULES.md](https://github.com/OnticEntia/WinEx-Widgets/blob/main/MODULES.md).

A lock screen's manifest says `format=32` and `kind=lockscreen`. To start
from a working one, run:

```powershell
winex --new-module lockscreen my-lockscreen
```

Lock screens cannot go online.

## Hosting your own collection

A collection is a folder of module folders with an `index.txt` beside
them, like this repository.

1. Copy each module's folder into your collection's folder.
2. Put your own name in its manifest, as `author=`, so people can see
   who made it. Give it an id of your own too: WinEx tells collections
   apart by the address they were fetched from, and yours cannot replace
   a module that was installed from anywhere else.
3. Write the index, which also checks every module and refuses while one
   is broken:

   ```powershell
   winex --index D:\path\to\your\collection
   ```

4. Put the folder somewhere it can be read under a public `https://`
   address, such as a public repository. `index.txt` must sit directly
   under that address, with the module folders beside it.

Someone who wants your lock screens fetches them by that address:

```powershell
winex --fetch https://example.com/your/collection
```

That installs the modules they are missing and updates the ones that
came from your address, when their `version` has changed. A module they
already have from another source under the same id is skipped, with the
reason given, and the rest is installed. Your modules are marked **Not
official** on their cards, with your address named.

## Publishing a change

1. Put the module's folder here. Its manifest says `kind=lockscreen`.
2. When you change a module that is already here, raise its `version`.
   WinEx only fetches a module again when its version has changed.
3. Write the index after any change to a module, and when one is added or
   removed:

   ```powershell
   winex --index .
   ```

4. Commit `index.txt`, `catalog.txt` and `previews/` together with the
   module's files and push to `main`. WinEx reads the collection from
   there over HTTPS, so a change is live once it is pushed.

`index.txt` lists each module's id, version, author and files, because a
program reading over HTTPS cannot list a folder.
