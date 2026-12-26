#pragma once

// Parallel Wiki (parallelwiki.org), read for the room's wiki computer. The site has no interface for programs, so its
// own pages are read: any of them becomes a flat list of blocks (headings, paragraphs, list items, table rows, rows
// that lead to another page), and nothing else of the page is passed on: no scripts, no pictures, no styles, no address
// that is not checked here. Only parallelwiki.org is ever asked.

#include "epub.h"
#include "free_books.h"

#include <QJsonArray>
#include <QJsonObject>
#include <QRegularExpression>
#include <QString>
#include <QStringList>
#include <QUrl>

constexpr uint64_t kParallelWikiMaxPageBytes = 4 * 1024 * 1024;
constexpr int kParallelWikiMaxBlocks = 2500;
constexpr int kParallelWikiMaxText = 12000;        // characters of one block

// A page of the wiki that can be read here: its path, and of its queries only those that list pages. "" when it is none.
inline QString parallelWikiPath(const QString &raw)
{
    QString p = raw.trimmed();
    const QString site = QStringLiteral("https://parallelwiki.org");
    if (p.startsWith(site)) p = p.mid(site.size());
    if (p.isEmpty()) p = QStringLiteral("/");
    const int hash = p.indexOf(QLatin1Char('#'));
    if (hash >= 0) p.truncate(hash);
    if (p.size() > 400) return QString();
    static const QRegularExpression ok(QStringLiteral(
        "^/(?:|recent|resources|categories|atlas|search|status(?:/[a-z-]+)?|tags/(?:[A-Za-z0-9._~+-]|%[0-9A-Fa-f]{2})+"
        "|wiki/[a-z0-9-]+(?:/[a-z0-9-]+)?)"
        "(?:\\?(?:tag|category|page|view|sort|q|minor)=(?:[A-Za-z0-9._~+-]|%[0-9A-Fa-f]{2})*"
        "(?:&(?:tag|category|page|view|sort|q|minor)=(?:[A-Za-z0-9._~+-]|%[0-9A-Fa-f]{2})*){0,4})?$"));
    return ok.match(p).hasMatch() ? p : QString();
}

inline QString parallelWikiEscaped(const QString &t)
{
    QString out;
    out.reserve(t.size() + 16);
    for (const QChar c : t) {
        if (c == QLatin1Char('&')) out += QLatin1String("&amp;");
        else if (c == QLatin1Char('<')) out += QLatin1String("&lt;");
        else if (c == QLatin1Char('>')) out += QLatin1String("&gt;");
        else if (c == QLatin1Char('"')) out += QLatin1String("&quot;");
        else out += c;
    }
    return out;
}

// Where a link leads: a page here as its path, any other site only by https; "" for everything else (edit, history, users).
inline QString parallelWikiLink(const QString &href)
{
    if (href.startsWith(QLatin1Char('/')) || href.startsWith(QLatin1String("https://parallelwiki.org")))
        return href.startsWith(QLatin1String("//")) ? QString() : parallelWikiPath(href);
    const QUrl u(href, QUrl::StrictMode);
    if (!u.isValid() || u.scheme() != QLatin1String("https") || u.host().isEmpty() || !u.userInfo().isEmpty() || href.size() > 2000)
        return QString();
    return u.toString(QUrl::FullyEncoded);
}

