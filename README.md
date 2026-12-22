# Parallel Shelf

A public library in [Logos Basecamp](https://github.com/logos-co/logos-basecamp). You add books you have the right to share; other people can open and keep them.

![Parallel Shelf: Your Shelf on the left, Parallel Shelf on the right](docs/shelf.png)

There are two shelves:

- **Your Shelf** (left): books you added on this computer.
- **Parallel Shelf** (right): books other people shared.

You need **Logos Basecamp 0.4.1 or newer**. What changed in each version is in [CHANGELOG.md](CHANGELOG.md).

## Install

1. Open Basecamp. Go to **Settings → Repositories**.
2. Add this catalog:

   ```
   https://raw.githubusercontent.com/uNexpectedR/Parallel-Shelf/main/logos-repo.json
   ```

3. Leave the built-in Logos repository on. Logos Storage and Logos Delivery have to be installed for the shelf to work.
4. In Package Manager, install **Parallel Shelf**. Accept **Parallel Shelf Core** and the other packages it asks for.
5. Open it from your apps. Restart Basecamp if it does not appear yet.

Mac: Apple Silicon (M1 or newer) with the Basecamp `.dmg`. Linux: Intel/AMD with the `.AppImage`. There is no Intel Mac build.

## Use

**Add a book.** Click **Add a book**, choose a file (PDF, EPUB, TXT or MD) or type a Logos name, add a title and author, then **Share**. It appears on Your Shelf, and other people see it on Parallel Shelf. Only add work you have the right to share.

**Find a free book.** **Gutenberg Shelf** searches Project Gutenberg's public-domain books, and open-access papers by DOI.

**Open.** Click a book to read it.

**Keep.** Taking a book from Parallel Shelf puts a copy on Your Shelf, and you help share it.

**Download.** **Download** on a book saves a copy to `Downloads/Parallel Shelf/`.

**Stop sharing.** Your computer stops offering the file and sends a signed message, so other people's apps hide the book. If someone kept a copy, they keep sharing it. Copies people already downloaded stay with them.

**Dashboard.** **Dashboard** in the status bar lists your books and others' with their state, and has a log you can search, expand and copy.

## What gets shared

When you share a book, these go out to everyone over **Logos Delivery**:

- its title and author
- the book's content ID (the address that finds the file)
- a small cover picture
- your public signing key, and signatures made with it

The file itself is served from **Logos Storage** by your computer while you share it. Your name, files you did not share, and anything else on your computer are not sent.

## Troubleshooting

- **The app does not appear after install.** Restart Basecamp.
- **"Couldn't load app".** Quit Basecamp fully and open it again. If it persists, reinstall Parallel Shelf from Package Manager.
- **Parallel Shelf stays empty or shows Retry.** Logos Delivery is still connecting or no node answered. Wait a moment, then click **Retry**.
- **A book will not open.** Nobody who has it is online right now. Try again later.
- **Something else.** Open **Dashboard → Logs**, click an entry to see its details, and copy the log into your report.

## License

[Apache 2.0](LICENSE).
