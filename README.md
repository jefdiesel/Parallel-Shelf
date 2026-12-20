# Parallel Shelf

A public library in [Logos Basecamp](https://github.com/logos-co/logos-basecamp). People add books; other people can open them.

You need **Logos Basecamp 0.4.1 or newer**. This tree is **0.3.13** locally (the app and Parallel Shelf Core metadata).

There are two shelves:

- **Your Shelf** (left) — books you added on this computer
- **Parallel Shelf** (right) — books other people added

## Install

1. Open Basecamp. Go to **Settings → Repositories**.
2. Add this catalog:

   ```
   https://raw.githubusercontent.com/uNexpectedR/Parallel-Shelf/main/logos-repo.json
   ```

3. Leave the built-in Logos repository on. Storage and Delivery have to be installed for the shelf to work.
4. In Package Manager, install **Parallel Shelf**. Accept **Parallel Shelf Core** and the other packages it asks for.
5. Open it from your apps. Restart Basecamp if it does not appear yet.

Mac: Apple Silicon (M1 or newer) and the Basecamp `.dmg`. Linux: Intel/AMD `.AppImage`. There is no Intel Mac build.

## Use

**Add / Share.** Click **Add to the shelf**, type a title and an author, choose a file, then **Share**. Books: pdf, epub, txt, md. Only add work you have the right to share. It appears on Your Shelf. Other people see it on Parallel Shelf.

**Open.** Click a book to read it.

**Download.** Use **Download** on the card to save a copy to `Downloads/Parallel Shelf/`.

**Stop sharing.** Stops offering your file on this computer and sends a signed retract. Other 0.3.7 apps hide that listing unless someone Kept it — then that Keep copy still seeds, and others can still find and fetch the book. Copies people already downloaded stay with them. Storage replicas are not deleted. Older apps that do not verify retracts may still show the card.

**Dashboard.** The status bar **Dashboard** opens Yours and Parallel rows (state, kept tag, Open / Download / Stop sharing) and a Logs tab with the timestamped copyable log.

**LEZ.** Books stored as LEZ files open in Parallel Shelf. You do not need the LNS Browser for that.

## 0.3.13

Two buttons on the right: **Add to Shelf (Local PDF)** and **Gutenberg Shelf (Online search)**. Free books shared from Project Gutenberg now get their cover (their EPUB covers are JPEG, which were skipped before). A Qt 6.9.2 crash in the cover cache is fixed. A download's staging folder is no longer taken for the data folder, a shared download is not kept twice, and Cancel deletes a download that was not shared. The reader's loading percentage sits above the line.

## 0.3.12

Parallel books without a local dest skip dest raster and fetch `work.cover` from Storage. An inline `coverPng` thumbnail does not skip that fetch. The bottom count matches the grids, retracted books stay dropped when Store re-lists them, and a card with no cover still appears after a short wait. Free-books listing from Jeff ships in this version.

## 0.3.11

If the Amsterdam Store node cannot be reached, Parallel Shelf asks the other logos.dev Store nodes instead of retrying that one peer forever. Empty Parallel Shelf shows Retry when Store does not answer (Your Shelf still offers Add unless Storage is down). Dest files stay named by book id, not destId.

## 0.3.10

Shelves fill without blinking. A card appears only once its cover has loaded, up to three at a time, each fading in once, and always at the end of its shelf. Cards already shown never move, reload or dim. Covers decode at card size away from the main thread, so the shelf stays responsive while it fills. A stranger's copy of a book you already have folds into your card, shared covers no longer leak image memory, and Your Shelf's limit counts only your own books. Open still keeps a copy.

## 0.3.9

A card stays hidden until its cover picture has arrived, from its book file, the catalog cover or an inline cover. A card with no cover source at all is never built. Cards still waiting sit at the end of the shelf, so the shelf has no gaps.

## 0.3.8

Covers come from each book's own file again, as in 0.3.6, a few renders at a time. Loading no longer freezes Basecamp: signatures and signature checks are remembered (and saved across restarts), publishers already known are not re-checked, and Store history is applied a little at a time. Retract, Keep, Open = Keep and the Store address work as in 0.3.7.

## 0.3.7

Each install keeps a signing identity under `module_data/parallel_shelf_core/parallel-shelf/` (not in the app folder). Share announces are signed. Already-listed Your Shelf books this install originally added are claimed and re-announced signed, so Stop sharing can retract them. Stop sharing sends a signed retract for a CID this install originally published. Other 0.3.7 apps that verify hide that listing unless a Keep copy still lists it — the keeper stays a seeder and others can still pick the book up. Keepers do not take authorship of someone else’s CID. Unsigned or forged retracts are ignored. Downloaded copies stay; Storage is not wiped. The original poster cannot wipe keepers.

The Delivery topic stays `/parallel-shelf/3/catalog/json`. The shelf epoch stays `0.3.0`. Signed fields ride on the same messages; 0.3.6 ignores them and ignores `shelf-retract`.

## 0.3.6

Dest files under `module_data` stay across quit. Add refuses a CID already on Your Shelf or Parallel, a title already listed, or a title that matches an existing author (the title-in-author trick). Same title two CIDs keep the oldest card. PDF/EPUB covers fall through to the catalog cover or inline JPEG when the dest raster is missing. Pages raster at 150 dpi in the real plugin, honor width, and cache by size. Page images stay relative sandbox URLs. Reconnect waits 5–10s, then every 30s, with Retry. The PDF Text dump control is off. EPUB Chapters stay.

The Delivery topic stays `/parallel-shelf/3/catalog/json`. The shelf epoch stays `0.3.0`.

## 0.3.5

Dashboard replaces Sync log. Two tabs: shelf state and the timestamped log with Copy. Each row shows title, author, and state (`sharing`, `Living on Parallel Shelf`, `hidden here`). Books taken from Parallel onto Yours get the same green **kept** tag as the cards. Open, Download, and Stop sharing are the same actions as the card. Add lists **Books: pdf, epub, txt, md.** Logs name books by title (and author when present).

The Delivery topic stays `/parallel-shelf/3/catalog/json`. The shelf epoch stays `0.3.0`.

## 0.3.4

One hashed plugin. A timestamped copyable Sync log waits for Connected, then queries Store with 5 s / 30 s / 2 min backoff. Listed catalog cards look listed (spinner only while opening). Small JPEG covers ride on the Delivery announcement when they fit 48 KiB; Storage covers still arrive later if they do not. Covers already painted on a card stay after Add: the inline JPEG is for Delivery, not a reason to drop the page raster.

The Delivery topic stays `/parallel-shelf/3/catalog/json`. The shelf epoch stays `0.3.0`.

## 0.3.3

The card loading circle and dest percent bar show only while the book is not Open-ready. Opening an already-on-disk dest (including a 508-page PDF) paints in the reader and must not keep the shelf card spinning.

The Delivery topic stays `/parallel-shelf/3/catalog/json`. The shelf epoch stays `0.3.0`.

## 0.3.2

Opening a book shows a percent bar for dest chunks received vs expected, not cover PNG fetch. Hover puts title then author on a dark plate on the book face. Remove from Your Shelf and Stop sharing keep the dest file, so Parallel Shelf does not spin again if the book is still on disk.

The Delivery topic stays `/parallel-shelf/3/catalog/json`. The shelf epoch stays `0.3.0`.

## 0.3.1

Share puts a small page-1 cover PNG CID on the catalog as `cover`, so Parallel Shelf can show covers without downloading the whole book. Each card keeps a loading circle until the book can Open; the cover can already be visible underneath. Hover shows title then author above the book. Existing 0.3.0 catalog rows have no `cover` until they are Shared again.

The Delivery topic stays `/parallel-shelf/3/catalog/json`. The shelf epoch stays `0.3.0`, so 0.2.x catalogs are still not merged. Your Shelf still lives in the module data folder.

## 0.3.0

The public Parallel Shelf starts empty. 0.2.x shared books are not carried over. Empty is only the launch catalog: Add a book, then Share, and everyone else on 0.3.0 sees it on Parallel Shelf.

Your Shelf (books you added on this computer) still lives in the module data folder. Updating to 0.3.0 does not write the install folder.

## 0.2.7

Your Shelf is stored in the module data folder (`module_data/parallel_shelf_core`), even before the core plugin reports that path. Restarting no longer binds an empty INI next to LogosBasecamp and no longer blanks Your Shelf when the catalog list is applied. Updating to 0.2.7 does not reset catalogs or empty the shelf.

## 0.2.6

Add and Stop sharing used to write a small settings file (`parallel_shelf_v1.ini`) next to the installed app. Basecamp then treated the install as damaged and refused to load it (“files were modified or damaged since it was installed”).

0.2.6 writes that catalog INI in the module data folder instead, not in the install folder. Add and Stop sharing no longer lock the app. Updating to 0.2.6 does not reset your books.

New installs see the public catalog after cleanup: the books people meant to keep (including *Farewell to Westphalia*), not the 22 test copies from development. Farewell stays shared.

## License

[Apache 2.0](LICENSE).