class ParallelWikiReader
{
public:
    // html: the page as it came; path: as parallelWikiPath gave it
    QJsonObject read(const QString &html, const QString &path)
    {
        m_path = path;
        m_atlas = path.startsWith(QLatin1String("/atlas"));
        int at = html.indexOf(QLatin1String("<main"));
        if (at < 0) return QJsonObject();
        const int end = html.lastIndexOf(QLatin1String("</main>"));
        const int n = end > at ? end : html.size();
        while (at < n && m_blocks.size() < kParallelWikiMaxBlocks && !m_done) {
            const int lt = html.indexOf(QLatin1Char('<'), at);
            const int stop = lt < 0 || lt > n ? n : lt;
            if (stop > at) text(html.mid(at, stop - at));
            if (stop >= n) break;
            if (html.mid(stop, 4) == QLatin1String("<!--")) {
                const int e = html.indexOf(QLatin1String("-->"), stop);
                if (e < 0) break;
                at = e + 3;
                continue;
            }
            const int gt = tagEnd(html, stop, n);
            if (gt < 0) break;
            tag(html.mid(stop + 1, gt - stop - 1));
            at = gt + 1;
        }
        flush();
        QJsonObject out;
        out.insert(QStringLiteral("path"), path);
        out.insert(QStringLiteral("title"), m_title);
        if (!m_updated.isEmpty()) out.insert(QStringLiteral("updated"), m_updated);
        if (!m_by.isEmpty()) out.insert(QStringLiteral("by"), m_by);
        if (m_minutes > 0) out.insert(QStringLiteral("minutes"), m_minutes);
        if (!m_facts.isEmpty()) out.insert(QStringLiteral("facts"), m_facts);
        if (!m_crumbs.isEmpty()) out.insert(QStringLiteral("crumbs"), m_crumbs);
        out.insert(QStringLiteral("article"), m_article);
        out.insert(QStringLiteral("blocks"), m_blocks);
        return out;
    }

private:
    static int tagEnd(const QString &s, int from, int n)
    {
        QChar in;
        for (int i = from + 1; i < n; ++i) {
            const QChar c = s.at(i);
            if (!in.isNull()) { if (c == in) in = QChar(); }
            else if (c == QLatin1Char('"') || c == QLatin1Char('\'')) in = c;
            else if (c == QLatin1Char('>')) return i;
        }
        return -1;
    }
    static QString attr(const QString &t, const char *name)
    {
        const QString want = QLatin1Char(' ') + QLatin1String(name) + QLatin1String("=\"");
        const int a = t.indexOf(want);
        if (a < 0) return QString();
        const int b = t.indexOf(QLatin1Char('"'), a + want.size());
        return b < 0 ? QString() : parallelShelfDecodeHtmlEntities(t.mid(a + want.size(), b - a - want.size()));
    }
    static bool skipped(const QString &name)
    {
        return name == QLatin1String("svg") || name == QLatin1String("script") || name == QLatin1String("style") || name == QLatin1String("nav") || name == QLatin1String("form")
            || name == QLatin1String("button") || name == QLatin1String("footer") || name == QLatin1String("figure") || name == QLatin1String("template") || name == QLatin1String("iframe");
    }

    void text(const QString &raw)
    {
        if (m_skip) return;
        const QString t = parallelShelfDecodeHtmlEntities(raw);
        if (m_code) { m_rich += parallelWikiEscaped(t); m_plain += t; return; }
        QString plain;
        for (const QChar c : t) {
            const bool space = c.isSpace() || c == QChar(0x00A0);
            if (space) { if (!plain.endsWith(QLatin1Char(' ')) && !(plain.isEmpty() && (m_plain.isEmpty() || m_plain.endsWith(QLatin1Char(' '))))) plain += QLatin1Char(' '); }
            else if (c.unicode() >= 0x20) plain += c;
        }
        if (plain.isEmpty()) return;
        if (m_row) { if (m_parts.isEmpty()) m_parts.append(QString()); m_parts.last() += plain; }
        m_plain += plain;
        m_rich += parallelWikiEscaped(plain);
    }

    void tag(const QString &raw)
    {
        const bool close = raw.startsWith(QLatin1Char('/'));
        int e = close ? 1 : 0;
        const int from = e;
        while (e < raw.size() && raw.at(e).isLetterOrNumber()) ++e;
        const QString name = raw.mid(from, e - from).toLower();
        if (name.isEmpty()) return;
        if (m_skip) {
            if (name == m_skipName) { if (close) --m_skip; else if (!raw.endsWith(QLatin1Char('/'))) ++m_skip; }
            return;
        }
        if (name == QLatin1String("nav") && (m_pages || attr(raw, "aria-label") == QLatin1String("Pages"))) { flush(); m_pages = !close; return; }      // (the numbers of a list's further pages)
        if (name == QLatin1String("nav") && (m_crumb || attr(raw, "aria-label") == QLatin1String("Breadcrumb"))) { m_crumb = !close; clear(); return; }      // (the way to the page)
        if (m_crumb) {
            if (name != QLatin1String("a")) return;
            if (!close) { clear(); m_to = parallelWikiLink(attr(raw, "href")); return; }
            if (!m_to.isEmpty() && m_crumbs.size() < 6) m_crumbs.append(QJsonArray{ m_plain.trimmed().left(80), m_to });
            m_to.clear(); clear();
            return;
        }
        if (name == QLatin1String("aside")) { flush(); m_aside = !close; return; }
        if (!close && skipped(name)) { if (!raw.endsWith(QLatin1Char('/'))) { m_skip = 1; m_skipName = name; } return; }
        if (name == QLatin1String("article")) { if (!close) m_article = true; else m_done = true; return; }
        // (the map on the main page is a list of its own: the Atlas)
        if (!close && name == QLatin1String("section") && attr(raw, "aria-labelledby") == QLatin1String("atlas") && m_path == QLatin1String("/")) { m_skip = 1; m_skipName = name; return; }
        if (name == QLatin1String("header")) {
            if (close) header(); else { flush(); m_header = true; }
            return;
        }
        if (name == QLatin1String("a")) { anchor(raw, close); return; }
        if (name == QLatin1String("p")) m_para = !close;
        if (name == QLatin1String("span") || name == QLatin1String("abbr")) { if (m_row) part(); return; }
        if (name == QLatin1String("strong") || name == QLatin1String("b")) { mark("b", close); return; }
        if (name == QLatin1String("em") || name == QLatin1String("i")) { mark("i", close); return; }
        if (name == QLatin1String("br")) { m_rich += m_code ? QLatin1String("\n") : QLatin1String("<br>"); m_plain += QLatin1Char('\n'); return; }
        if (name == QLatin1String("img")) {
            const QString alt = attr(raw, "alt").trimmed();
            if (m_article && !alt.isEmpty()) { text(QStringLiteral("[Picture: ") + alt.left(200) + QStringLiteral("]")); }
            return;
        }
        if (name.size() == 2 && name.at(0) == QLatin1Char('h') && name.at(1).isDigit() && name.at(1) != QLatin1Char('0')) {
            if (m_row) { part(); return; }
            if (!close) { flush(); m_level = name.at(1).digitValue(); return; }
            if (m_level == 1 && m_title.isEmpty()) { m_title = m_plain.trimmed(); clear(); if (!m_article) m_blocks = QJsonArray(); }         // (what stands over the name says what the name says)
            else flush();
            m_level = 0;
            return;
        }
        if (name == QLatin1String("dt")) { if (!close) clear(); else { m_term = m_plain.trimmed(); clear(); } return; }
        if (name == QLatin1String("dd")) {
            if (!close) { clear(); return; }
            const QString v = m_plain.trimmed();
            if (!m_term.isEmpty() && !v.isEmpty() && m_facts.size() < 40) m_facts.append(QJsonArray{ m_term, v });
            m_term.clear(); clear();
            return;
        }
        if (name == QLatin1String("ul") || name == QLatin1String("ol")) {
            flush();
            if (!close) { m_lists.append(name == QLatin1String("ol") ? 1 : 0); m_filter = attr(raw, "aria-label").contains(QLatin1String("filter"), Qt::CaseInsensitive); }
            else if (!m_lists.isEmpty()) m_lists.removeLast();
            return;
        }
        if (name == QLatin1String("li")) {
            flush();
            if (!close) {
                m_item = true; m_first = true;
                if (!m_article) { m_row = true; m_parts.clear(); m_to.clear(); m_topic = m_filter || m_pages; }
            } else { m_item = false; m_row = false; }
            return;
        }
        if (name == QLatin1String("blockquote")) { flush(); m_quote = qMax(0, m_quote + (close ? -1 : 1)); return; }
        if (name == QLatin1String("pre")) { flush(); m_code = !close; return; }
        if (name == QLatin1String("tr")) {
            if (!close) { flush(); m_cells = QJsonArray(); m_head = false; return; }
            if (!m_cells.isEmpty()) m_blocks.append(QJsonObject{ { QStringLiteral("t"), QStringLiteral("cells") }, { QStringLiteral("c"), m_cells }, { QStringLiteral("h"), m_head } });
            m_cells = QJsonArray();
            return;
        }
        if (name == QLatin1String("td") || name == QLatin1String("th")) {
            if (!close) { clear(); m_cell = true; if (name == QLatin1String("th")) m_head = true; return; }
            if (m_cells.size() < 12) m_cells.append(rich());
            clear(); m_cell = false;
            return;
        }
        if (name == QLatin1String("p") || name == QLatin1String("div") || name == QLatin1String("section") || name == QLatin1String("aside") || name == QLatin1String("hr") || name == QLatin1String("table")) {
            if (m_header || m_cell) return;
            if (m_row) { part(); return; }
            if (m_item && name == QLatin1String("p") && !close) { if (!m_plain.trimmed().isEmpty()) flush(); return; }
            flush();
        }
    }

    void anchor(const QString &raw, bool close)
    {
        if (close) {
            if (m_link) { m_rich += QLatin1String("</a>"); m_link = false; }
            if (m_row) part();
            if (m_solo) { row(); m_solo = m_row = false; }
            return;
        }
        const QString href = attr(raw, "href");
        // (what belongs to working on the wiki, not to reading it)
        static const QRegularExpression work(QStringLiteral("/(?:edit|history|links|diff)(?:[/?]|$)"));
        if (href.startsWith(QLatin1Char('/')) && work.match(href).hasMatch()) { m_skip = 1; m_skipName = QStringLiteral("a"); return; }
        if (attr(raw, "aria-label") == QLatin1String("Back to the text")) { m_skip = 1; m_skipName = QStringLiteral("a"); return; }
        const QString to = parallelWikiLink(href);
        if (m_row) {
            part();
            if (m_to.isEmpty() && to.startsWith(QLatin1Char('/'))) { m_to = to; m_topic = m_topic || to.startsWith(QLatin1String("/tags/")) || to.contains(QLatin1String("?tag=")) || to.contains(QLatin1String("?category=")); }
            return;
        }
        if (to.isEmpty() || m_link) return;
        // (in a list of pages, a link that stands by itself is a row too)
        if (!m_article && !m_para && !m_level && m_plain.trimmed().isEmpty() && to.startsWith(QLatin1Char('/'))) {
            clear(); m_solo = m_row = true; m_parts.clear(); m_to = to; m_topic = false;
            return;
        }
        if (m_rich.endsWith(QLatin1String("</a>")) || m_rich.endsWith(QLatin1Char(':'))) { m_rich += QLatin1String("  "); m_plain += QLatin1Char(' '); }
        m_rich += QLatin1String("<a href=\"") + parallelWikiEscaped(to) + QLatin1String("\">");
        m_link = true;
    }
    void mark(const char *m, bool close)
    {
        int &open = *m == 'b' ? m_b : m_i;
        if (close) { if (!open) return; --open; }
        else ++open;
        if (close ? open == 0 : open == 1) m_rich += (close ? QLatin1String("</") : QLatin1String("<")) + QLatin1String(m) + QLatin1Char('>');
    }
    void part() { if (m_parts.isEmpty() || !m_parts.last().trimmed().isEmpty()) m_parts.append(QString()); }

    void header()
    {
        static const QRegularExpression when(QStringLiteral("Updated\\s+(\\d{1,2} \\w+ \\d{4})(?:\\s+by\\s+(.+?))?\\s*(?:\\||\\d+ min read|$)"));
        static const QRegularExpression mins(QStringLiteral("(\\d+) min read"));
        const QString said = m_plain.left(1000);          // (the first of these looks at the rest of the line again for every "Updated")
        const QRegularExpressionMatch a = when.match(said), b = mins.match(said);
        if (a.hasMatch()) { m_updated = a.captured(1); m_by = a.captured(2).trimmed().left(80); }
        if (b.hasMatch()) m_minutes = b.captured(1).toInt();
        m_header = false;
        clear();
    }

    QString rich()
    {
        QString r = m_rich;
        if (m_link) r += QLatin1String("</a>");
        if (m_i) r += QLatin1String("</i>");
        if (m_b) r += QLatin1String("</b>");
        return m_code ? r : r.trimmed();
    }
    void clear() { m_rich.clear(); m_plain.clear(); m_link = false; m_b = m_i = 0; }

    // what has been gathered becomes a block
    void flush()
    {
        if (m_header) return;
        if (m_row && m_item) { row(); return; }
        if (m_plain.trimmed().isEmpty() || m_plain.size() > kParallelWikiMaxText) { clear(); return; }
        QJsonObject b;
        if (m_level) { b.insert(QStringLiteral("t"), QStringLiteral("h")); b.insert(QStringLiteral("n"), m_level); }
        else if (m_code) b.insert(QStringLiteral("t"), QStringLiteral("code"));
        else if (m_item) {
            b.insert(QStringLiteral("t"), QStringLiteral("li"));
            b.insert(QStringLiteral("n"), qMax(1, int(m_lists.size())));
            // a mark of its own only at its first line
            int &count = m_lists.isEmpty() ? m_none : m_lists.last();
            b.insert(QStringLiteral("m"), !m_first ? QString() : count > 0 ? QString::number(count) + QLatin1Char('.') : QStringLiteral("\u00B7"));
            if (m_first && count > 0) ++count;
            m_first = false;
        }
        else b.insert(QStringLiteral("t"), QStringLiteral("p"));
        if (m_quote) b.insert(QStringLiteral("q"), true);
        if (m_aside) b.insert(QStringLiteral("k"), true);
        b.insert(QStringLiteral("s"), rich());
        m_blocks.append(b);
        clear();
    }
    // a row that leads to a page: its name, what is said of it, and a number if it has one
    void row()
    {
        QStringList l;
        QString count, seen;
        static const QRegularExpression nothing(QStringLiteral("^(?:\\(?\\s*(?:diff)?\\s*\\|?\\s*\\)?|\u00B7)$"));
        static const QRegularExpression views(QStringLiteral("^\\d[\\d,]* views?$")), number(QStringLiteral("^\\d[\\d,]*$"));
        static const QRegularExpression links(QStringLiteral("\\[([^\\]]*)\\]\\([^)]*\\)?")), broken(QStringLiteral("\\]\\([^)\\s]*\\)?"));
        for (const QString &raw : m_parts) {
            QString p = raw.left(4000).simplified();
            if (p.isEmpty() || p == QLatin1String("Browse") || nothing.match(p).hasMatch()) continue;
            if (views.match(p).hasMatch()) { seen = p; continue; }
            if (number.match(p).hasMatch() && !l.isEmpty()) { if (count.isEmpty()) count = p; continue; }
            if (m_path.startsWith(QLatin1String("/search"))) { p.replace(links, QStringLiteral("\\1")); p.replace(broken, QString()); }
            l.append(p.left(600));
        }
        m_parts.clear(); m_parts.append(QString());
        clear();
        // (the letter that stands for a missing picture)
        if (l.size() > 1 && l.first().size() == 1 && l.first().at(0).isUpper()) l.removeFirst();
        if (l.size() > 1 && l.first().startsWith(QStringLiteral("Featured \u00B7 "))) l.append(l.takeFirst());
        if (m_to.isEmpty() || l.isEmpty()) return;
        QJsonObject b{ { QStringLiteral("t"), m_topic ? QStringLiteral("topic") : QStringLiteral("row") }, { QStringLiteral("p"), m_to } };
        if (m_path.startsWith(QLatin1String("/recent")) && l.size() > 1) b.insert(QStringLiteral("w"), l.takeFirst());        // when
        if (m_atlas && l.size() > 1) b.insert(QStringLiteral("g"), l.takeFirst());                                            // the country it stands under
        b.insert(QStringLiteral("s"), m_pages ? QStringLiteral("Page ") + l.takeFirst() : l.takeFirst());
        if (!l.isEmpty()) b.insert(QStringLiteral("l"), QJsonArray::fromStringList(l));          // what else is said of it, piece by piece
        if (!seen.isEmpty()) b.insert(QStringLiteral("v"), seen);
        if (m_aside) b.insert(QStringLiteral("k"), true);
        if (!count.isEmpty()) b.insert(QStringLiteral("n"), count);
        m_to.clear();
        m_blocks.append(b);
    }

    QString m_path, m_title, m_updated, m_by, m_term, m_rich, m_plain, m_skipName, m_to;
    QStringList m_parts;
    QJsonArray m_blocks, m_facts, m_cells, m_crumbs;
    QList<int> m_lists;                 // of each list we are in: the next number, 0 for one without numbers
    int m_minutes = 0, m_skip = 0, m_level = 0, m_quote = 0, m_b = 0, m_i = 0, m_none = 0;
    bool m_atlas = false, m_article = false, m_done = false, m_header = false, m_item = false, m_first = false, m_row = false, m_topic = false, m_link = false, m_solo = false, m_para = false, m_filter = false, m_pages = false, m_crumb = false, m_aside = false, m_code = false, m_cell = false, m_head = false;
};

// One page, fetched and read. Asked for only when a reader opens it, searches, or has the wiki open in front of them.
inline QJsonObject parallelWikiRead(const QString &rawPath, QString *errOut = nullptr)
{
    const QString path = parallelWikiPath(rawPath);
    if (path.isEmpty()) {
        if (errOut) *errOut = QStringLiteral("This is not a page of Parallel Wiki.");
        return QJsonObject();
    }
    const ParallelShelfFreeBooksHttpResult http = parallelShelfFreeBooksHttpGet(
        QUrl(QStringLiteral("https://parallelwiki.org") + path, QUrl::StrictMode),
        ParallelShelfFreeBooksHostPolicy::ParallelWikiOnly,
        kParallelWikiMaxPageBytes,
        kParallelShelfFreeBooksApiTimeoutMs,
        QString(),
        false,
        QByteArrayLiteral("text/html"));
    if (!http.ok) {
        if (errOut) {
            *errOut = http.httpStatus == 404 ? QStringLiteral("There is no such page on Parallel Wiki.")
                : http.httpStatus == 429 || http.httpStatus == 503 ? QStringLiteral("Parallel Wiki is busy; try again in a minute.")
                : http.error.isEmpty() ? QStringLiteral("Could not reach Parallel Wiki.") : http.error;
        }
        return QJsonObject();
    }
    const QJsonObject page = ParallelWikiReader().read(QString::fromUtf8(http.body), path);
    if (page.value(QStringLiteral("title")).toString().isEmpty()) {
        if (errOut) *errOut = QStringLiteral("Parallel Wiki sent a page that cannot be read here.");
        return QJsonObject();
    }
    return page;
}
